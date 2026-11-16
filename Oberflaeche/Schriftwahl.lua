--[[
Schriftwahl: die Schrift wird GEWÄHLT, nicht getippt.

WAS DARAN FALSCH WAR. Das Feld "Schrift" eines Indikators war ein
freies Textfeld mit vier Vorschlägen. Wer es benutzen wollte, musste
den Namen eines Schriftobjekts kennen UND richtig tippen, und sah erst
hinterher am Indikator, was dabei herauskam. Ein Tippfehler sah aus wie
ein kaputter Indikator: Rahmen/Indikator.lua prüft `_G[schrift]` und
fällt still auf GameFontHighlightSmall zurück.

Darum hier zwei Dinge:

  F.Schriftwahl   ein Baustein für das Fenster: zeigt den Namen UND
                  einen Probetext in genau dieser Schrift, daneben
                  einen Knopf.
  Sw.Oeffnen      ein eigenes Fenster mit einer Liste, in der JEDE
                  ZEILE IN IHRER EIGENEN SCHRIFT steht. Das ist der
                  ganze Punkt -- man sieht die Schrift, bevor man sie
                  nimmt.

WELCHE SCHRIFTEN ES GIBT, WIRD ZUR LAUFZEIT GEFRAGT, nicht
festgeschrieben: auf Forever fehlen Schriftobjekte, die es auf Midnight
gibt, und umgekehrt. Zwei Quellen:

  1. SCHRIFTOBJEKTE in _G. Jeder Name aus OBJEKTE wird einzeln
     geprüft -- `_G["Irgendwas"]` kann alles sein, also muss es eine
     Tabelle mit GetFont und SetFont sein.
  2. SCHRIFTDATEIEN (Fonts\FRIZQT__.TTF und die drei anderen). Dass sie
     auf beiden Clients liegen, ist NICHT belegt. Geprüft wird darum
     nicht die Datei, sondern der Versuch: SetFont gibt laut Blizzards
     Doku einen Erfolgswert zurück, und wo der fehlt, wird der Pfad mit
     GetFont zurückgelesen. Was nicht trägt, kommt nicht in die Liste
     und steht in Sw.Bericht().

WARUM EIGENE SCHRIFTOBJEKTE UND KEIN EIGENES NAMENSSCHEMA. Gespeichert
wird in `eintrag.schrift` der NAME EINES SCHRIFTOBJEKTS, und
Rahmen/Indikator.lua prüft ihn mit `_G[schrift]`. Ein Pfad würde dort
durchfallen. Also legt diese Datei für jede tragende Datei zur Laufzeit
ein Schriftobjekt an (CreateFont) und speichert dessen Namen --
Rahmen/Indikator.lua braucht dafür keine Zeile Änderung. CreateFont ist
in der belegten Liste nicht enthalten; es wird darum zur Laufzeit
geprüft, und zwar doppelt: die Funktion muss es geben, UND das
entstandene Objekt muss wirklich unter seinem Namen in _G stehen. Fehlt
eines von beiden, bleiben nur die reinen Schriftobjekte, und das sagt
der Bericht.

GRÖSSE UND UMRISS bringt ein Schriftobjekt mit. Die GRÖSSE ist seit
0.9.4 trotzdem einstellbar, und zwar genau so, wie es hier vorgesehen
war: als ZWEITES Feld in V.FELDER (Kern/Vorlage.lua, "schriftGroesse").
Diese Datei hat damit nichts zu tun -- sie wählt weiter nur das Objekt.
Angewendet wird die Größe in Rahmen/Indikator.lua (dort steht, warum
über SetFontHeight am FontString und nie am Schriftobjekt), gestellt
wird sie im Regler neben dieser Schriftwahl (Oberflaeche/Designer.lua).
Der UMRISS bleibt Sache des Objekts.

DAS FENSTER ROLLT, und das widerspricht der Vorgabe für Fenster.lua
nicht: dort ging es um die SEITEN im Hauptfenster, in denen ein
Bedienelement halb unter dem Rand hängen kann. Hier ist eine Liste
gleichförmiger Zeilen in einem eigenen Fenster, das sich beim Wählen
wieder schließt. Gerollt wird mit Mausrad UND zwei Blätterknöpfen: das
Rad ist bequem, die Knöpfe sind sichtbar und tragen auch dort, wo
EnableMouseWheel nicht anspricht.

FEST ÜBER DER MITTE, nicht verschiebbar. Grund: eine gemerkte Position
bräuchte einen eigenen Abschnitt in Kern/Speicher.lua, und das Fenster
steht nur die wenigen Sekunden offen, die eine Wahl dauert. Verankert
wird an der Mitte des Hauptfensters, wenn es steht -- dann liegt die
Liste dort, wo gerade gearbeitet wird, und folgt ihm beim Ziehen.
Eltern bleibt UIParent, wie überall in der Oberfläche.
]]
local _, S = ...

S.oberflaeche = S.oberflaeche or {}
local Sw = {}
S.oberflaeche.schriftwahl = Sw

local F = S.oberflaeche.fenster
local P = S.kern.pixel
local W = S.kern.werte
local Sp = S.kern.speicher

-------------------------------------------------
-- Maße
-------------------------------------------------
local BREITE = 380
local RAND = 12
local KOPF = 36
local ZEILE = 24                -- Höhe einer Listenzeile
local ZEILEN = 12               -- so viele Zeilen hat die Liste
local NAME_BREITE = 140         -- linke Spalte: der Name
local LISTE_HOEHE = ZEILEN * ZEILE

-- Senkrechte Lage, von oben gezählt. Alles hängt am Fensterrand,
-- nicht aneinander -- eine Kette wäre hier nur schwerer zu lesen.
local LISTE_Y = -KOPF
local BLATT_Y = LISTE_Y - LISTE_HOEHE - 6
local PFAD_Y = BLATT_Y - 28
local HINWEIS_Y = PFAD_Y - 28
local HOEHE = -HINWEIS_Y + 34 + RAND

