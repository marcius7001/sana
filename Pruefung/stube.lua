-- Die Attrappen-Stube: genug Spiel-API, um die echten Dateien zu laden.
--
-- Anders als beim Vorgänger wird hier NICHTS herausgeschnitten. Jede
-- Datei nimmt (ordner, S) entgegen und wird als Ganzes geladen -- was
-- geprüft wird, ist damit immer der echte Stand.
local Stube = {}
-- Geheimwerte mit richtigem Typ (0.168.22). Nur der geänderte
-- Interpreter kennt sie (geheimlua/geheim.patch); sonst nil, und die
-- Läufe, die sie brauchen, sagen das.
Stube.GEHEIMZAHL = type(sana_geheimzahl) == "function" and sana_geheimzahl() or nil
Stube.GEHEIMBOOL = type(sana_geheimbool) == "function" and sana_geheimbool() or nil

-- Ein Klick auf einen Haken aus EditModeManagerSettingCheckButtonTemplate:
-- der CheckButton kippt selbst, dann meldet OnClick an den Rückruf, mit
-- vomNutzer = true (ResizeCheckButtonMixin:OnCheckButtonClick).
function Stube.HakenKlick(cb)
    cb.Button:SetChecked(not cb.Button:GetChecked())
    cb.onBoxToggled(cb:IsControlChecked(), true)
end

