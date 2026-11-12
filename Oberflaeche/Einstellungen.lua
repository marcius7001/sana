--[[
Einstellungen: der Eintrag bei Blizzard -- und sonst fast nichts.

Warum hier so wenig steht: Blizzards Settings-System kennt genau drei
Werttypen (Boolean, String, Number), kein Textfeld, keine Reiter, keine
freie Anordnung und keine Vorschau. Für eine Heileranzeige, die über
Farben, Radien und Anordnungen gestellt wird, reicht das nicht.

Warum hier trotzdem etwas steht: dort sucht der Nutzer zuerst, die Suche
des Panels findet unsere Einstellungsnamen, und die Standardtaste kommt
umsonst. Also liegen hier die wenigen Schalter, die wirklich global
sind, und ein Knopf in die Werkstatt.

Settings kann auf einem Client ganz fehlen. Dann läuft die Datei still
durch und das eigene Fenster bleibt der einzige Weg -- darum wird hier
nichts angemeldet, was das Fenster zum Laufen braucht.
]]
local _, S = ...

S.oberflaeche = S.oberflaeche or {}
local E = {}
S.oberflaeche.einstellungen = E

local Sp = S.kern.speicher

E.kategorie = nil

-- Das Fenster wird später geladen als diese Datei; also erst beim
-- Klick nachsehen, nicht beim Anmelden.
local function Werkstatt()
    local f = S.oberflaeche.fenster
    if f and type(f.Umschalten) == "function" then return f end
    return nil
end

local function Oeffnen()
    local f = Werkstatt()
    if f then
        f.Umschalten()
    else
        print("|cff66ccff" .. S.NAME .. "|r Fenster steht nicht bereit")
    end
end
E.Oeffnen = Oeffnen

-------------------------------------------------
-- Ein Haken, dessen Wert direkt in SanaDB landet
--
-- RegisterAddOnSetting schreibt selbst in die übergebene Tabelle und
-- legt ein fehlendes nil mit der Vorgabe an. Wir hängen nur an, was
-- danach geschehen soll. Fehlt der Abschnitt in den Vorgaben, wird der
-- Schalter weggelassen statt die Tabelle hier nachzubauen -- Vorgaben
-- gehören nach Kern/Speicher.lua.
-------------------------------------------------
local function Schalter(kategorie, abschnitt, schluessel, name, vorgabe, danach,
                        rahmen)
    -- Je Rahmen seit 0.7.1: vier Bereiche liegen nicht mehr oben unter
    -- SanaDB. Blizzards Tafel hat je Einstellung EINEN Haken und kein
    -- Feld für "welcher Rahmen" -- also nennt der Aufrufer den Rahmen,
    -- und die Beschriftung sagt, welcher es ist. Sechs Haken je Wert
    -- wären in dieser Tafel unbrauchbar; das Fenster von Sana hat die
    -- Rahmenauswahl.
    local tabelle
    if rahmen then
        -- GEERBT HEISST HIER: KEIN HAKEN, seit 0.16.0.
        --
        -- RegisterAddOnSetting bekommt die TABELLE und schreibt
        -- selbst hinein -- einmal beim Anmelden geholt, und danach
        -- kommt dieser Weg an keinem Riegel von Sana mehr vorbei.
        -- Erbt dieser Rahmen den Abschnitt, liefert Sp.Rahmenteil die
        -- Tabelle der QUELLE, und Blizzards Haken aenderte sie --
        -- samt jedem anderen Erben. Lieber kein Haken als einer, der
        -- etwas anderes stellt, als er sagt; das Fenster von Sana hat
        -- die Seite "Vererbung" und sperrt dort richtig.
        --
        -- Der umgekehrte Fall bleibt offen und ist der harmlose: wer
        -- die Vererbung NACH dem Anmelden einstellt, hat hier einen
        -- Haken, der in den eigenen (dann ungelesenen) Abschnitt
        -- schreibt. Er wirkt nicht; er zerstoert nichts.
        if type(Sp.Erbt) == "function" and Sp.Erbt(rahmen, abschnitt) then
            return nil
        end
        tabelle = Sp.Rahmenteil and Sp.Rahmenteil(rahmen, abschnitt) or nil
    else
        tabelle = Sp.Teil(abschnitt)
    end
    if type(tabelle) ~= "table" then return nil end

    local variable = S.PRAEFIX .. "_" .. (rahmen and (rahmen .. "_") or "")
        .. abschnitt .. "_" .. schluessel
    local ok, einstellung = pcall(Settings.RegisterAddOnSetting, kategorie,
        variable, schluessel, tabelle, Settings.VarType.Boolean, name, vorgabe)
    if not ok or not einstellung then return nil end

    if danach then
        einstellung:SetValueChangedCallback(function() danach() end)
    end
    pcall(Settings.CreateCheckbox, kategorie, einstellung, nil)
    return einstellung