local HALTER_HOEHE = 40         -- der Baustein F.Schriftwahl
local KNOPF_BREITE = 62

local MARKE = {0.20, 0.40, 0.65, 0.85}      -- wie in Fenster.lua
local UEBER = {1, 1, 1, 0.12}               -- Fläche unter der Maus
local GOLD = {1, 0.82, 0, 1}

-- Der Rückfall. Dieselbe Schrift wie in Rahmen/Indikator.lua: sie gibt
-- es auf beiden Clients, und ein FontString ohne Schrift zeigt gar
-- nichts.
local RUECKFALL = "GameFontHighlightSmall"

-- Probetext: deutsch, mit Umlauten, Ziffern und einem Prozentzeichen.
-- Wer eine Schrift für Zahlen sucht, sieht die Ziffern; wer einen Namen
-- anzeigen will, sieht die Umlaute.
Sw.PROBE = "Nolaf 84% ÄÖÜäöüß 123"

-------------------------------------------------
-- Was dieser Client an Schriftobjekten haben KÖNNTE
--
-- Eine Wunschliste, kein Versprechen: jeder Name wird einzeln geprüft.
-- Die Namen stehen in der Reihenfolge, in der sie jemandem nützen --
-- erst die Alltagsschriften, dann Zahlen, dann die verzierten, dann die
-- Größenreihe.
-------------------------------------------------
local OBJEKTE = {
    {name = "GameFontHighlightSmall",   text = "Hell, klein"},
    {name = "GameFontHighlight",        text = "Hell"},
    {name = "GameFontHighlightLarge",   text = "Hell, groß"},
    {name = "GameFontNormalSmall",      text = "Normal, klein"},
    {name = "GameFontNormal",           text = "Normal"},
    {name = "GameFontNormalLarge",      text = "Normal, groß"},
    {name = "GameFontNormalHuge",       text = "Normal, sehr groß"},
    {name = "GameFontDisableSmall",     text = "Grau, klein"},
    {name = "GameFontDisable",          text = "Grau"},
    {name = "GameFontGreen",            text = "Grün"},
    {name = "GameFontRed",              text = "Rot"},
    {name = "NumberFontNormalSmall",    text = "Zahlen, klein"},
    {name = "NumberFontNormal",         text = "Zahlen"},
    {name = "NumberFontNormalLarge",    text = "Zahlen, groß"},
    {name = "NumberFontNormalHuge",     text = "Zahlen, sehr groß"},
    {name = "NumberFontNormalYellow",   text = "Zahlen, gelb"},
    {name = "SystemFont_Small",         text = "System, klein"},
    {name = "SystemFont_Shadow_Med1",   text = "System mit Schatten"},
    {name = "SystemFont_Outline_Small", text = "System mit Umriss"},
    {name = "ChatFontNormal",           text = "Chat"},
    {name = "QuestFont",                text = "Quest (verziert)"},
    {name = "QuestTitleFont",           text = "Questtitel (verziert)"},
    {name = "ZoneTextFont",             text = "Gebietsname (groß)"},
    {name = "SubZoneTextFont",          text = "Untergebiet"},
    {name = "Game11Font",               text = "Game 11"},
    {name = "Game13Font",               text = "Game 13"},
    {name = "Game15Font",               text = "Game 15"},
    {name = "Game18Font",               text = "Game 18"},
    {name = "Game24Font",               text = "Game 24"},
    {name = "Game30Font",               text = "Game 30"},
    {name = "GameTooltipText",          text = "Tooltip"},
}

-- Schriftdateien, die das Spiel mitbringt. Ob sie auf BEIDEN Clients
-- liegen, ist nicht belegt -- geprüft wird jede einzeln mit SetFont.
-- Je Datei zwei Größen: mehr wäre eine Größenauswahl, und die gehört
-- in ein zweites Feld der Vorlage, nicht hierher.
local DATEIEN = {
    {kennung = "Friz",     pfad = "Fonts\\FRIZQT__.TTF", text = "Friz Quadrata (Standard)"},
    {kennung = "Arialn",   pfad = "Fonts\\ARIALN.TTF",   text = "Arial Narrow (schmal)"},
    {kennung = "Morpheus", pfad = "Fonts\\MORPHEUS.TTF", text = "Morpheus (verziert)"},
    {kennung = "Skurri",   pfad = "Fonts\\SKURRI.TTF",   text = "Skurri"},
}
local GROESSEN = {12, 18}
local FLAGGEN = ""              -- kein Umriss; der Umriss gehört zur Größe

-------------------------------------------------
-- Zustand
-------------------------------------------------
local rahmen, listeFach, standText, pfadKasten, hinweisText
local zeilen = {}               -- lückenlose Liste der Zeilenrahmen
local liste = nil               -- Ergebnis von Sw.Schriften(), gemerkt
local offen = nil               -- die Liste DIESES Öffnens
local oben = 1                  -- erster sichtbarer Eintrag
local gewaehlt = nil            -- Name der gerade gewählten Schrift
local ruf = nil                 -- wählen(name) des Aufrufers
local eigenZaehler = 0

-- Was der Bericht erzählen soll. Gesammelt beim Bauen der Liste, damit
-- /sana schriften nicht alles nachrechnen muss.
local befund = {
    objekte = 0, objekteFehlend = {}, pfadLesbar = 0,
    dateien = {}, createFont = nil, eigene = 0, rad = nil, kasten = nil,
}

Sw.zeilen = zeilen              -- damit ein Trockenlauf hineinsehen kann

-------------------------------------------------
-- Schriftobjekte prüfen und anlegen
-------------------------------------------------

-- `_G["Irgendwas"]` kann alles sein: ein Rahmen, eine Zahl, eine
-- Funktion eines anderen Addons. Darum die drei Fragen, die ein
-- Schriftobjekt beantworten muss.
local function Schriftobjekt(name)
    if type(name) ~= "string" or name == "" then return nil end
    local o = _G[name]
    if type(o) ~= "table" then return nil end
    if type(o.GetFont) ~= "function" then return nil end
    if type(o.SetFont) ~= "function" then return nil end
    return o