local function Aufzeichnen(obj, name, ...)
    obj._rufe[#obj._rufe + 1] = {name = name, n = select("#", ...), ...}
end

-- Methodennamen fangen im Spiel so gut wie immer mit einem dieser
-- Wörter an. Alles andere ist ein FELD -- ein Kind aus der Vorlage
-- (TitleText, CloseButton, Icon, Cooldown) oder ein Datenfeld.
--
-- Der Unterschied ist nicht Feinschliff: gibt die Stube für jedes
-- unbekannte Feld eine Funktion zurück, dann ist "f.TitleText" nie
-- nil, der Rückfall im Addon läuft nie, und der Trockenlauf prüft
-- den häufigeren Fall gar nicht. Genau daran ist Fenster.lua
-- aufgelaufen.
local VERBEN = {
    "Set", "Get", "Is", "Can", "Has", "Does", "Should", "Add", "Remove",
    "Clear", "Register", "Unregister", "Create", "Show", "Hide", "Enable",
    "Disable", "Start", "Stop", "Update", "Init", "Setup", "Toggle",
    "Play", "Lock", "Unlock", "Mark", "Try", "Queue", "Override",
    "Evaluate", "Format", "Assign", "Copy", "Reset", "Hook", "Trigger",
    "Generate", "Select", "Attach", "Detach", "Apply", "Process", "Draw",
    "Advance", "Pause", "Resume", "Fade", "Pulse", "Flash", "Call",
    "Insert", "Find", "Request", "Release", "Acquire", "Open", "Close",
    "Save", "Load", "Read", "Write", "Send", "Receive", "Refresh",
    "Rebuild", "Traverse", "Notify", "Scroll", "Move", "Size", "Anchor",
}

-- Wo ein benannter Punkt auf einem Rechteck liegt, als Anteil der
-- Breite bzw. Höhe. y zählt nach oben, wie im Spiel.
-- Siehe GetStringHeight: 680 Einheiten tragen 60 Zeichen.
local BEZUGSBREITE, BEZUGSZEICHEN = 680, 60

local ANKER_X = {TOPLEFT = 0, LEFT = 0, BOTTOMLEFT = 0,
                 TOP = 0.5, CENTER = 0.5, BOTTOM = 0.5,
                 TOPRIGHT = 1, RIGHT = 1, BOTTOMRIGHT = 1}
local ANKER_Y = {BOTTOMLEFT = 0, BOTTOM = 0, BOTTOMRIGHT = 0,
                 LEFT = 0.5, CENTER = 0.5, RIGHT = 0.5,
                 TOPLEFT = 1, TOP = 1, TOPRIGHT = 1}

local function IstMethode(name)
    for _, v in ipairs(VERBEN) do
        if name:sub(1, #v) == v then return true end
    end
    return false
end

-- Was eine Blizzard-Vorlage an Kindern mitbringt. Nur das, was Sana
-- wirklich anfasst -- die Stube soll nicht den ganzen Client nachbauen.
--
-- Ein Wert ist entweder die ART des Kindes oder
-- {art = "...", kinder = {...}} für ein Kind, das selbst Kinder hat.
-- SettingsFrameTemplate braucht das: der Fenstertitel sitzt eine Stufe
-- tiefer, in NineSlice.Text
-- (Blizzard_Settings_Shared/Mainline/Blizzard_SettingsPanelTemplates.xml:12-27).
local KINDER = {
    BasicFrameTemplate = {TitleText = "FontString", CloseButton = "Button"},
    BasicFrameTemplateWithInset = {TitleText = "FontString",
        CloseButton = "Button", Inset = "Frame"},
    PortraitFrameTemplate = {TitleText = "FontString", CloseButton = "Button"},
    ButtonFrameTemplate = {TitleText = "FontString", CloseButton = "Button",
        Inset = "Frame"},
    DefaultPanelTemplate = {TitleText = "FontString"},
    UICheckButtonTemplate = {text = "FontString"},
    UIPanelButtonTemplate = {Text = "FontString"},
    ColorSwatchTemplate = {Color = "Texture"},
    MinimalSliderWithSteppersTemplate = {Slider = "Slider", Back = "Button",
        Forward = "Button"},
    CooldownFrameTemplate = {},
    -- Blizzard_SettingsPanelTemplates.xml:4-30
    -- DIE EBENEN STEHEN IN DER XML UND GEHOEREN HIERHER.
    --
    -- NineSlicePanelTemplate trägt frameLevel="500" UND
    -- setAllPoints="true" (Blizzard_SharedXML/Mainline/
    -- SharedUIPanelTemplates.xml:381) -- es deckt also die ganze
    -- Fensterflaeche ab. Bg steht in SettingsFrameTemplate selbst auf
    -- frameLevel="0" (Blizzard_SettingsPanelTemplates.xml:6).
    --
    -- Ohne diese Zahlen lag in der Attrappe jedes Vorlagenkind auf
    -- keiner Ebene, und dass der Ziehgriff in 0.9.0 UNTER das
    -- NineSlice gerutscht war, konnte keine Prüfung sehen. Das
    -- Fenster liess sich im Spiel nicht mehr verschieben.
    SettingsFrameTemplate = {
        Bg = {art = "Frame", ebene = 0},
        NineSlice = {art = "Frame", ebene = 500,
                     kinder = {Text = "FontString"}},
        ClosePanelButton = "Button",
    },
    -- Blizzard_SettingControls.xml:79-95. Eine Beschriftung bringt die
    -- Vorlage NICHT mit -- genau darum legt F.Haken sich eine eigene an,
    -- und genau das muss die Stube nachstellen.
    SettingsCheckboxTemplate = {HoverBackground = "Texture"},
    -- Blizzard_Menu/MenuTemplates.xml:4-53 und
    -- Blizzard_Menu/Mainline/MenuTemplates.xml:3-39
    WowStyle2DropdownTemplate = {Text = "FontString",
        Background = "Texture", Arrow = "Texture"},
    WowStyle1DropdownTemplate = {Text = "FontString",
        Background = "Texture", Arrow = "Texture"},
    -- MinimalScrollBar.xml:15-40, beide Baeume: Track ist ein Frame,
    -- darin der Daumen. Die Zahlen des Balkens stehen im Zweig unten.
    MinimalScrollBar = {Track = {art = "Frame",
                                 kinder = {Thumb = "Frame"}}},
}

-- EIN KIND IST EIN KIND. Im Spiel gibt GetChildren jeden Rahmen
-- heraus, der an diesem Elternteil hängt -- auch die Teile, die eine
-- VORLAGE mitbringt. Genau darauf baut ScrollBoxMixin:SetView
-- (ScrollBox.lua:914): es reicht self:GetChildren() an
-- view:ReparentScrollChildren weiter, und das filtert nach
-- child.scrollable (ScrollBoxLinearView.lua:262). Eine Attrappe, deren
-- GetChildren immer leer ist -- und das war sie bis hierher --, gibt
-- WENIGER her als das Spiel: der Filter wäre nie geprüft, und ein
-- Inhaltsrahmen ohne .scrollable käme durch jeden Lauf.
local function Anhaengen(eltern, kind)
    if type(eltern) ~= "table" then return kind end
    eltern._kinder = eltern._kinder or {}
    eltern._kinder[#eltern._kinder + 1] = kind
    return kind
end

-- Die Atlanten, die dieser Client kennt.
--
-- EINE ATTRAPPE, DIE JEDEN NAMEN BEJAHT, PRUEFT NICHTS: im Spiel gibt
-- C_Texture.GetAtlasInfo für einen unbekannten Namen nil, und genau
-- daran hängt der Rückfall in Oberflaeche/Fenster.lua. Darum eine
-- Liste statt eines pauschalen Ja.
--
-- DIE MASSE SIND NICHT GEMESSEN. In den Quellbäumen liegt keine
-- Atlasdatenbank; was dort steht, ist nur die VERWENDUNG (eine
-- 175x20-Zeile mit UseAtlasSize, Blizzard_CategoryList.xml:50 und
-- .lua:49). Die Zahlen hier sind darum absichtlich ungerade -- so
-- sieht eine Prüfung, dass ein Wert wirklich von GetAtlasInfo kommt
-- und nicht zufällig stimmt.
-- DIE KACHELFLAGGE IST EBENSO NICHT GEMESSEN. tilesHorizontally
-- kommt aus der Atlasdatenbank des Clients, und die liegt in keinem
-- Quellbaum. Was hier steht, ist absichtlich gemischt gesetzt: so
-- laufen BEIDE Zweige von A.BalkenKachelt durch eine Prüfung. Welcher
-- Atlas im Spiel wirklich kachelt, liest Sana zur Laufzeit -- ein
-- falscher Wert hier kostet dort nichts.
local ATLANTEN = {
    ["Options_List_Active"] = {width = 175, height = 20},
    ["Options_List_Hover"] = {width = 175, height = 20},
    ["Options_HorizontalDivider"] = {width = 575, height = 7},
    ["Options_CategoryHeader_1"] = {width = 175, height = 30},
    ["checkbox-minimal"] = {width = 30, height = 29},
    ["checkmark-minimal"] = {width = 30, height = 29},
    ["checkmark-minimal-disabled"] = {width = 30, height = 29},
    ["common-dropdown-c-button"] = {width = 136, height = 39},
    ["common-dropdown-textholder"] = {width = 136, height = 41},
    -- Die Balkenfuellungen. Belegt ist die VERWENDUNG als BarTexture
    -- in beiden Bäumen, nicht die Größe:
    --   RaidFrame-Hp-Fill, _RaidFrame-Resource-Fill
    --     Blizzard_UnitFrame/Shared/CompactUnitFrame.xml:55 und :58
    --   ui-castingbar-filling-standard
    --     Blizzard_UIPanels_Game/Shared/CastingBarFrame.lua:38
    --   UI-HUD-CoolDownManager-Bar
    --     Blizzard_CooldownViewer/CooldownViewer.xml:258
    ["RaidFrame-Hp-Fill"] = {width = 119, height = 21, tilesHorizontally = true},
    ["_RaidFrame-Resource-Fill"] = {width = 119, height = 7, tilesHorizontally = true},
    ["ui-castingbar-filling-standard"] = {width = 203, height = 11},
    ["UI-HUD-CoolDownManager-Bar"] = {width = 141, height = 9},
    -- Die Atlanten des Minimapknopfs. Belegt ist wieder die
    -- VERWENDUNG in beiden Bäumen, nicht die Größe:
    --   ui-hud-minimap-button, ui-hud-minimap-button-down
    --     Blizzard_Minimap/Mainline/AddonCompartment.xml:21/22
    --     (beide Clients zeichengleich) und Minimap.xml:70 / :58
    --   roleicon-tiny-healer
    --     Blizzard_UnitFrame/Mainline/PlayerFrame.lua:434 / :364
    --   UI-LFG-RoleIcon-Healer
    --     Blizzard_Communities/ClubFinder.xml:1099
    -- Die Zahlen sind wie oben absichtlich ungerade.
    -- MIT sliceData, und das ist Absicht: ein Knopfhintergrund DARF
    -- eine Scheibengrafik sein. Nur eine Balkenfuellung darf es nicht.
    -- Steht hier keine, läuft der Minimapknopf durch denselben Zweig
    -- wie eine flache Grafik und der Unterschied ist unpruefbar --
    -- genau die Lücke, die A.Atlas/A.Fuellatlas trennt.
    ["ui-hud-minimap-button"] =
        {width = 33, height = 33, sliceData = {margins = {8, 8, 8, 8}}},
    ["ui-hud-minimap-button-down"] = {width = 33, height = 33},
    ["roleicon-tiny-healer"] = {width = 19, height = 19},
    ["UI-LFG-RoleIcon-Healer"] = {width = 23, height = 23},
    -- Eine SCHEIBENGRAFIK. Sie steht hier, damit die Prüfung zeigen
    -- kann, dass sliceData als Füllung abgewiesen wird -- eine feste
    -- Endkappe über beliebige Breite ist falsch.
    ["UI-HUD-UnitFrame-Player-PortraitOn-Bar-Health"] =
        {width = 124, height = 13, sliceData = {margins = {4, 4, 4, 4}}},
    -- Die Atlanten der neun Zustandsquellen. Belegt ist wieder die
    -- VERWENDUNG in beiden Baeumen, nicht die Größe:
    --   UI-LFG-ReadyMark-Raid, UI-LFG-DeclineMark-Raid,
    --   UI-LFG-PendingMark-Raid
    --     Blizzard_FrameXML/Mainline/ReadyCheck.lua:7-9 (beide Baeume,
    --     dieselben Zeilen), benutzt in CompactUnitFrame.lua:2113-2122
    --   UI-HUD-UnitFrame-Player-CombatIcon
    --     Blizzard_UnitFrame/Mainline/PlayerFrame.xml:344 (forever),
    --     :329 (retail)
    --   UI-LFG-RoleIcon-Healer-Micro-GroupFinder
    --     Blizzard_SharedXMLBase/TextureUtil.lua:188 (MicroLFGRoleIcons)
    -- Die Zahlen sind wie oben absichtlich ungerade.
    ["UI-LFG-ReadyMark-Raid"] = {width = 17, height = 17},
    ["UI-LFG-DeclineMark-Raid"] = {width = 17, height = 17},
    ["UI-LFG-PendingMark-Raid"] = {width = 17, height = 17},
    ["UI-HUD-UnitFrame-Player-CombatIcon"] = {width = 21, height = 21},
    ["UI-LFG-RoleIcon-Healer-Micro-GroupFinder"] = {width = 13, height = 13},
    ["UI-LFG-RoleIcon-Tank-Micro-GroupFinder"] = {width = 13, height = 13},
    ["UI-LFG-RoleIcon-DPS-Micro-GroupFinder"] = {width = 13, height = 13},
}
Stube.ATLANTEN = ATLANTEN

-- Welche Welt gerade geladen wird. Die Attrappe einer Textur hat die
-- Welt nicht im Griff (sie entsteht auch außerhalb von Stube.Laden),
-- braucht aber die Frage "gibt es diesen Atlas". Die Trockenläufe
-- laden ihre Welten der Reihe nach, darum genügt der letzte Stand.
Stube.welt = nil

function Stube.AtlasDa(name)
    local w = Stube.welt
    if w and w.keinAtlas then return false end
    if type(name) ~= "string" then return false end
    -- EIN CLIENT, DEM EINZELNE ATLANTEN FEHLEN. Nach dem Vorbild von
    -- welt.ohneSchrift: die scharfe Probe braucht eine Welt, in der
    -- genau ein Eintrag der Liste fehlt -- "keinAtlas" (gar keine)
    -- träfe auch den Rückfall und bewiese nichts über das Filtern.
    if w and type(w.ohneAtlas) == "table" and w.ohneAtlas[name] then return false end
    return ATLANTEN[name] ~= nil
end

-- CallbackRegistryMixin, so weit das Rollsystem es braucht.
--
-- Das ist kein Beiwerk: ScrollUtil hängt die GANZE Verdrahtung
-- zwischen Kasten und Balken an Rückrufe (ScrollUtil.lua:54-86), und
-- ManagedScrollBarVisibilityBehaviorMixin:Init hängt sein
-- EvaluateVisibility an OnLayout (:300). Eine Attrappe, die
-- RegisterCallback nur mitschreibt, lässt den Balken NIE erscheinen
-- -- "der Balken kommt, wenn der Inhalt zu hoch wird" wäre damit
-- nicht zu prüfen.
--
-- Die Reihenfolge der Argumente ist die des Spiels: registriert wird
-- (ereignis, fn, besitzer), gerufen wird fn(besitzer, ...).
local function Registrierung(o)
    o._rueckrufe = {}
    o.RegisterCallback = function(self, ereignis, fn, besitzer)
        local l = self._rueckrufe[ereignis]
        if not l then l = {}; self._rueckrufe[ereignis] = l end
        l[#l + 1] = {fn = fn, besitzer = besitzer}
    end
    o.TriggerEvent = function(self, ereignis, ...)
        for _, e in ipairs(self._rueckrufe[ereignis] or {}) do
            if type(e.fn) == "function" then e.fn(e.besitzer, ...) end
        end
    end
    return o
end

-- Eine ELEMENTBESCHREIBUNG, wie CreateButton und CreateRadio sie
-- zurückgeben.
--
-- DASS SIE EINE ZURUECKGEBEN, ist Blizzards eigener Leitfaden
-- (Blizzard_Menu/11_0_0_MenuImplementationGuide.lua:317:
-- "local button = rootDescription:CreateButton("Button", OnClick);" --
-- die Datei ist zwischen den Baeumen byteidentisch), und :45-52 nennt
-- SetEnabled/IsEnabled als Beschreibungs-API. Die Umsetzung steht in
-- Menu.lua:830 und :834, in beiden Baeumen auf denselben Zeilen:
-- SetEnabled merkt den Wert (bool ODER Funktion), IsEnabled gibt ohne
-- gesetzten Wert TRUE.
--
-- JE EINTRAG EINE EIGENE: bis hierher teilten sich alle Einträge eine
-- Tabelle, und ein einziges SetEnabled hätte damit das ganze Menü
-- gesperrt -- die Behauptung "GENAU DIESER Eintrag ist gesperrt" wäre
-- nicht zu stellen gewesen.
--
-- welt.ohneMethode GILT AUCH HIER (wie im TabSystem-Zweig): ohne das
-- wäre "ein Client ohne SetEnabled zeigt seine Einträge trotzdem"
-- auf keinem Lauf zu erreichen.
local function Beschreibung()
    local d = {_aktiv = true}
    d.SetTooltip = function() end
    local w = Stube.welt
    if not (w and type(w.ohneMethode) == "table" and w.ohneMethode.SetEnabled) then
        d.SetEnabled = function(self, an)
            -- Das Spiel nimmt auch eine FUNKTION (Menu.lua:830-845).
            if type(an) == "function" then
                self._aktiv = an() and true or false
            else
                self._aktiv = an and true or false
            end
        end
    end
    d.IsEnabled = function(self) return self._aktiv end
    -- EIN UNTERMENUE (0.168.29). Eine Elementbeschreibung, der man
    -- Elemente gibt, wird eines (11_0_0_MenuImplementationGuide.lua:
    -- 27-32); SetScrollMode liegt auf BaseMenuDescriptionMixin
    -- (Menu.lua:227, mit assert auf eine Zahl), von dem Wurzel und
    -- Element erben. Die drei Leser (Klicken, Angebot, Aufbau) geben
    -- ihre eigenen Bauer mit Stube.Untermenue(d, wurzel, name) hinein:
    -- die Kinder landen so in DERSELBEN flachen Liste, tragen aber
    -- den Namen ihrer Gruppe.
    d.SetScrollMode = function(self, hoehe)
        if type(hoehe) ~= "number" then error("SetScrollMode: keine Zahl") end
        self._rollhoehe = hoehe
    end
    -- AddInitializer (0.77.0). Menu.lua:443 sammelt die Funktionen,
    -- Menu.lua:1034 ruft jede beim Zeigen mit (Rahmen, Beschreibung,
    -- Menue) und nimmt Breite und Hoehe zurueck. Hier werden sie nur
    -- gesammelt; Aufbau() ruft sie gegen einen Zeilenknopf.
    if not (w and type(w.ohneMethode) == "table" and w.ohneMethode.AddInitializer) then
        d._initialisierer = {}
        d.AddInitializer = function(self, fn)
            if type(fn) ~= "function" then
                error("AddInitializer: keine Funktion")
            end
            self._initialisierer[#self._initialisierer + 1] = fn
        end
    end
    return d
end

-- DER ZEILENKNOPF EINES MENUES, so weit ein Initialisierer ihn sieht:
-- fontString (der Text des Eintrags) und AttachTexture aus dem
-- Kompositor (Compositor.lua:132-156, :384). JEDE TEXTUR, die er
-- hergibt, wird gemerkt -- "der Eintrag hat genau EIN Muster" ist
-- sonst nicht zu stellen.
local function Zeilenknopf(text)
    local k = Stube.Attrappe("Button")
    k._angehaengt = {}
    k.fontString = Stube.Attrappe("FontString")
    k.fontString.GetUnboundedStringWidth = function()
        return #tostring(text or "") * 7
    end
    local w = Stube.welt
    if w and type(w.ohneMethode) == "table" and w.ohneMethode.AttachTexture then
        k.AttachTexture = false
    else
        k.AttachTexture = function(self)
            local tx = Stube.Attrappe("Texture")
            self._angehaengt[#self._angehaengt + 1] = tx
            return tx
        end
    end
    return k
end

-- Ein Rahmen, der jeden Methodenaufruf annimmt und mitschreibt.
-- DIE SCHNIPSEL-ENGINE, seit 0.68.0
--
-- Blizzards eingeschraenkte Umgebung fuehrt einen Schnipsel mit "self"
-- auf dem Rahmen aus (SecureHandlers.lua). Genau das tut das hier --
-- mit loadstring statt mit der eingeschraenkten Umgebung, also OHNE
-- deren Beschraenkungen. Die Stube prueft damit, was Sana vom
-- Schnipsel erwartet, nicht ob Blizzard ihn durchlaesst.
--
-- WAS SIE DARUM NICHT BEWEIST: dass der Schnipsel auf einem Client
-- laeuft. Auf Forever nimmt SecureHandlerExecute ihn klaglos an und tut
-- nichts -- deshalb misst Kern/Faehigkeiten das am Ergebnis, und
-- deshalb gibt es diese Attrappe: damit der Zweig hinter
-- Kann.schnipsel im Trockenlauf ueberhaupt laeuft.
local function SchnipselLauf(rahmen, text)
    if type(text) ~= "string" or text == "" then return end
    local fn = loadstring(text)
    if not fn then
        error("Schnipsel ist kein Lua: " .. tostring(text), 2)
    end
    setfenv(fn, setmetatable({self = rahmen}, {__index = _G}))
    -- EIN SICHERER SCHNIPSEL DARF, was Addon-Code im Kampf nicht darf.
    local vorher = Stube.sicher
    Stube.sicher = true
    local ok, wie = pcall(fn)
    Stube.sicher = vorher
    if not ok then error(wie, 0) end
end
Stube.SchnipselLauf = SchnipselLauf

-------------------------------------------------
-- GESCHUETZTE METHODEN IM KAMPF (0.168.4)
--
-- Die Revision von 0.168.1 fand: im Kampf liefen SetAttribute, SetSize,
-- Show, Hide, SetPoint und ClearAllPoints auf einem geschützten Rahmen
-- in der Attrappe klaglos -- nur SetScale warf, und nur, wenn ein Lauf
-- "_geschuetzt" von Hand gesetzt hatte. Eine vergessene Kampfsperre war
-- damit in keinem Lauf zu sehen.
--
-- DIE LISTE IST BLIZZARDS, nicht geraten: jede Methode, die in
-- Blizzard_APIDocumentationGenerated/Simple*APIDocumentation.lua
-- (Forever-Baum) "IsProtectedFunction = true" trägt. Dazu SetAttribute,
-- das dort nicht geführt wird und dessen Sperre der Kern des
-- geschützten Systems ist.
--
-- WER GESCHUETZT IST: ein Rahmen aus einer Secure-Vorlage (CreateFrame
-- setzt "_geschuetzt"), oder einer, an dem ein Lauf es von Hand setzt.
--
-- UND STILL GESCHUETZT ("_geschuetztStill"): jeder Rahmen, der einen
-- geschützten TRAEGT (Eltern, aufwärts) oder an dem einer VERANKERT
-- ist. Das ist die Hausregel dieses Projekts ("darum wird
-- aufgeschoben"), nicht ein Satz aus Blizzards Doku: die kennt nur
-- die zwei Rückgaben von IsProtected (geschützt, ausdrücklich
-- geschützt). Der Beleg ist eine Beobachtung im Spiel -- die Halter
-- ließen sich im Kampf nicht ziehen (0.167.1). UIParent bleibt außen
-- vor: an ihm hängt alles.
--
-- WAS GESCHIEHT: im Client wirft nichts -- die Handlung unterbleibt,
-- und ADDON_ACTION_BLOCKED feuert. Die Attrappe WIRFT, damit ein Lauf
-- es nicht übersehen kann, und schreibt es in Stube.verboten, damit
-- auch ein abgefangener Wurf (W.Gelingt) zu zählen ist.
--
-- Stube.sicher: gesetzt, solange ein sicherer Schnipsel läuft -- der
-- darf das alles, auch im Kampf.
-------------------------------------------------
Stube.GESCHUETZT = {}
for wort in ([[SetAttribute ClearAttribute ClearAttributes
    Disable Enable RegisterForClicks RegisterForMouse SetEnabled
    EnableGamePadButton EnableGamePadStick EnableKeyboard Hide Lower Raise
    SetClampRectInsets SetClampedToScreen SetFixedFrameLevel
    SetFixedFrameStrata SetFrameLevel SetFrameStrata SetHitRectInsets
    SetHyperlinksEnabled SetID SetIgnoreParentScale SetScale SetShown
    SetToplevel SetUsingParentLevel Show StartMoving StartSizing
    StopMovingOrSizing EnableMouse EnableMouseMotion EnableMouseWheel
    SetMouseClickEnabled SetMouseMotionEnabled SetParent
    SetPassThroughButtons SetPropagateMouseClicks SetPropagateMouseMotion
    AdjustPointsOffset ClearAllPoints ClearPoint ClearPointsOffset
    SetAllPoints SetHeight SetPoint SetPointsOffset SetSize SetWidth]]):gmatch("%S+") do
    Stube.GESCHUETZT[wort] = true
end
Stube.verboten = {}
-- EINE STELLE FUER JEDE GESPERRTE HANDLUNG (0.168.22, zweite Revision,
-- Prüfer 3, 2.7). Bis dahin sahen 6 von 34 Läufen, die in den Kampf
-- gehen, Stube.verboten an -- eine gesperrte Handlung, die ein pcall
-- im Addon schluckt, machte die übrigen nicht rot.
-- SANA_VERBOTEN=<Datei> schreibt jede mit, mit Herkunft; lauf.sh setzt
-- es und wird von jeder Zeile rot. Ein Lauf, der die Sperre SELBST
-- prüft, setzt für die Dauer Stube.verbotErwartet.
-- ARGUMENTE WERDEN GEPRUEFT (0.168.22, zweite Revision, Prüfer 3, 2.3
-- und 2.5). Bis dahin nahm die Attrappe SetSize(nil, nil),
-- SetPoint("TOPLEFTT", ...), SetFrameStrata("GANZOBEN") und einen
-- Geheimwert als Breite stumm an. Im Client sind diese Argumente nicht
-- nilbar (SimpleScriptRegionResizingAPIDocumentation.lua:163-172), und
-- ein Geheimwert als Maß ist Addon-Code nicht erlaubt
-- (SecretArguments = "AllowedWhenUntainted"). Wo das Spiel wirft, wirft
-- die Attrappe -- und schreibt es mit wie eine gesperrte Handlung,
-- damit auch ein verschluckter Wurf den Lauf rot macht.
function Stube.IstGeheim(v)
    if v == "GEHEIM" then return true end
    return Stube.GEHEIMZAHL ~= nil
        and (rawequal(v, Stube.GEHEIMZAHL) or rawequal(v, Stube.GEHEIMBOOL))
end
function Stube.IstZahl(v)
    return type(v) == "number" and not Stube.IstGeheim(v)
end
function Stube.Streng(gut, text)
    if gut then return end
    Stube.Verboten("ARGUMENT: " .. text)
    error(text, 3)
end
Stube.PUNKTE = {TOPLEFT = true, TOP = true, TOPRIGHT = true, LEFT = true, CENTER = true,
    RIGHT = true, BOTTOMLEFT = true, BOTTOM = true, BOTTOMRIGHT = true}
Stube.STRATA = {WORLD = true, BACKGROUND = true, LOW = true, MEDIUM = true, HIGH = true,
    DIALOG = true, FULLSCREEN = true, FULLSCREEN_DIALOG = true, TOOLTIP = true}

function Stube.Verboten(text)
    Stube.verboten[#Stube.verboten + 1] = text
    if Stube.verbotErwartet then return end
    local ziel = os.getenv("SANA_VERBOTEN")
    if ziel and ziel ~= "" then
        local f = io.open(ziel, "a")
        if f then
            local spur = debug.traceback("", 3):gsub("\n%s*", " < ")
            f:write(tostring(arg and arg[0]) .. "\t" .. tostring(text)
                .. "\t" .. spur:sub(1, 400) .. "\n")
            f:close()
        end
    end
end

-- Still geschützt: dieser Rahmen und seine Eltern, aufwärts.
function Stube.StillSchuetzen(rahmen, welt)
    local r, tiefe = rahmen, 0
    while type(r) == "table" and tiefe < 40 do
        if rawget(r, "_name") == "UIParent" or rawget(r, "_name") == "WorldFrame" then return end
        if rawget(r, "_geschuetztStill") or rawget(r, "_geschuetzt") then
            -- schon erfasst; die Eltern darüber sind es dann auch
            if tiefe > 0 then return end
        end
        if not rawget(r, "_geschuetzt") then
            rawset(r, "_geschuetztStill", true)
            rawset(r, "_welt", welt)
        end
        r = rawget(r, "_eltern")
        tiefe = tiefe + 1
    end
end

local function IstGeschuetzt(rahmen)
    return rawget(rahmen, "_geschuetzt") or rawget(rahmen, "_geschuetztStill")
end
Stube.IstGeschuetzt = IstGeschuetzt

-- Läuft gerade ein Handler für dieses Ereignis? Gesucht wird der Name
-- unter den ersten Lokalen der Funktionen auf dem Aufrufstapel -- dort
-- steht er als Parameter des Handlers oder des Feuern-Helfers.
function Stube.ImEreignis(name)
    for ebene = 3, 40 do
        if not debug.getinfo(ebene, "f") then return false end
        for i = 1, 8 do
            local k, v = debug.getlocal(ebene, i)
            if not k then break end
            if v == name then return true end
        end
    end
    return false
end

-- Darf dieser Aufruf laufen? Sonst: aufschreiben und werfen.
function Stube.Schutz(rahmen, name)
    if type(rahmen) ~= "table" or not IstGeschuetzt(rahmen) then return end
    local w = rawget(rahmen, "_welt") or Stube.welt
    if not (w and w.kampf) then return end
    if Stube.sicher or w.ohneSchutz then return end
    -- BEIM LADEN gilt die Sperre noch nicht: nach einem /reload im
    -- Kampf richten Addons ihre sicheren Rahmen ein, bevor der Client
    -- sperrt -- sonst gäbe es nach einem solchen /reload keine
    -- Unitframes.
    if Stube.ladend then return end
    -- UND IM EREIGNIS PLAYER_REGEN_DISABLED NOCH NICHT: es feuert, BEVOR
    -- die Sperre greift -- der letzte Moment, in dem ein Addon etwas
    -- Geschütztes tun darf (so versteckt Module/Bufftracker sein
    -- Fenster). Die Läufe setzen welt.kampf vor dem Feuern; gefragt
    -- wird darum der Aufrufstapel.
    if Stube.ImEreignis("PLAYER_REGEN_DISABLED") then return end
    local wer = rawget(rahmen, "_name") or "(namenlos)"
    Stube.Verboten(name .. " auf " .. tostring(wer))
    error(name .. " im Kampf auf einem geschützten Rahmen (" .. tostring(wer)
        .. ") -- im Spiel: ADDON_ACTION_BLOCKED", 3)
end

function Stube.Attrappe(art, name)
    local o = {
        _art = art, _name = name, _rufe = {}, _attribute = {}, _skripte = {},
        _alpha = 1, _breite = 100, _hoehe = 40, _gezeigt = true,
        _ereignisse = {}, _punkte = {},
    }

    local echt = {
        GetName = function(self) return self._name end,
        GetObjectType = function(self) return self._art end,
        SetAttribute = function(self, k, v) self._attribute[k] = v end,
        GetAttribute = function(self, k) return self._attribute[k] end,
        -- DIE EINGESCHRAENKTE UMGEBUNG, soweit Sana sie braucht
        -- (0.68.0). Run fuehrt einen Schnipsel aus, SetBindingClick
        -- und ClearBindings schreiben in _bindungen mit -- so kann ein
        -- Trockenlauf messen, WAS gebunden wurde, und nicht nur, dass
        -- ein Schnipsel am Knopf steht.
        Run = function(self, text) return SchnipselLauf(self, text) end,
        Execute = function(self, text) return SchnipselLauf(self, text) end,
        ClearBindings = function(self) self._bindungen = {} end,
        SetBindingClick = function(self, vorrang, taste, ziel, knopf)
            self._bindungen = self._bindungen or {}
            self._bindungen[taste] = {vorrang = vorrang, knopf = knopf,
                ziel = (type(ziel) == "table") and ziel._name or ziel}
        end,
        -- Was die Engine bei OnEnter/OnLeave/OnHide tut: den Schnipsel
        -- unter dem Namen ausfuehren (SecureHandler_OnSimpleEvent,
        -- SecureHandlers.lua).
        EinfachesEreignis = function(self, name)
            return SchnipselLauf(self, self._attribute[name])
        end,
        -- EIN OnEvent, DAS WIRFT, MACHT DEN LAUF ROT (0.168.10, Revision
        -- 7.3.3). 55 Helfer in den Läufen feuern Ereignisse hinter einem
        -- pcall und sehen nicht hin; ein Handler, der bei JEDEM Ereignis
        -- warf, ließ lebensbalken_dry grün. Der Wurf wird darum hier
        -- mitgeschrieben -- in dieselbe Datei wie ein angefasster
        -- Geheimwert -- und dann weitergereicht, wie er war. Ein Lauf,
        -- der den Wurf bestellt, setzt Stube.wurfErwartet.
        SetScript = function(self, k, f)
            if k == "OnEvent" and type(f) == "function" then
                local roh = f
                f = function(...)
                    local ok, wie = pcall(roh, ...)
                    if ok then return end
                    Stube.handlerWuerfe = (Stube.handlerWuerfe or 0) + 1
                    if not Stube.wurfErwartet then
                        local ziel = os.getenv("SANA_GEHEIM_LOG")
                        if ziel and ziel ~= "" then
                            local d = io.open(ziel, "a")
                            if d then
                                d:write("OnEvent wirft\t" .. tostring(arg and arg[0]) .. "\t"
                                    .. tostring(wie):sub(1, 300) .. "\n")
                                d:close()
                            end
                        end
                    end
                    error(wie, 0)
                end
            end
            self._skripte[k] = f
        end,
        GetScript = function(self, k) return self._skripte[k] end,
        HookScript = function(self, k, f) self._skripte[k .. "_haken"] = f end,
        RegisterEvent = function(self, e) self._ereignisse[e] = true end,
        RegisterUnitEvent = function(self, e) self._ereignisse[e] = true end,
        IsEventRegistered = function(self, e) return self._ereignisse[e] end,
        UnregisterAllEvents = function(self) self._ereignisse = {} end,
        SetAlpha = function(self, a) self._alpha = a end,
        -- GetAlpha KANN GEHEIM SEIN, und das ist nicht erfunden:
        -- SetFromAlpha, SetToAlpha und SetAlphaFromBoolean tragen
        -- SecretArgumentsAddAspect = { Enum.SecretAspect.Alpha }
        -- (SimpleAnimAlphaAPIDocumentation.lua:38 und :49, beide
        -- Baeume byteidentisch) -- gibt ihnen irgendwer einen geheimen
        -- Wert, ist GetAlpha auf diesem Rahmen danach geheim. Der
        -- Rahmen gehört nicht Sana allein, und ohne diesen Schalter
        -- wäre der W.Lesbar-Riegel in Kern/Deckkraft toter Code.
        -- welt.alphaGeheim: true (alle Rahmen) oder eine Tabelle, die
        -- nach dem Rahmen selbst geschluesselt ist.
        GetAlpha = function(self)
            local w = Stube.welt or {}
            local g = w.alphaGeheim
            if g == true or (type(g) == "table" and g[self]) then
                return "GEHEIM"
            end
            return self._alpha
        end,
        SetWidth = function(self, b)
            Stube.Streng(Stube.IstZahl(b), "SetWidth: keine Zahl (" .. tostring(b) .. ")")
            self._breite = b
        end,
        SetHeight = function(self, h)
            Stube.Streng(Stube.IstZahl(h), "SetHeight: keine Zahl (" .. tostring(h) .. ")")
            self._hoehe = h
        end,
        SetSize = function(self, b, h)
            Stube.Streng(Stube.IstZahl(b) and Stube.IstZahl(h),
                "SetSize: keine Zahl (" .. tostring(b) .. ", " .. tostring(h) .. ")")
            self._breite, self._hoehe = b, h
        end,
        GetWidth = function(self) return self._breite end,
        GetHeight = function(self) return self._hoehe end,
        GetFrameLevel = function(self) return self._ebene or 1 end,
        SetFrameLevel = function(self, n)
            Stube.Streng(Stube.IstZahl(n) and n >= 0 and n <= 10000,
                "SetFrameLevel: keine Zahl von 0 bis 10000 (" .. tostring(n) .. ")")
            self._ebene = n
        end,
        -- IsProtected MUSS hier stehen und darf nicht an den
        -- Mitschreiber fallen: der gibt für jeden Namen, der mit einem
        -- Verb anfängt, SICH SELBST zurück -- eine Tabelle, also wahr.
        -- Ein Aufrufer, der "bin ich geschützt?" fragt, bekäme damit
        -- immer ja und nähme in jedem Trockenlauf den Kampfweg; der
        -- gewöhnliche Weg wäre auf keinem Lauf geprüft.
        -- Das Spiel gibt zwei Wahrheitswerte: geschützt, und
        -- ausdrücklich geschützt. Gewöhnliche Rahmen sind es nicht;
        -- wer den Kampfweg prüfen will, setzt _geschuetzt am Rahmen.
        IsProtected = function(self)
            local g = self._geschuetzt and true or false
            return (g or self._geschuetztStill) and true or false, g
        end,
        -------------------------------------------------
        -- Das Animationssystem (0.27.0)
        --
        -- Belegt in BEIDEN Quellbaeumen, und die vier Dokudateien
        -- (SimpleAnimatableObject-, SimpleAnimGroup-, SimpleAnim- und
        -- SimpleAnimAlphaAPIDocumentation) sind Byte für Byte
        -- dieselben. In keiner davon steht ein IsProtectedFunction --
        -- darum ist das der Weg und nicht UIFrameFadeIn, das
        -- frame:Show() ruft.
        --
        -- DIE ATTRAPPE HAT KEINE ZEITACHSE. Play() setzt darum sofort
        -- den Zielwert -- das ist der Zustand NACH dem Lauf, und mit
        -- SetToFinalAlpha(true) ist es der, auf dem der Rahmen
        -- stehenbleibt. Damit bleibt "der Knopf steht am Ende auf
        -- 0,45" messbar wie vorher.
        --
        -- WAS DADURCH UNSICHTBAR WIRD: ob hart gesetzt oder geblendet
        -- wurde -- beides endet auf demselben Alpha. Gemessen wird das
        -- darum an der Animation selbst (_von, _nach, _dauer,
        -- _gespielt), nicht am Ergebnis. Dieselbe Regel wie bei
        -- "stellt neu statt neu zu bauen": ein Unterschied, der am
        -- Ergebnis nicht zu sehen ist, wird an der Identität gemessen.
        --
        -- welt.ohneAnimation nimmt CreateAnimationGroup ganz weg (ein
        -- Client ohne den Apparat), welt.ohneFinalAlpha nur
        -- SetToFinalAlpha (einer, der ihn nicht ganz hat -- ohne diesen
        -- Weg wäre nicht zu prüfen, dass Sana nach ALLEN Methoden
        -- fragt), und welt.animWirft lässt Play werfen.
        CreateAnimationGroup = function(self)
            local w = Stube.welt or {}
            if w.ohneAnimation then return nil end
            local gruppe = {
                _besitzer = self, _anims = {}, _gespielt = 0,
                _angehalten = 0, _final = nil,
            }
            gruppe.SetToFinalAlpha = (not w.ohneFinalAlpha)
                and function(g, an) g._final = an and true or false end or nil
            -- SEIT 0.66.0 AUCH "Translation", fuer das Lauflicht des
            -- Aggroindikators. Die Liste bleibt eine LISTE und wird
            -- nicht zu "nimm alles": eine Attrappe, die jede Art
            -- annimmt, liesse einen Tippfehler durchgehen, und die
            -- elf Arten stehen in Blizzard_SharedXML/UI.xsd:1588-1721
            -- abschliessend da.
            -- SEIT 0.75.0 AUCH "FlipBook", fuer das Zzz der Quelle
            -- "erholt".
            local ARTEN_ANIM = {Alpha = true, Translation = true,
                FlipBook = true}
            gruppe.CreateAnimation = function(g, art)
                if not ARTEN_ANIM[art] then return nil end
                -- An den Aurenknopf übergeben (0.168.23): AddAnimations
                -- ist dann ein verbotener Aspekt.
                if g._uebergeben then
                    error("CreateAnimation: die Gruppe ist an einen Aurenknopf übergeben")
                end
                local anim = {_art = art}
                anim.SetFromAlpha = function(a, v) a._von = v end
                anim.SetToAlpha = function(a, v) a._nach = v end
                anim.SetDuration = function(a, v) a._dauer = v end
                -- DIE FUENF GLAETTUNGEN STEHEN IN UI.xsd:1503-1511 und
                -- sind abschliessend. Ein sechster Name waere im Spiel
                -- ein Fehler, hier faellt er auf.
                local GLATT = {NONE = true, IN = true, OUT = true,
                    IN_OUT = true, OUT_IN = true}
                anim.SetSmoothing = function(a, v)
                    if not GLATT[v] then
                        error("SetSmoothing: unbekannt -- " .. tostring(v))
                    end
                    a._glatt = v
                end
                -- Translation: Offset in x und y. Die Richtung steckt
                -- allein darin -- darum braucht "vertikal" keine
                -- Drehung (siehe Module/Aggro).
                anim.SetOffset = function(a, x, y) a._dx, a._dy = x, y end
                anim.SetOrder = function(a, n) a._ordnung = n end
                -- NUR EIN FLIPBOOK KENNT DIE FUENF SETZER
                -- (SimpleAnimFlipBookAPIDocumentation.lua:75-123, alle
                -- mit EINER Zahl, Nilable = false). Auf einer anderen
                -- Art gibt es sie im Spiel nicht -- also auch hier
                -- nicht.
                if art == "FlipBook" then
                    local function Zahl(feld)
                        return function(a, v)
                            assert(type(v) == "number",
                                feld .. " must be a number")
                            a[feld] = v
                        end
                    end
                    anim.SetFlipBookRows = Zahl("_zeilen")
                    anim.SetFlipBookColumns = Zahl("_spalten")
                    anim.SetFlipBookFrames = Zahl("_bilder")
                    anim.SetFlipBookFrameWidth = Zahl("_bildBreite")
                    anim.SetFlipBookFrameHeight = Zahl("_bildHoehe")
                end
                g._anims[#g._anims + 1] = anim
                return anim
            end
            -- ANIMLOOPTYPE kennt genau drei Werte (UI.xsd:1495-1501).
            local SCHLEIFEN = {NONE = true, REPEAT = true, BOUNCE = true}
            gruppe.SetLooping = function(g, v)
                if not SCHLEIFEN[v] then
                    error("SetLooping: unbekannt -- " .. tostring(v))
                end
                g._schleife = v
            end
            gruppe.GetLooping = function(g) return g._schleife end
            gruppe.Play = function(g)
                if w.animWirft then error("Play gesperrt") end
                g._gespielt = g._gespielt + 1
                g._laeuft = true
                -- Der Zustand NACH dem Lauf (siehe oben).
                local a = g._anims[1]
                if a and type(a._nach) == "number" then
                    g._besitzer._alpha = a._nach
                end
            end
            gruppe.Stop = function(g)
                g._angehalten = g._angehalten + 1
                g._laeuft = false
            end
            gruppe.IsPlaying = function(g) return g._laeuft and true or false end
            w.gruppen = w.gruppen or {}
            w.gruppen[#w.gruppen + 1] = gruppe
            return gruppe
        end,
        Show = function(self) self._gezeigt = true end,
        Hide = function(self) self._gezeigt = false end,
        IsShown = function(self) return self._gezeigt end,
        -- SetPoint schreibt nicht nur mit, es RECHNET. Ohne das
        -- liefert GetLeft immer 0, und die Versatzrechnung des
        -- Designers wäre im Trockenlauf nicht nachzurechnen -- also
        -- genau der Teil, der im Spiel am teuersten zu messen wäre.
        SetPoint = function(self, punkt, bezug, bezugPunkt, x, y)
            -- Der Ankerpunkt muss einer der neun sein; die Kurzformen
            -- SetPoint(punkt, x, y) und SetPoint(punkt, bezug) gibt es.
            Stube.Streng(type(punkt) == "string" and Stube.PUNKTE[punkt] == true,
                "SetPoint: unbekannter Ankerpunkt (" .. tostring(punkt) .. ")")
            if type(bezugPunkt) == "string" then
                Stube.Streng(Stube.PUNKTE[bezugPunkt] == true,
                    "SetPoint: unbekannter Bezugspunkt (" .. tostring(bezugPunkt) .. ")")
            end
            for _, v in ipairs({bezug, bezugPunkt, x, y}) do
                Stube.Streng(not Stube.IstGeheim(v), "SetPoint: Geheimwert als Argument")
            end
            self._punkte[#self._punkte + 1] = {punkt, bezug, bezugPunkt, x, y}
            -- WORAN EIN GESCHUETZTER HAENGT, ist still geschützt.
            if type(bezug) == "table" and IstGeschuetzt(self) then
                Stube.StillSchuetzen(bezug, rawget(self, "_welt"))
            end
            if type(bezug) ~= "table" then return end
            local bp = bezugPunkt or punkt
            if not (ANKER_X[punkt] and ANKER_X[bp]) then return end
            local bx = (bezug._links or 0) + (bezug._breite or 0) * ANKER_X[bp] + (x or 0)
            local by = (bezug._unten or 0) + (bezug._hoehe or 0) * ANKER_Y[bp] + (y or 0)
            self._links = bx - (self._breite or 0) * ANKER_X[punkt]
            self._unten = by - (self._hoehe or 0) * ANKER_Y[punkt]
        end,
        ClearAllPoints = function(self) self._punkte = {} end,
        GetPoint = function(self, i)
            local pt = self._punkte[i or #self._punkte]
            if not pt then return nil end
            return pt[1], pt[2], pt[3], pt[4], pt[5]
        end,
        GetNumPoints = function(self) return #self._punkte end,
        -- EINE TEXTUR HAT GENAU EINE QUELLE: eine Datei, einen Atlas
        -- oder eine Farbflaeche. Die drei Setzer schliessen einander
        -- im Spiel aus -- der spaetere gewinnt und der fruehere ist
        -- weg. Die Attrappe fuehrte sie bis 0.65.0 in drei getrennten
        -- Feldern, die nebeneinander stehenblieben.
        --
        -- DAS IST KEINE SCHOENHEITSFRAGE. Ein Teil aus dem Vorrat
        -- bekommt in AurenStellen ein SetColorTexture; trug es vorher
        -- ein Dispelbild, blieb _textur daneben liegen, und eine
        -- Pruefung, die "traegt dieses Abbild ein Dispelbild" fragte,
        -- bekam ja -- fuer einen Buff-Indikator, der im Spiel grau
        -- ist. Eine Attrappe, die einen Zustand zulaesst, den die
        -- Engine nicht kennt, erfindet Fehler und verdeckt echte.
        SetColorTexture = function(self, r, g, b, a)
            self._farbe = {r, g, b, a}
            self._textur, self._atlas = nil, nil
        end,
        -- Die Skala wirklich führen: F.Haken zieht seine
        -- SettingsCheckboxTemplate (30x29) auf die Zeilenhöhe, und ob
        -- das geschieht, wäre über den Mitschreiber nur mühsam zu
        -- sehen.
        -- SetScale NIMMT EINE ZAHL UND IST IsProtectedFunction
        -- (SimpleFrameAPIDocumentation.lua:1470-1480, in beiden
        -- Quellbaeumen zeichengleich; scale ist Nilable = false, und
        -- einen Returns-Block gibt es nicht -- also NICHTS
        -- zurückgeben, der Mitschreiber taete das).
        --
        -- ZWEI STELLEN, AN DENEN DIE ATTRAPPE WIRFT, WEIL DAS SPIEL
        -- WIRFT:
        --   * ein Argument, das keine Zahl ist. Ohne das wäre
        --     SetScale(nil) still folgenlos, und ein Rückfall, der
        --     aus Versehen nil weitergibt, blieb unbemerkt.
        --   * im Kampf auf einem GESCHUETZTEN Rahmen. Das ist die
        --     erste geschützte Funktion, die die Attrappe wirklich
        --     bewacht, und sie tut es, weil 0.22.0 genau diese Wette
        --     eingeht: Kern/Skala.lua skaliert die (ungeschützten)
        --     HALTER und nicht die Knöpfe. Wer sich vergreift und
        --     einen Knopf skaliert, soll das im Trockenlauf merken
        --     und nicht im Kampf.
        SetScale = function(self, s)
            if type(s) ~= "number" then
                error("SetScale: expected number, got " .. type(s))
            end
            local w = Stube.welt
            if w and w.kampf and self._geschuetzt then
                error("SetScale im Kampf auf einem geschützten Rahmen")
            end
            self._skala = s
        end,
        GetScale = function(self) return self._skala or 1 end,
        EnableMouse = function(self, an) self._maus = an and true or false end,
        -- EIN BUTTON NIMMT VON SICH AUS MAUS AN, ein Frame nicht. Ohne
        -- diesen Unterschied liesse sich nicht prüfen, dass ein Rahmen,
        -- der über die Nachbarn ragt (der Schlagschatten), die Maus
        -- WIRKLICH abgeschaltet hat: die Attrappe hätte für jede Art
        -- "aus" geliefert, und ein Knopf an derselben Stelle wäre
        -- unauffällig durchgelaufen.
        --
        -- UND HIER STEHT EIN VORGABEWERT DER ENGINE, DAS IST DIE
        -- GRENZE DIESER ZEILE (0.54.1). Oberflaeche/Fenster.lua
        -- verlässt sich beim Rollenstreifen -- und bei jedem anderen
        -- Bedienteil, nachgemessen über alle Seiten -- auf genau
        -- diesen Vorgabewert. Die Attrappe behauptet damit dasselbe
        -- wie der Code, und die Frage "gilt der Vorgabewert auf
        -- diesem Client überhaupt noch?" ist hier NICHT zu stellen.
        -- Eine Meldung, die danach klang ("die Rollensymbole lassen
        -- sich nicht mehr ziehen"), hat genau deshalb keinen Lauf rot
        -- gemacht.
        --
        -- Die Zeile bleibt trotzdem: sie bildet den Client richtig ab,
        -- und die Umstellung auf "kein Vorgabewert" hätte keinen
        -- einzigen der 33 Läufe rot gemacht (nachgemessen) -- sie
        -- hätte also nichts gefunden, nur etwas behauptet. Was
        -- stattdessen hilft, steht in rollen_dry 13: den Wert
        -- ausdrücklich abfragen, damit die Zeile rot wird, sobald
        -- irgendwer ihn abschaltet.
        IsMouseEnabled = function(self)
            if self._maus == nil then return self._art == "Button" end
            return self._maus and true or false
        end,
        SetMinMaxValues = function(self, min, max) self._min, self._max = min, max end,
        -- DER ENGINE-WEG EINES STATUSBAR (0.43.0). Der Client führt
        -- den Balken Bild für Bild selbst, wenn man ihm ein
        -- Dauer-Objekt gibt -- auch ein geheimes.
        --
        -- welt.keinTimer stellt einen Client nach, der die Funktion
        -- nicht hat; welt.timerWirft einen, der sie hat und wirft.
        -- Beides gehört hierher und nicht in den Lauf: der
        -- Rueckfallweg ist nur dann geprüft, wenn eine Welt ihn
        -- erzwingen kann.
        SetTimerDuration = function(self, dauer)
            -- Stube.welt und nicht welt: diese Tabelle entsteht in
            -- Stube.Attrappe, nicht in Stube.Umgebung -- dort gibt es
            -- kein welt, und ein Griff darauf wirft. Genau so ist der
            -- erste Versuch durchgefallen: pcall fing den Wurf, der
            -- Engine-Weg galt als abgewiesen, und der Lauf meldete
            -- "SetTimerDuration wurde nicht gerufen". Dieselbe
            -- Schreibweise wie bei ohneMethode darüber.
            local w = Stube.welt
            if w and w.timerWirft then
                error("SetTimerDuration abgewiesen")
            end
            self._timer = dauer
            self._timerRufe = (self._timerRufe or 0) + 1
        end,
        SetReverseFill = function(self, an) self._rueckwaerts = an and true or false end,
        GetReverseFill = function(self) return self._rueckwaerts and true or false end,
        -- Die Schrittweite eines Sliders. Gemerkt und nicht
        -- mitgeschrieben: seit 0.35.0 ist sie das, woran die Laeufe
        -- die Feinheit eines Reglers messen (vorher war es die
        -- Stufenzahl, die Blizzards Init bekam).
        SetValueStep = function(self, n) self._schrittweite = n end,
        GetValueStep = function(self) return self._schrittweite end,
        -- SetValue AUF EINEM SLIDER LOEST OnValueChanged AUS, auf
        -- jedem anderen Rahmen (StatusBar, Cooldown) nicht.
        --
        -- BELEGT und nicht vermutet: Blizzards eigener
        -- MinimalSliderWithSteppersMixin setzt in :Init den Wert mit
        -- self.Slider:SetValue(value) (MinimalSlider.lua:129) und
        -- hat das Skript zwoelf Zeilen tiefer registriert (:141) --
        -- genau daraus macht er sein eigenes Ereignis (:139). Dieselbe
        -- Wette gehen die beiden Stepperknoepfe ein (:98, :100). Dazu
        -- nimmt SetValue einen zweiten Parameter treatAsMouseEvent
        -- (SimpleSliderAPIDocumentation.lua:206-215, in beiden
        -- Quellbaeumen zeichengleich) -- den gäbe es nicht, wenn
        -- überhaupt kein Ereignis ausgelöst würde.
        --
        -- Ohne diese Zeilen wäre ein Regler OHNE Vorlage in der
        -- Attrappe stumm: SetValue schriebe nur ein Feld, und jede
        -- Prüfung, die einen Regler bedient, bliebe grün, ohne
        -- irgendetwas zu bewegen.
        SetValue = function(self, v, i)
            self._wert, self._interpolation = v, i
            if self._art == "Slider" and self._skripte
                and self._skripte.OnValueChanged then
                self._skripte.OnValueChanged(self, v)
            end
        end,
        GetValue = function(self) return self._wert end,
        SetText = function(self, t) self._text = t end,
        SetTextColor = function(self, r, g, b, a) self._textFarbe = {r, g, b, a} end,
        -- Ohne das landet SetFormattedText beim Mitschreiber und setzt
        -- _text NICHT -- ein Trockenlauf sähe den Inhalt von Leben-
        -- und Kraftindikatoren nie und bliebe grün, auch wenn nichts
        -- gesetzt wird.
        SetFormattedText = function(self, f, ...)
            -- Ein Geheimwert als Argument ist hier ERLAUBT (im Client
            -- formatiert die Senke selbst); der Text ist dann geheim.
            for i = 1, select("#", ...) do
                local v = select(i, ...)
                if v == "GEHEIM" or (Stube.GEHEIMZAHL ~= nil
                    and (rawequal(v, Stube.GEHEIMZAHL) or rawequal(v, Stube.GEHEIMBOOL))) then
                    self._text = "GEHEIM"
                    return
                end
            end
            self._text = string.format(f, ...)
        end,
        UnregisterEvent = function(self, e) self._ereignisse[e] = nil end,
        -- Eine kleine Geometrie. Ohne sie lässt sich die
        -- Versatzrechnung des Designers nicht nachrechnen -- und genau
        -- die ist der Teil, der im Spiel am teuersten zu messen wäre.
        GetLeft = function(self) return self._links or 0 end,
        GetBottom = function(self) return self._unten or 0 end,
        GetTop = function(self) return (self._unten or 0) + (self._hoehe or 0) end,
        GetRight = function(self) return (self._links or 0) + (self._breite or 0) end,
        GetCenter = function(self)
            return (self._links or 0) + (self._breite or 0) / 2,
                   (self._unten or 0) + (self._hoehe or 0) / 2
        end,
        GetChildren = function(self) return unpack(self._kinder or {}) end,
        GetRegions = function(self) return unpack(self._regionen or {}) end,
        GetText = function(self) return self._text end,
        -- EditBox: Laengengrenze und Markierung (0.32.0).
        --
        -- Ohne diese drei Zeilen war nicht zu prüfen, dass das
        -- Kettenfeld der Profilseite SetMaxLetters(0) setzt -- und
        -- mit der Vorgabe des Templates (250) schnitte es jede
        -- Export-Kette stillschweigend ab. Gefordert von genau dieser
        -- Messung; ohne sie stünden sie hier nicht.
        --
        -- SetText schneidet NICHT ab: das echte Spiel tut es, aber ein
        -- abgeschnittener Text in der Attrappe verdeckte den Fehler
        -- hinter einem zweiten. Gemessen wird die GRENZE selbst.
        SetMaxLetters = function(self, n) self._maxZeichen = n end,
        GetMaxLetters = function(self) return self._maxZeichen end,
        HighlightText = function(self, von, bis)
            self._markiert = true
            self._markierung = {von, bis}
        end,
        -- Ebene und Unterebene WIRKLICH merken. Das Spiel gibt sie
        -- nicht zurück, aber es nimmt sie an -- und ohne dieses
        -- Mitschreiben wäre "liegt die Glanzkante über der Füllung?"
        -- und "liegt der Schatten im Hintergrund?" im Trockenlauf
        -- nicht zu stellen. Dasselbe Feld wie SetDrawLayer, damit es
        -- nur eine Wahrheit gibt.
        CreateTexture = function(self, name, ebene, vorlage, unterebene)
            local tx = Stube.Attrappe("Texture")
            tx._eltern = self
            tx._umgebung = self._umgebung
            tx._layer = {ebene, unterebene}
            -- AM ELTERNTEIL VERMERKT (0.55.5). Im Spiel gibt es dafür
            -- GetRegions(); hier genügt eine Liste. Ohne sie ist
            -- "auf dieser Fläche liegt nichts" nicht zu messen --
            -- und genau das war die Frage, als der Designer ein
            -- festes Balkenabbild auf seiner Vorschau liegen hatte,
            -- das dort seit 0.54.0 nichts mehr zu suchen hat.
            self._regionen = self._regionen or {}
            self._regionen[#self._regionen + 1] = tx
            -- Die Marke fuer SetParent: nur eine REGION wandert in
            -- die _regionen des neuen Elternteils, ein Rahmen nicht.
            tx._istRegion = true
            return tx
        end,
        CreateFontString = function(self)
            local fs = Stube.Attrappe("FontString")
            fs._eltern = self
            -- Die Umgebung wandert mit: siehe CreateFrame.
            fs._umgebung = self._umgebung
            return fs
        end,
        CreateMaskTexture = function(self)
            local mk = Stube.Attrappe("MaskTexture")
            mk._eltern = self
            return mk
        end,
        AddMaskTexture = function(self, m)
            self._masken = self._masken or {}
            -- Der Client zählt Masken je Textur; doppelt anhängen
            -- wäre ein Fehler, also hier festhalten.
            for _, v in ipairs(self._masken) do
                if v == m then
                    -- Mitzählen, BEVOR geworfen wird: ein pcall
                    -- darum herum schluckt den Wurf sonst spurlos,
                    -- und die Prüfung sähe den Fehler nie.
                    self._doppelt = (self._doppelt or 0) + 1
                    error("Maske doppelt angehängt")
                end
            end
            self._masken[#self._masken + 1] = m
        end,
        RemoveMaskTexture = function(self, m)
            for i, v in ipairs(self._masken or {}) do
                if v == m then table.remove(self._masken, i); return end
            end
        end,
        SetTextureSliceMargins = function(self, l, o, r, u)
            self._slice = {l, o, r, u}
        end,
        SetTextureSliceMode = function(self, modus) self._sliceModus = modus end,
        -- SetGradient. BELEGT, in beiden Quellbäumen zeichengleich:
        -- SimpleTextureBaseAPIDocumentation.lua:439
        --     orientation (Orientation),
        --     minColor / maxColor (colorRGBA, Mixin = "ColorMixin")
        -- Kein Returns-Block -> gibt NICHTS zurück. Eine Attrappe, die
        -- höflich self liefert, liesse Code bestehen, der den
        -- Rückgabewert als Erfolgszeichen liest -- genau der Fehler,
        -- den W.Gelingt behoben hat (siehe Stube.Kurve).
        --
        -- Und sie WIRFT, wo das Spiel wirft: Mixin = "ColorMixin"
        -- heißt, die beiden Farben sind OBJEKTE. Wer stattdessen
        -- r, g, b, a übergibt -- der naheliegende Fehler --, bekommt
        -- hier einen Wurf statt eines stillen unsichtbaren Schimmers.
        SetGradient = function(self, richtung, min, max)
            Aufzeichnen(self, "SetGradient", richtung, min, max)
            if type(richtung) ~= "string" then
                error("SetGradient: Usage: self:SetGradient(orientation,"
                    .. " minColor, maxColor)")
            end
            for _, farbe in ipairs({{min}, {max}}) do
                local f = farbe[1]
                if type(f) ~= "table" or type(f.GetRGBA) ~= "function" then
                    error("SetGradient: expected ColorMixin, got "
                        .. type(f))
                end
            end
            self._gradient = {richtung, min, max}
            -- Der Verlauf ueberschreibt die Scheitelfarbe (siehe
            -- SetVertexColor oben).
            self._vertex = nil
        end,
        -- GetEffectiveScale LAEUFT DIE ELTERNKETTE HOCH. Im Spiel ist
        -- die wirksame Skala das PRODUKT der eigenen mit der
        -- wirksamen Skala des Elternteils -- genau wie die
        -- Sichtbarkeit hierarchisch ist (siehe IsVisible unten).
        --
        -- Bis 0.21.0 gab die Attrappe hier glatt 1 zurück, und das
        -- war die teuerste Luege, die sie hatte: die Versatzrechnung
        -- des Designers TEILT durch diesen Wert, und damit war jede
        -- Skalenstelle folgenlos. Seit 0.22.0 setzt Kern/Skala.lua
        -- eine Skala auf die sechs Halter, und "die Skala kommt an
        -- jedem Rahmen an" wäre mit einer festen 1 überhaupt nicht
        -- messbar -- sie wäre immer wahr.
        --
        -- SetIgnoreParentScale BRICHT DIE KETTE, und zwar nur für
        -- die Skala (SimpleFrameAPIDocumentation.lua:1371-1380,
        -- IsProtectedFunction, SecretArguments = "NotAllowed", KEIN
        -- Returns-Block -- also gibt es nichts zurück). Es steht
        -- hier mit, damit die Attrappe nicht gerade in dem Fall
        -- wieder zu viel gibt, in dem jemand es benutzt.
        SetIgnoreParentScale = function(self, an)
            self._elternSkalaAus = an and true or false
        end,
        GetEffectiveScale = function(self)
            local s = 1
            local f = self
            local tiefe = 0
            while type(f) == "table" and tiefe < 64 do
                local eigen = f._skala
                if type(eigen) == "number" then s = s * eigen end
                if f._elternSkalaAus then break end
                f = f._eltern
                tiefe = tiefe + 1
            end
            return s
        end,
        -- Texturen und Balken richtig führen, nicht über den
        -- Mitschreiber: sonst gibt GetStatusBarTexture den Balken
        -- selbst zurück, und ein Trockenlauf kann Farben nicht
        -- nachsehen.
        SetAllPoints = function(self, ziel)
            self._alle = ziel or true
            if type(ziel) == "table" then
                self._links, self._unten = ziel._links, ziel._unten
                self._breite, self._hoehe = ziel._breite, ziel._hoehe
            end
        end,
        -- SetVertexColor UND SetGradient SCHREIBEN DENSELBEN KANAL:
        -- die Scheitelfarben des Vierecks. Der SPAETERE Aufruf gewinnt,
        -- der fruehere ist weg.
        --
        -- Belegt in Blizzards eigenem Code, und zwar an der
        -- deutlichsten Stelle, die es dafür gibt:
        -- Blizzard_SharedXML/MarchingAnts.lua. Dort setzt SetColor
        -- (Z. 136-143) allen fünf Texturen eine Scheitelfarbe, und
        -- SetGradient (Z. 145-170) setzt denen, die einen Verlauf
        -- bekommen, einen Verlauf -- und denen, die "den vollen
        -- Verlauf nicht bekommen", ERSATZWEISE eine flache
        -- Scheitelfarbe (Z. 161-162, 167-168, mit dem Kommentar
        -- "TODO: Interpolate the sides that don't get the full
        -- gradient"). Entweder-oder, nie beides -- und in BEIDEN
        -- Quellbaeumen trägt keine einzige Textur beides.
        --
        -- DIE ATTRAPPE HAT DAS BIS 0.17.0 NICHT NACHGESTELLT: sie
        -- schrieb _vertex und _gradient getrennt mit, und damit war
        -- eine Behauptung über die Scheitelfarbe auch dann wahr, wenn
        -- ein spaeterer Verlauf sie im Spiel längst überschrieben
        -- hatte. Genau so ist die Stärke der Glanzkante in 0.11.0
        -- durch sechzehn Gegenproben gekommen und im Spiel trotzdem
        -- wirkungslos gewesen.
        SetVertexColor = function(self, r, g, b, a)
            self._vertex = {r, g, b, a}
            self._gradient = nil
        end,
        -- SetIgnoreParentAlpha. BELEGT, in beiden Quellbaeumen
        -- zeichengleich: SimpleFrameAPIDocumentation.lua:1361-1369 --
        -- SecretArguments = "AllowedWhenUntainted", ein Argument
        -- "ignore" (bool, Nilable = false), KEIN Returns-Block. Es
        -- gibt also NICHTS zurück, und eine Attrappe, die höflich
        -- self liefert, liesse Code bestehen, der den Rückgabewert
        -- als Erfolgszeichen liest -- genau der Fehler, den W.Gelingt
        -- behoben hat. Der Mitschreiber taete das ("Set" ist ein
        -- Verb), also muss es hier stehen.
        --
        -- Und gemerkt wird es WIRKLICH: ob der Zielknopf eines
        -- Gruppenmitglieds die Deckkraft seines Besitzers ignoriert,
        -- wäre über den Mitschreiber nur muehsam zu sehen -- und es
        -- ist die Behebung eines gemeldeten Fehlers, nicht Zierde.
        --
        -- NICHT IsProtectedFunction (anders als das direkt daneben
        -- stehende SetIgnoreParentScale, :1371) -- die Attrappe wirft
        -- also auch im Kampf nicht.
        SetIgnoreParentAlpha = function(self, an)
            self._elternAlphaAus = an and true or false
        end,
        -- Eine Schriftvorlage wird im Spiel über ihren GLOBALEN NAMEN
        -- gesetzt, und ein Name, den es auf diesem Client nicht gibt,
        -- WIRFT. Also wirft die Stube auch -- sonst liefe der Rückfall
        -- in Oberflaeche/Fenster.lua Text() in keinem Trockenlauf.
        -- Mitgeschrieben wird weiter in _rufe: Pruefung/schriftwahl_dry.lua
        -- fischt die Aufrufe mit einem SCHRIFTOBJEKT dort heraus.
        SetFontObject = function(self, schrift)
            Aufzeichnen(self, "SetFontObject", schrift)
            local w = Stube.welt
            if type(schrift) == "string" and w and type(w.ohneSchrift) == "table"
                and w.ohneSchrift[schrift] then
                error("SetFontObject: unknown font object '" .. schrift .. "'")
            end
            self._schrift = schrift
            -- Ein Schriftobjekt bringt seine GRÖSSE mit: hier die des
            -- echten Attrappen-Schriftobjekts aus der Umgebung
            -- (Stube.Schriftobjekt, _groesse). Ohne das wäre "0 heißt
            -- Größe des Schriftobjekts" im Trockenlauf nicht zu messen.
            --
            -- Die EIGENE Höhe fällt dabei NICHT weg: ob das Spiel sie
            -- abräumt, ist nicht belegt (siehe Rahmen/Indikator.lua).
            -- Eine Attrappe, die hier aufräumt, würde dem Addon eine
            -- Zusage machen, die der Client nicht gibt.
            local objekt = schrift
            if type(objekt) == "string" then
                local g = self._umgebung or Stube.G
                objekt = (type(g) == "table") and g[objekt] or nil
            end
            if type(objekt) == "table" and type(objekt._groesse) == "number" then
                self._objektGroesse = objekt._groesse
            end
            return true
        end,
        -- SetFontHeight setzt NUR die Höhe dieses FontStrings; Datei
        -- und Flaggen bleiben (Blizzards Doku: "Preserves all flags").
        -- Das Spiel verlangt eine ZAHL -- also wirft die Attrappe bei
        -- allem anderen. Eine, die jede Höhe annimmt, prüft nichts:
        -- genau der Fall, in dem ein nil aus der Datenbank still
        -- durchgelaufen wäre.
        SetFontHeight = function(self, hoehe)
            Aufzeichnen(self, "SetFontHeight", hoehe)
            if type(hoehe) ~= "number" then
                error("SetFontHeight: Usage: self:SetFontHeight(height)")
            end
            self._schriftHoehe = hoehe
        end,
        -- GetFont liefert Datei, HÖHE und Flaggen -- die Höhe in
        -- uiUnit, also die eigene, wenn eine gesetzt wurde, sonst die
        -- des Schriftobjekts.
        GetFont = function(self)
            return "Fonts\\FRIZQT__.TTF",
                self._schriftHoehe or self._objektGroesse,
                ""
        end,
        -- Die maschinenseitigen Senken für möglicherweise GEHEIME
        -- Wahrheitswerte. Über den Mitschreiber wäre nicht zu sehen,
        -- dass sie gerufen wurden -- und genau daran hängt der zweite
        -- Weg der Aggroanzeige.
        SetVertexColorFromBoolean = function(self, wert, wahr, falsch)
            -- WO DAS SPIEL WIRFT, WIRFT DIE ATTRAPPE. Das Argument
            -- "value" trägt Nilable = false
            -- (SimpleTextureBaseAPIDocumentation, SimpleRegionAPI-
            -- Documentation.lua:134-142). Ohne das Werfen wäre der
            -- Rückfall nach W.Gelingt == false in keinem Lauf
            -- betreten, und ein Aufruf mit nil ginge still durch.
            if wert == nil then
                error("Usage: SetVertexColorFromBoolean(value, colorIfTrue, colorIfFalse)")
            end
            self._vertexBool = {wert, wahr, falsch}
            -- Die Attrappe kann den Geheimwert nicht auswerten; sie
            -- merkt sich nur, DASS die Maschine entscheiden soll.
            local f = wahr
            if type(f) == "table" then
                self._vertex = {f.r or 1, f.g or 1, f.b or 1, f.a or 1}
            end
        end,
        SetAlphaFromBoolean = function(self, wert, wahr, falsch)
            -- Dasselbe wie oben: "value" ist Nilable = false
            -- (SimpleFrameAPIDocumentation.lua:1144-1154).
            if wert == nil then
                error("Usage: SetAlphaFromBoolean(value, alphaIfTrue, alphaIfFalse)")
            end
            self._alphaBool = {wert, wahr, falsch}
            self._alpha = wahr
        end,
        SetStatusBarColor = function(self, r, g, b, a) self._balkenFarbe = {r, g, b, a} end,
        -- SetOrientation(orientation): SimpleStatusBarAPIDocumentation,
        -- in beiden Bäumen; "HORIZONTAL" oder "VERTICAL".
        SetOrientation = function(self, o) self._richtung = o end,
        GetOrientation = function(self) return self._richtung or "HORIZONTAL" end,
        SetTexture = function(self, pfad, wrapH, wrapV)
            self._textur = pfad
            -- Die anderen beiden Quellen weichen, siehe
            -- SetColorTexture.
            self._farbe, self._atlas = nil, nil
            -- DIE WRAP-MODI WERDEN MITGESCHRIEBEN. Blizzards eigene
            -- Kreismaske steht in jedem XML mit
            -- hWrapMode/vWrapMode = CLAMPTOBLACKADDITIVE
            -- (Blizzard_AdventuresPuck.xml:21, GamepadReticle.xml,
            -- CommunitiesList.xml, beide Baeume) -- ohne das wäre
            -- "gesetzt wie Blizzard" nicht von "irgendwie gesetzt" zu
            -- unterscheiden.
            self._wrapH, self._wrapV = wrapH, wrapV
            return true
        end,
        -- SetDesaturated(desaturated) --
        -- SimpleTextureBaseAPIDocumentation.lua:417-426 (forever),
        -- zeichengleich im Retail-Baum:
        --   SecretArgumentsAddAspect = { Enum.SecretAspect.Desaturation }
        --   SecretArguments = "AllowedWhenTainted"
        --   desaturated  bool, Nilable = false, Default = false
        --   KEIN Returns-Block -> W.Gelingt, nicht W.Ruf
        --
        -- "AllowedWhenTainted" heißt: ein Addon darf hier auch einen
        -- GEHEIMWERT abliefern, und darum wirft diese Attrappe auf
        -- "GEHEIM" nicht. Das Gegenstueck ist IsDesaturated, und das
        -- trägt RequiresScriptObjectDesaturationAccess mit
        -- FailureMode = "ReturnWithError" -- also gibt es hier keinen
        -- Getter: wer den Wert lesen will, soll es im Lauf am
        -- aufgezeichneten Feld tun und nicht an einer Funktion, die
        -- das Spiel gar nicht hergibt.
        SetDesaturated = function(self, aus)
            self._entfaerbt = aus
        end,
        GetTexture = function(self) return self._textur end,
        -- SetTexCoord(left, right, bottom, top):
        -- SimpleTextureBaseAPIDocumentation.lua:580-592, in BEIDEN
        -- Quellbaeumen zeichengleich -- alle vier Argumente
        -- Nilable = false, KEIN Returns-Block.
        --
        -- SIE WIRFT, WO DAS SPIEL WIRFT. Daran hängt der Rückfall in
        -- Module/Portrait.lua: ein Klassensymbol, dessen Ausschnitt
        -- nicht zu setzen ist, soll auf das Einheitenbild fallen und
        -- nicht ein Viertel der Streifengrafik stehenlassen. Ohne das
        -- Werfen wäre dieser Zweig in keinem Lauf betreten.
        --
        -- Und sie gibt NICHTS zurück -- wer ihr Gelingen mit W.Ruf
        -- statt W.Gelingt pruefte, stiege nach dem ersten gelungenen
        -- Aufruf aus.
        -- welt.texCoordWirft: ein Client, auf dem der Ausschnitt NICHT
        -- zu setzen ist, während SetTexture trägt. Ohne diesen
        -- Schalter ist in Module/Portrait.lua der Zweig
        -- "Klassendatei gesetzt, Ausschnitt gescheitert" nicht
        -- erreichbar -- und ein Zweig, den kein Lauf betritt, ist
        -- genau der, der beim nächsten Zusatz still nachgibt.
        SetTexCoord = function(self, l, r, u, o)
            if type(l) ~= "number" or type(r) ~= "number"
                or type(u) ~= "number" or type(o) ~= "number" then
                error("Usage: SetTexCoord(left, right, bottom, top)")
            end
            local w = Stube.welt
            if w and w.texCoordWirft then
                error("SetTexCoord gesperrt")
            end
            self._coord = {l, r, u, o}
        end,
        -- SetSpriteSheetCell: EINE Zelle einer Streifengrafik.
        -- SimpleTextureBaseAPIDocumentation.lua:564-577, in beiden
        -- Quellbaeumen zeichengleich:
        --   SecretArguments = "AllowedWhenTainted",
        --   SecretArgumentsAddAspect = { Enum.SecretAspect.TexCoords },
        --   cell: luaIndex, Nilable = false, ConditionalSecret = true
        --   numRows/numColumns: number, Nilable = false, NeverSecret
        --   KEIN Returns-Block.
        --
        -- EIGENS NACHGESTELLT UND NICHT DEM MITSCHREIBER GELASSEN, und
        -- zwar in beide Richtungen:
        --
        --   * Der Mitschreiber gibt self zurück. Die echte gibt
        --     NICHTS -- eine Attrappe, die mehr gibt, liesse ein
        --     W.Ruf statt W.Gelingt durchgehen.
        --   * Die echte WIRFT bei cell == nil (Nilable = false). Genau
        --     daran hängt der Zweig "kein Marker" in
        --     Module/Zustand.lua, und ohne das Werfen wäre er nicht
        --     zu prüfen.
        --   * numRows und numColumns sind NeverSecret: ein Geheimwert
        --     dort ist ein Fehler im Addon, also wirft die Attrappe.
        SetSpriteSheetCell = function(self, zelle, zeilen, spalten)
            if zelle == nil then
                error("Usage: SetSpriteSheetCell(cell, numRows, numColumns)")
            end
            if type(zeilen) ~= "number" or type(spalten) ~= "number" then
                error("SetSpriteSheetCell: numRows/numColumns sind NeverSecret")
            end
            self._zelle = {zelle, zeilen, spalten}
        end,
        -- Das Spiel WIRFT NICHT bei einem unbekannten Atlas -- es
        -- lässt die Fläche leer. Also wirft die Stube auch nicht.
        -- Sie SCHREIBT ES AUF: ein Tippfehler im Atlasnamen wäre
        -- sonst eine stille leere Fläche, und die faende erst das
        -- Auge im Spiel.
        SetAtlas = function(self, name, eigeneGroesse)
            self._atlas = name
            -- Die anderen beiden Quellen weichen, siehe
            -- SetColorTexture.
            self._textur, self._farbe = nil, nil
            self._atlasEigen = eigeneGroesse and true or false
            if Stube.AtlasDa(name) then
                self._atlasUnbekannt = nil
                if eigeneGroesse then
                    local a = ATLANTEN[name]
                    self._breite, self._hoehe = a.width, a.height
                end
            else
                self._atlasUnbekannt = name
                Stube.atlasFehlt = Stube.atlasFehlt or {}
                Stube.atlasFehlt[#Stube.atlasFehlt + 1] = tostring(name)
            end
        end,
        SetDrawLayer = function(self, l, s2) self._layer = {l, s2} end,
        GetStatusBarTexture = function(self)
            if not self._balkenTex then
                self._balkenTex = Stube.Attrappe("Texture")
                self._balkenTex._eltern = self
            end
            return self._balkenTex
        end,
        -- SetStatusBarTexture GIBT EINEN ERFOLGSWERT ZURUECK:
        -- SimpleStatusBarAPIDocumentation.lua, Returns = { success,
        -- bool, Nilable = false }, in beiden Bäumen an Zeile 330.
        -- Die Attrappe gab vorher NICHTS -- damit wäre die Probe in
        -- Kern/Aussehen.lua auf jedem Lauf durchgefallen und die
        -- Auswahl immer nur "Glatt" gewesen. Eine Attrappe, die
        -- weniger zurückgibt als das Spiel, prüft genauso wenig wie
        -- eine, die mehr kann.
        --
        -- WAHR für jede Zeichenkette, auch für einen Pfad, den es
        -- nicht gibt: genau so verhält sich das Spiel. Der
        -- Erfolgswert fängt nur den groben Fehlschlag. welt.balkenNein
        -- stellt genau den her -- ein Client, der eine bestimmte
        -- Füllung abweist.
        SetStatusBarTexture = function(self, pfad)
            local w = Stube.welt
            if type(pfad) ~= "string" or pfad == "" then return false end
            if w and type(w.balkenNein) == "table" and w.balkenNein[pfad] then
                self._balkenNein = pfad
                return false
            end
            self._balkenPfad = pfad
            return true
        end,
        SetHorizTile = function(self, an) self._horizTile = an and true or false end,
        SetVertTile = function(self, an) self._vertTile = an and true or false end,
        GetMinMaxValues = function(self) return self._min, self._max end,
        SetShown = function(self, an) self._gezeigt = an and true or false end,
        -- Einen Haken muss die Stube wirklich führen. Über den
        -- Mitschreiber liefert GetChecked die Attrappe selbst, also
        -- immer etwas Wahres -- ein Haken wäre damit nicht prüfbar.
        SetChecked = function(self, an) self._gehakt = an and true or false end,
        GetChecked = function(self) return self._gehakt and true or false end,
        -- Eine Zahl, damit F.Hinweis seine Höhe wirklich misst statt
        -- in den Rückfall zu laufen.
        --
        -- UND SIE HAENGT AN DER GESETZTEN BREITE (0.57.0). Bis dahin
        -- stand hier eine feste Umbruchstelle bei 60 Zeichen -- die
        -- Zahl kam aus keiner Messung, und vor allem: sie machte die
        -- Abhaengigkeit unsichtbar, um die es geht. Ein FontString
        -- wird im Spiel HOEHER, wenn man ihn SCHMALER macht; eine
        -- Attrappe, die das nicht nachbildet, kann die Frage "zieht
        -- der Hinweis beim schmaleren Fenster nach?" nicht stellen.
        -- Sie behauptet nichts Falsches, sie ist blind -- und eine
        -- blinde Attrappe faellt nicht auf, weil ihre Laeufe gruen
        -- sind. Dieselbe Lehre wie bei IsMouseEnabled (0.54.1) und
        -- issecretvalue (0.55.1), nur von der anderen Seite.
        --
        -- DIE ZAHL IST KALIBRIERT, NICHT GERATEN. Bis 0.56.0 stand
        -- hier eine feste Umbruchstelle bei 60 Zeichen; sie galt
        -- stillschweigend fuer die volle Inhaltsspalte von 680. Genau
        -- dieses Verhaeltnis steht jetzt da -- 680 Einheiten tragen 60
        -- Zeichen -, und nur die ABHAENGIGKEIT von der Breite ist neu.
        -- So misst jede Behauptung, die bisher gruen war, weiter
        -- dasselbe, und die neue Frage ist trotzdem zu stellen.
        --
        -- Eine selbstgewaehlte Zahl (etwa "sechs Einheiten je
        -- Zeichen") haette ein Dutzend Laeufe rot gefaerbt, ohne dass
        -- sich am Code etwas geaendert haette -- rot aus Willkuer, und
        -- das ist schlimmer als gar keine Messung.
        GetStringHeight = function(self)
            local t = self._text
            if type(t) ~= "string" or t == "" then return 12 end
            local b = self._breite
            local je = BEZUGSZEICHEN
            if type(b) == "number" and b > 0 then
                je = math.max(1, math.floor(b * BEZUGSZEICHEN / BEZUGSBREITE))
            end
            return 12 * (1 + math.floor(#t / je))
        end,
        -- IsVisible IST NICHT IsShown. Im Spiel heißt sichtbar:
        -- selbst gezeigt UND jeder Vorfahr gezeigt -- Sichtbarkeit ist
        -- hierarchisch. Bis 0.20.1 gab die Attrappe hier bloss
        -- self._gezeigt zurück und damit WENIGER als das Spiel: die
        -- Frage "ist die schwebende Vorschau nach dem Schließen des
        -- Fensters weg?" wäre mit "nein, sie ist noch sichtbar"
        -- beantwortet worden, obwohl sie es im Spiel nicht ist -- und
        -- die Behauptung hätte nichts geprüft, weil der Rahmen
        -- selbst nie versteckt wird. (Die Gegenrichtung, eine Attrappe
        -- die zu VIEL gibt, ist der haeufigere Fehler; dies ist der
        -- andere Weg herum, derselbe wie bei
        -- SetStatusBarTexture.)
        IsVisible = function(self)
            local f = self
            local tiefe = 0
            while type(f) == "table" and tiefe < 64 do
                if not f._gezeigt then return false end
                f = f._eltern
                tiefe = tiefe + 1
            end
            return true
        end,
        -- SetParent HAENGT WIRKLICH UM, also auch in der Kinderliste
        -- des alten und des neuen Elternteils. Ohne das wäre
        -- view:ReparentScrollChildren (ScrollBoxLinearView.lua:262)
        -- nicht nachzustellen: es ruft child:SetParent(scrollTarget),
        -- und ob der Inhaltsrahmen danach wirklich im Rollziel hängt,
        -- ist die Frage, an der das ganze Rollfach hängt.
        SetParent = function(self, p)
            local alt = self._eltern
            if type(alt) == "table" and type(alt._kinder) == "table" then
                for i, k in ipairs(alt._kinder) do
                    if k == self then table.remove(alt._kinder, i) break end
                end
            end
            -- UND AUS DEN REGIONEN DES ALTEN ELTERNTEILS, seit
            -- 0.65.2. Eine Textur haengt an GENAU EINEM Rahmen; wer
            -- sie umhaengt, nimmt sie dem alten weg. Die Attrappe
            -- fuehrte _regionen getrennt von _kinder, und eine
            -- umgehaengte Textur blieb in der alten Liste stehen --
            -- eine Pruefung, die "was liegt auf dieser Flaeche"
            -- fragt, bekam sie dann doppelt.
            if type(alt) == "table" and type(alt._regionen) == "table" then
                for i, r in ipairs(alt._regionen) do
                    if r == self then table.remove(alt._regionen, i) break end
                end
            end
            self._eltern = p
            if type(p) == "table" and IstGeschuetzt(self) then
                Stube.StillSchuetzen(p, rawget(self, "_welt"))
            end
            if type(p) == "table" and self._istRegion then
                p._regionen = p._regionen or {}
                p._regionen[#p._regionen + 1] = self
            end
            if type(p) == "table" then
                p._kinder = p._kinder or {}
                p._kinder[#p._kinder + 1] = self
            end
        end,
        GetParent = function(self) return self._eltern end,
        GetNumChildren = function(self) return #(self._kinder or {}) end,
        SetFrameStrata = function(self, st)
            Stube.Streng(type(st) == "string" and Stube.STRATA[st] == true,
                "SetFrameStrata: unbekannte Schicht (" .. tostring(st) .. ")")
            self._strata = st
        end,
        GetFrameStrata = function(self) return self._strata end,
        -- SetToplevel und IsToplevel. Beides MUSS hier stehen: über
        -- den Mitschreiber gäbe IsToplevel die Attrappe selbst zurück
        -- (also immer wahr), und SetToplevel merkte nichts -- die
        -- Behauptung "der Anker liegt über dem Fenster" wäre damit
        -- nicht zu stellen.
        --
        -- Das Spiel nimmt hier einen Wahrheitswert
        -- (SimpleFrameAPIDocumentation.lua:1494, Nilable = false) und
        -- gibt bei IsToplevel einen zurück (:928, Nilable = false) --
        -- also auch hier ein echtes true/false und nicht der
        -- übergebene Wert.
        SetToplevel = function(self, an) self._toplevel = an and true or false end,
        IsToplevel = function(self) return self._toplevel and true or false end,
        SetMovable = function(self, an) self._beweglich = an and true or false end,
        IsMovable = function(self) return self._beweglich and true or false end,
        -- SetClampedToScreen MERKT NUR. Die Attrappe schiebt keinen
        -- Rahmen zurück ins Bild: taete sie es, wäre Sanas eigener
        -- Riegel (Oberflaeche/Designer, AnkerKlemmen) nicht mehr von
        -- der Klemmung des Spiels zu unterscheiden, und genau der muss
        -- auch dort tragen, wo das Spiel NICHT klemmen kann.
        SetClampedToScreen = function(self, an) self._geklemmt = an and true or false end,
        IsClampedToScreen = function(self) return self._geklemmt and true or false end,
        -- StartMoving und StopMovingOrSizing bewegen NICHTS: im Spiel
        -- folgt der Rahmen der Maus, und das kann eine Attrappe ohne
        -- Bildschleife nicht nachstellen. Gemerkt wird, DASS gezogen
        -- wurde -- ein Trockenlauf setzt _links/_unten selbst und ruft
        -- dann OnDragStop, genau wie beim Ziehen eines Indikators.
        -- MITGESCHRIEBEN WIRD WEITER (Aufzeichnen): bis 0.20.1 fielen
        -- beide an den Mitschreiber, und voll_dry zählt in _rufe, dass
        -- ein Zug am Titelband wirklich am Fenster ankommt. Eine
        -- Attrappe, die eine Methode ECHT führt und dabei das
        -- Mitschreiben verliert, nimmt einer bestehenden Behauptung
        -- ihre Grundlage.
        StartMoving = function(self)
            Aufzeichnen(self, "StartMoving")
            self._zieht = true
        end,
        StopMovingOrSizing = function(self)
            Aufzeichnen(self, "StopMovingOrSizing")
            self._zieht = false
        end,
        -- GRÖSSE ZIEHEN (0.50.0). Dieselbe Begründung wie bei
        -- StartMoving: eine Attrappe ohne Bildschleife zieht nichts.
        -- Gemerkt wird, DASS gezogen wurde und mit welchem Punkt --
        -- ein Lauf setzt die Höhe selbst und ruft dann OnDragStop.
        --
        -- SimpleFrameAPIDocumentation.lua in BEIDEN Baeumen:
        --   :1435 SetResizable(resizable)
        --   :1445 SetResizeBounds(minWidth, minHeight, maxWidth,
        --         maxHeight) -- die beiden Hoechstmasse sind Nilable
        --   :1557 StartSizing(resizePoint, alwaysStartFromMouse)
        --         -- IsProtectedFunction
        SetResizable = function(self, an)
            self._ziehbar = an and true or false
        end,
        IsResizable = function(self) return self._ziehbar and true or false end,
        SetResizeBounds = function(self, minB, minH, maxB, maxH)
            self._grenzen = {minB, minH, maxB, maxH}
        end,
        StartSizing = function(self, punkt)
            Aufzeichnen(self, "StartSizing")
            self._ziehtGroesse = punkt or true
        end,
        RegisterForDrag = function(self, ...) self._ziehen = {...} end,
        RegisterForClicks = function(self, ...) self._klicks = {...} end,

        -- DIE EINGABE- UND LAGEEIGENSCHAFTEN, seit 0.69.2 gemerkt.
        --
        -- WARUM ALS WERT UND NICHT ALS WIRKUNG: ob ein Rahmen
        -- Tastendruecke BEKOMMT, entscheidet die Engine nach Regeln,
        -- die in Blizzards Quellbaum nirgends stehen (die generierte
        -- Doku kennt ueberhaupt keine Skript-Handler). Eine Attrappe,
        -- die diese Regeln nachbaute, prueffte ihre eigene Erfindung.
        -- Gemerkt wird darum nur, DASS die vier Aufrufe geschehen --
        -- Buchfuehrung, und hier ist sie das einzig Moegliche. Sie
        -- deckt genau die Zeilen, von denen in 0.69.2 alles abhaengt.
        EnableKeyboard = function(self, an) self._tastatur = an and true or false end,
        IsKeyboardEnabled = function(self) return self._tastatur and true or false end,
        EnableMouse = function(self, an) self._maus = an and true or false end,
        SetToplevel = function(self, an) self._toplevel = an and true or false end,
        IsToplevel = function(self) return self._toplevel and true or false end,

        -- EIN KLICK, WIE DAS SPIEL IHN SCHICKT (0.69.1).
        --
        -- Ein Mausklick ist ZWEI Ereignisse, Down und Up, und
        -- RegisterForClicks sagt, welche davon den OnClick ausloesen
        -- ("AnyDown", "AnyUp", "LeftButtonDown", ...). Wer OnClick von
        -- Hand ruft, prueft nur eines -- und genau das hat den Fehler
        -- in 0.69.0 durchgelassen: der Erfassungsknopf registrierte im
        -- Fangmodus "AnyDown" und stellte danach auf "AnyUp" zurueck,
        -- also loeste das Up DESSELBEN Klicks sofort den naechsten
        -- Fang aus. Der Trockenlauf sah es nicht, weil er je Klick nur
        -- ein OnClick schickte.
        --
        -- Gefeuert wird in der Reihenfolge des Spiels: erst Down, dann
        -- Up, und jedes nur, wenn es registriert ist. Ohne
        -- RegisterForClicks gilt Blizzards Vorgabe "LeftButtonUp"
        -- (SimpleButtonAPIDocumentation.lua:271-280).
        --
        -- ZWEI STELLEN HIER SIND AUF DEM GESUNDEN CODE NICHT EINZELN
        -- ZU PRUEFEN, und das ist in Ordnung: das Senden des Down und
        -- das frische Lesen der Registrierung greifen erst, wenn ein
        -- Knopf zwischen den Phasen umstellt -- also genau dann, wenn
        -- der Fehler wieder einzieht. Gegenproben auf sie allein
        -- liefen darum still; die Mutation "0.69.0 wiederhergestellt"
        -- deckt sie MITTELBAR, denn ohne sie waere SIE stumm. Ein
        -- Messinstrument darf Vorsicht tragen, die erst bei einem
        -- Fehler greift -- das ist sein Zweck und der Unterschied zu
        -- totem Code im Addon.
        Mausklick = function(self, knopfname)
            knopfname = knopfname or "LeftButton"
            local fn = self._skripte and self._skripte.OnClick
            if not fn then return false end
            -- DIE REGISTRIERUNG WIRD VOR JEDEM EREIGNIS FRISCH
            -- GELESEN, nicht einmal am Anfang. Genau darauf beruht der
            -- Fehler, den dieser Weg fangen soll: der OnClick des Down
            -- stellt RegisterForClicks um, und das Up desselben Klicks
            -- trifft dann die NEUE Registrierung. Wer reg einmal
            -- liest, baut den Knopf nach, den man sich wuenscht.
            local function Passt(phase)
                for _, m in ipairs(self._klicks or {"LeftButtonUp"}) do
                    if m == "Any" .. phase then return true end
                    if m == knopfname .. phase then return true end
                end
                return false
            end
            local n = 0
            -- "down" ist Blizzards drittes OnClick-Argument.
            if Passt("Down") then fn(self, knopfname, true) n = n + 1 end
            if Passt("Up") then fn(self, knopfname, false) n = n + 1 end
            return n > 0
        end,
        -- Das Reitersystem richtig nachstellen, nicht nur mitschreiben.
        -- Der echte TabSystemMixin:SetTab ruft seinen Rückruf OHNE
        -- Prüfung -- und GENAU daran hängt, dass der Reiterinhalt
        -- überhaupt gebaut wird. Eine Attrappe, die den Rückruf
        -- verschluckt, lässt den Designer-Reiter leer und die
        -- Prüfung grün.
        AddTab = function(self, name)
            self._tabs = self._tabs or {}
            self._tabs[#self._tabs + 1] = name
            return #self._tabs
        end,
        SetTabSelectedCallback = function(self, fn) self._tabRueckruf = fn end,
        SetTab = function(self, id)
            self._tab = id
            if self._tabRueckruf then self._tabRueckruf(id) end
        end,
        GetTab = function(self) return self._tab end,
        SetTabShown = function(self, id, an) end,
        -- Die Auswahlliste: den Erzeuger merken, damit ein Trockenlauf
        -- einen Eintrag wirklich anklicken kann, statt den Rückruf aus
        -- _rufe zu fischen.
        SetupMenu = function(self, erzeuger) self._erzeuger = erzeuger end,
        IsMenuOpen = function(self) return self._offen and true or false end,
        -- SetDefaultText SETZT NICHT DEN ANZEIGETEXT, und bis 0.20.1
        -- fiel es hier an den Mitschreiber und merkte gar nichts --
        -- damit war "was zeigt die Auswahl" überhaupt nicht messbar,
        -- und ein veralteter Knopftext kam durch jede Prüfung.
        --
        -- Im Spiel ist es der PLATZHALTER für "nichts gewählt"
        -- (Blizzard_LFGVanilla_Browse.lua:995 setzt dort "CATEGORY").
        -- Der sichtbare Text entsteht aus der Auswahl des Menüs, und
        -- Update() ist der Weg, ihn nachzustellen
        -- (DropdownButton.lua:330 -> SignalUpdate -> UpdateSelections).
        --
        -- Die Attrappe stellt genau das nach: der Platzhalter geht in
        -- _vorgabetext, und _text entsteht ERST durch Update. Wer
        -- Update nicht ruft, hat hier keinen Text -- im Spiel hätte er
        -- den alten, und beides lässt dieselbe Behauptung anschlagen.
        SetDefaultText = function(self, t) self._vorgabetext = t end,
        Update = function(self) self._text = self._vorgabetext end,
        -- ERST DAS GANZE MENUE BAUEN, DANN KLICKEN. Bis hierher rief
        -- CreateButton den Rückruf mitten im Aufbau -- und damit war
        -- ein Eintrag schon angeklickt, BEVOR der Aufrufer ihm sein
        -- SetEnabled geben konnte. Im Spiel ist die Reihenfolge
        -- umgekehrt: SetupMenu baut, und erst der Nutzer klickt.
        Klicken = function(self, wert)
            -- WOHER DER ERZEUGER KOMMT: bis 0.34.0 hinterlegte ihn
            -- Blizzards DropdownButton in SetupMenu (_erzeuger), seit
            -- 0.35.0 hängt er als sanaMenue am eigenen Auswahlknopf.
            -- Beide Wege gelten, denn die Reglerauswahl des Designers
            -- nimmt weiter ein echtes Menü.
            local erzeuger = self._erzeuger or self.sanaMenue
            if type(erzeuger) ~= "function" then return false end
            local treffer = nil
            local wurzel = {
                CreateTitle = function() end,
                CreateDivider = function() end,
                CreateSpacer = function() end,
                -- DATEN DURCHREICHEN, nicht nur den Text. Belegt:
                -- Menu.lua:892 ruft
                --   responder(descriptionProxy:GetData(), ...)
                -- -- der Rückruf bekommt also die DATEN als erstes
                -- Argument, bei CreateButton genau wie bei
                -- CreateRadio. Die Attrappe gab hier früher weniger
                -- her als das Spiel: sie rief fn() ohne Argument und
                -- traf nur über den Text. Ein Eintrag, dessen Text
                -- und Wert sich unterscheiden -- ein Zauber mit Symbol
                -- im Text und einer Kennung als Wert --, wäre damit
                -- nie richtig geprüft worden.
                CreateButton = function(w, text, fn, daten)
                    local d = Beschreibung()
                    -- OHNE RUECKRUF UND OHNE DATEN: eine Gruppe. Die
                    -- ist kein Wert und nimmt keinen Klick -- ihre
                    -- Kinder schon.
                    if fn == nil and daten == nil then
                        d.CreateRadio = function(_, ...) return w.CreateRadio(w, ...) end
                        d.CreateButton = function(_, ...) return w.CreateButton(w, ...) end
                        return d
                    end
                    if treffer == nil and (daten == wert or text == wert) then
                        treffer = {d = d, fn = fn, daten = daten}
                    end
                    return d
                end,
                CreateRadio = function(_, text, istGewaehlt, setzen, daten)
                    local d = Beschreibung()
                    if treffer == nil and (daten == wert or text == wert) then
                        treffer = {d = d, fn = setzen, daten = daten}
                    end
                    return d
                end,
                CreateCheckbox = function() return Beschreibung() end,
                SetScrollMode = function() end,
            }
            erzeuger(self, wurzel)
            if not treffer then return false end
            -- EIN GESPERRTER EINTRAG NIMMT KEINEN KLICK AN.
            -- MenuTemplates.lua:110-115 (beide Baeume) gibt
            -- description:IsEnabled() an button:SetEnabled weiter, und
            -- ein abgeschalteter Button ruft sein OnClick nicht.
            -- Zweiter Rückgabewert, damit "steht nicht in der Liste"
            -- und "steht drin, ist gesperrt" nicht derselbe Fehlschlag
            -- sind.
            if not treffer.d:IsEnabled() then return false, "gesperrt" end
            if treffer.fn then treffer.fn(treffer.daten) end
            return true
        end,
        -- WAS die Liste anbietet, ohne zu klicken. Klicken(wert) sagt
        -- nur, ob ein Eintrag getroffen wurde -- "der Rahmen Fokus
        -- steht gar nicht in der Liste" und "er steht drin, tut aber
        -- nichts" wären damit derselbe Fehlschlag. Im Spiel sieht man
        -- die Liste; hier also auch.
        Angebot = function(self)
            local liste = {}
            local erzeuger = self._erzeuger or self.sanaMenue
            if type(erzeuger) ~= "function" then return liste end
            local function Merken(text, daten)
                liste[#liste + 1] = {text = text, wert = daten}
            end
            local wurzel = {
                CreateTitle = function() end,
                CreateDivider = function() end,
                CreateSpacer = function() end,
                CreateButton = function(w, text, fn, daten)
                    -- Eine Gruppe (ohne Rückruf, ohne Daten) ist kein
                    -- Angebot; was in ihr steht, schon.
                    if fn == nil and daten == nil then
                        local d = Beschreibung()
                        d.CreateRadio = function(_, ...) return w.CreateRadio(w, ...) end
                        d.CreateButton = function(_, ...) return w.CreateButton(w, ...) end
                        return d
                    end
                    -- Dieselbe Treue wie oben: der Wert sind die
                    -- DATEN, und nur ohne Daten der Text.
                    Merken(text, daten ~= nil and daten or text)
                    return Beschreibung()
                end,
                SetScrollMode = function() end,
                CreateRadio = function(_, text, istGewaehlt, setzen, daten)
                    Merken(text, daten)
                    return Beschreibung()
                end,
                CreateCheckbox = function() return Beschreibung() end,
            }
            erzeuger(self, wurzel)
            return liste
        end,
        -- DIE GLIEDERUNG, also auch die Überschriften und Striche.
        -- Angebot() lässt sie weg -- das ist richtig, sie sind keine
        -- Werte. Aber ob ein Menü nach Gruppen GETEILT ist, ist dann
        -- nicht zu sehen, und ein Addon, das CreateTitle gar nicht
        -- ruft, bliebe grün. Je Element {art = "titel"/"strich"/
        -- "eintrag", text =, wert =}, in der Reihenfolge des Aufbaus.
        Aufbau = function(self)
            local liste = {}
            local erzeuger = self._erzeuger or self.sanaMenue
            if type(erzeuger) ~= "function" then return liste end
            -- JE ELEMENT EINE EIGENE BESCHREIBUNG, und der Eintrag
            -- behält sie: nur so ist "GENAU DIESER Eintrag ist
            -- gesperrt" zu stellen. Gelesen wird sie über
            -- eintrag.gesperrt, das NACH dem Aufbau ausgewertet wird
            -- -- der Aufrufer sperrt erst, nachdem er die Beschreibung
            -- bekommen hat.
            local wurzel = {
                CreateTitle = function(_, text)
                    local d = Beschreibung()
                    liste[#liste + 1] = {art = "titel", text = text, _d = d}
                    return d
                end,
                CreateDivider = function()
                    local d = Beschreibung()
                    liste[#liste + 1] = {art = "strich", _d = d}
                    return d
                end,
                CreateSpacer = function() end,
                -- "eintrag" ist beiden gemeinsam, "sorte" trennt sie.
                -- OHNE DIESE TRENNUNG wäre nicht zu prüfen, ob ein
                -- Zauber als KNOPF (mit Symbol, ohne Auswahlpunkt) im
                -- Menü steht oder als Auswahlpunkt -- und genau das
                -- ist der Unterschied, den der Nutzer sieht.
                -- EINE GRUPPE (0.168.29) ist art = "gruppe"; ihre
                -- Kinder sind gewöhnliche Einträge mit dem Feld
                -- gruppe = Name. rollhoehe steht nach dem Aufbau an
                -- der Gruppe (nil = SetScrollMode nie gerufen).
                CreateButton = function(w, text, fn, daten, inGruppe)
                    local d = Beschreibung()
                    if fn == nil and daten == nil then
                        liste[#liste + 1] = {art = "gruppe", text = text, _d = d}
                        d.CreateRadio = function(_, t2, a2, b2, d2)
                            return w.CreateRadio(w, t2, a2, b2, d2, text)
                        end
                        d.CreateButton = function(_, t2, f2, d2)
                            return w.CreateButton(w, t2, f2, d2, text)
                        end
                        return d
                    end
                    liste[#liste + 1] = {art = "eintrag", sorte = "knopf",
                                         text = text, _d = d, gruppe = inGruppe,
                                         wert = daten ~= nil and daten or text}
                    return d
                end,
                CreateRadio = function(_, text, _, _, daten, inGruppe)
                    local d = Beschreibung()
                    liste[#liste + 1] = {art = "eintrag", sorte = "punkt",
                                         text = text, _d = d, gruppe = inGruppe,
                                         wert = daten}
                    return d
                end,
                SetScrollMode = function() end,
                CreateCheckbox = function() return Beschreibung() end,
            }
            erzeuger(self, wurzel)
            for _, e in ipairs(liste) do
                e.gesperrt = not e._d:IsEnabled()
                e.rollhoehe = e._d._rollhoehe
                -- Die Initialisierer laufen, wie das Spiel sie beim
                -- Zeigen ruft; was sie anhaengen und zurueckgeben,
                -- steht danach am Element. OHNE pcall: ein werfender
                -- Initialisierer ist im Spiel ein Fehler im Menuecode.
                e.angehaengt, e.zeilen = {}, 0
                if e.art == "eintrag" and e._d._initialisierer then
                    local knopf = Zeilenknopf(e.text)
                    for _, fn in ipairs(e._d._initialisierer) do
                        e.zeilen = e.zeilen + 1
                        e.breite, e.hoehe = fn(knopf, e._d, self)
                    end
                    e.angehaengt = knopf._angehaengt
                    e.textbreite = knopf.fontString:GetUnboundedStringWidth()
                end
                e._d = nil
            end
            return liste
        end,
        SetTabEnabled = function(self, id, an) end,
    }

    return setmetatable(o, {
        __index = function(self, schluessel)
            -- EIN CLIENT, DEM EINE METHODE FEHLT. Nach dem Vorbild von
            -- welt.ohneSchrift und welt.ohneAtlas: ohne diesen Weg
            -- liesse sich kein Rückfall prüfen, der an
            -- "type(obj.Irgendwas) ~= 'function'" hängt -- der
            -- Mitschreiber gibt für jeden Verbnamen eine Funktion
            -- zurück, und damit ist jede solche Frage immer "ja".
            local w = Stube.welt
            if w and type(w.ohneMethode) == "table"
                and w.ohneMethode[schluessel] then
                return nil
            end
            if echt[schluessel] then
                -- GESCHUETZT IM KAMPF: die Wache nur, wo sie gebraucht
                -- wird -- ein ungeschützter Rahmen bekommt die
                -- Methode selbst, wie bisher.
                if Stube.GESCHUETZT[schluessel] and IstGeschuetzt(self) then
                    local roh = echt[schluessel]
                    return function(s, ...)
                        Stube.Schutz(s, schluessel)
                        return roh(s, ...)
                    end
                end
                return echt[schluessel]
            end
            if type(schluessel) == "string" then
                -- Datenfelder beginnen mit _ und sind KEINE Methoden.
                -- Ohne diese Zeile liefert jedes ungesetzte Feld eine
                -- Funktion, und "self._ebene or 1" nimmt dann die
                -- Funktion.
                if schluessel:sub(1, 1) == "_" then return nil end
                -- Und alles, was nicht wie ein Methodenname aussieht,
                -- ist ein Feld: dann nil, nicht eine Funktion.
                if not IstMethode(schluessel) then return nil end
            end
            -- Alles Übrige: annehmen, mitschreiben, sich selbst zurück.
            return function(s, ...)
                if Stube.GESCHUETZT[schluessel] then
                    Stube.Schutz(s or self, schluessel)
                end
                Aufzeichnen(s or self, schluessel, ...)
                return s or self
            end
        end,
    })
end

-- Eine Kurve, wie C_CurveUtil sie liefert. Punkte werden mitgeschrieben,
-- damit ein Trockenlauf nachsehen kann, in welchem Wertebereich sie
-- liegen -- genau die Frage, die bei UnitHealthPercent offen ist.
function Stube.Kurve(art)
    local k = {_art = art, _punkte = {}, _typ = nil}
    -- SetType, AddPoint und SetPoints geben laut Blizzards eigener
    -- Doku NICHTS zurück (LuaCurveObjectBaseAPIDocumentation.lua,
    -- LuaCurveObjectAPIDocumentation.lua -- kein Returns-Block).
    --
    -- Das ist hier kein Detail, sondern der Kern: eine Attrappe, die
    -- höflich "self" zurückgibt, lässt Code bestehen, der den
    -- Rückgabewert als Erfolgszeichen liest. Genau so ist in 0.4.0 der
    -- Farbverlauf durchgefallen, während der Trockenlauf grün blieb.
    k.SetType = function(self, t) self._typ = t end
    k.AddPoint = function(self, x, y)
        self._punkte[#self._punkte + 1] = {x, y}
    end
    k.SetPoints = function(self, liste)
        for _, p in ipairs(liste) do self._punkte[#self._punkte + 1] = p end
    end
    k.GetPointCount = function(self) return #self._punkte end
    k.Evaluate = function(self, x) return x end
    return k
end

-- EIN DAUER-OBJEKT, wie es UnitCastingDuration liefert (0.43.0).
--
-- Was damit geht, ist genau zweierlei: es an SetTimerDuration
-- weiterreichen und GetRemainingDuration fragen. Mehr kann der Balken
-- damit nicht, und mehr soll diese Attrappe darum nicht können --
-- eine, die mehr kann, lädt dazu ein, es zu benutzen.
--
-- Es ist GEHEIM, wenn man es so bestellt: im Spiel kann es das sein,
-- und ein Vergleich darauf wirft. Der Balken reicht es nur weiter.
function Stube.Dauer(rest, geheim)
    local d = {_rest = rest or 1.0, _geheim = geheim and true or false}
    d.GetRemainingDuration = function(self)
        if self._geheim then return "GEHEIM" end
        return self._rest
    end
    return d
end

-- EIN HEILVORSCHAU-RECHNER (0.44.0).
--
-- Blizzards UnitHealPredictionCalculator. Was damit geht, steht in
-- UnitHealPredictionCalculatorAPIDocumentation.lua; nachgebildet ist
-- genau das, was ein Addon davon braucht.
--
-- ALLE WERTE-GETTER SIND GEHEIM (ReturnsNeverSecret steht nur an den
-- Konfigurations-Gettern und an HasSecretValues, :73/:103/:118/:148/
-- :163/:237/:364). Die Attrappe gibt darum auf Wunsch "GEHEIM"
-- zurück -- sonst wäre nicht zu entlarven, dass irgendwer den Wert
-- doch vergleicht.
--
-- GetIncomingHeals GIBT VIER WERTE (:176-190): amount,
-- amountFromHealer, amountFromOthers ("calculated as the difference
-- between amount and amount-from-healer"), clamped. Eine Attrappe,
-- die nur einen gäbe, liesse die Trennung eigen/fremd ungeprueft --
-- derselbe Fehler wie bei UnitName vor 0.41.0.
--
-- DIE SETTER NEHMEN KEINEN GEHEIMWERT (SecretArguments = "NotAllowed",
-- :397/:408/:419/:430/:441/:452). Wo das Spiel wirft, wirft die
-- Attrappe.
function Stube.Rechner(welt)
    local r = {_moden = {}}

    local function Wert(name, vorgabe)
        local w = welt and welt.vorschau
        if type(w) ~= "table" then return vorgabe end
        if w[name] == nil then return vorgabe end
        return w[name]
    end

    r.GetMaximumHealth = function() return Wert("hoechstes", 100) end
    -- Die vier Rückgaben. "vonAnderen" ist im Spiel die Differenz --
    -- die Attrappe RECHNET sie nicht, sondern nimmt, was die Welt
    -- sagt: eine Attrappe, die selbst rechnet, verdeckt, ob das Addon
    -- den richtigen der drei Werte nimmt.
    r.GetIncomingHeals = function()
        return Wert("alles", 30), Wert("vomHeiler", 20),
            Wert("vonAnderen", 10), Wert("heilUeber", false)
    end
    r.GetDamageAbsorbs = function()
        return Wert("schild", 15), Wert("schildUeber", false)
    end
    r.GetHealAbsorbs = function()
        return Wert("absorb", 5), Wert("absorbUeber", false)
    end
    r.HasSecretValues = function() return Wert("geheim", false) end

    local function Setter(name)
        return function(_, v)
            if v == "GEHEIM" then
                error(name .. ": secret argument not allowed")
            end
            if type(v) ~= "number" then
                error(name .. ": Usage: " .. name .. "(mode)")
            end
            r._moden[name] = v
        end
    end
    r.SetIncomingHealClampMode = Setter("SetIncomingHealClampMode")
    r.SetDamageAbsorbClampMode = Setter("SetDamageAbsorbClampMode")
    r.SetHealAbsorbClampMode = Setter("SetHealAbsorbClampMode")
    r.SetHealAbsorbMode = Setter("SetHealAbsorbMode")
    r.SetMaximumHealthMode = Setter("SetMaximumHealthMode")
    r.SetIncomingHealOverflowPercent = function(_, v)
        if type(v) ~= "number" then
            error("SetIncomingHealOverflowPercent: Usage: (percent)")
        end
        r._moden["ueberlauf"] = v
    end
    return r
end

-- Die Umgebung, in der die Addon-Dateien laufen.
function Stube.Umgebung(welt)
    welt = welt or {}
    local u

    -- IST DIE IDENTITAET DIESES CHARAKTERS GEHEIM?
    --
    -- JE TOKEN und nicht pauschal, weil das Spiel es so hält:
    -- C_Secrets.ShouldUnitIdentityBeSecret nimmt EINEN Token
    -- (SecretPredicateAPIDocumentation.lua:304-318), und
    -- SecretWhenUnitIdentityRestricted wird je Aufruf ausgewertet.
    -- Eine Attrappe, die nur "alles oder nichts" kann, kann die Lage
    -- "ein Mitglied der Gruppe ist nicht zu lesen, ich aber schon"
    -- nicht herstellen -- und genau die entscheidet, ob ein Zähler
    -- eine zu kleine Zahl zeigt oder stehenbleibt.
    --
    -- welt.identitaetGeheim: true (alle) oder eine Tabelle von Token.
    local function IdentGeheim(einheit)
        local g = welt.identitaetGeheim
        if g == true then return true end
        if type(g) == "table" then return g[einheit] and true or false end
        return false
    end
    welt.IdentGeheim = IdentGeheim

    -- welt.ohneRollfach: true nimmt das ganze Rollsystem weg, eine
    -- Karte nur das genannte Stück. Siehe den Block bei ScrollUtil.
    local function Rollweg(teil)
        local o = welt.ohneRollfach
        if o == nil or o == false then return false end
        if o == true then return true end
        if type(o) == "table" then return o[teil] and true or false end
        return false
    end

    u = {
        -- Lua
        pairs = pairs, ipairs = ipairs, type = type, select = select,
        tostring = tostring, tonumber = tonumber, print = welt.print or print,
        math = math, string = string, table = table, pcall = pcall,
        setmetatable = setmetatable, rawget = rawget, unpack = unpack,
        error = error, assert = assert,
        strlower = string.lower,
        strtrim = function(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end,
        wipe = function(t) for k in pairs(t) do t[k] = nil end return t end,

        -- DIE ZUSATZTASTEN, seit 0.69.0. welt.zusatz ist eine Tabelle
        -- mit den Feldern alt/ctrl/shift; fehlt sie, ist keine
        -- gedrueckt. Gebraucht fuer F.Tastenfang: der Vorsatz einer
        -- erfassten Belegung kommt aus dem Tastenzustand, und ohne
        -- diese drei waere er immer leer -- die Haelfte des
        -- Erfassungsknopfes waere nicht zu pruefen.
        IsAltKeyDown = function()
            return (type(welt.zusatz) == "table" and welt.zusatz.alt) and true or false
        end,
        IsControlKeyDown = function()
            return (type(welt.zusatz) == "table" and welt.zusatz.ctrl) and true or false
        end,
        IsShiftKeyDown = function()
            return (type(welt.zusatz) == "table" and welt.zusatz.shift) and true or false
        end,

        -- BLIZZARDS EIGENE LISTE, nachgebildet aus BindingUtil.lua:5-25
        -- und :86-88. Sana ruft sie, um eine reine Zusatztaste nicht
        -- als Belegung anzunehmen; ohne sie hier laeuft der Zweig im
        -- Trockenlauf nicht, und "Shift allein ist kein Zauber" waere
        -- eine ungepruefte Behauptung.
        --
        -- welt.ohneBindingUtil nimmt sie weg: dann muss Sanas Zweig
        -- "die Funktion gibt es nicht" tragen, ohne zu werfen.
        --
        -- "(not x) and f or nil" UND NICHT "x and nil or f": das
        -- letztere gibt in Lua immer f, weil nil falsch ist und das or
        -- greift. Derselbe Fehler stand kurz bei SecureHandlerExecute
        -- darunter; dort ist er anders geloest, weil die Funktion im
        -- Forever-Fall DA sein und nichts tun soll.
        IsKeyPressIgnoredForBinding = (not welt.ohneBindingUtil)
            and function(taste)
                local meta = {
                    LALT = true, RALT = true, LCTRL = true, RCTRL = true,
                    LSHIFT = true, RSHIFT = true, LMETA = true, RMETA = true,
                    ALT = true, CTRL = true, SHIFT = true, META = true,
                }
                if meta[taste] then return true end
                -- ignoredKeys aus BindingUtil.lua:20-25.
                return taste == "UNKNOWN" or taste == "BUTTON1"
                    or taste == "BUTTON2"
            end or nil,

        -- Die eine Globale, die Kern/Faehigkeiten fuer K.schnipsel
        -- messen muss (0.68.0). Sie fuehrt wirklich aus -- eine
        -- Attrappe, die nur "true" gaebe, haette die Messung gegen den
        -- blossen Namen gestellt, und genau das sollte sie nicht sein.
        --
        -- welt.ohneSchnipsel bildet den FOREVER-FALL nach, und zwar
        -- genau so, wie er dort aussieht: die Funktion IST DA und tut
        -- NICHTS. Den Schluessel wegzunehmen waere der leichtere, aber
        -- falsche Weg -- dann haenge die Messung wieder am
        -- Vorhandensein, und das ist der Fehler, den
        -- Kern/Faehigkeiten gerade vermeidet.
        --
        -- (Erster Versuch war "welt.ohneSchnipsel and nil or function
        -- ...". Das gibt in Lua IMMER die Funktion: nil ist falsch,
        -- also greift das or. Gefunden hat es der Instrumentbeleg in
        -- bindung_dry Abschnitt 5.)
        SecureHandlerExecute = function(rahmen, text)
            if welt.ohneSchnipsel then return end
            if type(rahmen) ~= "table" then return end
            return Stube.SchnipselLauf(rahmen, text)
        end,

        -- Spiel
        CreateFrame = function(art, name, eltern, vorlage)
            -- Der echte AuraContainer wirft, wenn man ihn im Kampf
            -- anlegt, und er wirft bei SetSize/SetAllPoints (er bemisst
            -- sich selbst nach seinem Inhalt). Beides muss die Stube
            -- nachstellen, sonst prüft der Trockenlauf nichts.
            -- Der Regler aus MinimalSliderWithSteppersTemplate: Init
            -- MUSS den registrierten Rückruf feuern. Sonst ist die
            -- Rückkopplung, gegen die Fenster.lua einen Riegel baut,
            -- im Trockenlauf unsichtbar -- und ein Riegel, den nichts
            -- prüft, ist kein Riegel.
            -- EditModeSystemSelectionTemplate (0.168.13), so weit
            -- Kern/Verschieben.lua es braucht: ShowHighlighted und
            -- ShowSelected stellen isSelected und zeigen
            -- (EditModeSystemTemplates.lua:3254-3273); die Skripte der
            -- Vorlage rufen den Elternrahmen als Blizzard-System und
            -- WERFEN darum an einem fremden Rahmen -- wer sie nicht
            -- ersetzt, fällt hier auf. welt.ohneAuswahl: ein Client
            -- ohne die Vorlage.
            -- EditModeManagerSettingCheckButtonTemplate (0.168.14):
            -- Button (ein CheckButton), Label, und aus
            -- ResizeCheckButtonMixin SetLabelText, SetCallback,
            -- SetControlChecked, IsControlChecked. SetControlChecked
            -- RUFT DEN RUECKRUF, mit vomNutzer = false, und nur wenn
            -- sich etwas ändert (SharedUIPanelTemplates.lua:1160-1172)
            -- -- wer dort schreibt, schreibt beim bloßen Öffnen.
            -- Der Klick: Stube.HakenKlick(cb).
            if vorlage == "EditModeManagerSettingCheckButtonTemplate"
                or vorlage == "DialogBorderTranslucentTemplate" then
                -- keineVorlagen (KARG): ein Client ohne Blizzards
                -- Vorlagen kennt auch diese nicht.
                if welt.ohneAuswahl or welt.keineVorlagen then
                    error("CreateFrame: unbekannte Vorlage " .. vorlage)
                end
            end
            if vorlage == "EditModeManagerSettingCheckButtonTemplate" then
                local r = Stube.Attrappe(art, name)
                r._eltern, r._vorlage = eltern, vorlage
                r.Button = Stube.Attrappe("CheckButton")
                r.Label = Stube.Attrappe("FontString")
                r.onBoxToggled = function() end
                r.SetLabelText = function(self, t) self.labelText = t; self.Label:SetText(t) end
                r.SetCallback = function(self, fn) self.onBoxToggled = fn end
                r.IsControlChecked = function(self) return self.Button:GetChecked() end
                r.SetControlChecked = function(self, an, vomNutzer)
                    an = an and true or false
                    if self:IsControlChecked() == an then return end
                    self.Button:SetChecked(an)
                    self.onBoxToggled(self:IsControlChecked(), not not vomNutzer)
                end
                return r
            end
            if vorlage == "EditModeSystemSelectionTemplate" then
                if welt.ohneAuswahl or welt.keineVorlagen then
                    error("CreateFrame: unbekannte Vorlage EditModeSystemSelectionTemplate")
                end
                local r = Stube.Attrappe(art, name)
                r._eltern, r._vorlage = eltern, vorlage
                r.parent = eltern
                r._gezeigt = true
                r.ShowHighlighted = function(self)
                    self.isSelected = false
                    self._bild = "highlight"
                    self:Show()
                end
                r.ShowSelected = function(self)
                    assert(type(self.system) == "table"
                        and type(self.system.GetSystemName) == "function",
                        "ShowSelected: sel.system:GetSystemName fehlt")
                    self.isSelected = true
                    self._bild = "selected"
                    self._name = self.system:GetSystemName()
                    self:Show()
                end
                local function Fremd() error("Vorlagenskript am fremden Rahmen: self.parent ist kein Blizzard-System") end
                r._skripte = r._skripte or {}
                r._skripte.OnMouseDown, r._skripte.OnDragStart, r._skripte.OnDragStop = Fremd, Fremd, Fremd
                return r
            end
            if vorlage == "MinimalSliderWithSteppersTemplate" then
                local r = Stube.Attrappe(art, name)
                r._eltern, r._vorlage = eltern, vorlage
                r._rueckrufe = {}
                r.RegisterCallback = function(self, ereignis, fn, besitzer)
                    assert(type(besitzer) ~= "number",
                        "RegisterCallback: Besitzer darf keine Zahl sein")
                    self._rueckrufe[ereignis] = {fn = fn, besitzer = besitzer}
                end
                r.Init = function(self, wert, min, max, stufen, formatierer)
                    assert(type(stufen) == "number",
                        "Init: viertes Argument ist die Stufenzahl, nicht die Schrittweite")
                    -- DER REGLER RASTET (0.168.15): Init setzt die
                    -- Schrittweite und dann den Wert
                    -- (MinimalSlider.lua:127-129) -- ein Wert neben dem
                    -- Raster kommt GERUNDET zurück, und das Skript des
                    -- vorigen Init meldet ihn. Wer dort schreibt,
                    -- ändert beim bloßen Öffnen, was gespeichert ist.
                    if type(wert) == "number" and stufen > 0 and max > min then
                        local schritt = (max - min) / stufen
                        wert = min + math.floor((wert - min) / schritt + 0.5) * schritt
                    end
                    self._wert, self._min, self._max, self._stufen = wert, min, max, stufen
                    local e = self._rueckrufe["OnValueChanged"]
                    if e and e.fn then e.fn(e.besitzer, wert) end
                end
                r.SetValue = function(self, wert)
                    self._wert = wert
                    local e = self._rueckrufe["OnValueChanged"]
                    if e and e.fn then e.fn(e.besitzer, wert) end
                end
                r.GetValue = function(self) return self._wert end
                welt.rahmen = welt.rahmen or {}
                welt.rahmen[#welt.rahmen + 1] = r
                return r
            end

            -- TabSystemTemplate. Die Vorlage bringt ihr Verhalten aus
            -- TabSystemMixin mit, und OnLoad legt self.tabs und den
            -- Rahmenvorrat an -- in der Stube läuft kein OnLoad, also
            -- steht es hier.
            --
            -- SetTab RUFT DEN RUECKRUF, und zwar OHNE Wache
            -- (TabSystemTemplates.lua:310-314 forever, :228-232
            -- retail): ein SetTab vor dem SetTabSelectedCallback wirft
            -- im Spiel, und hier auch. Genau das ist der Fehler, den
            -- eine hoefliche Attrappe verdecken würde -- und die
            -- Lehre aus dem alten TabSystem-Fund in diesem Projekt
            -- ("SetTab rief seinen Rückruf nicht, die Lasche blieb
            -- leer und die Prüfung grün").
            --
            -- UND SIE GIBT NICHT MEHR HER ALS DAS SPIEL: RemoveAllTabs
            -- steht NUR im forever-Baum (:299), retail hat die Methode
            -- nicht. Darum fehlt sie hier -- ein Addon, das sie ruft,
            -- soll in der Stube auffliegen, nicht erst auf Midnight.
            -- AddTab nimmt aus demselben Grund nur den Text.
            if vorlage == "TabSystemTemplate" then
                if welt.keineVorlagen then
                    error("Couldn't find inherited node 'TabSystemTemplate'")
                end
                if type(welt.ohneVorlage) == "table"
                    and welt.ohneVorlage[vorlage] then
                    error("Couldn't find inherited node 'TabSystemTemplate'")
                end
                local t = Stube.Attrappe(art, name)
                t._eltern, t._vorlage = eltern, vorlage
                t._laschen = {}
                t.AddTab = function(self, text)
                    assert(type(text) == "string",
                        "AddTab: tabText muss eine Zeichenkette sein")
                    local nummer = #self._laschen + 1
                    self._laschen[nummer] = {text = text, gezeigt = true,
                        gewaehlt = false}
                    return nummer
                end
                t.SetTabSelectedCallback = function(self, fn)
                    self._rueckruf = fn
                end
                t.SetTabVisuallySelected = function(self, nummer)
                    self._gewaehlt = nummer
                    for i, l in pairs(self._laschen) do
                        l.gewaehlt = (i == nummer)
                    end
                end
                t.SetTab = function(self, nummer, vomNutzer)
                    assert(type(self._rueckruf) == "function",
                        "SetTab ohne SetTabSelectedCallback")
                    if not self._rueckruf(nummer, vomNutzer) then
                        self:SetTabVisuallySelected(nummer)
                    end
                end
                t.SetTabShown = function(self, nummer, gezeigt)
                    local l = self._laschen[nummer]
                    assert(l ~= nil, "SetTabShown: unbekannte Lasche")
                    l.gezeigt = gezeigt and true or false
                end
                t.IsTabShown = function(self, nummer)
                    local l = self._laschen[nummer]
                    assert(l ~= nil, "IsTabShown: unbekannte Lasche")
                    return l.gezeigt
                end
                -- Ein KLICK auf eine Lasche. Im Spiel macht das
                -- TabSystemButtonMixin:OnClick (:153-158): SetTab mit
                -- isUserAction = true. Die Attrappe bietet denselben
                -- Weg an, damit eine Prüfung "ein Klick schaltet um"
                -- nicht die Innereien nachbauen muss.
                t.LascheKlicken = function(self, nummer)
                    self:SetTab(nummer, true)
                end
                -- welt.ohneMethode GILT AUCH HIER. Die Methoden
                -- stehen als eigene Felder am Objekt und laufen damit
                -- nicht durch das __index der Attrappe -- ohne diese
                -- Zeilen wäre "ein Client, dem SetTabSelectedCallback
                -- fehlt" nicht nachzustellen, und der Rückfall von
                -- F.Laschen wäre nur über keineVorlagen erreichbar
                -- (dort fehlt ALLES, und dann ist nicht zu sehen, ob
                -- die Methodenfrage überhaupt gestellt wird).
                if type(welt.ohneMethode) == "table" then
                    for name in pairs(welt.ohneMethode) do t[name] = nil end
                end
                welt.rahmen = welt.rahmen or {}
                welt.rahmen[#welt.rahmen + 1] = t
                return t
            end

            -- WowScrollBox: der Rollkasten OHNE Liste und ohne
            -- Datenanbieter (ScrollTemplates.xml:12, ein Frame mit
            -- ScrollBoxMixin). Nachgestellt wird Blizzards eigener
            -- Ablauf und nicht eine höfliche Abkürzung -- die
            -- Reihenfolge, auf die es ankommt (erst der Kasten, dann
            -- der Inhalt als KIND mit .scrollable, dann Init), ist nur
            -- zu messen, wenn SetView wirklich über GetChildren geht.
            --
            -- BELEGT, in beiden Quellbäumen (ScrollBox.lua ist zwischen
            -- ihnen byteidentisch):
            --   :911-918  ScrollBoxMixin:SetView -> ScrollBoxBaseMixin.
            --             SetView, dann view:ReparentScrollChildren(
            --             self:GetChildren()), dann Update(forceLayout)
            --   :56-65    SetView WIRFT ohne Sicht und bei einer Sicht
            --             ohne SetScrollBox/IsHorizontal
            --   :51-54    Init(view) = SetView + ScrollToBegin
            --   :133-145  FullUpdate(immediately): OHNE das Argument
            --             hängt die Rechnung an ein OnUpdate-Skript
            --   :154-193  FullUpdateInternal: RecalculateExtent,
            --             Update(forceLayout), TriggerEvent(OnLayout)
            --   :374-376  HasScrollableExtent =
            --             WithinRangeExclusive(GetVisibleExtent-
            --             Percentage(), Eps, 1 - Eps)
            --   :429-435  GetVisibleExtentPercentage =
            --             GetVisibleExtent() / GetDerivedExtent()
            --   :331-334  GetVisibleExtent = Round(Höhe)
            --   :20       ScrollBoxBaseTemplate trägt clipChildren
            --   :31-43    die Vorlagenkinder DragDelegate, ScrollTarget
            --             (ein EventFrame!), Shadows (ScrollBox.xml)
            if vorlage == "WowScrollBox" then
                if welt.keineVorlagen then
                    error("Couldn't find inherited node 'WowScrollBox'")
                end
                if type(welt.ohneVorlage) == "table"
                    and welt.ohneVorlage[vorlage] then
                    error("Couldn't find inherited node 'WowScrollBox'")
                end
                local box = Stube.Attrappe(art, name)
                box._eltern, box._vorlage = eltern, vorlage
                box._umgebung = u
                Anhaengen(eltern, box)
                Registrierung(box)
                -- clipChildren steht in der XML, nicht in einem Aufruf
                -- -- also hier als Merker und nicht über
                -- SetClipsChildren. Sonst sähe ein Lauf nicht, dass
                -- der KARGE Weg es selbst setzen muss.
                box._schneidetAb = true
                box.ScrollTarget = Anhaengen(box, Stube.Attrappe("EventFrame"))
                box.ScrollTarget._eltern = box
                box.DragDelegate = Anhaengen(box, Stube.Attrappe("Frame"))
                box.DragDelegate._eltern = box
                box.Shadows = Anhaengen(box, Stube.Attrappe("Frame"))
                box.Shadows._eltern = box
                box.GetScrollTarget = function(self) return self.ScrollTarget end
                box.GetView = function(self) return self._sicht end
                -- canInterpolateScroll ist ein KeyValue der Vorlage und
                -- steht auf FALSE (ScrollBox.xml:24).
                box.CanInterpolateScroll = function(self)
                    return self._interpoliert and true or false
                end
                box.SetInterpolateScroll = function(self, an)
                    self._interpoliert = an and true or false
                end
                box.SetView = function(self, sicht)
                    if not sicht then
                        error("ScrollBoxBaseMixin:SetView requires a valid view.")
                    end
                    if type(sicht.SetScrollBox) ~= "function"
                        or type(sicht.IsHorizontal) ~= "function" then
                        error("ScrollBoxBaseMixin:SetView requires a"
                            .. " ScrollBoxViewMixin-compatible view.")
                    end
                    self._sicht = sicht
                    sicht:SetScrollBox(self)
                    sicht:ReparentScrollChildren(self:GetChildren())
                    self:Update(true)
                end
                box.Update = function(self, auslegen)
                    local sicht = self._sicht
                    if not sicht then return end
                    if auslegen then sicht:Layout(self) end
                end
                box.Init = function(self, sicht)
                    self:SetView(sicht)
                    self:ScrollToBegin()
                end
                box.ScrollToBegin = function(self) self._anteil = 0 end
                box.GetScrollPercentage = function(self) return self._anteil or 0 end
                box.SetScrollPercentage = function(self, a) self._anteil = a end
                box.SetScrollAllowed = function(self, an)
                    self._rollenErlaubt = an and true or false
                end
                box.GetDerivedExtent = function(self)
                    local sicht = self._sicht
                    return sicht and sicht:GetExtent() or 0
                end
                box.GetVisibleExtent = function(self)
                    return math.floor((self:GetHeight() or 0) + 0.5)
                end
                box.GetExtentPadding = function(self)
                    local sicht = self._sicht
                    return sicht and sicht:GetExtentPadding() or 0
                end
                box.GetVisibleExtentPercentage = function(self)
                    local aus = self:GetDerivedExtent()
                    if aus > 0 then return self:GetVisibleExtent() / aus end
                    return 0
                end
                box.CalculatePanExtentPercentage = function(self)
                    local bereich = math.max(0,
                        self:GetDerivedExtent() - self:GetVisibleExtent())
                    if bereich > 0 then return 1 / bereich end
                    return 0
                end
                box.HasScrollableExtent = function(self)
                    local anteil = self:GetVisibleExtentPercentage()
                    return anteil > 1e-6 and anteil < (1 - 1e-6)
                end
                box.FullUpdate = function(self, sofort)
                    if not sofort then
                        -- GENAU WIE DAS SPIEL: ohne immediately hängt
                        -- die Rechnung an OnUpdate und geschieht erst
                        -- im nächsten Bild. In der Stube läuft kein
                        -- Bild -- also NICHTS, und ein Lauf sieht,
                        -- dass der Aufrufer das Argument braucht.
                        self:SetScript("OnUpdate", function() end)
                        return
                    end
                    local sicht = self._sicht
                    if not sicht then return end
                    sicht:RecalculateExtent(self)
                    self:Update(true)
                    self:TriggerEvent("OnLayout")
                end
                if type(welt.ohneMethode) == "table" then
                    for mname in pairs(welt.ohneMethode) do box[mname] = nil end
                end
                welt.rahmen = welt.rahmen or {}
                welt.rahmen[#welt.rahmen + 1] = box
                return box
            end

            -- MinimalScrollBar: ein EVENTFRAME, kein Frame
            -- (MinimalScrollBar.xml:15), 8 breit und 560 hoch. Was
            -- ScrollUtil davon ruft, steht in ScrollUtil.lua:54-86 und
            -- :126 (scrollBar:Init(visibleExtentPercentage,
            -- panExtentPercentage)).
            --
            -- SetShown FUEHRT WIRKLICH: daran hängt die einzige
            -- sichtbare Wirkung von
            -- AddManagedScrollBarVisibilityBehavior (ScrollUtil.lua:325).
            if vorlage == "MinimalScrollBar" then
                if welt.keineVorlagen then
                    error("Couldn't find inherited node 'MinimalScrollBar'")
                end
                if type(welt.ohneVorlage) == "table"
                    and welt.ohneVorlage[vorlage] then
                    error("Couldn't find inherited node 'MinimalScrollBar'")
                end
                local bar = Stube.Attrappe(art, name)
                bar._eltern, bar._vorlage = eltern, vorlage
                bar._umgebung = u
                bar._breite, bar._hoehe = 8, 560
                Anhaengen(eltern, bar)
                Registrierung(bar)
                local function Kinder(ziel, karte)
                    for teil, wert in pairs(karte) do
                        local teilArt, tiefer = wert, nil
                        if type(wert) == "table" then
                            teilArt, tiefer = wert.art, wert.kinder
                        end
                        local k = Stube.Attrappe(teilArt)
                        k._eltern = ziel
                        Anhaengen(ziel, k)
                        ziel[teil] = k
                        if type(tiefer) == "table" then Kinder(k, tiefer) end
                    end
                end
                Kinder(bar, KINDER[vorlage] or {})
                bar.CanInterpolateScroll = function(self)
                    return self._interpoliert and true or false
                end
                bar.SetInterpolateScroll = function(self, an)
                    self._interpoliert = an and true or false
                end
                bar.Init = function(self, sichtAnteil, schubAnteil)
                    self._sichtAnteil, self._schubAnteil = sichtAnteil, schubAnteil
                end
                bar.SetVisibleExtentPercentage = function(self, a)
                    self._sichtAnteil = a
                end
                bar.SetPanExtentPercentage = function(self, a)
                    self._schubAnteil = a
                end
                bar.SetScrollPercentage = function(self, a) self._anteil = a end
                bar.SetScrollAllowed = function(self, an)
                    self._rollenErlaubt = an and true or false
                end
                bar.SetShown = function(self, an)
                    self._gezeigt = an and true or false
                end
                if type(welt.ohneMethode) == "table" then
                    for mname in pairs(welt.ohneMethode) do bar[mname] = nil end
                end
                welt.rahmen = welt.rahmen or {}
                welt.rahmen[#welt.rahmen + 1] = bar
                return bar
            end

            -- DAS PLAYERMODEL (0.87.0, Module/Portrait3D.lua).
            -- FrameAPICharacterModelBaseDocumentation.lua:240 SetUnit,
            -- SimpleModelAPIDocumentation.lua:26 ClearModel, :220
            -- GetModelFileID. NICHT DEM MITSCHREIBER UEBERLASSEN, aus
            -- demselben Grund wie SetPortraitTexture: er gibt sich
            -- selbst zurueck und wirft nie -- "ein Modell ist geladen"
            -- waere damit immer wahr, und der Rueckfall auf das flache
            -- Bild in keinem Lauf betreten.
            --
            --   welt.ohneModell    ein Client ohne den Rahmentyp
            --   welt.modellWirft   SetUnit wirft
            --   welt.modellLeer    {einheit = true}: SetUnit gelingt,
            --                      aber es laedt nichts (eine Einheit,
            --                      die der Client nicht darstellt)
            if art == "PlayerModel" then
                if welt.ohneModell then error("CreateFrame: unbekannte Art PlayerModel") end
                local m = Stube.Attrappe(art, name)
                m._eltern = eltern
                m._gesetzt = 0
                m.SetUnit = function(self, einheit)
                    if einheit == nil then error("Usage: SetUnit(unit)") end
                    if einheit == "GEHEIM" then
                        error("SetUnit: secret argument is not allowed from tainted execution")
                    end
                    if welt.modellWirft then error("SetUnit gesperrt") end
                    self._gesetzt = self._gesetzt + 1
                    self._einheit = einheit
                    if welt.modellLeer and welt.modellLeer[einheit] then
                        self._datei = nil
                    else
                        self._datei = 1011653
                    end
                    -- Ein neues Modell stellt die Kamera zurueck.
                    self._zoom = nil
                end
                m.ClearModel = function(self)
                    self._einheit, self._datei, self._zoom = nil, nil, nil
                end
                m.GetModelFileID = function(self) return self._datei end
                -- 0.159.1: die eigene Deckkraft des Modells. Sie folgt
                -- dem Elternrahmen NICHT -- genau das war der Mangel.
                -- welt.ohneModellAlpha: ein Client ohne die Methoden.
                if not welt.ohneModellAlpha then
                    m._modellAlpha = 1
                    m.SetModelAlpha = function(self, a)
                        if a == "GEHEIM" then
                            error("SetModelAlpha: secret argument is not allowed from tainted execution")
                        end
                        if type(a) ~= "number" then error("Usage: SetModelAlpha(alpha)") end
                        self._modellAlpha = a
                    end
                    m.GetModelAlpha = function(self) return self._modellAlpha end
                else
                    m.SetModelAlpha, m.GetModelAlpha = nil, nil
                end
                -- 0.156.0: SetDesaturation nimmt eine Zahl und KEINEN
                -- Geheimwert (AllowedWhenUntainted).
                -- welt.ohneEntsaettigung: ein Client ohne die Methode.
                -- welt.modellVergisstGrau: ClearModel stellt sie zurück.
                if not welt.ohneEntsaettigung then
                    m._grau = 0
                    m._grauGesetzt = 0
                    m.SetDesaturation = function(self, s)
                        if s == "GEHEIM" then
                            error("SetDesaturation: secret argument is not allowed from tainted execution")
                        end
                        if type(s) ~= "number" then error("Usage: SetDesaturation(strength)") end
                        self._grau = s
                        self._grauGesetzt = self._grauGesetzt + 1
                    end
                else
                    m.SetDesaturation = nil
                end
                m.SetPortraitZoom = function(self, z)
                    if type(z) ~= "number" then error("Usage: SetPortraitZoom(zoom)") end
                    self._zoom = z
                end
                -- Die eigenen Methoden liegen AM Objekt und gingen an
                -- welt.ohneMethode vorbei (das greift nur im __index).
                if type(welt.ohneMethode) == "table" then
                    for mname in pairs(welt.ohneMethode) do m[mname] = nil end
                end
                welt.modelle = welt.modelle or {}
                welt.modelle[#welt.modelle + 1] = m
                return m
            end

            if art == "AuraContainer" then
                if welt.keineAuren then error("CreateFrame: unbekannte Art AuraContainer") end
                if welt.kampf then
                    -- MITGESCHRIEBEN, seit 0.168.4: der Wurf allein
                    -- reichte nicht -- ein pcall im Addon schluckt ihn.
                    Stube.Verboten("AuraContainer im Kampf angelegt")
                    error("AuraContainer darf im Kampf nicht entstehen")
                end
                local c = Stube.Attrappe(art, name)
                c._eltern, c._vorlage = eltern, vorlage
                c._gruppen, c._plaetze = {}, {}
                c.SetSize = function() error("SetSize auf einem AuraContainer") end
                c.SetAllPoints = function() error("SetAllPoints auf einem AuraContainer") end
                c.SetWidth = function() error("SetWidth auf einem AuraContainer") end
                c.SetHeight = function() error("SetHeight auf einem AuraContainer") end
                c.IsEnabled = function() return true end
                c.SetUnit = function(self, token)
                    assert(type(token) == "string", "SetUnit braucht eine Zeichenkette")
                    self._einheit = token
                end
                -------------------------------------------------
                -- initializeFrame LAEUFT -- seit 0.40.0
                --
                -- Der echte Behälter ruft es, sobald er einen
                -- Aurenknopf baut:
                --     securecallfunction(self.initializeFrame,
                --         auraFrame:GetObjectTable())
                -- (Blizzard_AuraContainerFrameProviders.lua:78-79, in
                -- beiden Quellbaeumen).
                --
                -- BIS 0.40.0 RIEF DIE ATTRAPPE ES NICHT. Damit lief
                -- AusstattenJe in KEINEM Trockenlauf -- und eine
                -- Gegenprobe, die der Ausstattung den Charakterknopf
                -- wegnahm (also die Rahmeneinfaerbung im Spiel ganz
                -- verhinderte), blieb STUMM. Das ist der häufigste
                -- Fehler dieser Datei in Reinform: die Attrappe gab
                -- WENIGER als das Spiel, und die Prüfung war darum
                -- grün, ohne etwas zu wissen.
                --
                -- UEBER pcall, weil Blizzard securecallfunction nimmt:
                -- ein Fehler darin reisst den Behälter nicht mit. Er
                -- wird aber AM RAHMEN vermerkt -- ihn stillschweigend
                -- zu schlucken wäre die zweite Hälfte desselben
                -- Fehlers.
                -------------------------------------------------
                -- DIE ANIMATIONEN DES AURENKNOPFS (0.168.23):
                -- AddAuraShownAnimation und ClearAuraShownAnimations
                -- (Blizzard_CustomAuraButton.lua:327-338). Die Gruppe
                -- und jedes Ziel müssen UNTER dem Knopf hängen
                -- (Blizzard_AuraContainerUtil.lua:367-392) -- sonst
                -- wirft es, wie im Spiel. Nach der Übergabe lässt sich
                -- keine Animation mehr hinzufügen (AddAnimations).
                -- welt.ohneAurenAnimation: ein Client ohne die beiden.
                local function Darunter(objekt, knopf)
                    local o, tiefe = objekt, 0
                    while type(o) == "table" and tiefe < 32 do
                        if o == knopf then return true end
                        o = rawget(o, "_eltern") or rawget(o, "_besitzer")
                        tiefe = tiefe + 1
                    end
                    return false
                end
                local function Animationen(rahmen)
                    if welt.ohneAurenAnimation then
                        rahmen.AddAuraShownAnimation = false
                        rahmen.ClearAuraShownAnimations = false
                        return
                    end
                    rahmen._gezeigtAnim = {}
                    rahmen.AddAuraShownAnimation = function(self, g)
                        if type(g) ~= "table" or type(g._anims) ~= "table" then
                            error("AddAuraShownAnimation: keine AnimationGroup")
                        end
                        if not Darunter(g._besitzer, self) then
                            error("AddAuraShownAnimation: die Gruppe hängt nicht unter dem Aurenknopf")
                        end
                        if #g._anims == 0 then
                            -- Erlaubt, aber sinnlos -- und danach lässt
                            -- sich nichts mehr hinzufügen.
                            self._leereAnim = (self._leereAnim or 0) + 1
                        end
                        g._uebergeben = true
                        self._gezeigtAnim[#self._gezeigtAnim + 1] = g
                    end
                    rahmen.ClearAuraShownAnimations = function(self)
                        self._gezeigtAnim = {}
                    end
                end
                local function Ausstatten(rahmen, optionen)
                    if type(optionen) ~= "table" then return end
                    if type(optionen.initializeFrame) ~= "function" then
                        return
                    end
                    local ok, fehler = pcall(optionen.initializeFrame, rahmen)
                    rahmen._ausgestattet = ok and true or false
                    if not ok then
                        rahmen._ausstattungsfehler = tostring(fehler)
                    end
                end

                c.AddAuraGroup = function(self, schluessel, filter, optionen)
                    local rahmen = Stube.Attrappe("AuraButton")
                    self._gruppen[schluessel] = {filter = filter,
                        optionen = optionen, rahmen = rahmen}
                    Animationen(rahmen)
                    Ausstatten(rahmen, optionen)
                end
                -- Der Platzrahmen wird GEMERKT und nicht je Aufruf neu
                -- gebaut: der echte gibt dasselbe Objekt zurück, das
                -- auch GetAuraSlotFrame liefert. Eine Attrappe, die
                -- jedes Mal einen neuen liefert, verbirgt genau den
                -- Fehler, bei dem jemand den Platz zweimal holt und
                -- auf zwei verschiedenen Rahmen arbeitet.
                c.AddAuraSlot = function(self, schluessel, filter, optionen)
                    local rahmen = Stube.Attrappe("AuraButton")
                    self._plaetze[schluessel] = {filter = filter,
                        optionen = optionen, rahmen = rahmen}
                    Animationen(rahmen)
                    Ausstatten(rahmen, optionen)
                    return rahmen
                end
                c.HasAuraGroup = function(self, s) return self._gruppen[s] ~= nil end
                c.GetAuraSlotFrame = function(self, s)
                    local p = self._plaetze[s]
                    return p and p.rahmen or nil
                end

                -- Die Setzer für Auslegung und Filterkarte. Sie
                -- SCHREIBEN in dieselben optionen, die AddAuraGroup
                -- bekommen hat -- sonst liesse sich nicht prüfen, ob
                -- ein Nachziehen auch ankommt.
                --
                -- Und sie WERFEN bei einem unbekannten Schlüssel, weil
                -- der echte das tut: GetRequiredAuraGroup in
                -- Blizzard_CustomAuraContainer.lua hat ein assertf
                -- darauf. Eine Attrappe, die mehr annimmt als das
                -- Spiel, prüft nichts.
                local function Gruppe(self, schluessel)
                    local g = self._gruppen[schluessel]
                    assert(g ~= nil, "aura group '" .. tostring(schluessel)
                        .. "' was not found with this key.")
                    g.optionen = g.optionen or {}
                    return g
                end
                local function Platz(self, schluessel)
                    local p = self._plaetze[schluessel]
                    assert(p ~= nil, "aura slot '" .. tostring(schluessel)
                        .. "' was not found with this key.")
                    p.optionen = p.optionen or {}
                    return p
                end
                c.SetAuraGroupLayout = function(self, schluessel, auslegung)
                    Gruppe(self, schluessel).optionen.layout = auslegung
                end
                c.SetAuraGroupCandidateFilters = function(self, schluessel, karte)
                    Gruppe(self, schluessel).optionen.candidateFilters = karte
                end
                c.SetAuraGroupEnabled = function(self, schluessel, an)
                    Gruppe(self, schluessel).an = an and true or false
                end
                c.SetAuraSlotCandidateFilters = function(self, schluessel, karte)
                    Platz(self, schluessel).optionen.candidateFilters = karte
                end
                c.SetAuraSlotEnabled = function(self, schluessel, an)
                    Platz(self, schluessel).an = an and true or false
                end
                -- DIE DREI, DIE 0.20.0 DAZU BRAUCHT. Sie stehen in
                -- Blizzard_CustomAuraContainer.lua neben den anderen
                -- und laufen durch dieselben Prüfer -- also auch hier
                -- durch dasselbe assertf auf einen unbekannten
                -- Schlüssel. Eine Attrappe, die mehr annimmt als das
                -- Spiel, prüft nichts.
                c.SetAuraGroupFilterString = function(self, schluessel, text)
                    assert(type(text) == "string",
                        "filterString must be a string")
                    Gruppe(self, schluessel).filter = text
                end
                c.SetAuraGroupMaxFrameCount = function(self, schluessel, zahl)
                    assert(zahl == nil or type(zahl) == "number",
                        "maxFrameCount must be a number or nil")
                    Gruppe(self, schluessel).optionen.maxFrameCount = zahl
                end
                c.SetAuraGroupSortMethod = function(self, schluessel, methode)
                    Gruppe(self, schluessel).optionen.sortMethod = methode
                end
                c.SetAuraSlotFilterString = function(self, schluessel, text)
                    assert(type(text) == "string",
                        "filterString must be a string")
                    Platz(self, schluessel).filter = text
                end
                c.SetAuraSlotSortMethod = function(self, schluessel, methode)
                    Platz(self, schluessel).optionen.sortMethod = methode
                end
                -- Die Zeilenbreite. Das Spiel gibt nichts zurück --
                -- also auch hier nichts, sonst prüft ein W.Ruf darauf
                -- etwas, das es nicht gibt.
                -- SetFlowLayoutAxis: Blizzard_AuraContainerFlowLayout.lua
                -- :7, mit demselben assert auf einen gültigen Wert.
                c.SetFlowLayoutAxis = function(self, achse)
                    assert(achse == 0 or achse == 1, "layoutAxis must be valid.")
                    self._achse = achse
                end
                -- Richtung und Ankerpunkt (0.166.0), mit Blizzards
                -- asserts (Blizzard_AuraContainerFlowLayout.lua:19, :33).
                c.SetFlowLayoutGrowthDirection = function(self, h, v)
                    assert(h == 1 or h == -1, "horizontalDirection must be valid.")
                    assert(v == 1 or v == -1, "verticalDirection must be valid.")
                    self._richtung = {h, v}
                end
                c.SetFlowLayoutAnchorPoint = function(self, punkt)
                    assert(type(punkt) == "string", "anchorPoint must be a string.")
                    self._flussanker = punkt
                end
                c.SetFlowLayoutMaximumLineSize = function(self, breite)
                    assert(type(breite) == "number",
                        "maximumLineSize must be a number")
                    self._zeilenbreite = breite
                end
                welt.rahmen = welt.rahmen or {}
                welt.rahmen[#welt.rahmen + 1] = c
                welt.behaelter = welt.behaelter or {}
                welt.behaelter[#welt.behaelter + 1] = c
                return c
            end
            local f = Stube.Attrappe(art, name)
            f._eltern, f._vorlage = eltern, vorlage
            Anhaengen(eltern, f)
            -- WELCHE Umgebung diesen Rahmen gebaut hat. Ein
            -- Trockenlauf lädt mehrere Welten hintereinander, und ein
            -- FontString muss sein Schriftobjekt in SEINER finden --
            -- ein stube-weiter "letzter Stand" würde die Schriften der
            -- zuletzt geladenen Welt liefern. Genau darauf ist die
            -- Prüfung der Schriftgröße in rahmen_dry.lua aufgelaufen.
            f._umgebung = u
            -- keineVorlagen stellt einen Client ohne BLIZZARDS Vorlagen
            -- nach. Sanas eigene aus Rahmen/Knopf.xml ist immer da --
            -- sie fällt nicht weg, nur weil der Client älter ist.
            if welt.keineVorlagen and vorlage and vorlage:sub(1, 4) ~= "Sana" then
                error("Couldn't find inherited node '" .. tostring(vorlage) .. "'")
            end
            -- EINZELNE Vorlage abschalten. Der Fall "diese eine gibt es
            -- auf dem anderen Client nicht" ist der haeufigere, und mit
            -- keineVorlagen allein ist er nicht nachzustellen: dort
            -- fehlt ALLES, und dann wird immer die letzte Stufe der
            -- Rückfallkette genommen. Die Stufen DAZWISCHEN prüft
            -- erst diese Karte.
            if vorlage and type(welt.ohneVorlage) == "table"
                and welt.ohneVorlage[vorlage] then
                error("Couldn't find inherited node '" .. tostring(vorlage) .. "'")
            end
            if vorlage then
                local function Kinder(ziel, karte)
                    for teil, wert in pairs(karte) do
                        local teilArt = wert
                        local tiefer, ebene = nil, nil
                        if type(wert) == "table" then
                            teilArt, tiefer, ebene = wert.art, wert.kinder, wert.ebene
                        end
                        local k = Stube.Attrappe(teilArt)
                        k._eltern = ziel
                        -- Auch ein Vorlagenkind ist ein Kind: im Spiel
                        -- gibt GetChildren es mit heraus. Nur Rahmen,
                        -- keine Regionen -- eine Textur oder ein
                        -- FontString gehört zu GetRegions.
                        if teilArt ~= "Texture" and teilArt ~= "FontString"
                            and teilArt ~= "MaskTexture" then
                            Anhaengen(ziel, k)
                        end
                        -- Die Ebene aus der XML, wo sie dort steht. Ohne
                        -- sie liegt jedes Vorlagenkind auf nil, und eine
                        -- Prüfung "mein Griff liegt darüber" hätte
                        -- nichts, wogegen sie messen könnte.
                        if ebene ~= nil then k._ebene = ebene end
                        ziel[teil] = k
                        if type(tiefer) == "table" then Kinder(k, tiefer) end
                    end
                end
                Kinder(f, KINDER[vorlage] or {})
            end
            -- AUSDRUECKLICH GESCHUETZT ist, was aus einer Secure-Vorlage
            -- kommt (Begründung bei Stube.GESCHUETZT).
            -- AUCH UEBER EINE EIGENE XML-VORLAGE: Sanas Knöpfe entstehen
            -- aus "SanaKnopfVorlage", und die erbt von
            -- SecureUnitButtonTemplate (Rahmen/Knopf.xml). Gelesen aus
            -- der XML, nicht hier abgeschrieben.
            -- EINE LISTE VON VORLAGEN, durch Komma getrennt (0.168.32):
            -- jede zählt für sich. Bis dahin wurde die ganze
            -- Zeichenkette nachgeschlagen -- "SanaKnopfVorlage,
            -- PingableUnitFrameTemplate" wäre kein geschützter Knopf
            -- gewesen. Und die zwei Ping-Vorlagen gibt es nur mit
            -- welt.ping: eine unbekannte Vorlage wirft im Spiel.
            local sicher = false
            if type(vorlage) == "string" then
                for eine in vorlage:gmatch("[^,%s]+") do
                    if Stube.sichereVorlagen[eine] or eine:find("Secure", 1, true) then
                        sicher = true
                    end
                    if eine == "PingableUnitFrameTemplate" then
                        -- welt.pingVorlageFehlt: das Mixin ist da, die
                        -- Vorlage nicht.
                        if not welt.ping or welt.pingVorlageFehlt then
                            -- Gezählt: wer ohne das Mixin gar nicht
                            -- erst fragt, kommt hier nie an.
                            welt.pingAbgelehnt = (welt.pingAbgelehnt or 0) + 1
                            error("CreateFrame: unbekannte Vorlage " .. eine)
                        end
                        f._attribute["ping-receiver"] = true
                        f._pingbar = true
                    elseif eine == "UnitPingIconFrameTemplate" then
                        if not welt.ping then error("CreateFrame: unbekannte Vorlage " .. eine) end
                        f.SetGUIDMatch = function(self, fn) self.isMatch = fn end
                        f.IsGUIDMatch = function(self, guid)
                            return self.isMatch and self.isMatch(guid)
                        end
                    end
                end
            end
            if sicher then
                f._geschuetzt = true
                -- DIE WELT DES RAHMENS, nicht Stube.welt: ein Lauf mit
                -- zwei Welten (profil_dry 13e) hat nur EINE im Kampf,
                -- und Stube.welt ist die zuletzt geladene.
                f._welt = welt
                -- ... und wer ihn trägt, ist es still.
                Stube.StillSchuetzen(eltern, welt)
            end
            welt.rahmen = welt.rahmen or {}
            welt.rahmen[#welt.rahmen + 1] = f
            return f
        end,
        UIParent = (function()
            -- UIPARENT IST SO GROSS WIE DER BILDSCHIRM, und bis 0.20.1
            -- war es in der Attrappe 100 x 40 -- die Vorgabe jeder
            -- Attrappe. Damit lag alles, was an UIParent hängt,
            -- irgendwo in einem 100 x 40 großen Eck, und "passt der
            -- Anker der Vorschau noch ins Bild?" war nicht zu stellen:
            -- jeder Kasten ist größer als 100 x 40.
            --
            -- Die Zahlen werden NICHT frei gesetzt, sondern aus
            -- welt.schirm oder aus GetPhysicalScreenSize gerechnet:
            -- WoWs virtuelle Höhe ist 768, die Breite folgt dem
            -- Seitenverhaeltnis. Zwei unabhängige Zahlen liefen
            -- auseinander.
            local p = Stube.Attrappe("Frame", "UIParent")
            local b, h = 768, 768
            local eigen = welt.schirm
            if type(eigen) == "table" and type(eigen[1]) == "number"
                and type(eigen[2]) == "number" then
                b, h = eigen[1], eigen[2]
            else
                local pw, ph = 2560, 1440
                h = 768
                b = 768 * (pw / ph)
            end
            p._links, p._unten = 0, 0
            p._breite, p._hoehe = b, h
            return p
        end)(),
        -- Die Maße des Bildschirms in RAHMENEINHEITEN. Im Spiel sind
        -- das genau die Maße von UIParent -- darum hier auch, und aus
        -- derselben Tabelle gelesen statt zweimal gerechnet.
        GetScreenWidth = function() return u.UIParent:GetWidth() end,
        GetScreenHeight = function() return u.UIParent:GetHeight() end,
        -- welt.ohneSchirmmass: EIN CLIENT OHNE GetPhysicalScreenSize.
        -- Die Funktion steht in beiden Quellbaeumen
        -- (ScreenDocumentation.lua:19), aber Kern/Pixel.Faktor und
        -- Kern/Skala.Vorschlag rechnen beide damit -- und ein roher
        -- Aufruf einer Funktion, die es nicht gibt, bricht das Addon
        -- in der vierten geladenen Datei ab. Ohne diesen Schalter
        -- wäre der Rückfall auf keinem Lauf erreichbar, genau wie
        -- A.KannRunden() == false ohne welt.ohneMethode.
        GetPhysicalScreenSize = (not welt.ohneSchirmmass) and function()
            local eigen = welt.schirmPhysisch
            if type(eigen) == "table" then return eigen[1], eigen[2] end
            return 2560, 1440
        end or nil,
        GetCursorPosition = function()
            local z = welt.zeiger or {}
            return z[1] or 0, z[2] or 0
        end,
        InCombatLockdown = function() return welt.kampf and true or false end,
        -- RegisterUnitWatch STELLT DIE SICHTBARKEIT SOFORT, und eine
        -- Attrappe, die nur einen Merker setzt, gibt WENIGER her als
        -- das Spiel: "nur sichtbare Knöpfe auffrischen" wäre damit
        -- nicht zu prüfen, weil in der Stube jeder Knopf sichtbar
        -- bliebe.
        --
        -- BELEGT (Blizzard_RestrictedAddOnEnvironment/
        -- SecureStateDriver.lua, Forever-Baum):
        --   :38-44   RegisterUnitWatch -> Attribut "addwatch"
        --   :105-110 "addwatch" -> UpdateUnitWatch SOFORT
        --   :73-90   exists = UnitExists(unit) or UnitIsVisible(unit)
        --            -> Show() + statehidden = nil, sonst Hide() +
        --               statehidden = true
        --   :63/:117-139 danach alle 0,2 s nachgesehen
        --   :47-49   UnregisterUnitWatch nimmt den Rahmen NUR aus der
        --            Liste -- es versteckt ihn NICHT.
        -- Die Einheit kommt aus SecureButton_GetUnit
        -- (SecureTemplates.lua:201-212): das Attribut "unit", und nur
        -- wenn "unitsuffix" gesetzt ist, mit Suffix. Sana setzt
        -- niemals ein unitsuffix, darum hier das nackte Attribut.
        --
        -- Gefragt wird NUR UnitExists und nicht zusätzlich
        -- UnitIsVisible: ein zweites "oder" macht die Attrappe
        -- NACHSICHTIGER als nötig, und welt.vorhanden soll der eine
        -- Schalter bleiben. Die Richtung ist damit die sichere -- was
        -- hier versteckt ist, ist es im Spiel auch.
        -- DER FEHLERHANDLER DES CLIENTS (0.168.6). Kern/Kampf.Getrennt
        -- reicht einen abgefangenen Wurf hierher -- im Spiel landet er
        -- im Fehlerspeicher. In der Attrappe wird er gezählt und, wenn
        -- lauf.sh mitschreibt, in dieselbe Datei geschrieben wie ein
        -- angefasster Geheimwert: ein Wurf hinter der Fehlerschranke
        -- soll einen Lauf ROT machen, nicht leiser. Ein Lauf, der den
        -- Wurf selbst bestellt, setzt Stube.wurfErwartet.
        -- EventRegistry (0.168.12), so weit Kern/Verschieben.lua es
        -- braucht: RegisterCallback(ereignis, fn, besitzer) -- je
        -- Besitzer und Ereignis EIN Hörer, eine Zahl als Besitzer ist
        -- verboten (CallbackRegistry.lua:112-131) -- und TriggerEvent,
        -- das jeden Hörer für sich ruft (securecallfunction, ebd.:201):
        -- wirft einer, laufen die anderen weiter. welt.ohneRegistry:
        -- ein Client ohne.
        -- EditModeManagerFrame (0.168.13): nur die zwei Methoden, die
        -- Kern/Verschieben.lua anfasst. Gezählt wird, wie oft Sana die
        -- Auswahl des Spiels löst.
        EditModeManagerFrame = (not welt.ohneRegistry) and (function()
            -- Ein Rahmen (0.168.14: das Feld dockt daran an), rechts
            -- im Bild wie im Spiel; welt.managerLinks stellt ihn um.
            local m = Stube.Attrappe("Frame", "EditModeManagerFrame")
            -- 510 BREIT UND MITTIG (0.168.19; EditModeManager.xml:4-10)
            -- -- bis dahin 600 breit bei 1200, also rechts aus dem Bild
            -- hinaus, und "passt das Feld daneben?" war nicht zu
            -- stellen. welt.managerLinks: der Nutzer hat es verschoben.
            m._breite, m._hoehe = 510, 700
            m.GetLeft = function(self)
                return welt.managerLinks or (u.UIParent:GetWidth() - self._breite) / 2
            end
            m.GetRight = function(self) return self:GetLeft() + self._breite end
            m._skala = welt.managerSkala
            m._geloest = 0
            -- IM KAMPF AUS ADDON-CODE UNGESCHIRMT
            -- (EditModeManager.lua:766-772): das färbt Blizzards
            -- Elemente ein. Mitgeschrieben wie eine gesperrte Handlung.
            m.ClearSelectedSystem = function(self)
                self._geloest = self._geloest + 1
                if welt.kampf then
                    Stube.Verboten("ClearSelectedSystem im Kampf aus Addon-Code (Taint)")
                end
            end
            m.SelectSystem = function(self, system) self._gewaehlt = system end
            -- OEFFNEN, SCHLIESSEN UND DER SPERRZUSTAND (0.168.19), wie
            -- EditModeManager.lua:130-161: OnShow/OnHide melden
            -- "EditMode.Enter"/"EditMode.Exit" NUR ohne Sperre;
            -- CheckHideAndLockEditMode versteckt das Fenster, ohne den
            -- Modus zu beenden. Danach laufen die Haken (HookScript).
            m._gezeigt = false
            m.editModeActive = false
            local function Haken(self, k)
                local h = self._skripte[k .. "_haken"]
                if type(h) == "function" then h(self) end
            end
            m.Show = function(self)
                if self._gezeigt then return end
                self._gezeigt = true
                if self.editModeLockState == nil then
                    self.editModeActive = true
                    u.EventRegistry:TriggerEvent("EditMode.Enter")
                end
                self.editModeLockState = nil
                Haken(self, "OnShow")
            end
            m.Hide = function(self)
                if not self._gezeigt then return end
                self._gezeigt = false
                if self.editModeLockState == nil then
                    self.editModeActive = false
                    u.EventRegistry:TriggerEvent("EditMode.Exit")
                end
                Haken(self, "OnHide")
            end
            m.CheckHideAndLockEditMode = function(self, zustand)
                if self.editModeActive then
                    self:ClearSelectedSystem()
                    self.editModeLockState = zustand or "hideSelections"
                    self:Hide()
                end
            end
            m.ShowIfActive = function(self)
                if self.editModeActive then self:Show() return true end
                return false
            end
            return m
        end)() or nil,
        EventRegistry = (not welt.ohneRegistry) and {
            _hoerer = {},
            RegisterCallback = function(self, ereignis, fn, besitzer)
                if type(ereignis) ~= "string" then error("'event' requires string type") end
                if type(fn) ~= "function" then error("'func' requires function type") end
                if type(besitzer) == "number" then error("'owner' as number is reserved") end
                if besitzer == nil then besitzer = {} end
                self._hoerer[ereignis] = self._hoerer[ereignis] or {}
                self._hoerer[ereignis][besitzer] = fn
                return besitzer
            end,
            TriggerEvent = function(self, ereignis, ...)
                for besitzer, fn in pairs(self._hoerer[ereignis] or {}) do
                    local ok, wie = pcall(fn, besitzer, ...)
                    if not ok then
                        Stube.gemeldet = Stube.gemeldet or {}
                        Stube.gemeldet[#Stube.gemeldet + 1] = tostring(wie)
                    end
                end
            end,
        } or nil,
        geterrorhandler = function()
            return function(wie)
                Stube.gemeldet = Stube.gemeldet or {}
                Stube.gemeldet[#Stube.gemeldet + 1] = tostring(wie)
                if Stube.wurfErwartet then return end
                local ziel = os.getenv("SANA_GEHEIM_LOG")
                if ziel and ziel ~= "" then
                    local f = io.open(ziel, "a")
                    if f then
                        f:write("Fehlerschranke\t" .. tostring(arg and arg[0]) .. "\t"
                            .. tostring(wie):sub(1, 300) .. "\n")
                        f:close()
                    end
                end
            end
        end,
        RegisterUnitWatch = function(f)
            Stube.Schutz(f, "RegisterUnitWatch")
            f._wache = true
            local einheit = f:GetAttribute("unit")
            local da = false
            if type(einheit) == "string" and einheit ~= "" then
                da = u.UnitExists(einheit) and true or false
            end
            f._gezeigt = da
            f._statehidden = (not da) and true or nil
        end,
        UnregisterUnitWatch = function(f)
            Stube.Schutz(f, "UnregisterUnitWatch")
            f._wache = false
        end,
        GetNumGroupMembers = function() return welt.gruppe or 0 end,
        IsInRaid = function() return welt.schlachtzug and true or false end,
        UnitHealth = function() return welt.leben end,
        UnitHealthMax = function() return welt.lebenMax end,
        -- UnitName trägt SecretWhenUnitIdentityRestricted, genau wie
        -- UnitClassBase und UnitGUID -- die Marke steht an der
        -- FUNKTION. Bis 0.32.0 gab diese Zeile IMMER den Namen, und
        -- damit war der Riegel in Kern/Profil.Charakter() toter Code:
        -- kein Lauf konnte eine Welt herstellen, in der der eigene
        -- Name unlesbar ist. (Derselbe Fund wie bei UnitClassBase in
        -- 0.25.0 -- zweimal dieselbe Lücke, an zwei Funktionen.)
        -- ZWEI RUECKGABEN, seit 0.41.0. Das Spiel gibt sie immer:
        --
        --     Forever (Camelot):  name, NACHNAME
        --     Midnight (Mainline): name, REALM
        --
        -- Belegt an Blizzards eigenem Namensbauer, der genau diese
        -- zwei Werte nimmt (Blizzard_FrameXMLUtil/Camelot/NameUtil.lua
        -- :4-12 und die Mainline-Fassung daneben).
        --
        -- BIS 0.40.0 GAB DIESE ZEILE NUR EINEN WERT -- die Attrappe
        -- gab also WENIGER als das Spiel, und ein Addon, das den
        -- zweiten vergisst, war in keinem Lauf zu entlarven. Genau die
        -- Lücke, durch die der fehlende Nachname auf Forever
        -- unentdeckt blieb. (Derselbe Fund wie bei initializeFrame in
        -- 0.40.0, zwei Fassungen zuvor.)
        --
        -- welt.nameZweit trägt den zweiten Wert. WAS er bedeutet,
        -- entscheidet nicht die Attrappe, sondern welcher NameUtil
        -- gestellt ist -- genauso wie im Spiel.
        UnitName = function(einheit)
            if IdentGeheim(einheit) then
                -- Beide Werte geheim: im Spiel trägt die MARKE die
                -- Funktion, nicht der einzelne Rückgabewert.
                if welt.nameZweit then return "GEHEIM", "GEHEIM" end
                return "GEHEIM"
            end
            return welt.name, welt.nameZweit
        end,
        -- GetRealmName: kein Returns-Block mit Geheimmarke, aber auf
        -- einem frischen Client kann der Name leer sein. welt.reich
        -- macht zwei Charaktere auf verschiedenen Realms
        -- unterscheidbar -- ohne das wäre "Name - Realm" als
        -- Schlüssel nicht zu prüfen.
        GetRealmName = function() return welt.reich end,
        -- Nilable = false (UnitDocumentation.lua:614): das Spiel gibt
        -- IMMER einen Wahrheitswert, nie nil. Eine Attrappe, die nil
        -- gibt, gibt WENIGER als das Spiel -- und ein Aufrufer, der
        -- den Wert weiterreicht, landete damit in einem Zweig, den es
        -- im Spiel nicht gibt.
        UnitAffectingCombat = function() return welt.kampf and true or false end,
        -- EIN GEHEIMWERT IST HIER DIE ZEICHENKETTE "GEHEIM", und das
        -- ist die Grenze dieses Pruefgeruests: in Lua 5.1 lässt sich
        -- nicht erreichen, dass "not wert" oder "wert == nil" auf
        -- einer Zeichenkette WIRFT. Im Spiel tut es das, hier nie --
        -- ein nackter Wahrheitstest auf einem Geheimwert ist also
        -- nicht an seinem ERGEBNIS zu erkennen.
        --
        -- Darum ZAEHLT die Attrappe die Fragen. W.Lesbar ist die
        -- einzige Stelle in Sana, die issecretvalue ruft; wer den
        -- Riegel wegnimmt, fragt nicht mehr, und genau das ist
        -- messbar. Mitzählen ist keine zusaetzliche Faehigkeit -- der
        -- echte Aufruf geschieht genauso.
        issecretvalue = function(v)
            welt.geheimfragen = (welt.geheimfragen or 0) + 1
            -- GEHEIME ZAHL UND GEHEIMER WAHRHEITSWERT MIT RICHTIGEM TYP
            -- (0.168.22; Stube.GEHEIMZAHL, Stube.GEHEIMBOOL, nur mit
            -- geheimlua/lua5.1-geheim): type() nennt sie "number" und
            -- "boolean", und in Addon-Code WERFEN Vergleich, Rechnen
            -- und Wahrheitstest. Erst damit läuft ein Geheimwert
            -- hinter einem type(x) == "number" in den Vergleich.
            if Stube.GEHEIMZAHL ~= nil
                and (rawequal(v, Stube.GEHEIMZAHL) or rawequal(v, Stube.GEHEIMBOOL)) then
                return true
            end
            -- UND WELCHE Werte gefragt wurden, nicht nur wie viele:
            -- "der Markerindex ging durch W.Lesbar" und "irgendetwas
            -- ging durch W.Lesbar" sind zwei verschiedene Aussagen,
            -- und nur die erste ist die gemeinte.
            if type(v) == "string" then
                welt.gefragt = welt.gefragt or {}
                welt.gefragt[v] = (welt.gefragt[v] or 0) + 1
            end
            -- UND EINE GEHEIME **ZAHL** (0.55.1)
            --
            -- Bis dahin war ein Geheimwert hier immer eine
            -- ZEICHENKETTE. Damit war die häufigste Falle im echten
            -- Spiel NICHT nachzustellen: dort ist ein Geheimwert vom
            -- Typ "number", und ein type(x) == "number" lässt ihn
            -- durch. In dieser Stube fing dieselbe Zeile ihn ab --
            -- die Attrappe machte die Frage unstellbar und jede
            -- Prüfung darüber grün.
            --
            -- Gekostet hat das Oberflaeche/Designer.lua:1232: beim
            -- Ziehen eines Indikators wurde mit GetWidth() gerechnet,
            -- alle vier Maße kamen geheim, und kein Lauf hatte das
            -- je bemerkt.
            --
            -- welt.geheimzahlen ist eine Menge von Zahlen, die als
            -- geheim gelten. Sie WERFEN hier nicht (das kann Lua 5.1
            -- nicht nachstellen, siehe oben) -- gemessen wird, ob
            -- W.Lesbar gefragt wurde und ob der Aufrufer danach den
            -- Rückfall nimmt. Genau das ist die Behauptung.
            if type(v) == "number" and type(welt.geheimzahlen) == "table"
                and welt.geheimzahlen[v] then
                return true
            end
            -- UND EINE GEHEIME **TABELLE** (0.74.1), aus demselben
            -- Grund wie die Zahl: eine Aura aus C_UnitAuras ist eine
            -- Tabelle, und die Rückgabe darf geheim sein
            -- (SecretWhenUnitAuraRestricted). Mit "GEHEIM" fiele sie
            -- schon an type() == "table" durch -- ob W.Lesbar davor
            -- steht, wäre nicht zu messen. welt.geheimtabellen ist
            -- eine Menge von Tabellen, die als geheim gelten.
            if type(v) == "table" and type(welt.geheimtabellen) == "table"
                and welt.geheimtabellen[v] then
                return true
            end
            return v == "GEHEIM"
        end,
        -------------------------------------------------
        -- WAS DIE EINHEIT GERADE WIRKT (0.43.0)
        --
        -- UnitCastingInfo und UnitChannelInfo geben DIESELBEN zehn
        -- Werte; nur ihre Bedeutung an Platz 7 und 8 ist vertauscht:
        --
        --   1 name   2 text   3 symbol   4 anfang   5 ende
        --   6 istHandel   7 castID / notInterruptible (Kanal)
        --   8 notInterruptible (Wirken)   9 spellID  10 isEmpowered
        --
        -- "notInterruptible" KANN GEHEIM SEIN, und das ist der Grund,
        -- warum diese Attrappe es als "GEHEIM" liefern kann: im Vorgänger
        -- hat genau dieser Wert einen Lua-Fehler ausgelöst, 65 Mal in
        -- einer Sitzung ("attempt to perform boolean test on field '?'
        -- (a secret boolean value)"), und kein Lauf konnte ihn
        -- entlarven, solange die Attrappe nur lesbare Werte gab.
        -- Dieselbe Lücke wie bei UnitName vor 0.32.0.
        --
        -- welt.wirkt / welt.kanalisiert tragen die Liste, nil heißt
        -- "nichts läuft". Das Spiel gibt dann NICHTS zurück, nicht
        -- false -- darum kein Rückgabewert und nicht nil.
        UnitCastingInfo = function(einheit)
            local w = welt.wirkt
            if type(w) == "table" and w[einheit] then
                return unpack(w[einheit], 1, 10)
            end
            if type(w) == "table" and w.alle then
                return unpack(w.alle, 1, 10)
            end
            return
        end,
        UnitChannelInfo = function(einheit)
            local w = welt.kanalisiert
            if type(w) == "table" and w[einheit] then
                return unpack(w[einheit], 1, 10)
            end
            if type(w) == "table" and w.alle then
                return unpack(w.alle, 1, 10)
            end
            return
        end,
        -- DAS DAUER-OBJEKT, seit 12.0. Es trägt seine Richtung in
        -- sich und wird an SetTimerDuration weitergereicht, nie
        -- gelesen -- ausser GetRemainingDuration, das eine Zahl gibt.
        -- welt.keineDauer stellt einen Client ohne diese Funktionen
        -- nach; dann fällt der Balken auf die eigene Uhr zurück.
        UnitCastingDuration = welt.keineDauer and nil or function(einheit)
            local w = welt.wirkt
            if type(w) ~= "table" then return nil end
            if not (w[einheit] or w.alle) then return nil end
            return welt.dauerObjekt or Stube.Dauer(2.5)
        end,
        -- AUFGELADENE ZAUBER (0.168.33; UnitDocumentation.lua:1139-1190).
        -- welt.aufgeladen[einheit] = {Anteile ..., Haltezeit zuletzt};
        -- die Dauer ist ein EIGENES Objekt (welt.aufDauer), damit ein
        -- Lauf sieht, welches der Balken bekam. welt.ohneAufgeladen:
        -- ein Client ohne beide Funktionen. welt.anteileGeheim: die
        -- Anteile sind nicht zu rechnen.
        UnitEmpoweredChannelDuration = (not welt.ohneAufgeladen) and function(einheit, mitHalten)
            local w = welt.aufgeladen
            if type(w) ~= "table" or not w[einheit] then return end
            welt.aufMitHalten = mitHalten
            welt.aufDauer = welt.aufDauer or Stube.Dauer(3)
            return welt.aufDauer
        end or nil,
        UnitEmpoweredStagePercentages = (not welt.ohneAufgeladen) and function(einheit, mitHalten)
            local w = welt.aufgeladen
            if type(w) ~= "table" or not w[einheit] then return end
            local liste = {}
            for i, v in ipairs(w[einheit]) do
                liste[i] = welt.anteileGeheim and Stube.GEHEIMZAHL or v
            end
            return liste
        end or nil,
        UnitChannelDuration = welt.keineDauer and nil or function(einheit)
            local w = welt.kanalisiert
            if type(w) ~= "table" then return nil end
            if not (w[einheit] or w.alle) then return nil end
            return welt.dauerObjekt or Stube.Dauer(1.4)
        end,
        -- DIE UHR. Eine Zahl in Sekunden seit dem Start des Clients,
        -- nicht die Tageszeit. welt.zeit stellt sie, damit ein Lauf
        -- eine Uhr WEITERSTELLEN kann statt zu warten -- ohne das
        -- wäre "der Zauber ist abgelaufen" nicht zu prüfen.
        GetTime = function() return welt.zeit or 1000.0 end,
        -- DER HEILVORSCHAU-RECHNER (0.44.0). welt.ohneRechner stellt
        -- einen Client vor 12.0 nach -- dort gibt es WEDER die
        -- Erzeugerfunktion NOCH UnitGetDetailedHealPrediction, und
        -- genau das ist der Fall, in dem das Modul still bleiben muss.
        -- NICHT "welt.ohneRechner and nil or function()" -- das
        -- gibt IMMER die Funktion. Dieselbe Lua-Falle wie
        -- "x and false or y", nur mit nil, und sie ist hier beim
        -- ersten Versuch zugeschnappt: der Lauf meldete "der Rechner
        -- gilt als vorhanden -> true, erwartet false".
        -- welt.ohneRechner nimmt die beiden Felder weiter unten
        -- wieder weg -- und zwar ausdrücklich, nicht über
        -- "welt.ohneRechner and nil or f": DAS GIBT IMMER f.
        -- Dieselbe Lua-Falle wie "x and false or y", nur mit nil, und
        -- sie ist hier beim ersten Versuch zugeschnappt (der Lauf
        -- meldete "der Rechner gilt als vorhanden -> true, erwartet
        -- false").
        CreateUnitHealPredictionCalculator =
            function() return Stube.Rechner(welt) end,
        -- Fuellt den Rechner. Gibt NICHTS zurück (kein Returns-Block
        -- in UnitDocumentation.lua:1256-1267) -- eine Attrappe, die
        -- höflich true gäbe, liesse Code bestehen, der den
        -- Rückgabewert als Erfolgszeichen liest.
        --
        -- welt.vorschauWirft stellt den Fall nach, dass die Funktion
        -- auf dieser Einheit wirft.
        UnitGetDetailedHealPrediction =
            function(einheit, heiler, rechner)
                if welt.vorschauWirft then
                    error("UnitGetDetailedHealPrediction abgewiesen")
                end
                if type(rechner) ~= "table" then
                    error("Usage: UnitGetDetailedHealPrediction(unit,"
                        .. " healerUnit, calculator)")
                end
                rechner._gefuellt = (rechner._gefuellt or 0) + 1
                rechner._einheit = einheit
                rechner._heiler = heiler
            end,
        C_EventUtils = {IsEventValid = function(e)
            if welt.ungueltig and welt.ungueltig[e] then return false end
            return true
        end},
        C_AddOns = {GetAddOnMetadata = function() return "0.1.0" end},
        -------------------------------------------------
        -- Blizzards eigene Klickbindungen
        --
        -- GetProfileInfo gibt eine Liste ClickBindingInfo mit type,
        -- actionID, button, modifiers -- alle vier Nilable = false
        -- (ClickBindingsConstantsDocumentation.lua:32-40, in beiden
        -- Quellbäumen zeichengleich). welt.klickbindungen stellt sie,
        -- welt.ohneKlickbindungen nimmt C_ClickBindings ganz weg (ein
        -- Client, der das System nicht hat -- SecureUnitButton_OnClick
        -- hat für genau den Fall einen eigenen Zweig,
        -- SecureTemplates.lua:873-875).
        -------------------------------------------------
        C_ClickBindings = (not welt.ohneKlickbindungen) and {
            GetProfileInfo = function()
                return welt.klickbindungen or {}
            end,
        } or nil,
        -- MEHR KANN DIE ECHTE AUCH NICHT: das Format dieser
        -- Zeichenkette ist nirgends belegt (InputDocumentation.lua:63-76
        -- nennt nur Argument "number" und Rückgabe "string"). Die
        -- Attrappe gibt darum etwas Beliebiges, aber eine Zeichenkette
        -- -- und ein Addon, das damit VERGLEICHT, prüft sich damit
        -- selbst ins Knie, genau wie im Spiel.
        GetStringFromModifiers = (not welt.ohneModifizierer)
            and function(m) return "MOD" .. tostring(m) end or nil,
        -- CreateTextureMarkup: baut die |T...|t-Folge, mit der ein
        -- Bild MITTEN IN EINEN TEXT kommt. Belegt in BEIDEN Bäumen,
        -- zeichengleich und auf derselben Zeile
        -- (Blizzard_SharedXMLBase/TextureUtil.lua:263-277):
        --   |T<datei>:<höhe>:<breite>:<xv>:<yv>:<dbreite>:<dhoehe>
        --    :<l>:<r>:<o>:<u>|t
        -- HÖHE VOR BREITE -- das ist keine Verwechslung, so steht es
        -- dort. Die Attrappe baut dieselbe Folge und nicht etwa eine
        -- bequeme Kurzform: eine Behauptung über die gebaute
        -- Zeichenkette soll die ECHTE Gestalt treffen.
        CreateTextureMarkup = (not welt.ohneMarkup) and
            function(datei, dbreite, dhoehe, breite, hoehe, l, r, o, u, xv, yv)
                return ("|T%s:%d:%d:%d:%d:%d:%d:%d:%d:%d:%d|t"):format(
                    tostring(datei), hoehe, breite, xv or 0, yv or 0,
                    dbreite, dhoehe, l * dbreite, r * dbreite,
                    o * dhoehe, u * dhoehe)
            end or nil,
        -- "NONE", wenn nichts gesetzt ist -- so vergleicht Blizzard
        -- selbst (Blizzard_ClickBindingUI.lua:395/415,
        -- Blizzard_SettingsDefinitions_Frame/Combat.lua:69).
        GetModifiedClick = function(name)
            local t = welt.modifizierterKlick or {}
            return t[name] or "NONE"
        end,
        -------------------------------------------------
        -- C_Spell
        --
        -- GetSpellInfo ist MayReturnNothing (SpellDocumentation.lua:399)
        -- und gibt EINE Tabelle SpellInfo, nicht mehrere Werte. FÜR
        -- EINE UNBEKANNTE KENNUNG GIBT SIE WIRKLICH NICHTS -- eine
        -- Attrappe, die hier höflich eine Tabelle gäbe, hätte die
        -- einzige Existenzprüfung weggenommen, die es für eine
        -- Zauberkennung gibt.
        --
        -- GetOverrideSpell gibt laut Doku die HINEINGEGEBENE Kennung
        -- zurück, wenn es keine Ersetzung gibt (:189-203) -- nicht nil.
        -------------------------------------------------
        C_Spell = (not welt.ohneSpell) and {
            GetSpellInfo = function(kennung)
                local z = welt.zauber or {}
                local name = z[kennung]
                if type(name) ~= "string" then return end
                return {name = name, iconID = 1, originalIconID = 1,
                        castTime = 1500, minRange = 0, maxRange = 40,
                        spellID = kennung}
            end,
            GetOverrideSpell = function(kennung)
                local e = welt.ersatz or {}
                return e[kennung] or kennung
            end,
            -------------------------------------------------
            -- GetSpellSubtext(spellIdentifier) -> subtext
            --
            -- SpellDocumentation.lua:561-575 (forever), :537-551
            -- (retail), zeichengleich:
            --   MayReturnNothing = true
            --   Documentation = "Returns nil if spell is not found"
            --   subtext  string, Nilable = false, "May be empty if
            --     spell's data isn't loaded yet"
            --
            -- ALSO DREI ANTWORTEN UND NICHT ZWEI: ein Untertitel,
            -- eine LEERE Zeichenkette (Daten noch nicht geladen) und
            -- GAR NICHTS (die Kennung gibt es nicht). Eine Attrappe,
            -- die statt des dritten Falls höflich "" gäbe, nahme
            -- der Prüfung den Unterschied zwischen "kein Rang" und
            -- "kein Zauber" weg.
            --
            -- welt.untertitel = {[2060] = "Rang 7"}
            -- welt.ohneSubtext = true nimmt genau diese Funktion weg
            -- -- ein Client, der C_Spell hat, aber keine Untertitel.
            GetSpellSubtext = (not welt.ohneSubtext) and function(kennung)
                local z = welt.zauber or {}
                if type(z[kennung]) ~= "string" then return end
                local u = welt.untertitel or {}
                return u[kennung] or ""
            end or nil,
            -- IsSpellHelpful ist KEIN MayReturnNothing, und isHelpful
            -- trägt Nilable = false (SpellDocumentation.lua:899-913,
            -- in beiden Quellbäumen zeichengleich). Es gibt also
            -- IMMER einen Wahrheitswert zurück -- hier darum nie nil,
            -- sondern false. Eine Attrappe, die nichts gäbe, prüfte
            -- einen Rückfall, den es im Spiel nicht gibt.
            --
            -- welt.ohneHelpful nimmt genau diese eine Funktion weg
            -- (welt.ohneMethode greift nur auf Attrappen-Objekten,
            -- nicht auf einer Tabelle wie C_Spell).
            IsSpellHelpful = (not welt.ohneHelpful) and function(kennung)
                local f = welt.freundlich or {}
                return f[kennung] and true or false
            end or nil,
            -- IsSpellHarmful (0.168.1), SpellDocumentation.lua gleich
            -- davor. Was nicht freundlich ist, ist hier SCHÄDLICH --
            -- ausser welt.weder[kennung]: gemessen im Spiel gibt es
            -- Zauber, für die BEIDE Fragen false sind (Magiebannung,
            -- 527). welt.schaedlichGeheim macht die Antwort unlesbar,
            -- welt.ohneHarmful nimmt die Funktion weg.
            IsSpellHarmful = (not welt.ohneHarmful) and function(kennung)
                if welt.schaedlichGeheim then return "GEHEIM" end
                if (welt.weder or {})[kennung] then return false end
                return not ((welt.freundlich or {})[kennung])
            end or nil,
            -------------------------------------------------
            -- SpellHasRange(spellIdentifier) -> hasRange
            --
            -- SpellDocumentation.lua:1017-1031 (forever), :960-974
            -- (retail), zeichengleich:
            --   SecretArguments = "AllowedWhenTainted"
            --   hasRange  bool, Nilable = false
            --   "Returns true if the spell has a min and/or max range
            --    greater than 0"
            --
            -- Nilable = false: es kommt IMMER ein Wahrheitswert, nie
            -- nichts. Darum hier false und nicht nil -- eine Attrappe,
            -- die nichts gäbe, prüft einen Zweig, den es im Spiel
            -- nicht gibt.
            --
            -- welt.zauberHatReichweite = {[2061] = true}. Was nicht
            -- darin steht, HAT KEINE REICHWEITE -- und das ist mit
            -- Absicht die unbequeme Vorgabe: eine Attrappe, die
            -- pauschal true gäbe, liesse die Prüfung "wird
            -- SpellHasRange überhaupt gefragt" immer grün werden.
            SpellHasRange = (not welt.ohneSpellHasRange) and function(kennung)
                local t = welt.zauberHatReichweite or {}
                return t[kennung] and true or false
            end or nil,
            -------------------------------------------------
            -- IsSpellInRange(spellIdentifier, optionalTarget) -> inRange
            --
            -- SpellDocumentation.lua:931-948 (forever), :879-896
            -- (retail), zeichengleich:
            --   SecretArguments = "AllowedWhenTainted"
            --   KEIN SecretReturns, KEIN IsProtectedFunction
            --   inRange  bool, Nilable = true -- "May be nil if the
            --     range check was invalid, ie due to unknown/invalid
            --     spell, missing/invalid target, etc"
            --
            -- DREI ZUSTAENDE, und alle drei sind hier erreichbar --
            -- genau darum geht es in diesem Modul:
            --   welt.inReichweite = {["raid1"] = true, ["raid2"] = false}
            --   raid3 steht nicht darin -> NICHTS (der nil-Fall)
            -- Die Abwesenheit ist der nil-Fall und nicht etwa false:
            -- so antwortet das Spiel auf eine Einheit, die es nicht
            -- gibt, und auf einen Zauber, den es nicht kennt. Fehlt die
            -- Tabelle ganz, antwortet die Attrappe auf nichts -- ein
            -- Lauf, der sie nicht stellt, blendet also nie ab.
            --
            -- welt.reichweiteGeheim: der Rückgabewert ist geheim,
            -- obwohl die Doku kein SecretReturns trägt. Das ist kein
            -- erfundener Fall -- der eigene Vorgänger hat gemessen,
            -- dass UnitIsUnit auf Midnight geheim wurde, ohne dass es
            -- irgendwo stand. Ohne diesen Schalter wäre der
            -- W.Lesbar-Riegel in Module/Reichweite toter Code.
            --
            -- 0.26.0: DER BEZEICHNER IST NAME ODER KENNUNG
            -- (SpellIdentifier), und genau darauf kommt es jetzt an --
            -- eine Kennung, die ein Heldentalent ersetzt hat, löst
            -- nicht mehr auf. Darum darf ein Eintrag in
            -- welt.inReichweite entweder
            --   * ein Wahrheitswert sein (gilt für jeden Bezeichner), oder
            --   * eine TABELLE, nach Bezeichner geschluesselt:
            --         welt.inReichweite = {
            --             ["party2"] = {["Blitzheilung"] = false},
            --         }
            --     Was darin nicht steht, gibt NICHTS zurück.
            -- Nur mit der zweiten Form ist die scharfe Frage zu
            -- stellen: "wird der NAME gemessen und nicht die Kennung?"
            -- Mit einem blossen Wahrheitswert je Einheit wären beide
            -- Wege gleich grün -- das war die Lücke von 0.25.0.
            IsSpellInRange = (not welt.ohneSpellInRange) and function(bezeichner, ziel)
                if welt.reichweiteGeheim then return "GEHEIM" end
                welt.reichweiteGefragt = welt.reichweiteGefragt or {}
                welt.reichweiteGefragt[#welt.reichweiteGefragt + 1] =
                    {bezeichner, ziel}
                local t = welt.inReichweite
                if type(t) ~= "table" then return end
                local w = t[ziel]
                if type(w) == "table" then w = w[bezeichner] end
                if w == nil then return end
                return w and true or false
            end or nil,
            -- GetSpellName(spellIdentifier) -> name
            --
            -- SpellDocumentation.lua:501 forever / :477 retail,
            -- zeichengleich: MayReturnNothing, SecretArguments =
            -- "AllowedWhenTainted", Documentation "Returns nil if
            -- spell is not found", name cstring Nilable = false.
            --
            -- Es gibt WIRKLICH NICHTS für eine Kennung, die nicht in
            -- welt.zauberName steht -- direkt nach dem Anmelden ist
            -- der Zaubersatz noch nicht geladen, und genau diesen
            -- Zustand holt der Takt des Moduls nach.
            -- welt.namenSpaeter = <n> lässt die ersten n Abfragen
            -- leer ausgehen; so ist das Nachholen messbar.
            GetSpellName = (not welt.ohneSpellName) and function(bezeichner)
                if welt.namenSpaeter and welt.namenSpaeter > 0 then
                    welt.namenSpaeter = welt.namenSpaeter - 1
                    return
                end
                local t = welt.zauberName or {}
                local n = t[bezeichner]
                if type(n) ~= "string" then return end
                return n
            end or nil,
            -- GetSpellTexture(spellIdentifier) -> iconID, originalIconID
            --
            -- SpellDocumentation.lua:578 forever: MayReturnNothing,
            -- "Returns nothing if spell is not found". Hier: gefunden
            -- ist, was in welt.zauberName steht; das Bild ist eine
            -- Zahl, die die Kennung wiedererkennen lässt.
            GetSpellTexture = function(bezeichner)
                local t = welt.zauberName or {}
                if type(bezeichner) ~= "number" or t[bezeichner] == nil then return end
                return 900000 + bezeichner, 900000 + bezeichner
            end,
        } or nil,
        -------------------------------------------------
        -- C_SpellBook
        --
        -- welt.zauberbuch stellt das Buch:
        --
        --   welt.zauberbuch = {
        --     {name = "Allgemein", einträge = {
        --        {kennung = 61295, ersetzt = 77472, name = "Flutwelle"},
        --        {kennung = 1126, name = "Wildtier", passiv = true},
        --        {kennung = 999, name = "Fächer", art = 4},  -- Flyout
        --        {lücke = true},            -- Platz ohne Rückgabe
        --     }},
        --     {name = "Wiederherstellung", offSpecID = 262, einträge = {...}},
        --     {name = "Versteckt", shouldHide = true, einträge = {...}},
        --   }
        --
        -- Je Eintrag: kennung -> actionID, ersetzt -> spellID (wenn
        -- gesetzt, sonst == actionID), name, art -> itemType (Vorgabe
        -- Spell = 1), passiv -> isPassive, fremd -> isOffSpec.
        -- welt.zauberbuchLuecke = <gruppenindex> lässt GENAU DIESE
        -- Gruppe nichts zurückgeben, obwohl sie gezählt wird.
        --
        -- DIE PLÄTZE SIND FORTLAUFEND ÜBER ALLE GRUPPEN, auch über
        -- versteckte und über fremde Spezialisierungen -- so steht es
        -- in der Doku (itemIndexOffset + 1 ist der erste Platz dieser
        -- Gruppe). Würde die Attrappe die übersprungenen Gruppen aus
        -- der Nummerierung herauslassen, wäre nicht zu sehen, dass der
        -- Code die Plätze einer versteckten Gruppe wirklich meidet:
        -- ein Lauf über 1..alle fände sie sonst gar nicht erst.
        --
        -- GetSpellBookSkillLineInfo und GetSpellBookItemInfo sind
        -- MayReturnNothing (SpellBookDocumentation.lua:486-500 und
        -- :290-305) -- für einen Index bzw. Platz, den es nicht gibt,
        -- geben sie darum WIRKLICH NICHTS. GetNumSpellBookSkillLines
        -- ist es NICHT (:137-144, Nilable = false) und gibt darum
        -- immer eine Zahl, auch 0.
        -------------------------------------------------
        -- welt.ohneBuchteil = "GetSpellBookItemInfo" nimmt GENAU EINE
        -- der drei Funktionen weg -- ein Client, der C_SpellBook hat,
        -- aber nicht ganz. Ohne diesen Weg wäre nicht zu prüfen, dass
        -- Kern/Faehigkeiten nach ALLEN DREI fragt: die Attrappe hätte
        -- immer alle oder keine, und eine Frage nach zweien wäre
        -- genauso grün.
        C_SpellBook = (not welt.ohneSpellBook) and {
            -------------------------------------------------
            -- IsSpellKnown(spellID, isPetSpell) -> isKnown
            --
            -- SpellBookDocumentation.lua:738-753 (forever), :684-699
            -- (retail), Namespace C_SpellBook in Zeile 5 beider
            -- Dateien:
            --   spellID      number, Nilable = false
            --   isPetSpell   bool,   Nilable = false, Default = false
            --   isKnown      bool,   Nilable = false
            --   KEIN SecretReturns, KEIN SecretArguments
            --
            -- Nilable = false auch hier: immer ein Wahrheitswert.
            --
            -- welt.zauberBekannt = {[2061] = true}. Was nicht darin
            -- steht, ist NICHT bekannt -- ein Charakter kennt die
            -- allermeisten Zauber nicht, und eine Attrappe, die
            -- pauschal true gäbe, hätte den häufigsten Fall
            -- (Klasse ohne diesen Heilzauber) unerreichbar gemacht.
            --
            -- welt.ohneSpellKnown nimmt GENAU DIESE Funktion weg --
            -- ein Client, der C_SpellBook hat, aber nicht ganz; den
            -- Weg gab es hier schon für die drei Buchfunktionen
            -- (welt.ohneBuchteil), und er hat dort einen echten Fehler
            -- gefunden.
            --
            -- 0.26.0: DER VORRAT WIRD AUSGEWERTET. Die Doku nennt
            -- spellBank Nilable = false mit Default = "Player"; ein
            -- Default in der Doku ist eine Angabe über den Client,
            -- und ein Aufrufer, der den Vorrat weglaesst, soll das hier
            -- merken. Enum.SpellBookSpellBank.Player ist 0.
            IsSpellKnown = (not welt.ohneSpellKnown) and function(kennung, bank)
                if bank ~= 0 then return false end
                local t = welt.zauberBekannt or {}
                return t[kennung] and true or false
            end or nil,
            -------------------------------------------------
            -- IsSpellInSpellBook(spellID, spellBank, includeOverrides)
            --
            -- SpellBookDocumentation.lua, in beiden Baeumen
            -- zeichengleich: SecretArguments = "AllowedWhenUntainted",
            -- isInSpellBook bool Nilable = false. Die Doku sagt
            -- ausdrücklich, dass sie eine ANDERE Frage stellt als
            -- IsSpellKnown: "can also return true for spells that
            -- aren't known, such as override spells granted by an aura
            -- linked to class talents".
            --
            -- DARUM ZWEI TABELLEN UND NICHT EINE:
            --   welt.zauberBekannt   -> IsSpellKnown
            --   welt.zauberImBuch    -> IsSpellInSpellBook (nur mit
            --                           includeOverrides)
            -- Nur so ist der Fall herstellbar, an dem 0.25.0
            -- gescheitert ist: ein Zauber, den ein Heldentalent
            -- ersetzt -- im Buch, aber nicht "bekannt". Eine Attrappe
            -- mit einer Tabelle für beides hätte den Umbau nicht
            -- messbar gemacht.
            --
            -- includeOverrides = false gibt hier NICHTS her: dann
            -- fragt der Aufrufer nach dem unersetzten Zauber, und das
            -- ist genau die Frage, die 0.25.0 gestellt hat.
            IsSpellInSpellBook = (not welt.ohneImBuch)
                and function(kennung, bank, mitErsatz)
                if bank ~= 0 then return false end
                if not mitErsatz then return false end
                local t = welt.zauberImBuch or {}
                return t[kennung] and true or false
            end or nil,
            GetNumSpellBookSkillLines = function()
                return #(welt.zauberbuch or {})
            end,
            GetSpellBookSkillLineInfo = function(index)
                local b = welt.zauberbuch or {}
                if type(index) ~= "number" then return end
                local g = b[index]
                if type(g) ~= "table" then return end
                if welt.zauberbuchLuecke == index then return end
                local versatz = 0
                for i = 1, index - 1 do
                    versatz = versatz + #((b[i] or {}).eintraege or {})
                end
                return {
                    name = g.name or "",
                    iconID = 1,
                    itemIndexOffset = versatz,
                    numSpellBookItems = #(g.eintraege or {}),
                    isGuild = g.isGuild and true or false,
                    shouldHide = g.shouldHide and true or false,
                    specID = g.specID,
                    offSpecID = g.offSpecID,
                }
            end,
            GetSpellBookItemInfo = function(platz, bank)
                -- Enum.SpellBookSpellBank.Player ist 0. Ein anderer
                -- Vorrat (Pet = 1) gibt hier nichts -- dieser Spieler
                -- hat kein Begleiterbuch, und das ist eine Antwort,
                -- die das Spiel auch gibt.
                if bank ~= 0 then return end
                if type(platz) ~= "number" then return end
                local b, lauf = welt.zauberbuch or {}, 0
                for gi, g in ipairs(b) do
                    for _, e in ipairs(g.eintraege or {}) do
                        lauf = lauf + 1
                        if lauf == platz then
                            if e.luecke then return end
                            return {
                                actionID = e.kennung,
                                -- "Will be the overriding spellID if
                                -- spell is overriden, otherwise will
                                -- match actionID" -- und darum hier
                                -- ABSICHTLICH verschieden, wo ersetzt
                                -- gesetzt ist: nur so ist zu sehen,
                                -- welche der beiden gespeichert wird.
                                spellID = e.ersetzt or e.kennung,
                                itemType = e.art or 1,
                                name = e.name or "",
                                -- subName: der Untertitel, auf einem
                                -- Client mit Raengen der Rang. Er
                                -- kann LEER sein, solange die
                                -- Zauberdaten nicht geladen sind
                                -- (SpellBookDocumentation.lua:1020,
                                -- "May be empty ... Listen for
                                -- SPELL_TEXT_UPDATE"), und genau
                                -- diese Lage stellt die Attrappe
                                -- her: e.rang gesetzt heißt "steht
                                -- im Buch", weggelassen heißt
                                -- "muss nachgefragt werden" --
                                -- welt.untertitel antwortet dann.
                                -- Ohne beide Fälle wäre der
                                -- Rückfall in Z.Zauberliste in
                                -- keinem Lauf erreichbar.
                                subName = e.rang or "",
                                -- JE EINTRAG EIN EIGENES SYMBOL. Eine
                                -- feste 1 für alle wäre eine Attrappe,
                                -- die weniger hergibt als das Spiel:
                                -- "jeder Eintrag trägt SEIN Symbol"
                                -- wäre dann auch grün, wenn der Code
                                -- überall dasselbe nähme.
                                iconID = e.symbol or 1,
                                isPassive = e.passiv and true or false,
                                isOffSpec = e.fremd and true or false,
                                skillLineIndex = gi,
                            }
                        end
                    end
                end
                return
            end,
        } or nil,
        C_SpecializationInfo = {GetSpecialization = function() return 1 end},
        GetRuneCooldown = function() return 0, 10, true end,
        -- UIFrameFadeIn/Out GIBT ES WEITER, aber Sana ruft sie nicht
        -- mehr: UIFrameFade ruft frame:Show()
        -- (Blizzard_SharedXMLBase/FrameUtil.lua:361, beide Baeume
        -- byteidentisch), und das ist auf einem geschützten Knopf im
        -- Kampf verboten. DIE ATTRAPPE STELLT DAS SHOW JETZT NACH --
        -- sonst wäre nicht zu messen, dass Sana diesen Weg meidet.
        UIFrameFadeIn = function(f, _, _, ziel)
            welt.fadeGerufen = (welt.fadeGerufen or 0) + 1  -- in Umgebung: welt gilt
            f._alpha = ziel
            if type(f.Show) == "function" then f:Show() end
        end,
        UIFrameFadeOut = function(f, _, _, ziel)
            welt.fadeGerufen = (welt.fadeGerufen or 0) + 1
            f._alpha = ziel
            if type(f.Show) == "function" then f:Show() end
        end,
        SLASH_SANA1 = nil,
        SlashCmdList = {},
        PixelUtil = nil,   -- Rückfall in Pixel.lua prüfen

        -- ----------------------------------------------------------
        -- Ab hier, was 0.4.0 dazugebracht hat. Die Formen sind nach
        -- Blizzards eigener Doku gebaut, nicht geraten -- eine falsch
        -- geformte Attrappe lässt Prüfungen bestehen, die im Spiel
        -- durchfallen.
        -- ----------------------------------------------------------
        next = next,
        strsplit = function(trenner, text, grenze)
            local teile = {}
            local muster = "([^" .. trenner .. "]*)"
            for stueck in text:gmatch(muster) do
                if grenze and #teile == grenze - 1 then
                    teile[#teile + 1] = text:sub(#table.concat(teile, trenner) + 2)
                    break
                end
                teile[#teile + 1] = stueck
            end
            return unpack(teile)
        end,
        format = string.format,
        hooksecurefunc = function(ziel, name, nach)
            if type(ziel) == "string" then nach = name; name = ziel; ziel = u end
            local vorher = ziel[name]
            ziel[name] = function(...)
                if vorher then vorher(...) end
                nach(...)
            end
        end,
        -- welt.ohneFarbe stellt einen Client ohne CreateColor her. Das
        -- braucht der Rückfall der Glanzkante: SetGradient nimmt
        -- ColorMixin-OBJEKTE, und ohne CreateColor gibt es keine.
        CreateColor = (not welt.ohneFarbe) and function(r, g, b, a)
            return {r = r, g = g, b = b, a = a,
                GetRGB = function(s) return s.r, s.g, s.b end,
                GetRGBA = function(s) return s.r, s.g, s.b, s.a end}
        end or nil,

        Enum = {
            StatusBarInterpolation = {Immediate = 0, ExponentialEaseOut = 1},
            -- UnitHealPredictionCalculatorSharedDocumentation.lua.
            -- Die ZAHLEN stehen hier, damit eine Behauptung gegen
            -- MissingHealth etwas misst und nicht gegen sich selbst.
            UnitIncomingHealClampMode = {MissingHealth = 0,
                MaximumHealth = 1},
            UnitDamageAbsorbClampMode = {MissingHealth = 0,
                MissingHealthWithoutIncomingHeals = 1, MaximumHealth = 2},
            UnitHealAbsorbClampMode = {CurrentHealth = 0,
                MaximumHealth = 1},
            UnitHealAbsorbMode = {ReducedByIncomingHeals = 0, Total = 1},
            UnitMaximumHealthMode = {Default = 0, WithAbsorbs = 1},
            UITextureSliceMode = {Stretched = 0, Tiled = 1},
            StatusBarTimerDirection = {ElapsedTime = 0, RemainingTime = 1},
            -- NACHGELESEN, und die Attrappe hatte es VERTAUSCHT:
            -- LuaCurveObjectConstantsDocumentation.lua:13-16 sagt
            -- Linear = 0, Step = 1, Cosine = 2, Cubic = 3. Eine
            -- Behauptung, die gegen u.Enum.LuaCurveType.Step misst,
            -- merkt den Unterschied nicht -- eine, die gegen die
            -- ZAHL misst, prüft das Falsche.
            LuaCurveType = {Linear = 0, Step = 1, Cosine = 2, Cubic = 3},
            -- ClickBindingsConstantsDocumentation.lua:18-30, in beiden
            -- Quellbäumen zeichengleich.
            ClickBindingType = {None = 0, Spell = 1, Macro = 2,
                Interaction = 3, PetAction = 4},
            ClickBindingInteraction = {Target = 1, OpenContextMenu = 2},
            -- SpellBookConstantsDocumentation.lua:6-44, in beiden
            -- Quellbäumen zeichengleich.
            SpellBookItemType = {None = 0, Spell = 1, FutureSpell = 2,
                PetAction = 3, Flyout = 4},
            SpellBookSpellBank = {Player = 0, Pet = 1},
            -- warcraft.wiki.gg, API:C_EncodingUtil.CompressString:
            -- Methode 0 Deflate (roh, RFC 1951), 1 Zlib, 2 Gzip --
            -- Stufe 0 Default, 1 OptimizeForSpeed, 2 OptimizeForSize.
            -- Die ZAHLEN stehen hier, damit eine Behauptung gegen
            -- u.Enum.CompressionLevel.OptimizeForSize etwas misst und
            -- nicht gegen sich selbst.
            CompressionMethod = (not welt.ohneKompressionEnum)
                and {Deflate = 0, Zlib = 1, Gzip = 2} or nil,
            CompressionLevel = (not welt.ohneKompressionEnum)
                and {Default = 0, OptimizeForSpeed = 1,
                     OptimizeForSize = 2} or nil,
            SpellBookSkillLineIndex = {General = 1, Class = 2,
                MainSpec = 3, OffSpecStart = 4},
            SecrecyLevel = {NeverSecret = 0, AlwaysSecret = 1, ContextuallySecret = 2},
            AddOnRestrictionType = {Combat = 0, Encounter = 1, ChallengeMode = 2,
                PvPMatch = 3, Map = 4, Chat = 5},
            AddOnRestrictionState = {Inactive = 0, Activating = 1, Active = 2},
            ForbiddenAspect = {UntrustedScriptExecution = 1,
                UntrustedLayoutScriptExecution = 2, AlwaysPropagateInput = 4,
                ScriptedInput = 8, QueryFocus = 16, SetTexture = 0x800},
            SecretAspect = {Hierarchy = 1, BarValue = 2, VertexColor = 4,
                Alpha = 8, Text = 16, TexCoords = 32, Rotation = 64, Scale = 128},
            PowerType = {Mana = 0, Rage = 1, Focus = 2, Energy = 3, ComboPoints = 4,
                Runes = 5, RunicPower = 6, SoulShards = 7, LunarPower = 8,
                HolyPower = 9, Alternate = 10, Maelstrom = 11, Chi = 12,
                Insanity = 13, ArcaneCharges = 16, Fury = 17, Pain = 18, Essence = 19},
            CustomAuraButtonDispelTypeTextureStyle = {Border = 0, BorderWithIcon = 1,
                Icon = 2, PreserveAsset = 3, CustomAsset = 4},
            DurationTextBindingProperty = {RemainingDuration = 0, RemainingPercent = 1,
                ElapsedDuration = 2, ElapsedPercent = 3, TotalDuration = 4,
                StartTime = 5, EndTime = 6},
        },

        C_Texture = {
            -- nil für einen Namen, den dieser Client nicht hat --
            -- genau das tut das Spiel, und genau darauf baut der
            -- Rückfall in Oberflaeche/Fenster.lua.
            GetAtlasInfo = function(name)
                if welt.keinAtlas then return nil end
                if type(welt.ohneAtlas) == "table" and welt.ohneAtlas[name] then
                    return nil
                end
                local a = type(name) == "string" and ATLANTEN[name] or nil
                if not a then return nil end
                -- tilesHorizontally und tilesVertically tragen in der
                -- Doku Nilable = false, kommen also IMMER mit --
                -- darum hier nie nil, sondern false.
                -- sliceData ist Nilable = true.
                return {file = 998877, filename = "interface/optionsframe",
                        width = a.width, height = a.height,
                        leftTexCoord = 0, rightTexCoord = 1,
                        topTexCoord = 0, bottomTexCoord = 1,
                        tilesHorizontally = a.tilesHorizontally and true or false,
                        tilesVertically = a.tilesVertically and true or false,
                        sliceData = a.sliceData}
            end,
        },

        -- C_UnitAuras.GetAuraDataByIndex(unit, index, filter): die
        -- Auren stehen in welt.buffs[einheit] als Liste von
        -- {spellId = , duration = }. Im Kampf sind die Felder geheim --
        -- nachgestellt mit der Marke "GEHEIM", die W.Lesbar kennt.
        C_UnitAuras = {
            GetAuraDataByIndex = function(einheit, i, filter)
                welt.aurenGelesen = (welt.aurenGelesen or 0) + 1
                local liste = welt.buffs and welt.buffs[einheit]
                local a = type(liste) == "table" and liste[i] or nil
                if not a then return nil end
                if welt.kampf then
                    return {spellId = "GEHEIM", duration = "GEHEIM", name = "GEHEIM"}
                end
                return {spellId = a.spellId, duration = a.duration, name = a.name}
            end,
            -- PRIVATE AUREN (0.168.27; UnitAuraDocumentation.lua:40-53,
            -- UnitConstantsDocumentation.lua:6-21 und :32-41). Die
            -- Anker stehen in welt.privatAnker[id] = args. Geprüft
            -- wird, was die Dokumentation als nicht-nil ausweist.
            -- welt.ohnePrivat: ein Client ohne die Schnittstelle.
            -- welt.privatAblehnen: der Client gibt nil (anchorID ist
            -- Nilable).
            AddPrivateAuraAnchor = (not welt.ohnePrivat) and function(args)
                Stube.Streng(type(args) == "table", "AddPrivateAuraAnchor: keine Tabelle")
                Stube.Streng(type(args.unitToken) == "string" and args.unitToken ~= "",
                    "AddPrivateAuraAnchor: unitToken ist kein Text")
                Stube.Streng(Stube.IstZahl(args.auraIndex) and args.auraIndex >= 1,
                    "AddPrivateAuraAnchor: auraIndex ist keine Zahl ab 1")
                Stube.Streng(type(args.parent) == "table" and type(args.parent.SetAllPoints) == "function"
                    and type(args.parent.CreateTexture) == "function",
                    "AddPrivateAuraAnchor: parent ist kein Frame")
                local i = args.iconInfo
                if i ~= nil then
                    Stube.Streng(type(i) == "table" and Stube.IstZahl(i.iconWidth)
                        and Stube.IstZahl(i.iconHeight) and i.iconWidth > 0 and i.iconHeight > 0,
                        "AddPrivateAuraAnchor: iconInfo ohne Breite und Höhe")
                    local b = i.iconAnchor
                    Stube.Streng(type(b) == "table" and type(b.point) == "string"
                        and type(b.relativeTo) == "table" and type(b.relativePoint) == "string"
                        and Stube.IstZahl(b.offsetX) and Stube.IstZahl(b.offsetY),
                        "AddPrivateAuraAnchor: iconAnchor unvollständig")
                end
                welt.privatGefragt = (welt.privatGefragt or 0) + 1
                if welt.privatAblehnen then return nil end
                welt.privatAnker = welt.privatAnker or {}
                welt.privatNummer = (welt.privatNummer or 0) + 1
                welt.privatAnker[welt.privatNummer] = args
                return welt.privatNummer
            end or nil,
            RemovePrivateAuraAnchor = (not welt.ohnePrivat) and function(id)
                Stube.Streng(Stube.IstZahl(id) and welt.privatAnker ~= nil
                    and welt.privatAnker[id] ~= nil,
                    "RemovePrivateAuraAnchor: diesen Anker gibt es nicht (" .. tostring(id) .. ")")
                if welt.privatAnker then welt.privatAnker[id] = nil end
            end or nil,
        },
        -- KONTROLLVERLUST (0.168.26; LossOfControlDocumentation.lua).
        -- welt.kontrolle[einheit] = {{locType, spellID, displayText,
        -- iconTexture, priority}, ...}. Die Zählung trägt keine
        -- Geheimmarke; bei welt.kontrolleGeheim sind die Felder geheim
        -- -- AUSSER priority und displayType (NeverSecret).
        -- welt.ohneKontrolle: ein Client ohne die Schnittstelle.
        C_LossOfControl = (not welt.ohneKontrolle) and {
            GetActiveLossOfControlDataCountByUnit = function(einheit)
                local l = welt.kontrolle and welt.kontrolle[einheit]
                return type(l) == "table" and #l or 0
            end,
            GetActiveLossOfControlDataByUnit = function(einheit, i)
                local l = welt.kontrolle and welt.kontrolle[einheit]
                local d = type(l) == "table" and l[i] or nil
                if type(d) ~= "table" then return nil end
                if not welt.kontrolleGeheim then return d end
                return {locType = "GEHEIM", spellID = "GEHEIM", displayText = "GEHEIM",
                    iconTexture = "GEHEIM", startTime = "GEHEIM", timeRemaining = "GEHEIM",
                    duration = "GEHEIM", lockoutSchool = "GEHEIM",
                    priority = d.priority, displayType = d.displayType or 0}
            end,
        } or nil,
        C_Secrets = {
            HasSecretRestrictions = function() return welt.geheimAn and true or false end,
            ShouldAurasBeSecret = function() return welt.kampf and true or false end,
            ShouldSpellAuraBeSecret = function() return false end,
            GetSpellAuraSecrecy = function() return 0 end,
            GetPowerTypeSecrecy = function(typ)
                -- Primärressourcen geheim, Punkte nicht -- die belegte Lage.
                if typ == 0 or typ == 1 or typ == 2 or typ == 3 or typ == 6
                    or typ == 8 or typ == 11 or typ == 13 or typ == 17 or typ == 18 then
                    return 2
                end
                return 0
            end,
            ShouldUnitPowerBeSecret = function(_, typ)
                if not welt.kampf then return false end
                return (typ or 0) <= 3
            end,
            ShouldUnitPowerMaxBeSecret = function(charakter)
                return charakter ~= "player" and welt.kampf and true or false
            end,
            ShouldUnitAuraInstanceBeSecret = function() return welt.kampf and true or false end,
            -- SecretPredicateAPIDocumentation.lua:304-318, in beiden
            -- Baeumen zeichengleich: "Returns true if queries for unit
            -- identity (such as name or GUID) will produce secret
            -- values." Das Prädikat selbst ist nie geheim.
            --
            -- welt.identitaetGeheim ist DER Schalter für die drei
            -- Abfragen, die geheim sein KOENNEN
            -- (SecretWhenUnitIdentityRestricted): UnitGroupRolesAssigned,
            -- UnitIsGroupLeader, UnitGUID. Ohne ihn wäre der sichere
            -- Weg in Module/Zustand.lua nie geprüft -- und genau das
            -- ist in diesem Projekt schon dreizehnmal schiefgegangen.
            -- welt.ohnePraedikat: ein Client, DEM GENAU DIESES
            -- Prädikat fehlt, während es Geheimwerte gibt. Das ist
            -- keine erfundene Lage -- Sana fragt den Client und
            -- schließt nicht aus der Version --, und ohne diesen
            -- Schalter ist der Riegel W.Lesbar vor dem
            -- Tabellenschlüssel in keinem Lauf betreten: das
            -- Prädikat hält ihn sonst immer schon ab.
            ShouldUnitIdentityBeSecret = (not welt.ohnePraedikat) and
                function(einheit) return IdentGeheim(einheit) end or nil,
            -- SecretPredicateAPIDocumentation.lua:271-287. Nur für
            -- den Bericht da; Sana zählt über die GUID und nicht
            -- über UnitIsUnit (Begründung in Module/Zustand.lua).
            ShouldUnitComparisonBeSecret = function()
                return welt.vergleichGeheim and true or false
            end,
            CanCompareUnitTokens = function()
                return not welt.vergleichGeheim
            end,
        },

        C_CurveUtil = {
            -- welt.keineFarbkurve stellt einen Client her, der keine
            -- FARBkurve anlegen kann -- das Gegenstück zu
            -- welt.keineZahlkurve eine Zeile tiefer. Ohne diesen
            -- Schalter ist der Rückfall "dieser Client kann keine
            -- Farbkurve" in keinem Lauf betreten, und eine Behauptung
            -- darüber wäre auch dann wahr, wenn gar nichts prüft.
            --
            -- welt.leereFarbkurve ist der ANDERE Fall und nicht
            -- derselbe: die Funktion ist da, gibt aber nichts her.
            -- Blizzards Doku sagt zwar "Nilable = false", aber Sana
            -- ruft sie durch W.Ruf -- und das gibt auch dann nil, wenn
            -- der Aufruf geworfen hat. Ohne diesen Schalter ist der
            -- Riegel hinter CreateColorCurve in KEINEM Lauf betreten;
            -- eine Gegenprobe, die ihn herausnimmt, bleibt dann grün.
            -- Genau so ist er aufgefallen.
            CreateColorCurve = (not welt.keineFarbkurve)
                and (welt.leereFarbkurve and function() return nil end
                    or function() return Stube.Kurve("farbe") end) or nil,
            CreateCurve = function()
                if welt.keineZahlkurve then return nil end
                return Stube.Kurve("zahl")
            end,
            EvaluateColorFromBoolean = function(_, w, f) return w end,
            EvaluateColorValueFromBoolean = function(_, w, f) return w end,
        },

        C_DurationUtil = {
            CreateDuration = function() return Stube.Attrappe("DurationObject") end,
            CreateDurationTextBinding = function() return Stube.Attrappe("DurationTextBinding") end,
        },

        C_RestrictedActions = {
            IsAddOnRestrictionActive = function(typ)
                if typ == 0 then return welt.kampf and true or false end
                return false
            end,
            GetAddOnRestrictionState = function(typ)
                if typ == 0 and welt.kampf then return 2 end
                return 0
            end,
            CheckAllowProtectedFunctions = function() return not welt.kampf end,
            InCombatLockdown = function() return welt.kampf and true or false end,
        },

        -------------------------------------------------
        -- Die neun billigen Zustandsabfragen
        --
        -- DREI GRUPPEN, und die Attrappe hält sie auseinander:
        --
        -- 1. NICHT GEHEIM. UnitIsConnected (UnitDocumentation.lua:1855),
        --    UnitIsGhost (:2008), UnitIsDeadOrGhost (:1931),
        --    UnitAffectingCombat (:614, steht weiter oben),
        --    UnitLevel (:2474), UnitClassification (:966). Alle tragen
        --    nur SecretArguments = AllowedWhenUntainted -- das betrifft
        --    die ARGUMENTE, nicht die Rückgabe. Also gibt die
        --    Attrappe hier NIE einen Geheimwert: eine Attrappe, die
        --    mehr kann als das Spiel, prüft Zweige, die es nicht gibt.
        --
        -- 2. KOENNEN GEHEIM SEIN, SecretWhenUnitIdentityRestricted:
        --    UnitGroupRolesAssigned (:1318), UnitIsGroupLeader (:2039),
        --    UnitGUID (:1241). welt.identitaetGeheim ist der Schalter.
        --    OHNE IHN WAERE DER SICHERE WEG NIE GEPRUEFT.
        --
        -- 3. IMMER GEHEIM, SecretReturns: GetRaidTargetIndex
        --    (RaidMarkersDocumentation.lua:55). Kein Schalter -- die
        --    Attrappe gibt nie etwas anderes.
        -------------------------------------------------
        -- Nilable = false: ein Client ohne Netzproblem sagt true.
        UnitIsConnected = function() return welt.verbunden ~= false end,
        UnitIsDeadOrGhost = function()
            return (welt.tot or welt.geist) and true or false
        end,
        UnitIsGhost = function() return welt.geist and true or false end,
        -- Nilable = false. -1 heißt "höher als lesbar" -- so zeigt es
        -- Blizzard am Zielrahmen (TargetFrame.lua, highLevelTexture bei
        -- otherUnitLevel <= 0).
        UnitLevel = function() return welt.stufe or 70 end,
        -- Nilable = false. Die Werte stehen in Blizzards eigenen
        -- Vergleichen: Blizzard_DamageMeter/DamageMeterEntry.lua:73-77,
        -- Blizzard_NamePlates/Blizzard_NamePlateClassificationFrame
        -- .lua:120-124.
        UnitClassification = function() return welt.einstufung or "normal" end,
        -------------------------------------------------
        -- DIE ROLLE JE TOKEN, SEIT 0.19.0
        --
        -- welt.rolle ist EIN Wert für alle und bleibt, wie er war --
        -- Pruefung/zustand_dry.lua benutzt ihn. Damit ist aber keine
        -- SORTIERUNG herstellbar: stehen alle auf HEALER, ist jede
        -- Reihenfolge dieselbe, und ein Lauf, der das misst, ist auch
        -- grün, wenn gar nicht sortiert wird.
        --
        -- Darum zusätzlich welt.rollen, eine Karte JE TOKEN
        -- ({["raid1"] = "TANK", ...}). Sie gewinnt, wo sie einen
        -- Eintrag hat; wo nicht, gilt welt.rolle wie bisher und
        -- zuletzt "NONE". DIE REIHENFOLGE IST WICHTIG: fällt
        -- welt.rollen zuerst auf welt.rolle zurück, liesse sich die
        -- Lage "ein Mitglied hat keine Zuweisung, die anderen schon"
        -- nicht herstellen -- und genau die entscheidet, wohin NONE
        -- fällt.
        --
        -- welt.rollenGeheim: eine Karte von Token, deren Rolle
        -- UNLESBAR zurueckkommt, OHNE dass die ganze Identität
        -- geheim ist. Das ist nicht derselbe Fall wie
        -- welt.identitaetGeheim: dort ist alles an diesem Charakter
        -- geheim (Name, GUID, Anführer), hier nur die Rolle. Für die
        -- Sortierung ist nur die Rolle von Belang, und "alles oder
        -- nichts bei EINEM unlesbaren Wert" ist ohne diesen Schalter
        -- nicht zu messen, ohne gleichzeitig halb Zustand.lua
        -- mitzuverstellen.
        -------------------------------------------------
        UnitGroupRolesAssigned = function(einheit)
            if IdentGeheim(einheit) then return "GEHEIM" end
            local g = welt.rollenGeheim
            if type(g) == "table" and g[einheit] then return "GEHEIM" end
            local t = welt.rollen
            if type(t) == "table" and t[einheit] ~= nil then
                return t[einheit]
            end
            return welt.rolle or "NONE"
        end,
        -- welt.ohneAnfuehrer: ein Client, DEM DIE FUNKTION FEHLT.
        -- Dann gibt W.Ruf nil, und nil in SetAlphaFromBoolean wirft
        -- (Nilable = false) -- der Rückfall auf SetAlpha ist ohne
        -- diesen Schalter in keinem Lauf betreten.
        UnitIsGroupLeader = (not welt.ohneAnfuehrer) and function(einheit)
            if IdentGeheim(einheit) then return "GEHEIM" end
            return welt.anfuehrer and true or false
        end or nil,
        -- DIE DREI KLEINEN ZEICHEN (0.168.28). welt.assistent[einheit],
        -- welt.zuweisung[einheit] = "MAINTANK" | "MAINASSIST".
        -- UnitIsGroupAssistant trägt die Marke des Anführers
        -- (UnitDocumentation.lua:2023-2037); UnitIsDND die von
        -- UnitIsAFK (ebd.:1900-1913) -- welt.dndGeheim stellt sie nach.
        -- GetPartyAssignment gibt AUSSERHALB DES SCHLACHTZUGS NICHTS
        -- (nachgestellt: welt.zuweisung ist nil; welt.ohneZuweisung: die Funktion fehlt ganz;
        -- welt.zuweisungGeheim: der Wert ist geheim).
        UnitIsGroupAssistant = (not welt.ohneAssistent) and function(einheit)
            if IdentGeheim(einheit) then return "GEHEIM" end
            return (welt.assistent and welt.assistent[einheit]) and true or false
        end or nil,
        GetPartyAssignment = (not welt.ohneZuweisung) and function(art, einheit)
            Stube.Streng(art == "MAINTANK" or art == "MAINASSIST",
                "GetPartyAssignment: unbekannte Zuweisung " .. tostring(art))
            Stube.Streng(type(einheit) == "string", "GetPartyAssignment: keine Einheit")
            if welt.zuweisung == nil then return nil end   -- kein Schlachtzug
            if welt.zuweisungGeheim then return "GEHEIM" end
            return (welt.zuweisung and welt.zuweisung[einheit] == art) and true or false
        end or nil,
        UnitIsDND = function(einheit)
            if welt.dndGeheim then return "GEHEIM" end
            return (welt.dnd and welt.dnd[einheit]) and true or false
        end,
        -- Nilable = true: einen Token, den es nicht gibt, beantwortet
        -- das Spiel mit NICHTS. Darum keine erfundene Kennung --
        -- sonst zaehlte die Zielkarte Ziele, die es nicht gibt.
        -- welt.ohneGuid: ein Client ohne UnitGUID. Dann lässt sich
        -- die Zielkarte GAR NICHT bauen, während die Identität des
        -- Charakters durchaus lesbar ist -- zwei verschiedene Lagen,
        -- und Module/Zustand.lua hat für jede einen eigenen Riegel.
        UnitGUID = (not welt.ohneGuid) and function(einheit)
            if IdentGeheim(einheit) then return "GEHEIM" end
            local t = welt.guid
            if type(t) ~= "table" then return end
            return t[einheit]
        end or nil,
        -- NICHT DOKUMENTIERT -- in keinem der beiden Baeume, unter
        -- keinem Namen. Belegt ist nur die Verwendung durch Blizzard
        -- selbst (CompactUnitFrame.lua:1372). Ob die Rückgabe geheim
        -- sein kann, ist damit offen; die Attrappe KANN es, weil Sana
        -- sie wie einen moeglichen Geheimwert behandelt und der
        -- vorsichtige Weg sonst ungeprueft bliebe. Die drei Werte
        -- stehen in CompactUnitFrame.lua:2113-2122.
        GetReadyCheckStatus = (not welt.ohneBereit) and function()
            if welt.bereitGeheim then return "GEHEIM" end
            return welt.bereit
        end or nil,
        -- SecretReturns = true: IMMER geheim, nicht nur im Kampf. Aber
        -- result ist Nilable = true -- ein Charakter OHNE Marker
        -- liefert nichts, und was nichts liefert, ist nicht geheim.
        -- Genau diese zwei Fälle, und keinen dritten.
        GetRaidTargetIndex = function(einheit)
            local t = welt.marker
            if type(t) ~= "table" then return end
            if t[einheit] == nil then return end
            return "GEHEIM"
        end,
        -- UnitFrameUtil.GetUnitRoleIconDisplayInfo: Blizzards eigene,
        -- ausdrücklich für Addons freigegebene Schnittstelle --
        -- Blizzard_UnitFrame/Shared/UnitFrameUtil.lua:467-473
        -- (forever), :436-442 (retail):
        --   "Returns possibly-secret roleIconTexture/showRoleIcon for
        --    callers that draw the role icon themselves. ... Tainted
        --    callers must apply showRoleIcon with SetAlphaFromBoolean"
        --
        -- OHNE eigene textureMap sind ALLE moeglichen Werte
        -- ATLASNAMEN aus Blizzards eigenen Tabellen (MicroLFGRoleIcons,
        -- TextureUtil.lua:185-191). Die Attrappe gibt darum auch nur
        -- Atlasnamen -- gäbe sie einen Dateipfad, wäre der Weg mit
        -- SetAtlas in Sana nie der richtige und der Lauf trotzdem grün.
        --
        -- UND SIE WICKELT BEI GEHEIMER IDENTITAET, wie das Original
        -- (UnitFrameUtil.lua:272-280 ruft secretwrap auf JEDEM Feld).
        -- Ohne das wäre "nie angesehen" nicht zu prüfen.
        -------------------------------------------------
        -- GetMicroIconForRole
        --
        -- Blizzards eigene Funktion, Blizzard_SharedXMLBase/
        -- TextureUtil.lua:193-201, über die Tabelle MicroLFGRoleIcons
        -- (:185-191). SIE WIRFT bei einer unbekannten Rolle -- ein
        -- error() mit "Unknown role: ..." --, und die Attrappe wirft
        -- auch: eine, die stattdessen höflich nil gäbe, liesse einen
        -- Aufruf mit einem falschen Schlüssel durchgehen, und im
        -- Spiel wäre es ein Lua-Fehler.
        --
        -- Sie gehört HIERHER und nicht in den Mitschreiber: der gibt
        -- für jeden unbekannten Namen eine Funktion zurück, die
        -- nichts liefert -- damit faende der Baustein nie einen Atlas
        -- und der Lauf pruefte nur den Buchstabenrueckfall und
        -- nennte ihn dann das Ergebnis.
        --
        -- welt.ohneMikroRolle: ein Client OHNE die Funktion. Ohne
        -- diesen Schalter ist der Rückfall nicht erreichbar.
        -------------------------------------------------
        GetMicroIconForRole = (not welt.ohneMikroRolle) and function(rolle)
            local karte = {
                ["GUIDE"] = "UI-LFG-RoleIcon-Leader-Micro-GroupFinder",
                ["TANK"] = "UI-LFG-RoleIcon-Tank-Micro-GroupFinder",
                ["HEALER"] = "UI-LFG-RoleIcon-Healer-Micro-GroupFinder",
                ["DAMAGER"] = "UI-LFG-RoleIcon-DPS-Micro-GroupFinder",
                ["NONE"] = "UI-LFG-RoleIcon-DPS-Micro-GroupFinder",
            }
            if karte[rolle] == nil then
                error("Unknown role: " .. tostring(rolle))
            end
            return karte[rolle]
        end or nil,

        UnitFrameUtil = (not welt.ohneRollenAPI) and {
            GetUnitRoleIconDisplayInfo = function(einheit, optionen)
                if IdentGeheim(einheit) then
                    return {roleIconTexture = "GEHEIM",
                            showRoleIcon = "GEHEIM", iconWidth = "GEHEIM"}
                end
                local rolle = welt.rolle
                if rolle == nil or rolle == "NONE" then
                    -- So gibt es das Original zurück, wenn kein
                    -- Symbol gilt: leerer Name, false, Breite 1.
                    return {roleIconTexture = "", showRoleIcon = false,
                            iconWidth = 1}
                end
                local karte = {
                    ["TANK"] = "UI-LFG-RoleIcon-Tank-Micro-GroupFinder",
                    ["HEALER"] = "UI-LFG-RoleIcon-Healer-Micro-GroupFinder",
                    ["DAMAGER"] = "UI-LFG-RoleIcon-DPS-Micro-GroupFinder",
                }
                return {
                    roleIconTexture = karte[rolle]
                        or "UI-LFG-RoleIcon-DPS-Micro-GroupFinder",
                    showRoleIcon = true,
                    iconWidth = (type(optionen) == "table"
                        and optionen.iconSize) or 1,
                }
            end,
        } or nil,

        -- UnitClassBase trägt SecretWhenUnitIdentityRestricted = true
        -- (UnitDocumentation.lua:930-946 forever, :919-935 retail,
        -- zeichengleich) -- die Marke steht an der FUNKTION, nicht am
        -- Rückgabewert, und greift darum über welt.identitaetGeheim
        -- wie bei UnitName und UnitGUID. OHNE DAS WAR DER RIEGEL IN
        -- Module/Reichweite TOTER CODE: der Lauf konnte nie eine Welt
        -- herstellen, in der die Klasse des Spielers geheim ist.
        UnitClassBase = function(einheit)
            if IdentGeheim(einheit) then return "GEHEIM" end
            return welt.klasse
        end,
        -- welt.klassen[einheit] gibt einer einzelnen Einheit eine andere
        -- Klasse; "GEHEIM" macht sie unlesbar (Bufftracker, 0.99.0).
        UnitClass = function(einheit)
            local t = welt.klassen
            if type(t) == "table" and t[einheit] ~= nil then
                return t[einheit], t[einheit]
            end
            return welt.klasseName, welt.klasse
        end,
        -------------------------------------------------
        -- SetPortraitTexture(textureObject, unitToken, disableMasking)
        --
        -- UnitDocumentation.lua:572-583 (forever), :563-574 (retail),
        -- zeichengleich:
        --   SecretArguments = "AllowedWhenUntainted"
        --   textureObject   SimpleTexture, Nilable = false
        --   unitToken       UnitToken,     Nilable = false
        --   disableMasking  bool, Nilable = false, Default = false
        --   KEIN Returns-Block, KEIN IsProtectedFunction
        --
        -- SIE GEHOERT HIERHER UND NICHT AN DEN MITSCHREIBER, und zwar
        -- aus beiden Richtungen, die in diesem Projekt schon
        -- Fehlschläge gekostet haben:
        --
        --   * Der Mitschreiber gibt SICH SELBST zurück -- also etwas
        --     Wahres. Das Spiel gibt NICHTS. Ein W.Ruf statt
        --     W.Gelingt ginge damit durch, und der Fund aus 0.4.0
        --     wäre wieder offen.
        --   * Der Mitschreiber WIRFT NIE. Das Spiel wirft bei einem
        --     fehlenden Argument (beide Nilable = false) und bei
        --     einem Geheimwert von einem verfaelschten Aufrufer
        --     (AllowedWhenUntainted). Ohne das Werfen wäre der
        --     Rückfall in Module/Portrait.lua -- "erst die
        --     Rueckfalltextur, dann der Versuch" -- in keinem Lauf
        --     betreten, und ein Lauf, der ihn nicht betritt, prüft
        --     ihn nicht.
        --   * Und der Mitschreiber schriebe nur, DASS gerufen wurde.
        --     Hier wird festgehalten, dass die Fläche danach WIRKLICH
        --     das Bild der Einheit trägt und nicht mehr den
        --     Rueckfallpfad (_textur fällt weg, _portrait kommt).
        --     Nur so sind "Bild angekommen" und "Rückfall steht"
        --     überhaupt zwei verschiedene Messungen.
        --
        -- welt.ohnePortrait: ein Client OHNE die Funktion.
        -- welt.portraitWirft: der Aufruf selbst wirft.
        --
        -- EINE UNBEKANNTE EINHEIT: das Spiel lässt die Fläche, wie
        -- sie ist, und wirft nicht -- dieselbe Lesart wie beim
        -- Dateipfad, für den es überhaupt keine Existenzpruefung
        -- gibt. BELEGT IST DAS NICHT (die Doku sagt zu einem
        -- unbekannten Token nichts); nachgestellt wird es, weil der
        -- Kopf des Portraits im Vorgänger genau diesen Fall
        -- nennt ("wirft der Aufruf oder kennt er die Einheit nicht").
        -- Im Bericht steht es als unbelegt.
        -------------------------------------------------
        SetPortraitTexture = (not welt.ohnePortrait)
            and function(obj, einheit, maskeAus)
            if type(obj) ~= "table" or obj._art ~= "Texture" then
                error("Usage: SetPortraitTexture(textureObject, unitToken"
                    .. " [, disableMasking])")
            end
            if einheit == nil then
                error("Usage: SetPortraitTexture(textureObject, unitToken"
                    .. " [, disableMasking])")
            end
            if einheit == "GEHEIM" then
                error("SetPortraitTexture: secret argument is not allowed"
                    .. " from tainted execution")
            end
            if welt.portraitWirft then
                error("SetPortraitTexture gesperrt")
            end
            if welt.vorhanden and not welt.vorhanden[einheit] then return end
            obj._portrait = {einheit, maskeAus and true or false}
            -- Die Fläche trägt jetzt das Bild der Einheit, nicht
            -- mehr den Pfad von vorhin.
            obj._textur = nil
            -- KEIN Rückgabewert.
        end or nil,
        UnitExists = function(e) return welt.vorhanden == nil or welt.vorhanden[e] end,
        UnitIsPlayer = function() return true end,
        UnitIsPlayerControlledOrGroupMember = function() return true end,
        -------------------------------------------------
        -- Die Kaskade der Reichweitenmessung (0.26.0)
        --
        -- KEINE dieser Funktionen trägt in der Doku eine
        -- Geheimhaltungsmarke (nachgesehen in beiden Baeumen:
        -- UnitIsVisible :2428/:2339, UnitCanAssist :745/:734,
        -- UnitCanAttack :763/:752, UnitIsDead :1916/:1842,
        -- UnitIsConnected :1855/:1781, CheckInteractDistance
        -- PlayerScriptDocumentation :114/:105, C_Item.IsItemInRange
        -- ItemDocumentation :1550/:1513) -- AUSSER UnitPhaseReason, das
        -- SecretWhenUnitIdentityRestricted trägt (:2651/:2562).
        -- Trotzdem laufen alle durch W.Lesbar: der eigene Vorgänger hat
        -- gemessen, dass UnitIsUnit auf Midnight geheim wurde, ohne
        -- dass es irgendwo stand. Die Attrappe macht das über
        -- welt.identitaetGeheim erreichbar.
        --
        -- Alle Schalter sind TABELLEN je Einheit, und die Vorgaben
        -- sind so gewählt, dass eine Welt, die nichts sagt, sich wie
        -- "normale freundliche Gruppe" verhält -- sonst müsste jeder
        -- der neunzehn anderen Laeufe sie stellen.
        -------------------------------------------------
        -- UnitIsVisible: result bool Nilable = false. welt.unsichtbar
        -- ist die Ausnahmeliste, nicht die Regel.
        UnitIsVisible = function(einheit)
            if welt.sichtbarWirft then error("UnitIsVisible gesperrt") end
            if IdentGeheim(einheit) then return "GEHEIM" end
            local t = welt.unsichtbar or {}
            return not t[einheit]
        end,
        -- UnitCanAssist(unit, target): BEIDE Argumente sind Token.
        -- Gefragt wird nach dem ZWEITEN -- ein Aufrufer, der sie
        -- vertauscht, fragt "kann party1 dem Spieler helfen" und
        -- bekäme hier dieselbe Antwort, wenn die Attrappe das erste
        -- naehme. Darum das zweite.
        UnitCanAssist = function(_, ziel)
            if IdentGeheim(ziel) then return "GEHEIM" end
            local t = welt.nichtBeistand or {}
            return not t[ziel]
        end,
        UnitCanAttack = function(_, ziel)
            if IdentGeheim(ziel) then return "GEHEIM" end
            local t = welt.angreifbar or {}
            return t[ziel] and true or false
        end,
        UnitIsDead = function(einheit)
            if IdentGeheim(einheit) then return "GEHEIM" end
            local t = welt.tot or {}
            return t[einheit] and true or false
        end,
        -- UnitIsUnit(a, b) -- FEHLTE GANZ. Damit gab es für jeden
        -- Aufrufer nil, und "der Spieler selbst ist immer in
        -- Reichweite" war nicht zu prüfen. welt.identitaet ordnet
        -- einem Token ein anderes zu; ohne Eintrag ist ein Token mit
        -- sich selbst identisch.
        -- DER REST VON BLIZZARDS UNITFRAMES (0.168.32).
        -- GetTotemInfo: welt.totems[platz] = {name, bild}; ohne Eintrag
        -- haveTotem = false (TotemDocumentation.lua:59-80).
        -- welt.totemGeheim: haveTotem und icon sind geheim
        -- (SecretWhenTotemSlotSecret). welt.ohneTotems: fehlt ganz.
        GetTotemInfo = (not welt.ohneTotems) and function(platz)
            Stube.Streng(Stube.IstZahl(platz) and platz >= 1, "GetTotemInfo: kein Platz")
            if welt.totemGeheim then return "GEHEIM", "GEHEIM", 0, 0, "GEHEIM", 1, 0 end
            local tt = welt.totems and welt.totems[platz]
            if not tt then return false, "", 0, 0, 0, 1, 0 end
            return true, tt[1], 100, 120, tt[2], 1, 0
        end or nil,
        -- UnitHonorLevel: welt.ehre[einheit], sonst 0; mit geheimer
        -- Identität geheim (SecretWhenUnitIdentityRestricted).
        UnitHonorLevel = (not welt.ohneEhre) and function(einheit)
            if IdentGeheim(einheit) then return Stube.GEHEIMZAHL end
            return (welt.ehre and welt.ehre[einheit]) or 0
        end or nil,
        -- C_VoiceChat.GetMemberGUID: welt.stimme[mitglied] = GUID
        -- (VoiceChatDocumentation.lua:261-275); welt.stimmeGeheim.
        C_VoiceChat = (not welt.ohneStimme) and {
            GetMemberGUID = function(mitglied, kanal)
                Stube.Streng(Stube.IstZahl(mitglied) and Stube.IstZahl(kanal),
                    "GetMemberGUID: Mitglied und Kanal sind Zahlen")
                if welt.stimmeGeheim then return "GEHEIM" end
                return welt.stimme and welt.stimme[mitglied] or nil
            end,
        } or nil,
        -- Blizzards Worttabelle der Kampfzahlen (CombatFeedback.lua:7-19).
        CombatFeedbackText = {MISS = "Verfehlt", DODGE = "Ausgewichen",
            PARRY = "Pariert", BLOCK = "Geblockt", ABSORB = "Absorbiert",
            RESIST = "Widerstanden", IMMUNE = "Immun"},
        -- PINGS (0.168.32): die zwei Tabellen, nach denen Sana fragt,
        -- bevor es Blizzards Vorlagen nimmt (PingableType.lua:32,
        -- Blizzard_PingUI.lua:468). Nur mit welt.ping.
        PingableType_UnitFrameMixin = welt.ping and {} or nil,
        UnitPingIconFrameMixin = welt.ping and {} or nil,
        UnitIsUnit = function(a, b)
            if IdentGeheim(a) or IdentGeheim(b) then return "GEHEIM" end
            local t = welt.identitaet or {}
            return (t[a] or a) == (t[b] or b)
        end,
        -- UnitPhaseReason: reason PhaseReason Nilable = TRUE -- nil
        -- heißt "gleiche Phase". Das ist die einzige der Funktionen
        -- hier, die in der Doku eine Geheimhaltungsmarke trägt.
        UnitPhaseReason = (not welt.ohnePhasenGrund) and function(einheit)
            if IdentGeheim(einheit) then return "GEHEIM" end
            local t = welt.phase or {}
            return t[einheit]
        end or nil,
        -- Der ältere Weg, für einen Client ohne UnitPhaseReason.
        UnitInPhase = welt.mitInPhase and function(einheit)
            local t = welt.phase or {}
            return t[einheit] == nil
        end or nil,
        -- CheckInteractDistance(unitGUID, distIndex) -> result bool
        -- Nilable = false. Die Zuordnung Index -> Meter steht in
        -- KEINER der beiden Dokus; 4 heißt laut Vorgänger 28 Meter, und
        -- die Attrappe schreibt den Index mit, damit eine Behauptung
        -- über ihn möglich ist.
        CheckInteractDistance = (not welt.ohneInterakt)
            and function(einheit, index)
            welt.interaktGefragt = welt.interaktGefragt or {}
            welt.interaktGefragt[#welt.interaktGefragt + 1] = {einheit, index}
            local t = welt.interakt
            if type(t) ~= "table" then return end
            local w = t[einheit]
            if w == nil then return end
            return w and true or false
        end or nil,
        -- C_Item.IsItemInRange(itemInfo, targetToken) -> result bool
        -- Nilable = TRUE: es darf wirklich nichts kommen.
        -- C_EncodingUtil (Retail 11.1.5 / Forever 1.60.1)
        --
        -- Kern/Profil.lua baut die Import-Kette damit, OHNE
        -- Fremdbibliothek:
        --   SerializeCBOR -> CompressString -> EncodeBase64
        -- und zurück. Die Attrappe muss darum WIRKLICH UMKEHRBAR
        -- sein -- eine, die nur eine Marke zurückgibt, liesse jeden
        -- Rundlauf grün aussehen, ohne dass je etwas transportiert
        -- wurde.
        --
        -- UND SIE MUSS WERFEN, WO DAS SPIEL WIRFT: SerializeCBOR wirft
        -- bei einem Tabellenzyklus und ab 100 Ebenen Tiefe
        -- (warcraft.wiki.gg, API:C_EncodingUtil.SerializeCBOR).
        --
        -- CompressString trägt MayReturnNothing -- welt.verdichtetNicht
        -- stellt genau das her. Ohne diesen Schalter wäre der Riegel
        -- in Kern/Profil toter Code.
        C_EncodingUtil = (not welt.ohneEncoding) and (function()
            local fehlt = welt.ohneEncodingMethode or {}
            local E = {}

            local VORRAT = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
                .. "abcdefghijklmnopqrstuvwxyz0123456789+/"

            -- Eine kleine, umkehrbare Textform. KEIN echtes CBOR --
            -- das wäre Nachbau um des Nachbaus willen. Geprüft wird
            -- hier, dass Kern/Profil eine Tabelle hinein- und
            -- dieselbe wieder herausbekommt, und dass es stillhaelt,
            -- wenn ein Schritt nichts gibt.
            local Schreib
            local function Text(s)
                return "s" .. #s .. ":" .. s
            end
            Schreib = function(wert, tiefe, gesehen)
                if tiefe > 100 then error("CBOR: zu tief") end
                local t = type(wert)
                if t == "nil" then return "n" end
                if t == "boolean" then return wert and "t" or "f" end
                if t == "number" then return Text("#" .. tostring(wert)) end
                if t == "string" then return Text(wert) end
                if t == "table" then
                    if gesehen[wert] then error("CBOR: Zyklus") end
                    gesehen[wert] = true
                    -- Schlüssel sortiert, damit zwei gleiche Tabellen
                    -- dieselbe Kette geben und ein Vergleich etwas
                    -- aussagt. (Das echte CBOR sortiert NICHT -- hier
                    -- ist es die Attrappe, die verlaesslich sein muss,
                    -- nicht das Spiel, das nachgestellt wird.)
                    local sk = {}
                    for k in pairs(wert) do
                        if type(k) == "string" or type(k) == "number" then
                            sk[#sk + 1] = k
                        end
                    end
                    table.sort(sk, function(a, b)
                        return tostring(a) < tostring(b)
                    end)
                    local teile = {"{"}
                    for _, k in ipairs(sk) do
                        teile[#teile + 1] = Schreib(k, tiefe + 1, gesehen)
                        teile[#teile + 1] = Schreib(wert[k], tiefe + 1, gesehen)
                    end
                    teile[#teile + 1] = "}"
                    gesehen[wert] = nil
                    return table.concat(teile)
                end
                error("CBOR: " .. t .. " geht nicht")
            end

            local function Lies(s, i)
                local z = s:sub(i, i)
                if z == "n" then return nil, i + 1 end
                if z == "t" then return true, i + 1 end
                if z == "f" then return false, i + 1 end
                if z == "s" then
                    local laenge, rest = s:match("^s(%d+):()", i)
                    if not laenge then error("CBOR: kaputt") end
                    laenge = tonumber(laenge)
                    local roh = s:sub(rest, rest + laenge - 1)
                    if #roh ~= laenge then error("CBOR: kaputt") end
                    if roh:sub(1, 1) == "#" then
                        return tonumber(roh:sub(2)), rest + laenge
                    end
                    return roh, rest + laenge
                end
                if z == "{" then
                    local t = {}
                    i = i + 1
                    while s:sub(i, i) ~= "}" do
                        if i > #s then error("CBOR: kaputt") end
                        local k, v
                        k, i = Lies(s, i)
                        v, i = Lies(s, i)
                        if k ~= nil then t[k] = v end
                    end
                    return t, i + 1
                end
                error("CBOR: kaputt")
            end

            if not fehlt.SerializeCBOR then
                E.SerializeCBOR = function(wert, optionen)
                    welt.cborGeschrieben = (welt.cborGeschrieben or 0) + 1
                    local ok, aus = pcall(Schreib, wert, 1, {})
                    if not ok then
                        if type(optionen) == "table"
                            and optionen.ignoreSerializationErrors then
                            return "n"
                        end
                        error(aus, 0)
                    end
                    return aus
                end
            end
            if not fehlt.DeserializeCBOR then
                E.DeserializeCBOR = function(s)
                    if type(s) ~= "string" then error("CBOR: kein Text") end
                    local ok, wert = pcall(function()
                        local w = select(1, Lies(s, 1))
                        return w
                    end)
                    if not ok then error(wert, 0) end
                    return wert
                end
            end

            -- VERDICHTEN: eine Hülle, die sich wieder abziehen lässt.
            -- Mehr braucht es nicht, und mehr wäre eine Attrappe, die
            -- etwas kann, was keine Behauptung verlangt.
            -- METHODE UND STUFE WERDEN MITGESCHRIEBEN. Ohne das wäre
            -- nicht zu prüfen, dass Kern/Profil sie überhaupt setzt
            -- -- und "die Kette ist kürzer" ist in einer Attrappe,
            -- die gar nicht verdichtet, keine messbare Behauptung.
            -- Gemessen wird also, WAS übergeben wird, nicht wie kurz
            -- es wird.
            if not fehlt.CompressString then
                E.CompressString = function(s, methode, stufe)
                    welt.verdichtet = {methode = methode, stufe = stufe}
                    if welt.verdichtetNicht then return end   -- MayReturnNothing
                    if type(s) ~= "string" then error("kein Text") end
                    return "Z" .. s
                end
            end
            if not fehlt.DecompressString then
                -- DecompressString trägt ebenfalls MayReturnNothing.
                E.DecompressString = function(s, methode)
                    welt.entpackt = {methode = methode}
                    if type(s) ~= "string" or s:sub(1, 1) ~= "Z" then return end
                    return s:sub(2)
                end
            end

            -- BASE64, und zwar echtes: der Zeichenvorrat ist der
            -- Unterschied zwischen "sieht aus wie eine Kette" und
            -- "lässt sich einfuegen".
            if not fehlt.EncodeBase64 then
                E.EncodeBase64 = function(s)
                    if type(s) ~= "string" then error("kein Text") end
                    local aus = {}
                    for i = 1, #s, 3 do
                        local a, b, c = s:byte(i, i + 2)
                        local n = a * 65536 + (b or 0) * 256 + (c or 0)
                        local z = {}
                        for j = 1, 4 do
                            local v = math.floor(n / (64 ^ (4 - j))) % 64
                            z[j] = VORRAT:sub(v + 1, v + 1)
                        end
                        if not b then z[3], z[4] = "=", "="
                        elseif not c then z[4] = "=" end
                        aus[#aus + 1] = table.concat(z)
                    end
                    return table.concat(aus)
                end
            end
            if not fehlt.DecodeBase64 then
                E.DecodeBase64 = function(s)
                    if type(s) ~= "string" then return end
                    s = s:gsub("=", "")
                    if s:find("[^A-Za-z0-9+/]") then return end
                    local aus, puffer, bits = {}, 0, 0
                    for i = 1, #s do
                        local v = VORRAT:find(s:sub(i, i), 1, true)
                        if not v then return end
                        puffer = puffer * 64 + (v - 1)
                        bits = bits + 6
                        if bits >= 8 then
                            bits = bits - 8
                            local b = math.floor(puffer / (2 ^ bits)) % 256
                            aus[#aus + 1] = string.char(b)
                            puffer = puffer % (2 ^ bits)
                        end
                    end
                    return table.concat(aus)
                end
            end

            return E
        end)() or nil,
        C_Item = (not welt.ohneItem) and {
            IsItemInRange = function(gegenstand, ziel)
                welt.gegenstandGefragt = welt.gegenstandGefragt or {}
                welt.gegenstandGefragt[#welt.gegenstandGefragt + 1] =
                    {gegenstand, ziel}
                local t = welt.gegenstand
                if type(t) ~= "table" then return end
                local w = t[ziel]
                -- Eine Funktion antwortet je Gegenstand (0.91.3).
                if type(w) == "function" then w = w(gegenstand) end
                if w == nil then return end
                return w and true or false
            end,
        } or nil,
        -- Die KURVE wird mitgeschrieben, aber NICHT ausgewertet: der
        -- Rückgabewert bleibt eine gewöhnliche Zahl wie bisher.
        -- Mitschreiben ist keine zusätzliche Fähigkeit -- der echte
        -- Aufruf bekommt die Kurve genauso --, und nur so lässt sich
        -- prüfen, WELCHE Kurve ein Rahmen bekommt. Seit 0.7.1 steht
        -- prozentSkala je Rahmen, und zwei Rahmen dürfen verschieden
        -- stehen.
        UnitHealthPercent = function(charakter, _, kurve)
            if welt.prozentWirft then error("UnitHealthPercent gesperrt") end
            if kurve ~= nil then
                welt.prozentKurven = welt.prozentKurven or {}
                welt.prozentKurven[#welt.prozentKurven + 1] = kurve
            end
            return welt.prozent or 0.7
        end,
        -- DIE ALTERNATIVE KRAFT (0.168.30). welt.altKraft[einheit] =
        -- {wert, max, showOnRaid}; ohne Eintrag gibt
        -- GetUnitPowerBarInfo NICHTS (MayReturnNothing,
        -- UnitDocumentation.lua:213-215). Typ 10 ist
        -- ALTERNATE_POWER_INDEX. welt.kraftGefragt merkt den zuletzt
        -- gefragten Typ je Einheit.
        -- welt.nichtInGruppe[einheit]: diese Einheit gehört nicht zur
        -- Gruppe (ein Ziel, ein Fokus).
        UnitInParty = function(einheit)
            return not (welt.nichtInGruppe and welt.nichtInGruppe[einheit])
        end,
        UnitInRaid = function(einheit) return nil end,
        GetUnitPowerBarInfo = (not welt.ohneAltKraft) and function(einheit)
            local a = welt.altKraft and welt.altKraft[einheit]
            if not a then return end
            return {ID = 1, barType = 0, minPower = 0, showOnRaid = a[3] and true or false}
        end or nil,
        UnitPower = function(einheit, typ)
            welt.kraftGefragt = welt.kraftGefragt or {}
            if einheit ~= nil then welt.kraftGefragt[einheit] = typ or "keiner" end
            if typ == 10 and welt.altKraft and welt.altKraft[einheit] then
                return welt.altKraft[einheit][1]
            end
            return welt.kraft or 50
        end,
        UnitPowerMax = function(charakter, typ)
            if typ == 10 and welt.altKraft and welt.altKraft[charakter] then
                return welt.altKraft[charakter][2]
            end
            if welt.kraftMax then return welt.kraftMax[typ or 0] or 0 end
            if typ == nil or typ == 0 then return 100 end
            return 0
        end,
        UnitPowerMissing = function() return 50 end,
        UnitPartialPower = function() return welt.teilkraft or 0 end,
        UnitPowerPercent = function() return 0.5 end,
        -- welt.kraftTypen[einheit] = {typ, token} gibt einer einzelnen
        -- Einheit eine andere Kraft (Druidenform, 0.99.1).
        UnitPowerType = function(einheit)
            local t = welt.kraftTypen
            if type(t) == "table" and t[einheit] then
                return t[einheit][1], t[einheit][2], 0, 0, 1
            end
            return welt.kraftTyp or 0, welt.kraftToken or "MANA", 0, 0, 1
        end,
        UnitPowerDisplayMod = function() return welt.anzeigeMod or 1 end,
        GetComboPoints = function() return 0 end,
        GetUnitChargedPowerPoints = function() return nil end,
        GetRuneCount = function() return 1 end,
        PowerBarColor = {
            MANA = {r = 0, g = 0, b = 1}, RAGE = {r = 1, g = 0, b = 0},
            FOCUS = {r = 1, g = 0.5, b = 0.25}, ENERGY = {r = 1, g = 1, b = 0},
            RUNIC_POWER = {r = 0, g = 0.82, b = 1},
            COMBO_POINTS = {r = 1, g = 0.96, b = 0.41},
            [0] = {r = 0, g = 0, b = 1},
        },
        -- CLASS_ICON_TCOORDS: Blizzard_SharedXML/SharedConstants.lua:27,
        -- in BEIDEN Quellbaeumen zeichengleich. Die Reihenfolge ist
        -- die von SetTexCoord -- Blizzard packt sie direkt aus:
        -- CommunitiesMemberList.lua:1280 in beiden Baeumen,
        --   self.Class:SetTexCoord(unpack(CLASS_ICON_TCOORDS[...]))
        --
        -- NUR EIN AUSZUG, und das ist Absicht: "DRUID" fehlt hier.
        -- Damit gibt es eine Marke, die der Client KENNT (UnitClassBase
        -- liefert sie) und die Tabelle NICHT -- sonst wäre der Zweig
        -- "die Tabelle kennt diese Klasse nicht" in keinem Lauf
        -- erreichbar, und ein Portrait einer neuen Klasse zeigte still
        -- den Ausschnitt der falschen.
        --
        -- welt.ohneKlassenCoords: ein Client ganz OHNE die Tabelle.
        CLASS_ICON_TCOORDS = (not welt.ohneKlassenCoords) and {
            ["WARRIOR"] = {0, 0.25, 0, 0.25},
            ["MAGE"] = {0.25, 0.49609375, 0, 0.25},
            ["PRIEST"] = {0.49609375, 0.7421875, 0.25, 0.5},
            ["PALADIN"] = {0, 0.25, 0.5, 0.75},
            ["MONK"] = {0.5, 0.73828125, 0.5, 0.75},
            ["EVOKER"] = {0, 0.25, 0.75, 1},
        } or nil,
        -- DIE KLASSENFARBEN, ALLE DREIZEHN.
        --
        -- WOHER SIE KOMMEN: Blizzards eigene Datei baut die Tabelle
        -- gar nicht aus Zahlen, sondern fragt den Client --
        -- Blizzard_SharedXML/ClassColors.lua, in BEIDEN Baeumen
        -- zeichengleich:
        --
        --   for i, className in ipairs(classes) do
        --       RAID_CLASS_COLORS[className] =
        --           C_ClassColor.GetClassColor(className)
        --   end
        --
        -- In keinem der beiden Quellbaeume steht eine einzige
        -- Klassenfarbe als Zahl; sie liegen in den Clientdaten
        -- (ChrClasses.db2). Nachgeschlagen sind sie darum in der
        -- Doku (warcraft.wiki.gg/wiki/Class_colors), und zwar als
        -- 0-255-Werte -- das ist die Form, in der der Client sie
        -- hält. Geteilt wird hier, nicht von Hand gerundet: 0.49
        -- wäre abgeschrieben, 124/255 ist die Zahl.
        --
        -- WAS DAS SCHON GEFANGEN HAT: hier stand MONK = 0.59. Das
        -- ist 00FF96 -- die Farbe VOR Dragonflight; seit Patch
        -- 10.0.0 ist der Moench 00FF98, also 152/255 = 0,596. Eine
        -- gerundete Abschrift veraltet still.
        --
        -- NUR r, g, b: im Spiel sind die Einträge ColorMixin-Objekte
        -- mit colorStr und GenerateHexColor. Sana liest ausschliesslich
        -- die drei Felder, und eine Attrappe, die mehr kann als
        -- gebraucht wird, wäre eine Behauptung über das Spiel, die
        -- kein Lauf prüft.
        --
        -- ADVENTURER und TRAVELER stehen in Blizzards Klassenliste,
        -- haben aber keine dokumentierte Farbe -- sie fehlen hier mit
        -- Absicht, statt geraten zu werden.
        RAID_CLASS_COLORS = {
            DEATHKNIGHT = {r = 196/255, g =  30/255, b =  58/255}, -- C41E3A
            DEMONHUNTER = {r = 163/255, g =  48/255, b = 201/255}, -- A330C9
            DRUID       = {r = 255/255, g = 124/255, b =  10/255}, -- FF7C0A
            EVOKER      = {r =  51/255, g = 147/255, b = 127/255}, -- 33937F
            HUNTER      = {r = 170/255, g = 211/255, b = 114/255}, -- AAD372
            MAGE        = {r =  63/255, g = 199/255, b = 235/255}, -- 3FC7EB
            MONK        = {r =   0/255, g = 255/255, b = 152/255}, -- 00FF98
            PALADIN     = {r = 244/255, g = 140/255, b = 186/255}, -- F48CBA
            PRIEST      = {r = 255/255, g = 255/255, b = 255/255}, -- FFFFFF
            ROGUE       = {r = 255/255, g = 244/255, b = 104/255}, -- FFF468
            SHAMAN      = {r =   0/255, g = 112/255, b = 221/255}, -- 0070DD
            WARLOCK     = {r = 135/255, g = 136/255, b = 238/255}, -- 8788EE
            WARRIOR     = {r = 198/255, g = 155/255, b = 109/255}, -- C69B6D
        },

        RegisterStateDriver = function(f, zustand, wert)
            Stube.Schutz(f, "RegisterStateDriver")
            f._treiber = f._treiber or {}
            f._treiber[zustand] = wert
        end,
        UnregisterStateDriver = function(f, zustand)
            if f._treiber then f._treiber[zustand] = nil end
        end,
        GetMouseFoci = function() return welt.unterMaus or {} end,
        DoesAncestryIncludeAny = function(ziel, ...)
            local n = select("#", ...)
            for i = 1, n do if select(i, ...) == ziel then return true end end
            return false
        end,

        UISpecialFrames = {},
        ColorPickerFrame = Stube.Attrappe("Frame", "ColorPickerFrame"),
        ScrollUtil = {
            InitScrollBoxListWithScrollBar = function() end,
            AddLinearDragBehavior = function() return Stube.Attrappe("DragBehavior") end,
            InitDefaultLinearDragBehavior = function() return Stube.Attrappe("DragBehavior") end,
        },
        -------------------------------------------------
        -- Das Rollsystem: zwei Globale und eine Sicht
        --
        -- welt.ohneRollfach nimmt es weg -- OHNE DIESEN SCHALTER IST
        -- DER KARGE WEG VON F.Rollfach AUF KEINEM LAUF ZU ERREICHEN
        -- (dieselbe Begründung wie bei welt.ohneSchirmmass). Er darf
        -- true sein (gar kein Rollsystem) oder eine Karte, die genau
        -- EIN Stück wegnimmt:
        --   welt.ohneRollfach = true
        --   welt.ohneRollfach = {ScrollUtil = true}
        --   welt.ohneRollfach = {InitScrollBoxWithScrollBar = true}
        --   welt.ohneRollfach = {CreateScrollBoxLinearView = true}
        -- Die beiden VORLAGEN nimmt welt.ohneVorlage weg
        -- (WowScrollBox, MinimalScrollBar) -- das ist eine andere
        -- Frage als die nach den Globalen, und Kern/Faehigkeiten
        -- stellt genau darum nur die zweite.
        --
        -- welt.rollfachWirft stellt einen Client nach, auf dem der
        -- Aufbau WIRFT, obwohl alles da ist (wie welt.texCoordWirft
        -- und welt.portraitWirft). Ohne das wäre der Aufraeumzweig in
        -- F.Rollfach, der den halb gebauten Kasten wieder wegnimmt,
        -- von keinem Lauf zu betreten.
        -------------------------------------------------
        CreateScrollBoxLinearView = (not Rollweg("CreateScrollBoxLinearView"))
            and function(oben, unten, links, rechts, abstand)
            -- ScrollBoxLinearView.lua:302 (beide Baeume, gleiche
            -- Zeile): jedes Argument fällt auf 0 zurück. Die Sicht
            -- selbst ist ScrollBoxLinearViewMixin, und was das
            -- Rollsystem von ihr ruft, steht in
            -- ScrollBoxLinearView.lua:258-300 und :1-60.
            local v = {
                frames = {},
                _oben = oben or 0, _unten = unten or 0,
                _links = links or 0, _rechts = rechts or 0,
                _abstand = abstand or 0,
                _ausdehnung = 0,
            }
            function v:SetScrollBox(box) self._box = box end
            function v:IsHorizontal() return false end
            function v:GetSpacing() return self._abstand end
            function v:GetFrames() return self.frames end
            function v:GetExtent() return self._ausdehnung end
            function v:SetExtent(a) self._ausdehnung = a end
            -- GetExtentPadding = oberes + unteres Polster
            -- (ScrollBox.lua:497-515, senkrecht also top + bottom).
            function v:GetExtentPadding() return self._oben + self._unten end
            function v:GetScrollTarget()
                return self._box and self._box:GetScrollTarget()
            end
            -- ScrollBoxLinearView.lua:258-267, WOERTLICH: nur Kinder
            -- mit child.scrollable wandern ins Rollziel. Eine
            -- Attrappe, die jedes Kind nimmt, prüft den Vertrag nicht
            -- -- und .scrollable ist der ganze Vertrag.
            function v:ReparentScrollChildren(...)
                local ziel = self:GetScrollTarget()
                for i = 1, select("#", ...) do
                    local kind = select(i, ...)
                    if kind and kind.scrollable then
                        kind:SetParent(ziel)
                        table.insert(self.frames, kind)
                    end
                end
            end
            -- ScrollBoxLinearView.lua:291-300.
            function v:RecalculateExtent(box)
                local aus = 0
                for _, f in ipairs(self.frames) do
                    aus = aus + (f:GetHeight() or 0)
                end
                aus = aus + math.max(#self.frames - 1, 0) * self:GetSpacing()
                self:SetExtent(aus + box:GetExtentPadding())
            end
            -- ScrollBoxViewUtil.lua:33-47 über
            -- ScrollBoxLinearBaseViewMixin:Layout (:54-56): der Rahmen
            -- wird TOPLEFT UND TOPRIGHT an das Rollziel gehängt, seine
            -- bisherigen Anker fallen weg. DARUM setzt F.Rollfach dem
            -- Inhalt keine eigenen Anker -- und darum muss die Attrappe
            -- es tun, sonst wäre nicht zu sehen, dass die Sicht den
            -- Inhalt wirklich in die Hand nimmt.
            function v:Layout(box)
                local ziel = self:GetScrollTarget()
                local versatz = 0
                for _, f in ipairs(self.frames) do
                    f:ClearAllPoints()
                    f:SetPoint("TOPLEFT", ziel, "TOPLEFT", self._links, -versatz)
                    f:SetPoint("TOPRIGHT", ziel, "TOPRIGHT", 0, -versatz)
                    versatz = versatz + (f:GetHeight() or 0) + self:GetSpacing()
                end
            end
            return v
        end or nil,

        ScrollUtil = (not Rollweg("ScrollUtil")) and {
            -- ScrollUtil.lua:144 -> InitScrollBoxWithScrollBarInternal
            -- (:126-130): BindScrollBoxWithScrollBar, dann
            -- scrollBox:Init(view), dann scrollBar:Init(...). Die
            -- Reihenfolge ist nachgestellt und nicht abgekuerzt: der
            -- Balken wird mit den WERTEN des Kastens gestellt, und die
            -- hat der erst nach Init.
            InitScrollBoxWithScrollBar =
                (not Rollweg("InitScrollBoxWithScrollBar"))
                and function(box, bar, sicht)
                if welt.rollfachWirft then
                    error("InitScrollBoxWithScrollBar: dieser Client wirft")
                end
                -- Die 1:1-Paarung, mit demselben Wurf wie das Spiel
                -- (ScrollUtil.lua:87-110).
                if box.registeredScrollBar and box.registeredScrollBar ~= bar then
                    error("ScrollUtil.RegisterScrollBoxWithScrollBar expected"
                        .. " a 1:1 pairing, but this ScrollBox is already"
                        .. " registered with another ScrollBar.")
                end
                if bar.registeredScrollBox and bar.registeredScrollBox ~= box then
                    error("ScrollUtil.RegisterScrollBoxWithScrollBar expected"
                        .. " a 1:1 pairing, but this ScrollBar is already"
                        .. " registered with another ScrollBox.")
                end
                box:RegisterCallback("OnScroll", function(_, anteil, sichtAnteil, schubAnteil)
                    bar:SetScrollPercentage(anteil, true)
                    bar:SetVisibleExtentPercentage(sichtAnteil)
                    bar:SetPanExtentPercentage(schubAnteil)
                end, bar)
                box:RegisterCallback("OnSizeChanged", function(_, _, _, sichtAnteil)
                    bar:SetVisibleExtentPercentage(sichtAnteil)
                end, bar)
                box.registeredScrollBar = bar
                bar:RegisterCallback("OnScroll", function(_, anteil)
                    box:SetScrollPercentage(anteil, true)
                end, box)
                bar.registeredScrollBox = box
                -- ApplyInterpolationCompatibility (:113-118)
                if not bar:CanInterpolateScroll() or not box:CanInterpolateScroll() then
                    bar:SetInterpolateScroll(false)
                    box:SetInterpolateScroll(false)
                end
                box:Init(sicht)
                bar:Init(box:GetVisibleExtentPercentage(),
                         box:CalculatePanExtentPercentage())
            end or nil,

            -- ScrollUtil.lua:350-354 samt
            -- ManagedScrollBarVisibilityBehaviorMixin:Init (:289-309)
            -- und EvaluateVisibility (:319-347). Die Ankerlisten sind
            -- MITGESTELLT, obwohl Sana sie nicht uebergibt: ohne sie
            -- wäre nicht zu sehen, dass ein Aufrufer, der sie DOCH
            -- mitgibt, seine ScrollBox neu verankert bekommt.
            AddManagedScrollBarVisibilityBehavior =
                function(box, bar, mitBalken, ohneBalken)
                local verhalten = {box = box, bar = bar}
                verhalten.EvaluateVisibility = function(self, zwingen)
                    local sichtbar = self.box:HasScrollableExtent()
                    if not zwingen and sichtbar == self.bar:IsShown() then
                        return
                    end
                    self.bar:SetShown(sichtbar)
                    if self.mitBalken and self.ohneBalken then
                        local anker = sichtbar and self.mitBalken or self.ohneBalken
                        if self.gelegt ~= anker then
                            self.gelegt = anker
                            self.box:ClearAllPoints()
                            for _, a in ipairs(anker) do a:SetPoint(self.box, false) end
                        end
                    end
                end
                if mitBalken and ohneBalken then
                    verhalten.mitBalken, verhalten.ohneBalken = mitBalken, ohneBalken
                end
                box:RegisterCallback("OnLayout", verhalten.EvaluateVisibility, verhalten)
                box:RegisterCallback("OnSizeChanged", function()
                    verhalten:EvaluateVisibility()
                end, bar)
                verhalten:EvaluateVisibility(true)
                return verhalten
            end,
        } or nil,

        MenuUtil = {
            -- SEIT 0.35.0 BAUT SANA SEINE AUSWAHLLISTE SELBST und
            -- öffnet das Menü hierueber -- vorher war es ein
            -- DropdownButton aus einer Vorlage, der seinen Erzeuger
            -- in SetupMenu hinterlegte. Die Attrappe merkt den
            -- Erzeuger am BESITZER, damit Klicken() und Angebot()
            -- unverändert weiterarbeiten: sie fragen beide nach
            -- _erzeuger, und es ist dieselbe Funktion mit derselben
            -- Signatur (besitzer, wurzel).
            --
            -- Zurück kommt ein Menü mit Close(), wie im Spiel
            -- (Menu.GetManager():OpenContextMenu gibt den Rahmen) --
            -- der zweite Klick auf den Knopf schließt damit.
            CreateContextMenu = function(besitzer, erzeuger)
                if type(besitzer) == "table" then
                    besitzer._erzeuger = erzeuger
                    besitzer._offen = true
                end
                return {
                    Close = function(self)
                        if type(besitzer) == "table" then
                            besitzer._offen = false
                        end
                        self._zu = true
                    end,
                }
            end,
            ShowTooltipEx = function() end,
            HideTooltipEx = function() end,
        },
        MinimalSliderWithSteppersMixin = {
            Label = {Left = 1, Right = 2, Top = 3, Min = 4, Max = 5},
            -- Ohne Event nimmt F.Regler IMMER den Knopf-Rückfall, und
            -- der Weg mit Vorlage wird in keinem Trockenlauf betreten.
            -- Genau das ist bis 0.5.0 unbemerkt geblieben.
            Event = {OnValueChanged = "OnValueChanged"},
        },
        CreateSettingsButtonInitializer = function(name, text, klick, tipp, suchen)
            assert(suchen ~= nil, "addSearchTags darf nicht nil sein")
            return {name = name, text = text, klick = klick, _knopf = true}
        end,

        -------------------------------------------------
        -- NameUtil: Blizzards Namensbauer, in drei Zustaenden
        --
        -- Es gibt ihn WIRKLICH in drei Zustaenden, und alle drei sind
        -- im Quellbaum nachzusehen:
        --
        --   welt.nachnamen == true   Camelot/NameUtil.lua -- fuegt
        --                            Vorname + Trenner + Nachname
        --   welt.nachnamen falsy     NameUtil.lua (Mainline) -- gibt
        --                            nur den Vornamen, der Realm
        --                            fällt weg
        --   welt.ohneNameUtil        gibt es gar nicht. KEIN erfundener
        --                            Fall: im Midnight-Quellbaum (120005)
        --                            fehlt NameUtil.lua vollständig,
        --                            es steht nicht einmal in der TOC
        --                            von Blizzard_FrameXMLUtil.
        --
        -- DER TRENNER IST HIER MIT ABSICHT KEIN LEERZEICHEN. Im Spiel
        -- kommt er aus
        -- Constants.CharacterNameSeparatorConsts.CHARACTERNAME_SURNAME_SEPARATOR,
        -- und dessen WERT steht in keinem der beiden Quellbaeume -- er
        -- kommt vom Client. Ein Addon, das ein Leerzeichen
        -- hinschreibt, raet also. Mit einem auffaelligen Zeichen hier
        -- fällt genau das auf: ein Lauf, der den Trenner im Ergebnis
        -- wiederfindet, hat belegt, dass Sana den CLIENT gefragt hat.
        Constants = {
            CharacterNameSeparatorConsts = {
                CHARACTERNAME_SURNAME_SEPARATOR = "~",
                CHARACTERNAME_REALMNAME_SEPARATOR = "-",
            },
        },

        -- Der Namensbauer selbst. Die beiden Fassungen sind aus dem
        -- Quellbaum ABGESCHRIEBEN und nicht nachempfunden -- eine
        -- Attrappe, die sich die Regel selbst ausdenkt, prüft die
        -- eigene Erfindung.
        NameUtil = (not welt.ohneNameUtil) and {
            GetFullNameWithoutRealm = function(vorne, hinten)
                if welt.nachnamen then
                    -- Camelot/NameUtil.lua:26-32
                    if (vorne and vorne ~= "") and (hinten and hinten ~= "")
                    then
                        return vorne .. "~" .. hinten
                    end
                    return vorne
                end
                -- NameUtil.lua (Mainline): der zweite Wert ist der
                -- Realm und fällt weg.
                return vorne
            end,
        } or nil,

        -- AnchorUtil.FlowLayoutAxis: Blizzard_SharedXMLBase/AnchorUtil.lua
        -- :465, Horizontal = 0, Vertical = 1.
        AnchorUtil = {FlowLayoutAxis = {Horizontal = 0, Vertical = 1},
            FlowDirection = {Left = -1, Right = 1, Up = 1, Down = -1}},
        AuraUtil = {
            AuraFilters = {
                Helpful = "HELPFUL", Harmful = "HARMFUL", Player = "PLAYER",
                Raid = "RAID", Dispellable = "DISPELLABLE",
                RaidPlayerDispellable = "RAID_PLAYER_DISPELLABLE",
                Important = "IMPORTANT", CrowdControl = "CROWD_CONTROL",
                RaidInCombat = "RAID_IN_COMBAT", Cancelable = "CANCELABLE",
                BigDefensive = "BIG_DEFENSIVE", ExternalDefensive = "EXTERNAL_DEFENSIVE",
                IncludeNameplateOnly = "INCLUDE_NAME_PLATE_ONLY", Maw = "MAW",
            },
            AuraFilterNegationPrefix = "!",
            AuraUpdateChangedType = {None = 0, Debuff = 1, Buff = 2, Dispel = 3},
            DispellableDebuffTypes = {Magic = true, Curse = true, Disease = true,
                Poison = true, Bleed = true},
            IsValidFilterString = function(s) return type(s) == "string" and s ~= "" end,
            -- GetAuraBorderColor, nachgestellt wie in
            -- Blizzard_FrameXMLUtil/AuraUtil.lua:609-612:
            --
            --   local info = DEBUFF_DISPLAY_INFO[dispelType]
            --                or DEBUFF_DISPLAY_INFO["None"];
            --   return info.color;
            --
            -- DER RÜCKFALL AUF "None" IST DER PUNKT. DEBUFF_DISPLAY_INFO
            -- (AuraUtil.lua:4-11) kennt nur Magic, Curse, Disease,
            -- Poison, Bleed und None -- ENRAGE STEHT DORT NICHT. Wer
            -- hier für Enrage fragt, bekommt also die Farbe von "gar
            -- keine Art" zurück, und zwar klaglos. Eine Attrappe, die
            -- das nicht nachstellt, lässt genau diesen Fehler durch.
            --
            -- Die Farbwerte stehen auch im Spiel nicht im Lua, sondern
            -- sind Client-Globale (DEBUFF_TYPE_MAGIC_COLOR und so
            -- fort). Sie liegen hier darum ebenfalls als Globale in u
            -- und werden von hier aus gelesen -- derselbe Weg, nicht
            -- eine Abschrift der Zahlen an zweiter Stelle.
            GetAuraBorderColor = (not welt.ohneAuraFarbe) and function(art)
                local anzeige = u.DEBUFF_DISPLAY_INFO
                local info = anzeige[art] or anzeige["None"]
                return info.color
            end or nil,
        },
        AuraContainerSortMethod = {Default = 0, BigDefensive = 1, UnitFrameDebuff = 2,
            ImportantOnly = 3, Expiration = 4, ExpirationOnly = 5, Name = 6,
            NameOnly = 7, AuraInstanceIDOnly = 8},
        AuraContainerSortDirection = {Normal = 0, Reverse = 1},
        CustomAuraContainerAuraProcessingPolicy = {Default = 0, ProcessAura = 1},
    }

    -------------------------------------------------
    -- Die Farben der Entfernungsarten
    --
    -- Im Spiel sind DEBUFF_TYPE_MAGIC_COLOR und seine Geschwister
    -- GLOBALE DES CLIENTS: kein Lua in einem der beiden Quellbäume
    -- setzt sie je, AuraUtil.lua:4-11 liest sie nur. Darum liegen sie
    -- hier ebenfalls als Globale und nicht als Zahlen in der
    -- AuraUtil-Attrappe -- sonst wäre der Weg, den Sana nimmt, ein
    -- anderer als der im Spiel.
    --
    -- NICHT über CreateColor gebaut: welt.ohneFarbe nimmt dem Addon
    -- CreateColor weg, dem CLIENT aber nicht seine eigenen Farben.
    -- Beides zu verbinden hieße, zwei verschiedene Lagen zu einer zu
    -- machen.
    --
    -- Die Zahlen sind Prüfwerte, keine Abschrift: welche der Client
    -- wirklich trägt, steht in keinem Quellbaum. Sie sind absichtlich
    -- untereinander verschieden und von Sanas eigenen Rückfallwerten
    -- verschieden -- nur dann sagt ein Trockenlauf wirklich, WOHER
    -- eine Farbe kam.
    local function Farbwert(r, g, b)
        return {r = r, g = g, b = b, a = 1,
            GetRGB = function(s) return s.r, s.g, s.b end,
            GetRGBA = function(s) return s.r, s.g, s.b, s.a end}
    end
    u.DEBUFF_TYPE_MAGIC_COLOR = Farbwert(0.11, 0.21, 0.31)
    u.DEBUFF_TYPE_CURSE_COLOR = Farbwert(0.12, 0.22, 0.32)
    u.DEBUFF_TYPE_DISEASE_COLOR = Farbwert(0.13, 0.23, 0.33)
    u.DEBUFF_TYPE_POISON_COLOR = Farbwert(0.14, 0.24, 0.34)
    u.DEBUFF_TYPE_BLEED_COLOR = Farbwert(0.15, 0.25, 0.35)
    u.DEBUFF_TYPE_NONE_COLOR = Farbwert(0.16, 0.26, 0.36)
    -- Zeichengleich mit AuraUtil.lua:4-11, bis auf die Atlasnamen, die
    -- hier niemand braucht. OHNE "Enrage" -- so steht es dort.
    u.DEBUFF_DISPLAY_INFO = {
        ["Magic"] = {color = u.DEBUFF_TYPE_MAGIC_COLOR},
        ["Curse"] = {color = u.DEBUFF_TYPE_CURSE_COLOR},
        ["Disease"] = {color = u.DEBUFF_TYPE_DISEASE_COLOR},
        ["Poison"] = {color = u.DEBUFF_TYPE_POISON_COLOR},
        ["Bleed"] = {color = u.DEBUFF_TYPE_BLEED_COLOR},
        ["None"] = {color = u.DEBUFF_TYPE_NONE_COLOR},
    }
    -------------------------------------------------
    -- Schriftobjekte und CreateFont
    --
    -- Nicht Teil der Rahmenattrappe: ein Schriftobjekt ist kein
    -- Rahmen. Es muss genau die drei Fragen bestehen, die
    -- Oberflaeche/Schriftwahl.lua stellt -- Tabelle, GetFont, SetFont.
    --
    -- SetFont gibt hier einen Erfolgswert zurück, wie Blizzards Doku
    -- es beschreibt, und GetFont liest den Pfad zurück. Damit trägt
    -- BEIDE Prüfwege der Schriftwahl, nicht nur einer.
    --
    -- welt.schriftLeer: SetFont nimmt nichts an (ein Client, dem die
    -- Schriftdateien fehlen). welt.keinCreateFont: die Funktion fehlt
    -- ganz -- dann darf keine Dateischrift in die Liste kommen.
    -------------------------------------------------
    function Stube.Schriftobjekt(name, pfad, groesse)
        local o = Stube.Attrappe("Font", name)
        o._pfad = pfad
        o._groesse = groesse or 12
        o._flaggen = ""
        o.GetFont = function(self) return self._pfad, self._groesse, self._flaggen end
        o.SetFont = function(self, p, g, fl)
            if welt.schriftLeer then return false end
            if type(p) ~= "string" or p == "" then return false end
            self._pfad, self._groesse, self._flaggen = p, g or self._groesse, fl or ""
            return true
        end
        o.SetFontObject = function(self, anderer)
            if type(anderer) == "table" then
                self._pfad, self._groesse = anderer._pfad, anderer._groesse
            end
        end
        o.CopyFontObject = function(self, anderer)
            if type(anderer) == "table" then
                self._pfad, self._groesse = anderer._pfad, anderer._groesse
            end
        end
        return o
    end

    -- Die Namen, die auf BEIDEN Clients belegt sind. Absichtlich nicht
    -- alle aus der Wunschliste von Schriftwahl.lua: fehlende Namen sind
    -- der Normalfall, und der Trockenlauf soll beide Fälle sehen.
    for _, n in ipairs({
        "GameFontHighlightSmall", "GameFontHighlight", "GameFontHighlightLarge",
        "GameFontNormalSmall", "GameFontNormal", "GameFontNormalLarge",
        "GameFontDisableSmall", "GameFontDisable", "GameFontGreen", "GameFontRed",
        "NumberFontNormalSmall", "NumberFontNormal", "NumberFontNormalLarge",
        "SystemFont_Small", "ChatFontNormal", "QuestFont", "QuestTitleFont",
        "Game11Font", "Game13Font", "GameTooltipText",
    }) do
        u[n] = Stube.Schriftobjekt(n, "Fonts\\FRIZQT__.TTF", 12)
    end

    if not welt.keinCreateFont then
        u.CreateFont = function(name)
            if type(name) ~= "string" or name == "" then return nil end
            local o = Stube.Schriftobjekt(name, nil, 12)
            -- Wie im Spiel: der Name wird global angemeldet.
            u[name] = o
            return o
        end
    end

    -------------------------------------------------
    -- Die Minimap
    --
    -- Der Rahmen heißt im Spiel GLOBAL "Minimap"
    -- (Blizzard_Minimap/Mainline/Minimap.xml:195 auf Forever,
    -- :178 auf Midnight -- <Minimap name="Minimap" ...>), und seine
    -- Maße stehen in derselben Zeile daneben: <Size x="198" y="198"/>.
    -- Genau diese 198 stehen hier, nicht eine runde Zahl: der
    -- Rückfall in Oberflaeche/Minimapknopf.lua nimmt dieselben 198,
    -- und mit einer anderen Zahl hier wäre im Trockenlauf nicht zu
    -- sehen, ob gemessen oder zurueckgefallen wurde.
    --
    -- Die Lage ist frei gewählt, aber NICHT die Bildmitte: eine
    -- Mitte bei (0,0) liesse einen Vorzeichenfehler in der
    -- Winkelrechnung durchgehen.
    --
    -- welt.ohneMinimap: es gibt den Rahmen gar nicht. Das ist der
    -- Client, auf dem Blizzard_Minimap (noch) nicht geladen ist.
    if not welt.ohneMinimap then
        local mini = Stube.Attrappe("Minimap", "Minimap")
        mini._breite, mini._hoehe = 198, 198
        mini._links, mini._unten = 1200, 700
        mini._ebene = 3
        -- Die Karte hat ihre EIGENE Skala. Sie gehört hierher und
        -- nicht in die allgemeine Attrappe (die gibt 1): wer den
        -- Mauszeiger in Rahmenmasse umrechnet, teilt durch genau
        -- diese Zahl, und mit 1 wäre die Division in keinem
        -- Trockenlauf zu sehen. welt.minimapSkala stellt sie.
        mini.GetEffectiveScale = function() return welt.minimapSkala or 1 end
        u.Minimap = mini
        welt.minimap = mini
    end

    -------------------------------------------------
    -- Das Hinweisfenster
    --
    -- Es kann fehlen: Blizzard_GameTooltip ist ein eigenes Addon (es
    -- steht in beiden Blizzard_Minimap.toc als Dep). welt.ohneTooltip
    -- stellt den Client ohne.
    --
    -- SetOwner WIRFT ohne Besitzer -- das Spiel auch ("Usage:
    -- GameTooltip:SetOwner(owner, anchor)"). Eine Attrappe, die das
    -- hinnimmt, liesse einen Aufruf ohne Besitzer durchgehen, und im
    -- Spiel blieb der Hinweis dann aus.
    if not welt.ohneTooltip then
        local tipp = Stube.Attrappe("GameTooltip", "GameTooltip")
        tipp._zeilen = {}
        tipp.SetOwner = function(self, besitzer, anker)
            if type(besitzer) ~= "table" then
                error("GameTooltip:SetOwner braucht einen Besitzer")
            end
            self._besitzer, self._anker = besitzer, anker
            self._zeilen = {}
        end
        tipp.ClearLines = function(self) self._zeilen = {} end
        tipp.SetText = function(self, text)
            self._zeilen = {text}
        end
        tipp.AddLine = function(self, text)
            self._zeilen[#self._zeilen + 1] = text
        end
        tipp.Show = function(self) self._gezeigt = true end
        tipp.Hide = function(self) self._gezeigt = false end
        tipp.IsShown = function(self) return self._gezeigt and true or false end
        tipp._gezeigt = false
        u.GameTooltip = tipp
        welt.tooltip = tipp
    end

    if not welt.ohneSettings then
        u.Settings = {
            VarType = {Boolean = "boolean", String = "string", Number = "number"},
            RegisterVerticalLayoutCategory = function(name)
                local k = Stube.Attrappe("SettingsCategory", name)
                k.GetID = function() return 42 end
                k.SetShouldSortAlphabetically = function() end
                return k, Stube.Attrappe("SettingsLayout")
            end,
            RegisterAddOnCategory = function() end,
            -- WAS ANGEMELDET WURDE, WIRD MITGESCHRIEBEN. Die
            -- Attrappe gab vorher nur ein Objekt zurück -- damit
            -- war "dieser Haken wurde WEGGELASSEN" von "dieser Haken
            -- ist da" nicht zu unterscheiden, und das Spiel kennt
            -- seine angemeldeten Einstellungen sehr wohl. Eine
            -- Attrappe, die weniger hergibt als das Spiel, prüft
            -- den Fall nicht.
            --
            -- UND SIE SCHREIBT IN DIE TABELLE, so wie das Spiel:
            -- RegisterAddOnSetting legt einen fehlenden Schlüssel
            -- mit der Vorgabe an (darauf baut Oberfläche/
            -- Einstellungen.lua ausdrücklich). Genau deshalb kommt
            -- dieser Weg an keinem Riegel von Sana vorbei.
            RegisterAddOnSetting = function(_, variable, schluessel,
                                            tabelle, _, name, vorgabe)
                local e = Stube.Attrappe("Setting", variable)
                e.GetValue = function() return vorgabe end
                e.SetValueChangedCallback = function() end
                if type(tabelle) == "table" and schluessel ~= nil
                    and tabelle[schluessel] == nil
                then
                    tabelle[schluessel] = vorgabe
                end
                Stube.einstellungen = Stube.einstellungen or {}
                Stube.einstellungen[#Stube.einstellungen + 1] = {
                    variable = variable, schluessel = schluessel,
                    tabelle = tabelle, name = name, vorgabe = vorgabe,
                }
                return e
            end,
            RegisterProxySetting = function(_, variable, _, name, vorgabe)
                local e = Stube.Attrappe("Setting", variable)
                e.GetValue = function() return vorgabe end
                e.SetValueChangedCallback = function() end
                return e
            end,
            CreateCheckbox = function() return Stube.Attrappe("Initializer") end,
            CreateSlider = function() return Stube.Attrappe("Initializer") end,
            CreateDropdown = function() return Stube.Attrappe("Initializer") end,
            CreateColorSwatch = function() return Stube.Attrappe("Initializer") end,
            CreateSliderOptions = function() return Stube.Attrappe("SliderOptions") end,
            CreateControlTextContainer = function()
                local c = Stube.Attrappe("TextContainer")
                c.Add = function() end
                c.GetData = function() return {} end
                return c
            end,
            OpenToCategory = function() return true end,
            GetValue = function() return nil end,
            SetValue = function() end,
            GetSetting = function() return nil end,
        }
    end
    -- Genau EINE der drei C_SpellBook-Funktionen wegnehmen (siehe
    -- oben). Nach dem Bauen, weil eine Tabellenliteral-Zeile
    -- "diesen Schlüssel gibt es nicht" nicht ausdrücken kann.
    if u.C_SpellBook and type(welt.ohneBuchteil) == "string" then
        u.C_SpellBook[welt.ohneBuchteil] = nil
    end

    u._G = u
    u.welt = welt
    -- Die Attrappe eines FontStrings entsteht auch außerhalb von
    -- Stube.Laden und hat die Umgebung darum nicht im Griff; für
    -- SetFontObject braucht sie aber das Schriftobjekt zu einem Namen.
    -- Wie bei Stube.welt genügt der letzte Stand: die Trockenläufe
    -- laden ihre Welten der Reihe nach.
    -- welt.ohneGlobal: EINZELNE GLOBALE WEGNEHMEN, wie welt.ohneVorlage
    -- es mit den Vorlagen tut. Gebraucht seit 0.35.0: die Auswahlliste
    -- hängt nicht mehr an einer Vorlage, sondern an MenuUtil -- ihr
    -- Rückfall wäre ohne diesen Schalter in KEINER Welt zu
    -- erreichen, auch nicht unter KARG=1 (das nimmt nur die Vorlagen,
    -- nicht die Globalen; dieselbe Trennung wie bei K.rollfach).
    if type(welt.ohneGlobal) == "table" then
        for name in pairs(welt.ohneGlobal) do
            u[name] = nil
        end
    end

    -- EIN CLIENT VOR 12.0 (0.44.0). Weder den Heilvorschau-Rechner
    -- noch die Funktion, die ihn füllt -- und zwar hier
    -- ausdrücklich gelöscht statt im Konstruktor bedingt gesetzt:
    -- "welt.ohneRechner and nil or f" gibt IMMER f.
    if welt.ohneRechner then
        u.CreateUnitHealPredictionCalculator = nil
        u.UnitGetDetailedHealPrediction = nil
    end

    Stube.G = u
    return u
end

-------------------------------------------------
-- Die Ladeliste: TOC, dazu eine Datei, die noch nicht darin steht
--
-- Es gibt EINE Ladeliste, und das ist die TOC. Eine neue Datei steht
-- dort aber erst, wenn der Eintrag von Hand dazukommt -- an den TOC
-- geschieht bei einer Auslieferung noch anderes (die Version), und
-- darum fasst ein Bauschritt sie nicht an. Pruefung/gerippe_dry.lua
-- hat dafür die Ausnahme NOCH_NICHT.
--
-- HIER UND NICHT IN JEDEM TROCKENLAUF, aus einem gemessenen Grund:
-- Pruefung/minimap_dry.lua hatte diese Rechnung lokal, und als die
-- zweite Datei dazukam, wäre sie ein zweites Mal abgeschrieben
-- worden. Ein abgeschriebenes Muster ist eines, das beim nächsten
-- Nachdenken nur in einer der Kopien lernt.
--
-- IDEMPOTENT: steht die Datei schon in der TOC, wird sie NICHT
-- doppelt geladen. Sonst feuerte ihr Lauscher zweimal, und der Lauf
-- wäre rot, obwohl am Code nichts falsch ist -- genau der Fall, den
-- minimap_dry.lua beschrieben hat.
--
-- Zurück kommen die Liste UND die Zahl der Treffer von "davor": ein
-- Trockenlauf soll sagen können, dass die Datei wirklich an der
-- gemeinten Stelle liegt und nicht stillschweigend hinten.
-- Welche XML-Vorlagen des Addons von einer Secure-Vorlage erben. Aus
-- den XML-Dateien beider TOC gelesen; fehlt etwas, bleibt die Liste
-- leer (dann gilt nur der Name der Vorlage selbst).
Stube.sichereVorlagen = {}
function Stube.SichereVorlagenLesen(wurzel)
    local gefunden = {}
    for _, toc in ipairs({"Sana.toc", "Sana_Camelot.toc"}) do
        local f = io.open(wurzel .. "/" .. toc)
        if f then
            local t = f:read("*a"); f:close()
            for zeile in t:gmatch("[^\r\n]+") do
                if not zeile:match("^##") and zeile:match("%.xml%s*$") then
                    local rel = (zeile:gsub("\\", "/"):gsub("%s+$", ""))
                    local x = io.open(wurzel .. "/" .. rel)
                    if x then
                        local xml = x:read("*a"); x:close()
                        for kopf in xml:gmatch("<%a+%s[^>]*>") do
                            local name = kopf:match('name="([^"]+)"')
                            local erbt = kopf:match('inherits="([^"]+)"')
                            if name and erbt and erbt:find("Secure", 1, true) then
                                gefunden[name] = true
                            end
                        end
                    end
                end
            end
        end
    end
    Stube.sichereVorlagen = gefunden
    return gefunden
end

function Stube.AusToc(wurzel, name)
    local f = assert(io.open(wurzel .. "/" .. name), name .. " fehlt")
    local t = f:read("*a"); f:close()
    local liste = {}
    for zeile in t:gmatch("[^\r\n]+") do
        if not zeile:match("^##") and zeile:match("%.lua%s*$") then
            liste[#liste + 1] = (zeile:gsub("\\", "/"):gsub("%s+$", ""))
        end
    end
    return liste
end

function Stube.Ladeliste(wurzel, name, neu, davor)
    local roh = Stube.AusToc(wurzel, name)
    local liste, schonDrin, gesetzt = {}, false, false
    for _, rel in ipairs(roh) do
        if rel == neu then
            schonDrin = true
            liste[#liste + 1] = rel
        else
            liste[#liste + 1] = rel
            if rel == davor and not schonDrin then
                liste[#liste + 1] = neu
                gesetzt = true
            end
        end
    end
    if schonDrin then
        -- Der Eintrag ist von Hand dazugekommen. Dann steht die Datei
        -- an ihrem endgueltigen Platz, und hier ist nichts zu tun.
        local n = 0
        for _, rel in ipairs(liste) do if rel == neu then n = n + 1 end end
        return liste, "in der TOC", n
    end
    if not gesetzt then
        liste[#liste + 1] = neu
        return liste, "hinten angehängt", 1
    end
    local n = 0
    for _, rel in ipairs(liste) do if rel == neu then n = n + 1 end end
    return liste, "vor " .. tostring(davor), n
end

-- Lädt die echten Dateien der Reihe nach in eine Umgebung.
function Stube.Laden(wurzel, dateien, welt)
    Stube.welt = welt
    -- Je Lauf eine frische Liste: ein Lauf, der zweimal lädt, soll
    -- die Anmeldungen des ersten nicht mitzaehlen.
    Stube.einstellungen = {}
    Stube.verboten = {}
    Stube.gemeldet = {}
    Stube.SichereVorlagenLesen(wurzel)
    local u = Stube.Umgebung(welt)
    -- GLOBALE DES CLIENTS, VOR DEM LADEN gesetzt (0.82.0): Blizzards
    -- Texte (READY_CHECK ...) stehen im Spiel da, bevor ein Addon
    -- laedt, und Sana liest sie beim Laden in seine Namenstabellen.
    -- Nach dem Laden gesetzt, kaemen sie zu spaet.
    if type(welt) == "table" and type(welt.globale) == "table" then
        for k, v in pairs(welt.globale) do u[k] = v end
    end
    local S = nil
    Stube.ladend = true
    for _, rel in ipairs(dateien) do
        local pfad = wurzel .. "/" .. rel
        local f = assert(io.open(pfad, "rb"), rel .. " fehlt")
        local quelle = f:read("*a"); f:close()
        local chunk = assert(loadstring(quelle, "@" .. rel))
        setfenv(chunk, u)
        if S then
            chunk("Sana", S)
        else
            -- Die erste Datei (Kennung) legt S selbst an.
            S = {}
            chunk("Sana", S)
            S = u._G["Sana"] or S
        end
    end
    Stube.ladend = nil
    return S, u
end

-- BAUSTEINE EINER SEITE EINSAMMELN, rekursiv durch die Rollfaecher.
--
-- Dieses Muster stand in voll_dry und in modulseiten_dry je einmal
-- abgeschrieben, und ein abgeschriebenes Muster wird beim nächsten
-- Nachdenken nur in EINER Kopie gelernt (Regel 8). Neue Laeufe nehmen
-- diesen hier; die beiden alten bleiben, wo sie sind -- sie laufen,
-- und sie anzufassen wäre Risiko ohne Gewinn.
--
--   feld: "haken", "knopf", "liste", "kasten", "regler" ...
--   text: optional, trifft nur Bausteine, deren Beschriftung ihn
--         enthält. Ohne text kommen alle.
function Stube.Bausteine(inhalt, feld, text, treffer)
    treffer = treffer or {}
    if type(inhalt) ~= "table" then return treffer end
    for _, b in ipairs(inhalt._sanaBausteine or {}) do
        local w = b[feld]
        if w then
            if text == nil then
                treffer[#treffer + 1] = b
            else
                local function passt(x)
                    return type(x) == "string" and x:find(text, 1, true) ~= nil
                end
                if passt(w._text)
                    or (w.sanaText and passt(w.sanaText._text))
                    or (w.Text and passt(w.Text._text))
                    or (w.text and passt(w.text._text))
                    or (b.marke and passt(b.marke._text)) then
                    treffer[#treffer + 1] = b
                end
            end
        end
        for _, fach in ipairs(b._sanaFaecher or {}) do
            Stube.Bausteine(fach, feld, text, treffer)
        end
    end
    return treffer
end

return Stube