end

-------------------------------------------------
-- Der Knopf in der Vertikalliste
--
-- Blizzards eigener Weg dafür ist CreateSettingsButtonInitializer; es
-- gibt in einer Vertikalliste keinen anderen. Dort steckt ein
-- assert(addSearchTags ~= nil), nil ist also verboten -- darum
-- ausdrücklich true, damit der Knopf auch gefunden wird.
-------------------------------------------------
local function KnopfEinhaengen(layout)
    if type(CreateSettingsButtonInitializer) ~= "function" then return false end
    if type(layout) ~= "table" or type(layout.AddInitializer) ~= "function" then
        return false
    end

    local ok, anfang = pcall(CreateSettingsButtonInitializer,
        S.NAME .. "-Fenster", "Öffnen", Oeffnen, nil, true)
    if not ok or not anfang then return false end

    return pcall(layout.AddInitializer, layout, anfang) and true or false
end

-- Notbehelf ohne Knopf: ein Haken, der beim Einschalten das Fenster
-- aufmacht. Über eine Proxy-Einstellung, deren Leser immer false
-- liefert -- so stellt sich der Haken beim nächsten Aufbau der Liste
-- selbst zurück und es wird nichts gespeichert.
local function HakenNotbehelf(kategorie)
    local variable = S.PRAEFIX .. "_fensterOeffnen"
    local ok, einstellung = pcall(Settings.RegisterProxySetting, kategorie,
        variable, Settings.VarType.Boolean, "Fenster öffnen", false,
        function() return false end,
        function(wert) if wert then Oeffnen() end end)
    if not ok or not einstellung then return false end
    return pcall(Settings.CreateCheckbox, kategorie, einstellung, nil) and true or false
end

-------------------------------------------------
-- Anmelden
-------------------------------------------------
function E.Anmelden()
    if E.kategorie then return E.kategorie end
    if type(Settings) ~= "table" then return nil end
    if type(Settings.RegisterVerticalLayoutCategory) ~= "function" then return nil end
    if type(Settings.VarType) ~= "table" then return nil end

    local ok, kategorie, layout = pcall(Settings.RegisterVerticalLayoutCategory, S.NAME)
    if not ok or not kategorie then return nil end

    -- Die Module werden später geladen als diese Datei; die Rückrufe
    -- laufen erst bei einem Klick, sehen aber trotzdem erst nach.
    Schalter(kategorie, "gruppe", "senkrecht", "Senkrecht anordnen", true,
        function()
            local G = S.rahmen.gruppe
            if G and type(G.Auslegen) == "function" then G.Auslegen() end
        end)
    -- "Rand zeigen (Gruppenrahmen)" STAND HIER BIS ZUM RUECKBAU DES
    -- KNOPFGRUNDES. Der Haken schrieb aussehen.randAn, und diesen
    -- Schlüssel gibt es nicht mehr: der Knopfgrund ist ein Indikator
    -- geworden, Rand und Schatten sind Einstellungen seines Eintrags
    -- (Designer). ERSETZT WIRD ER NICHT -- ein Haken hier kann nur
    -- einen Schlüssel je Rahmen stellen, und von Hintergründen kann
    -- es jetzt mehrere je Knopf geben. Welchen sollte er meinen?
    --
    -- Was bleibt, ist der eine Weg: der Katalog im Designer. Der
    -- Knopf "Öffnen" darunter führt dorthin.
    E.knopfEcht = KnopfEinhaengen(layout)
    if not E.knopfEcht then HakenNotbehelf(kategorie) end

    pcall(Settings.RegisterAddOnCategory, kategorie)
    E.kategorie = kategorie
    return kategorie
end

-- Öffnet Blizzards Panel bei unserer Kategorie. Für /sana blizz.
function E.PanelOeffnen()
    local kategorie = E.kategorie or E.Anmelden()
    if not kategorie or type(Settings.OpenToCategory) ~= "function" then
        return false
    end
    return pcall(Settings.OpenToCategory, kategorie:GetID(), nil) and true or false
end

-- Eigener Lauscher, damit Sana.lua nichts davon wissen muss. PLAYER_LOGIN
-- liegt nach den gespeicherten Variablen; Sp.Teil lädt notfalls selbst.
local lauscher = CreateFrame("Frame")
lauscher:RegisterEvent("PLAYER_LOGIN")
lauscher:SetScript("OnEvent", function() E.Anmelden() end)