end
Sw.Schriftobjekt = Schriftobjekt

function Sw.IstSchrift(name)
    return Schriftobjekt(name) ~= nil
end

-- Trägt diese Datei? SetFont gibt laut Blizzards Doku einen
-- Erfolgswert zurück. W.Ruf und nicht W.Gelingt: hier wird der
-- Rückgabewert gebraucht, nicht nur das Durchlaufen. nil heißt dabei
-- "geworfen ODER nichts geliefert" -- und weil "nichts geliefert" auf
-- einem Client ohne diesen Rückgabewert der Normalfall wäre, wird dann
-- der Pfad zurückgelesen. Zwei Belege, einer genügt.
local function Traegt(objekt, pfad, groesse)
    local antwort = W.Ruf(objekt.SetFont, objekt, pfad, groesse, FLAGGEN)
    if antwort == true then return true, "SetFont" end
    if antwort == false then return false, "SetFont sagt nein" end
    local gesetzt = W.Ruf(objekt.GetFont, objekt)
    if type(gesetzt) == "string" and gesetzt:lower() == pfad:lower() then
        return true, "GetFont"
    end
    return false, "kein Beleg"
end

-- Ein Schriftobjekt für eine Datei. Der Name wird gespeichert, nicht
-- der Pfad -- siehe Dateikopf.
local function Anlegen(name, pfad, groesse)
    if type(CreateFont) ~= "function" then
        befund.createFont = false
        return nil, "CreateFont fehlt"
    end
    befund.createFont = true

    local objekt = Schriftobjekt(name)
    if not objekt then
        objekt = W.Ruf(CreateFont, name)
        if type(objekt) ~= "table" or type(objekt.SetFont) ~= "function" then
            return nil, "CreateFont liefert kein Schriftobjekt"
        end
        -- Rahmen/Indikator.lua prüft `_G[schrift]`. Ein Objekt, das
        -- nicht unter seinem Namen in _G steht, wäre dort unsichtbar --
        -- dann ist dieser Weg auf diesem Client unbrauchbar.
        if _G[name] ~= objekt then
            return nil, "CreateFont meldet den Namen nicht in _G an"
        end
    end

    local ok, grund = Traegt(objekt, pfad, groesse)
    if not ok then
        -- CreateFont kennt kein Rückgängig: der Name bleibt als leeres
        -- Schriftobjekt stehen. Damit ein schon GESPEICHERTER Name
        -- wenigstens etwas zeigt, wird der Rückfall hineinkopiert.
        local rueck = Schriftobjekt(RUECKFALL)
        if rueck then W.Gelingt(objekt.CopyFontObject, objekt, rueck) end
        return nil, grund
    end
    return objekt, grund
end

-------------------------------------------------
-- Eigene Pfade
--
-- Ein Nutzer darf eine eigene Schriftdatei im Addonordner haben wollen.
-- Gemerkt wird sie unter SanaDB["schriften"] -- Name -> {pfad, größe}:
-- ohne das wäre der gespeicherte Objektname beim nächsten Anmelden
-- nicht mehr aufzulösen. Der Abschnitt wird hier angelegt, wenn er
-- fehlt, genau wie Platz() in Oberflaeche/Fenster.lua es für "fenster"
-- tut -- so trägt diese Datei auch ohne eine Zeile in den Vorgaben.
-------------------------------------------------
local function Eigene()
    if type(Sp) ~= "table" or type(Sp.Teil) ~= "function" then return nil end
    local t = W.Ruf(Sp.Teil, "schriften")
    if type(t) ~= "table" then
        if not Sp.db then W.Gelingt(Sp.Laden) end
        if type(Sp.db) ~= "table" then return nil end
        if type(Sp.db["schriften"]) ~= "table" then Sp.db["schriften"] = {} end
        t = Sp.db["schriften"]
    end
    return t
end

-- Lückenlose, sortierte Liste der eigenen Namen. pairs über SanaDB
-- liefert sie in beliebiger Reihenfolge, und eine Liste, die bei jedem
-- Öffnen anders steht, ist nicht zu bedienen.
local function EigeneNamen(t)
    local namen = {}
    for name in pairs(t) do
        if type(name) == "string" then namen[#namen + 1] = name end
    end
    table.sort(namen)
    return namen
end

-------------------------------------------------
-- Sw.Anmelden: alle Schriftdateien zu Schriftobjekten machen
--
-- MUSS laufen, BEVOR Rahmen/Indikator.lua einen gespeicherten Namen
-- nachsieht -- sonst findet `_G[schrift]` nichts und der Indikator
-- fällt auf GameFontHighlightSmall zurück. Darum der Lauscher auf
-- PLAYER_LOGIN am Ende dieser Datei: beim Laden der Datei sind die
-- SavedVariables noch nicht da, und wer SanaDB vorher anfasst, arbeitet
-- auf einer Tabelle, die das Spiel danach ersetzt.
-------------------------------------------------
function Sw.Anmelden()
    -- Neu zählen, nicht anhängen: ein zweiter Lauf (Reload, zweites
    -- PLAYER_LOGIN) würde die Liste sonst verdoppeln.
    befund.dateien = {}
    for _, datei in ipairs(DATEIEN) do
        for _, groesse in ipairs(GROESSEN) do
            local name = S.PRAEFIX .. "Schrift" .. datei.kennung .. groesse
            local objekt, grund = Anlegen(name, datei.pfad, groesse)
            befund.dateien[#befund.dateien + 1] = {
                name = name, pfad = datei.pfad, groesse = groesse,
                text = datei.text, traegt = objekt ~= nil, grund = grund,
            }
        end
    end

    local t = Eigene()
    if t then
        for _, name in ipairs(EigeneNamen(t)) do
            local e = t[name]
            if type(e) == "table" and type(e.pfad) == "string" then
                Anlegen(name, e.pfad, type(e.groesse) == "number" and e.groesse or 12)
            end
        end
    end

    -- DIE GETEILTEN SCHRIFTEN ANDERER ADDONS (0.134.0, siehe
    -- Kern/Aussehen, A.Medien). Je Schrift EIN Schriftobjekt in Größe
    -- 12 -- die Größe stellt der Regler daneben (schriftGroesse).
    --
    -- DER NAME DES OBJEKTS KOMMT AUS DEM NAMEN DER SCHRIFT, nicht aus
    -- ihrem Platz in der Liste: gespeichert wird der Objektname, und
    -- der muss beim nächsten Anmelden derselbe sein, auch wenn
    -- inzwischen ein Addon mit weiteren Schriften dazukam.
    --
    -- FEHLT DAS ADDON SPÄTER, gibt es das Objekt nicht, und
    -- Rahmen/Indikator fällt still auf die Standardschrift zurück.
    befund.geteilt = {}
    local A = S.kern.aussehen
    if type(A) == "table" and type(A.Medien) == "function" then
        local vergeben = {}
        for _, m in ipairs(A.Medien("font")) do
            local name = Sw.GeteiltName(m.name)
            if name and not vergeben[name] then
                vergeben[name] = true
                local objekt, grund = Anlegen(name, m.pfad, 12)
                befund.geteilt[#befund.geteilt + 1] = {
                    name = name, pfad = m.pfad, text = m.name,
                    traegt = objekt ~= nil, grund = grund,
                }
            end
        end
    end

    liste = nil                 -- beim nächsten Sw.Schriften() neu bauen
    return true
end

-- Aus dem Namen einer geteilten Schrift der Name ihres Schriftobjekts:
-- nur Buchstaben und Ziffern, davor Sanas Vorsatz. nil, wenn nichts
-- übrig bleibt.
function Sw.GeteiltName(name)
    if type(name) ~= "string" then return nil end
    local sauber = name:gsub("[^%w]", "")
    if sauber == "" then return nil end
    return S.PRAEFIX .. "SchriftSM" .. sauber
end

-------------------------------------------------
-- Sw.Schriften: was dieser Client hat
--
-- {name =, text =}: name ist der Name des Schriftobjekts und damit das,
-- was in eintrag.schrift gespeichert wird; text ist die Beschriftung
-- der Zeile. Der Probetext steht in Sw.PROBE -- er ist für alle Zeilen
-- derselbe, sonst wären sie nicht zu vergleichen.
-------------------------------------------------
function Sw.Schriften()
    if type(liste) == "table" then return liste end

    local neu = {}
    befund.objekte = 0
    befund.pfadLesbar = 0
    befund.objekteFehlend = {}

    for _, e in ipairs(OBJEKTE) do
        local o = Schriftobjekt(e.name)
        if o then
            befund.objekte = befund.objekte + 1
            -- Nur als BELEG für den Bericht, nicht als Bedingung: ein
            -- Client, dessen GetFont nichts Lesbares liefert, hat
            -- trotzdem brauchbare Schriftobjekte.
            if type(W.Ruf(o.GetFont, o)) == "string" then
                befund.pfadLesbar = befund.pfadLesbar + 1
            end
            neu[#neu + 1] = {name = e.name, text = e.text}
        else
            befund.objekteFehlend[#befund.objekteFehlend + 1] = e.name
        end
    end

    for _, d in ipairs(befund.dateien) do
        if d.traegt and Schriftobjekt(d.name) then
            neu[#neu + 1] = {
                name = d.name,
                text = "Datei: " .. (d.text or d.pfad) .. " " .. d.groesse,
            }
        end
    end

    local t = Eigene()
    befund.eigene = 0
    if t then
        for _, name in ipairs(EigeneNamen(t)) do
            if Schriftobjekt(name) then
                local e = t[name]
                befund.eigene = befund.eigene + 1
                neu[#neu + 1] = {
                    name = name,
                    text = "Eigen: " .. tostring(type(e) == "table" and e.pfad or e),
                }
            end
        end
    end

    for _, d in ipairs(befund.geteilt or {}) do
        if d.traegt and Schriftobjekt(d.name) then
            neu[#neu + 1] = {name = d.name, text = "SM: " .. d.text}
        end
    end

    liste = neu
    return liste
end

-------------------------------------------------
-- Das Auswahlfenster
-------------------------------------------------

-- Die Helfer aus Fenster.lua, nicht eine zweite Fassung davon. Ohne
-- Fenster.lua gibt es hier nichts zu bauen.
-- Was diese Datei aus F.roh braucht, in einem Griff geprüft. Alle
-- sechs entstehen in Oberflaeche/Fenster.lua in derselben Datei; fehlt
-- eine, fehlen sie alle, und dann baut hier gar nichts -- besser als
-- ein halbes Fenster.
local BRAUCHT = {"Ohne", "Text", "Einhaengen", "KnopfRoh",
                 "Anmelden", "Riegel", "Auffrischer"}

local function Roh()
    if type(F) ~= "table" then return nil end
    local R = F.roh
    if type(R) ~= "table" then return nil end
    for _, name in ipairs(BRAUCHT) do
        if type(R[name]) ~= "function" then return nil end
    end
    return R
end

local Fuellen, Blaettern, Nehmen

local function Grund(ziel, helligkeit)
    local A = S.kern.aussehen
    if A and type(A.Rundrahmen) == "function" then
        local form = A.Rundrahmen(ziel, {
            radius = 5,
            randDicke = 1,
            hintergrund = {helligkeit, helligkeit, helligkeit, 0.55},
            rand = {0, 0, 0, 0.8},
        })
        if form then return form end
    end
    local flaeche = ziel:CreateTexture(nil, "BACKGROUND")
    flaeche:SetAllPoints(ziel)
    flaeche:SetColorTexture(helligkeit, helligkeit, helligkeit, 0.55)
    return nil
end

-- Eine Zeile: Name links in einer festen Schrift, Probetext rechts in
-- SEINER EIGENEN. Der Name muss lesbar bleiben, auch wenn die Schrift
-- daneben verziert ist -- darum zwei FontStrings und nicht einer.
local function ZeileBauen(R, nr)
    local k = R.Ohne("Button", listeFach)
    P.Groesse(k, BREITE - 2 * RAND - 8, ZEILE)
    P.Punkt(k, "TOPLEFT", listeFach, "TOPLEFT", 4, -(nr - 1) * ZEILE)

    local marke = k:CreateTexture(nil, "BACKGROUND")
    marke:SetAllPoints(k)
    marke:SetColorTexture(MARKE[1], MARKE[2], MARKE[3], MARKE[4])
    marke:Hide()

    local ueber = k:CreateTexture(nil, "BACKGROUND")
    ueber:SetAllPoints(k)
    ueber:SetColorTexture(UEBER[1], UEBER[2], UEBER[3], UEBER[4])
    ueber:Hide()

    local nameText = R.Text(k, RUECKFALL)
    nameText:SetPoint("LEFT", k, "LEFT", 4, 0)
    nameText:SetWidth(NAME_BREITE)
    nameText:SetJustifyH("LEFT")
    nameText:SetWordWrap(false)

    local probeText = R.Text(k, RUECKFALL)
    probeText:SetPoint("LEFT", k, "LEFT", NAME_BREITE + 8, 0)
    probeText:SetWidth(BREITE - 2 * RAND - NAME_BREITE - 20)
    probeText:SetJustifyH("LEFT")
    probeText:SetWordWrap(false)

    k:SetScript("OnEnter", function() ueber:Show() end)
    k:SetScript("OnLeave", function() ueber:Hide() end)
    k:SetScript("OnClick", function()
        local name = k.sanaName
        if type(name) ~= "string" then return end
        -- Erst den Rückruf merken, dann schließen: OnHide räumt ihn
        -- weg. W.Gelingt darum herum, damit ein schreiben(), das
        -- stolpert, das Fenster nicht offen und unbedienbar lässt.
        local fn = ruf
        Sw.Schliessen()
        if fn then W.Gelingt(fn, name) end
    end)

    k.marke = marke
    k.nameText = nameText
    k.probeText = probeText
    return k
end

local function Bauen()
    if rahmen then return rahmen end
    local R = Roh()
    if not R then return nil end

    local name = S.PRAEFIX .. "Schriftwahl"
    local ok, f = pcall(CreateFrame, "Frame", name, UIParent, "BasicFrameTemplate")
    if not (ok and f) then
        f = CreateFrame("Frame", name, UIParent)
        local A = S.kern.aussehen
        if not (A and type(A.Rundrahmen) == "function"
            and A.Rundrahmen(f, {radius = 6, hintergrund = {0.05, 0.05, 0.06, 0.97}})) then
            local flaeche = f:CreateTexture(nil, "BACKGROUND")
            flaeche:SetAllPoints(f)
            flaeche:SetColorTexture(0.05, 0.05, 0.06, 0.97)
        end
    end
    rahmen = f
    Sw.rahmen = f

    P.Groesse(f, BREITE, HOEHE)
    -- Über dem Hauptfenster: das steht auf DIALOG.
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:Hide()

    local titel = f.TitleText
    if not titel then
        titel = R.Text(f, "GameFontNormal")
        titel:SetPoint("TOPLEFT", f, "TOPLEFT", RAND, -8)
    end
    titel:SetText("Schrift wählen")

    if not f.CloseButton then
        local zu = R.KnopfRoh(f, "X", function() Sw.Schliessen() end, 24, 22)
        P.Punkt(zu, "TOPRIGHT", f, "TOPRIGHT", -6, -4)
    end

    -- Escape. Der Rahmen braucht dafür einen Namen, den hat er.
    if type(UISpecialFrames) == "table" then
        local drin = false
        for _, n in ipairs(UISpecialFrames) do
            if n == name then drin = true end
        end
        if not drin then UISpecialFrames[#UISpecialFrames + 1] = name end
    end
    -- Escape versteckt den Rahmen unmittelbar, ohne über Sw.Schliessen
    -- zu gehen. Der Rückruf gehört trotzdem weggeräumt.
    f:SetScript("OnHide", function() ruf = nil end)

    listeFach = R.Ohne("Frame", f)
    P.Punkt(listeFach, "TOPLEFT", f, "TOPLEFT", RAND, LISTE_Y)
    P.Groesse(listeFach, BREITE - 2 * RAND, LISTE_HOEHE)
    Grund(listeFach, 0.02)
    listeFach:EnableMouse(true)
    -- Das Rad ist bequem, aber nicht belegt. Darum geprüft und
    -- gemerkt -- die Blätterknöpfe gibt es ohnehin.
    befund.rad = W.Gelingt(listeFach.EnableMouseWheel, listeFach, true)
    if befund.rad then
        listeFach:SetScript("OnMouseWheel", function(_, richtung)
            Blaettern(-(W.Zahl(richtung) or 0))
        end)
    end

    for nr = 1, ZEILEN do
        zeilen[nr] = ZeileBauen(R, nr)
    end

    local hoch = R.KnopfRoh(f, "Zurück", function() Blaettern(-ZEILEN) end, 80, 22)
    P.Punkt(hoch, "TOPLEFT", f, "TOPLEFT", RAND, BLATT_Y)
    local runter = R.KnopfRoh(f, "Weiter", function() Blaettern(ZEILEN) end, 80, 22)
    P.Punkt(runter, "TOPLEFT", f, "TOPLEFT", RAND + 86, BLATT_Y)

    standText = R.Text(f, RUECKFALL)
    standText:SetPoint("TOPRIGHT", f, "TOPRIGHT", -RAND, BLATT_Y - 6)
    standText:SetJustifyH("RIGHT")

    -- Der freie Pfad: nebenbei, nicht als Hauptbedienung. Ohne
    -- InputBoxTemplate gibt es nichts zu tippen -- dann bleibt die
    -- Zeile weg und der Hinweis sagt es.
    local pfadMarke = R.Text(f, "GameFontDisableSmall")
    pfadMarke:SetPoint("TOPLEFT", f, "TOPLEFT", RAND, PFAD_Y - 4)
    pfadMarke:SetText("Eigene Datei")

    pfadKasten = R.MitVorlage("EditBox", f, "InputBoxTemplate")
    befund.kasten = pfadKasten ~= nil and type(pfadKasten.SetAutoFocus) == "function"
    if befund.kasten then
        P.Groesse(pfadKasten, BREITE - 2 * RAND - 96 - 76, 20)
        P.Punkt(pfadKasten, "TOPLEFT", f, "TOPLEFT", RAND + 96, PFAD_Y)
        -- Ohne das greift das Feld beim Bauen den Tastendruck ab, und
        -- das Fenster fängt an, Buchstaben zu fressen.
        pfadKasten:SetAutoFocus(false)
        pfadKasten:SetMaxLetters(250)
        pfadKasten:SetScript("OnEnterPressed", function(self)
            local text = self:GetText() or ""
            self:ClearFocus()
            Nehmen(text)
        end)
        pfadKasten:SetScript("OnEscapePressed", function(self)
            self:SetText("")
            self:ClearFocus()
        end)

        local nehmen = R.KnopfRoh(f, "Nehmen", function()
            Nehmen(pfadKasten:GetText() or "")
        end, 70, 22)
        P.Punkt(nehmen, "TOPRIGHT", f, "TOPRIGHT", -RAND, PFAD_Y)
    else
        if pfadKasten then pfadKasten:Hide() end
        pfadKasten = nil
    end

    hinweisText = R.Text(f, "GameFontDisableSmall")
    hinweisText:SetPoint("TOPLEFT", f, "TOPLEFT", RAND, HINWEIS_Y)
    hinweisText:SetWidth(BREITE - 2 * RAND)
    hinweisText:SetJustifyH("LEFT")
    hinweisText:SetText("Jede Zeile steht in ihrer eigenen Schrift."
        .. (befund.kasten and " Eine eigene Datei: Pfad eingeben und Enter."
            or " |cffff4040Kein Eingabefeld auf diesem Client.|r"))

    return f
end
Sw.Bauen = Bauen

-- Die Liste dieses Öffnens. Die gewählte Schrift gehört hinein, auch
-- wenn sie in keiner Wunschliste steht -- sonst wäre die Markierung
-- "das ist die jetzige" nicht zu zeigen.
local function ListeFuerOffen()
    local grund = Sw.Schriften()
    if type(gewaehlt) ~= "string" or gewaehlt == "" then return grund end
    for _, e in ipairs(grund) do
        if e.name == gewaehlt then return grund end
    end
    if not Schriftobjekt(gewaehlt) then return grund end

    local mit = {{name = gewaehlt, text = "Jetzt eingestellt"}}
    for i, e in ipairs(grund) do mit[i + 1] = e end
    return mit
end

Fuellen = function()
    if not rahmen then return 0 end
    local l = offen or Sw.Schriften()
    local anzahl = #l

    local grenze = math.max(1, anzahl - ZEILEN + 1)
    if oben > grenze then oben = grenze end
    if oben < 1 then oben = 1 end

    for i = 1, ZEILEN do
        local z = zeilen[i]
        local e = l[oben + i - 1]
        if type(e) == "table" and type(e.name) == "string" then
            z.sanaName = e.name
            z.nameText:SetText(e.text or e.name)

            local o = Schriftobjekt(e.name)
            local gesetzt = false
            if o then
                gesetzt = W.Gelingt(z.probeText.SetFontObject, z.probeText, o)
            end
            if not gesetzt then
                W.Gelingt(z.probeText.SetFontObject, z.probeText, RUECKFALL)
            end
            z.probeText:SetText(gesetzt and Sw.PROBE or "(nicht zu setzen)")
            -- Alle Zeilen in Weiß: die Farbe eines Schriftobjekts
            -- interessiert hier nicht -- Rahmen/Indikator.lua setzt die
            -- Farbe des Indikators selbst. Verglichen werden Form und
            -- Größe, und das geht nur bei gleicher Farbe.
            W.Gelingt(z.probeText.SetTextColor, z.probeText, 1, 1, 1, 1)

            -- Zwei Zeichen für die Auswahl, wie in Fenster.lua: eine
            -- Fläche dahinter UND der Name in Gold. Eines davon kann
            -- auf einem kargen Client ausfallen.
            if e.name == gewaehlt then
                z.marke:Show()
                W.Gelingt(z.nameText.SetTextColor, z.nameText,
                    GOLD[1], GOLD[2], GOLD[3], GOLD[4])
            else
                z.marke:Hide()
                W.Gelingt(z.nameText.SetTextColor, z.nameText, 1, 1, 1, 1)
            end
            z:Show()
        else
            z.sanaName = nil
            z:Hide()
        end
    end

    if standText then
        if anzahl == 0 then
            standText:SetText("|cffff4040keine Schriften gefunden|r")
        else
            standText:SetText(("%d bis %d von %d"):format(
                oben, math.min(anzahl, oben + ZEILEN - 1), anzahl))
        end
    end
    return anzahl
end

Blaettern = function(schritt)
    if type(schritt) ~= "number" or schritt == 0 then return oben end
    oben = oben + schritt
    Fuellen()
    return oben
end
Sw.Blaettern = Blaettern

-- Ein eigener Pfad. Er wird NICHT geglaubt, sondern versucht: trägt er
-- nicht, kommt er nicht in die Liste und der Nutzer erfährt es sofort.
Nehmen = function(pfad)
    if type(pfad) ~= "string" then return nil end
    pfad = (pfad:gsub("^%s+", ""):gsub("%s+$", ""))
    if pfad == "" then return nil end

    local t = Eigene()
    if not t then
        print("|cff66ccff" .. S.NAME .. "|r eigene Schriften sind nicht zu merken")
        return nil
    end

    -- Denselben Pfad nicht zweimal anmelden: sonst wächst die Liste
    -- bei jedem Enter um eine gleichlautende Zeile.
    local name = nil
    for vorhanden, e in pairs(t) do
        if type(e) == "table" and e.pfad == pfad then name = vorhanden end
    end
    if not name then
        repeat
            eigenZaehler = eigenZaehler + 1
            name = S.PRAEFIX .. "SchriftEigen" .. eigenZaehler
        until t[name] == nil
    end

    local objekt, grund = Anlegen(name, pfad, 12)
    if not objekt then
        print("|cff66ccff" .. S.NAME .. "|r diese Schriftdatei trägt nicht ("
            .. tostring(grund) .. "): " .. pfad)
        return nil
    end

    t[name] = {pfad = pfad, groesse = 12}
    liste = nil
    if pfadKasten then pfadKasten:SetText("") end

    local fn = ruf
    Sw.Schliessen()
    if fn then W.Gelingt(fn, name) end
    return name
end
Sw.Nehmen = Nehmen

-------------------------------------------------
-- Sw.Oeffnen / Sw.Schliessen
-------------------------------------------------
function Sw.Oeffnen(aktuell, waehlen)
    local f = Bauen()
    if not f then return nil end

    gewaehlt = (type(aktuell) == "string" and aktuell ~= "") and aktuell or nil
    ruf = (type(waehlen) == "function") and waehlen or nil
    offen = ListeFuerOffen()

    -- Die gewählte Zeile ins Bild holen, und zwar in die Mitte: wer
    -- eine Schrift ändert, will die Nachbarn sehen.
    oben = 1
    for i, e in ipairs(offen) do
        if e.name == gewaehlt then
            oben = i - math.floor(ZEILEN / 2)
        end
    end

    -- Über der Mitte des Hauptfensters, wenn es steht. Das ist ein
    -- eigener, ungeschützter Rahmen ohne Spielwerte -- eine Ankerkette
    -- dorthin ist unbedenklich. Eltern bleibt UIParent.
    f:ClearAllPoints()
    local haupt = F and F.rahmen
    if haupt and W.Ruf(haupt.IsShown, haupt) then
        P.Punkt(f, "CENTER", haupt, "CENTER", 0, 0)
    else
        P.Punkt(f, "CENTER", UIParent, "CENTER", 0, 0)
    end

    Fuellen()
    f:Show()
    W.Gelingt(f.Raise, f)
    return f
end

function Sw.Schliessen()
    ruf = nil
    if rahmen then rahmen:Hide() end
    return true
end

-------------------------------------------------
-- Der Baustein für das Fenster
--
-- Riegel, Auffrischer und Anmelden kommen seit 0.7.0 aus F.roh. Vorher
-- standen sie hier abgeschrieben -- und ein abgeschriebener Riegel ist
-- einer, der beim nächsten Nachdenken nur in einer der Kopien fallen
-- lernt.
-------------------------------------------------
local function Schriftwahl(eltern, beschriftung, lesen, schreiben, breite)
    local R = Roh()
    if not R then return nil end

    local halter = R.Ohne("Frame", eltern)
    R.Einhaengen(eltern, halter, HALTER_HOEHE)
    R.Anmelden(eltern, halter)

    local Schreiben = R.Riegel(halter, schreiben)
    local function Jetzt()
        local w = (type(lesen) == "function") and lesen() or nil
        return type(w) == "string" and w or ""
    end

    local marke = R.Text(halter, "GameFontNormal")
    marke:SetPoint("TOPLEFT", halter, "TOPLEFT", 0, -2)
    marke:SetJustifyH("LEFT")
    marke:SetText(beschriftung or "Schrift")

    -- Der Name, und zwar ohne Umbruch: ein Name, der nicht passt, wird
    -- abgeschnitten -- und nicht in die zweite Zeile geschoben, in der
    -- der Probetext steht.
    local nameText = R.Text(halter, RUECKFALL)
    nameText:SetPoint("TOPRIGHT", halter, "TOPRIGHT", 0, -2)
    nameText:SetJustifyH("RIGHT")
    nameText:SetWordWrap(false)

    -- Der Probetext in GENAU der eingestellten Schrift. Das ist der
    -- Sinn der Sache: man sieht, was man bekommt, ohne das
    -- Auswahlfenster zu öffnen.
    local probeText = R.Text(halter, RUECKFALL)
    probeText:SetPoint("TOPLEFT", halter, "TOPLEFT", 0, -20)
    probeText:SetJustifyH("LEFT")
    probeText:SetWordWrap(false)

    local Stellen

    local knopf = R.KnopfRoh(halter, "Wählen", function()
        Sw.Oeffnen(Jetzt(), function(name)
            Schreiben(name)
            -- Der Aufrufer frischt das Feld nicht auf (der Designer
            -- tut es nur bei art und quelle). Also selbst, wie
            -- F.Textur es mit SchreibenUndZeigen tut.
            if type(halter.Auffrischen) == "function" then halter.Auffrischen() end
        end)
    end, KNOPF_BREITE, 20)
    P.Punkt(knopf, "TOPRIGHT", halter, "TOPRIGHT", 0, -20)

    Stellen = function()
        local name = Jetzt()
        local o = Schriftobjekt(name)
        local gesetzt = false
        if o then gesetzt = W.Gelingt(probeText.SetFontObject, probeText, o) end
        if not gesetzt then
            W.Gelingt(probeText.SetFontObject, probeText, RUECKFALL)
        end
        W.Gelingt(probeText.SetTextColor, probeText, 1, 1, 1, 1)
        probeText:SetText(Sw.PROBE)

        if name == "" then
            nameText:SetText("|cff808080nichts gewählt|r")
        elseif gesetzt then
            nameText:SetText(name)
        else
            -- Ein Name, den dieser Client nicht kennt:
            -- Rahmen/Indikator.lua zeigt dafür GameFontHighlightSmall,
            -- und das
            -- soll man hier sehen, statt es zu erraten.
            nameText:SetText("|cffff4040" .. name .. "|r")
        end
    end
    Stellen()

    -- DER ACHTZEHNTE BAUSTEIN (0.57.0). Die anderen siebzehn stehen in
    -- Oberflaeche/Fenster.lua und wurden dort auf F.Bemessung
    -- umgestellt; dieser hier lebt in einer eigenen Datei, weil er
    -- additiv an den Baukasten geht -- und wurde genau deshalb beim
    -- Zaehlen uebersehen. Ohne diese Stelle blieb er beim Ziehen auf
    -- seiner alten Breite stehen, waehrend der Regler daneben wuchs:
    -- kein Ueberlauf, nichts bricht, die Reihe sieht nur halb leer
    -- aus. Gefunden hat es eine Gegenprobe, die JEDEN Baustein der
    -- rechten Designerspalte vor und nach dem Zug nachgemessen hat --
    -- 83 gewachsen, einer stehengeblieben.
    F.Bemessung(halter, eltern, breite, function(b)
        P.Groesse(halter, b, HALTER_HOEHE)
        local x = math.max(60, math.floor(b * 0.35))
        marke:SetWidth(x - 4)
        nameText:SetWidth(math.max(40, b - x))
        probeText:SetWidth(math.max(40, b - KNOPF_BREITE - 6))
    end)

    halter.marke = marke
    halter.nameText = nameText
    halter.probeText = probeText
    halter.knopf = knopf
    halter.Auffrischen = R.Auffrischer(halter, Stellen)
    -- Das Info-Symbol (0.119.1), wie bei jedem Baustein des Fensters.
    if type(F) == "table" and type(F.Info) == "function" then
        F.Info(halter, beschriftung or "Schrift")
    end
    return halter
end

-- Additiv an den Baukasten. Oberflaeche/Fenster.lua wird dafür nicht
-- angefasst.
if type(F) == "table" then
    F.Schriftwahl = Schriftwahl
end
Sw.Baustein = Schriftwahl

-------------------------------------------------
-- Bericht: /sana schriften
-------------------------------------------------
local function Kurz(namen, wieviele)
    local teile = {}
    for i, n in ipairs(namen) do
        if i > wieviele then
            teile[#teile + 1] = "..."
            break
        end
        teile[#teile + 1] = n
    end
    return table.concat(teile, ", ")
end

function Sw.Bericht()
    local z = {}
    local function sag(text) z[#z + 1] = text end

    Sw.Schriften()

    sag("Baustein F.Schriftwahl: "
        .. ((type(F) == "table" and F.Schriftwahl) and "angehängt"
            or "|cffff4040Fenster.lua fehlt|r"))
    sag("Schriftobjekte: " .. befund.objekte .. " von " .. #OBJEKTE
        .. " vorhanden, " .. befund.pfadLesbar .. " davon mit lesbarem Pfad")
    if #befund.objekteFehlend > 0 then
        sag("  fehlen: " .. Kurz(befund.objekteFehlend, 6))
    end

    if befund.createFont == nil then
        sag("CreateFont: noch nicht gefragt (Sw.Anmelden lief nicht)")
    elseif befund.createFont then
        sag("CreateFont: vorhanden -- Schriftdateien sind benutzbar")
    else
        sag("CreateFont: |cffff4040fehlt|r -- nur Schriftobjekte")
    end

    if #befund.dateien == 0 then
        sag("Schriftdateien: nicht geprüft")
    end
    for _, d in ipairs(befund.dateien) do
        sag(("  %s %d: %s (%s)"):format(d.pfad, d.groesse,
            d.traegt and "trägt als " .. d.name or "|cffff4040nicht belegt|r",
            tostring(d.grund)))
    end

    sag("eigene Pfade: " .. befund.eigene)
    do
        local A = S.kern.aussehen
        local da = type(A) == "table" and type(A.Medienbibliothek) == "function"
            and A.Medienbibliothek() ~= nil
        local traegt = 0
        for _, d in ipairs(befund.geteilt or {}) do
            if d.traegt then traegt = traegt + 1 end
        end
        sag("geteilte Schriften (LibSharedMedia): "
            .. (da and (traegt .. " von " .. #(befund.geteilt or {}))
                or "die Bibliothek ist nicht geladen"))
    end
    sag("Liste: " .. #Sw.Schriften() .. " Einträge, " .. ZEILEN .. " Zeilen je Seite")
    sag("Fenster: " .. (rahmen and "gebaut" or "noch nicht gebaut")
        .. ", Mausrad " .. (befund.rad == nil and "ungeprüft"
            or (befund.rad and "an" or "aus"))
        .. ", Eingabefeld " .. (befund.kasten == nil and "ungeprüft"
            or (befund.kasten and "vorhanden" or "fehlt")))
    sag("Probetext: " .. Sw.PROBE)
    return z
end

-------------------------------------------------
-- Anmelden, sobald SanaDB da ist
--
-- NICHT beim Laden dieser Datei: die SavedVariables kommen erst danach,
-- und wer SanaDB vorher anfasst, arbeitet auf einer Tabelle, die das
-- Spiel ersetzt. PLAYER_LOGIN ist früh genug -- die Rahmen entstehen
-- erst auf PLAYER_ENTERING_WORLD.
-------------------------------------------------
local lauscher = CreateFrame("Frame")
lauscher:RegisterEvent("PLAYER_LOGIN")
lauscher:SetScript("OnEvent", function()
    W.Gelingt(Sw.Anmelden)
    -- Meldet ein Addon SPÄTER eine Schrift an, entsteht ihr Objekt
    -- dann -- und die Indikatoren, die sie tragen, zeichnen neu.
    local A = S.kern.aussehen
    if type(A) == "table" and type(A.MedienHorchen) == "function" then
        A.MedienHorchen(function(art)
            if art ~= "font" then return end
            W.Gelingt(Sw.Anmelden)
            local K = S.rahmen and S.rahmen.knopf
            if type(K) == "table" and type(K.AlleAuffrischen) == "function" then
                W.Gelingt(K.AlleAuffrischen, "indikatoren")
            end
        end)
    end
end)
