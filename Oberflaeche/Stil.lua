--[[
Oberflaeche/Stil.lua -- wie ein Bedienelement aussieht

WARUM ES DIESE DATEI GIBT

Bis 0.34.0 nahm jeder Baustein in Oberflaeche/Fenster.lua eine
Blizzard-Vorlage und hatte einen Rückfall für den Fall, dass der
Client sie nicht trägt. Das Ergebnis war ein Fenster aus zwei
Formensprachen: UIPanelButtonTemplate ist auf beiden Clients ein
goldgerahmter Knopf, die Auswahllisten sind flache graue Kaesten der
neuen Einstellungsoberflaeche. Nebeneinander auf derselben Zeile sieht
das aus wie zwei Addons.

Verlangt war, das zu beenden, und zwar nach dem Vorbild des EIGENEN
Vorgängers ("ich finde das Design im Vorgänger angenehmer, das können wir
verwenden da wir das selbst entwickelt haben"). Dessen Bedienelemente
sind alle aus denselben zwei Dingen gebaut: einer flachen Fläche mit
einem Rand von genau einem Bildpunkt, und einer einzigen Buntfarbe.

WAS DAS AN CODE SPART, und das ist der zweite Grund: ein Element, das
keine Vorlage braucht, braucht auch keinen Rückfall. Aus zwei Wegen
je Baustein wird einer. Der karge Client (keine einzige Vorlage) ist
danach nicht mehr ein Sonderfall, sondern der Normalfall.

DIE FARBEN SIND NICHT ERFUNDEN, sie sind die des Vorgängers (Widgets.lua,
FARBE und accentColor). Sie haben sich dort bewaehrt, und zwei
verschiedene Grautoene für dieselbe Sache wären nur Geschmack.

WAS HIER NICHT STEHT: Rundung und Schatten. Die kann Kern/Aussehen.lua
schon -- A.Rundrahmen legt Fläche und Ring an, hängt die Masken aus
Media/Rund daran und fällt ohne Maskenunterstuetzung auf eckig
zurück. Ein zweiter Rundungsapparat wäre dieselbe Sache ein zweites
Mal, und beim nächsten Nachdenken würde nur einer von beiden
gelernt.
]]

local _, S = ...
S.oberflaeche = S.oberflaeche or {}
local St = {}
S.oberflaeche.stil = St

local A = S.kern.aussehen
local W = S.kern.werte

-------------------------------------------------
-- Die Farbtafel
--
-- Ein Grundton und seine Abstufungen, mehr nicht. Alles Bunte ist die
-- Akzentfarbe weiter unten -- eine Oberfläche mit zwei Buntfarben
-- hat keine mehr, weil keine mehr heraussticht.
-------------------------------------------------
St.FARBE = {
    flaeche = {0.133, 0.149, 0.180, 1},     -- Grund jedes Bedienelements
    hover   = {0.180, 0.200, 0.239, 1},     -- derselbe Grund unter der Maus
    rand    = {0.204, 0.224, 0.267, 1},     -- der Bildpunkt ringsum
    kasten  = {0.275, 0.298, 0.353, 1},     -- Rand eines LEEREN Kaestchens
    spur    = {0.173, 0.192, 0.227, 1},     -- Schieberegler, ungefuellt
    pfeil   = {0.627, 0.655, 0.706, 1},     -- Zeichen auf dunklem Grund
    text    = {1, 1, 1, 1},
    textAus = {0.4, 0.4, 0.4, 1},           -- deaktiviert
    textLeise = {0.63, 0.65, 0.71, 1},      -- Beschriftung, Min/Max
}

-- Maße. Alles Vielfache von 2, die Radien aus Media/Rund.
-- Die Marke der gewaehlten Seite in der Leiste links. Stand bis
-- 0.117.0 als Lokale in Oberflaeche/Fenster.lua; seit es Farbthemen
-- gibt, gehoert sie zur Palette.
St.FARBE.marke = {0.20, 0.40, 0.65, 0.85}
-- Die grosse Tafel des Designers und sein leiser Werkzeugkasten. Standen
-- bis 0.117.1 als Zahlen im Designer -- blaeulich, und damit in jedem
-- anderen Farbthema fremd.
St.FARBE.tafel = {0.094, 0.114, 0.169, 0.85}
St.FARBE.tafelLeise = {0.07, 0.086, 0.13, 0.55}

-------------------------------------------------
-- FARBTHEMEN (0.117.1)
--
-- Verlangt: "evtl. noch ein paar Themes entwerfen, die das Hauptfenster
-- aendern in den Farben". Ein Thema ist eine PALETTE: dieselben Namen
-- wie St.FARBE, dazu der Grund der grossen Flaechen und der Akzent.
--
-- "standard" ist der Stand bis 0.117.0, Wert fuer Wert -- wer nichts
-- waehlt, sieht keinen Unterschied. Dort ist der Akzent die
-- Klassenfarbe (akzent = nil), und der Grund ein Grauwert, den die
-- Baustelle selbst nennt (grund = nil).
--
-- ALLE THEMEN SIND DUNKEL: die Schrift des Fensters ist weiss, und ein
-- helles Thema braeuchte eine zweite Schriftfarbe an jeder Stelle.
--
-- ANGEWENDET WIRD IN DIE BESTEHENDEN TABELLEN HINEIN (Wert fuer Wert),
-- nicht durch Austausch: wer sich St.FARBE.rand gemerkt hat, haelt
-- sonst die alte Tabelle. Und EINMAL, bevor das Fenster gebaut wird --
-- ein gebautes Bedienelement hat seine Farben schon bekommen. Ein
-- Themenwechsel gilt darum nach dem Neuladen der Oberflaeche.
-------------------------------------------------
St.THEMEN = {
    {name = "standard", titel = "Standard",
     flaeche = {0.133, 0.149, 0.180}, hover = {0.180, 0.200, 0.239},
     rand = {0.204, 0.224, 0.267}, kasten = {0.275, 0.298, 0.353},
     spur = {0.173, 0.192, 0.227}, pfeil = {0.627, 0.655, 0.706},
     textLeise = {0.63, 0.65, 0.71}, marke = {0.20, 0.40, 0.65, 0.85},
     tafel = {0.094, 0.114, 0.169, 0.85}, tafelLeise = {0.07, 0.086, 0.13, 0.55}},
    {name = "nachtblau", titel = "Nachtblau",
     flaeche = {0.090, 0.125, 0.200}, hover = {0.130, 0.175, 0.270},
     rand = {0.170, 0.230, 0.340}, kasten = {0.240, 0.320, 0.450},
     spur = {0.120, 0.160, 0.250}, pfeil = {0.600, 0.690, 0.820},
     textLeise = {0.60, 0.68, 0.80}, marke = {0.16, 0.38, 0.72, 0.85},
     tafel = {0.060, 0.085, 0.150, 0.85}, tafelLeise = {0.045, 0.065, 0.115, 0.55},
     grund = {0.030, 0.050, 0.100}, akzent = {0.30, 0.62, 1.00}},
    {name = "wald", titel = "Wald",
     flaeche = {0.105, 0.160, 0.125}, hover = {0.145, 0.215, 0.170},
     rand = {0.190, 0.270, 0.215}, kasten = {0.260, 0.360, 0.290},
     spur = {0.135, 0.200, 0.160}, pfeil = {0.620, 0.740, 0.650},
     textLeise = {0.62, 0.73, 0.65}, marke = {0.18, 0.48, 0.28, 0.85},
     tafel = {0.070, 0.115, 0.085, 0.85}, tafelLeise = {0.055, 0.090, 0.065, 0.55},
     grund = {0.035, 0.070, 0.045}, akzent = {0.40, 0.80, 0.45}},
    {name = "glut", titel = "Glut",
     flaeche = {0.185, 0.125, 0.105}, hover = {0.245, 0.165, 0.135},
     rand = {0.300, 0.205, 0.170}, kasten = {0.400, 0.280, 0.230},
     spur = {0.225, 0.150, 0.125}, pfeil = {0.780, 0.660, 0.610},
     textLeise = {0.76, 0.66, 0.62}, marke = {0.62, 0.28, 0.12, 0.85},
     tafel = {0.135, 0.085, 0.070, 0.85}, tafelLeise = {0.105, 0.065, 0.055, 0.55},
     grund = {0.090, 0.045, 0.030}, akzent = {1.00, 0.55, 0.20}},
    {name = "violett", titel = "Violett",
     flaeche = {0.150, 0.120, 0.200}, hover = {0.200, 0.160, 0.265},
     rand = {0.250, 0.205, 0.330}, kasten = {0.340, 0.280, 0.440},
     spur = {0.180, 0.145, 0.240}, pfeil = {0.700, 0.650, 0.800},
     textLeise = {0.70, 0.65, 0.80}, marke = {0.42, 0.26, 0.68, 0.85},
     tafel = {0.105, 0.080, 0.150, 0.85}, tafelLeise = {0.080, 0.060, 0.115, 0.55},
     grund = {0.060, 0.040, 0.100}, akzent = {0.70, 0.50, 1.00}},
    {name = "graphit", titel = "Graphit",
     flaeche = {0.150, 0.150, 0.150}, hover = {0.200, 0.200, 0.200},
     rand = {0.240, 0.240, 0.240}, kasten = {0.320, 0.320, 0.320},
     spur = {0.185, 0.185, 0.185}, pfeil = {0.680, 0.680, 0.680},
     textLeise = {0.68, 0.68, 0.68}, marke = {0.34, 0.34, 0.36, 0.85},
     tafel = {0.105, 0.105, 0.105, 0.85}, tafelLeise = {0.080, 0.080, 0.080, 0.55}},
}
St.THEMA_VORGABE = "standard"
local THEMA_FELDER = {"flaeche", "hover", "rand", "kasten", "spur", "pfeil",
    "textLeise", "marke", "tafel", "tafelLeise"}
local thema = St.THEMEN[1]

function St.ThemaFinden(name)
    for _, t in ipairs(St.THEMEN) do
        if t.name == name then return t end
    end
    return nil
end

-- Das GEWAEHLTE Thema (gespeichert, kontoweit wie die Sprache) -- nicht
-- unbedingt das, in dem das Fenster gerade steht: das ist St.ThemaJetzt.
function St.ThemaName()
    local p = _G.SanaProfile
    local name = type(p) == "table" and p["thema"] or nil
    if St.ThemaFinden(name) then return name end
    return St.THEMA_VORGABE
end

function St.ThemaSetzen(name)
    if not St.ThemaFinden(name) then return false end
    if type(_G.SanaProfile) ~= "table" then return false end
    _G.SanaProfile["thema"] = (name ~= St.THEMA_VORGABE) and name or nil
    return true
end

function St.ThemaJetzt() return thema.name end

St.RADIUS = 4           -- Knöpfe, Felder, Listen
St.RADIUS_KLEIN = 3     -- Kästchen und Listenzeilen
St.RAND = 1             -- Dicke des Rings, in UI-Einheiten
St.ZEICHEN = 10         -- Haken und Pfeil werden so groß benutzt

local ORDNER = "Interface\\AddOns\\" .. S.ORDNER .. "\\Media\\Rund\\"
St.HAKEN = ORDNER .. "Haken.tga"
St.PFEIL = ORDNER .. "Pfeil.tga"
-- Die Kehre (0.127.1): "auf Vorgabe zurueck".
St.KEHRE = ORDNER .. "Kehre.tga"

-------------------------------------------------
-- Die Akzentfarbe: die Klassenfarbe des Spielers
--
-- Eine einzige Buntfarbe durch die ganze Oberfläche -- angehakt,
-- gefuellter Teil eines Reglers, Rand des Feldes unter der Maus, Ring
-- um die gewählte Zeile, die offene Lasche. Wer sie sieht, weiß:
-- das ist die Stelle, die gilt.
--
-- WARUM DIE KLASSENFARBE und keine eigene Einstellung: sie ist schon
-- da, sie ist je Charakter verschieden, und sie ist genau die Farbe,
-- die der Spieler ohnehin mit sich verbindet. Eine Einstellung dafür
-- wäre eine Frage, die niemand gestellt hat.
--
-- GEDAEMPFT, WENN SIE ZU HELL IST. Priester sind weiß -- als
-- Fläche unter schwarzem Text ist das grell. Der Vorgänger fängt den
-- Priester mit einem Namensvergleich ab; gemessen wird hier
-- stattdessen die HELLIGKEIT, denn das ist der Grund, und es deckt
-- jede helle Klasse ab, auch eine, die es noch nicht gibt.
--
-- WEN ES WIRKLICH TRIFFT, bei Schwelle 0,72 und den dreizehn
-- Klassenfarben des Clients: Priester (1,000), Schurke (0,907) und
-- knapp der Jäger (0,736). Der Magier NICHT -- 3FC7EB kommt auf
-- 0,637. Bis 0.48.1 stand er hier als Beispiel; nachgerechnet
-- stimmte das nie, auch nicht mit dem alten 69CCF0 (0,700).
-- Pruefung/stil_dry.lua hält die drei Namen jetzt fest, damit der
-- Satz nicht wieder von der Rechnung abdriftet.
--
-- SPAET GELESEN: beim Laden der Datei steht die Klasse des Spielers
-- noch nicht fest. Gelesen wird darum beim ersten Zugriff und danach
-- gemerkt; St.AkzentNeu() wirft das Gemerkte weg (Sana.lua ruft es
-- bei PLAYER_LOGIN).
-------------------------------------------------
-- Der Grund einer grossen Flaeche. Im Standard der Grauwert, den die
-- Baustelle nennt; ein Thema setzt seinen eigenen Ton.
function St.GrundFarbe(helligkeit)
    local g = thema.grund
    if type(g) == "table" then return g[1], g[2], g[3] end
    return helligkeit, helligkeit, helligkeit
end

local VORGABE = {0.7, 0.7, 0.7}
local HELL = 0.72           -- ab dieser mittleren Helligkeit gedaempft
local akzent = nil

local function Lesen()
    local klasse = W.Ruf(UnitClassBase, "player")
    if not W.Lesbar(klasse) or type(klasse) ~= "string" then return nil end
    local tabelle = _G.RAID_CLASS_COLORS
    if type(tabelle) ~= "table" then return nil end
    local f = tabelle[klasse]
    if type(f) ~= "table" then return nil end
    local r, g, b = W.Zahl(f.r), W.Zahl(f.g), W.Zahl(f.b)
    if not (r and g and b) then return nil end
    return {r, g, b}
end

function St.AkzentNeu()
    akzent = nil
    return true
end

-- St.Akzent(deckkraft) -> r, g, b, a
--
-- Die Deckkraft ist das, was eine Stelle BRAUCHT: eine Fläche will
-- wenig, ein Rand will viel. Sie steht darum am Aufrufer und nicht
-- hier -- sonst gäbe es St.AkzentHell, St.AkzentFlaeche und
-- St.AkzentRand, und die nächste Stelle braeuchte eine vierte.
function St.Akzent(deckkraft)
    if not akzent then
        -- Ein Thema bringt seinen Akzent mit; der Standard nimmt die
        -- Klassenfarbe.
        local eigen = thema.akzent
        akzent = (type(eigen) == "table" and {eigen[1], eigen[2], eigen[3]})
            or Lesen() or {VORGABE[1], VORGABE[2], VORGABE[3]}
        -- Rec. 601: Grün wiegt am schwersten, Blau am wenigsten --
        -- so sieht das Auge.
        local hell = 0.299 * akzent[1] + 0.587 * akzent[2] + 0.114 * akzent[3]
        akzent[4] = (hell > HELL) and (HELL / hell) or 1
    end
    local a = (type(deckkraft) == "number") and deckkraft or 1
    return akzent[1], akzent[2], akzent[3], a * akzent[4]
end

-- Dieselbe Farbe als Tabelle, für die Stellen, die eine brauchen.
function St.AkzentFarbe(deckkraft)
    local r, g, b, a = St.Akzent(deckkraft)
    return {r, g, b, a}
end

-------------------------------------------------
-- Die flache Fläche
--
-- Der eine Baustein, aus dem alles andere besteht. Über
-- A.Rundrahmen, also mit runden Ecken, wo der Client sie kann, und
-- eckig, wo nicht -- in beiden Fällen dieselben Farben und dieselben
-- Maße.
--
-- ziel ist der Rahmen, der gekleidet wird; zurück kommt die Form,
-- auf der :Hintergrund(), :Rand() und :Radius() sitzen. Wer sie
-- später umfaerben will (Hover, deaktiviert), hält sie fest --
-- ziel._sanaRundrahmen trägt sie ohnehin, A.Rundrahmen legt sie nur
-- einmal an.
-------------------------------------------------
-------------------------------------------------
-- THEMENWECHSEL OHNE NEULADEN (0.117.2)
--
-- Gefragt: "der Themewechsel geht nicht ohne Neuladen?" Ein
-- Bedienelement nimmt seine Farben beim Bau; damit ein Wechsel sofort
-- gilt, muss jedes noch einmal gefaerbt werden. Zwei Wege, in dieser
-- Reihenfolge:
--
--   1. JEDE FLAECHE aus St.Flaeche wird mit ihren eigenen Optionen neu
--      gefaerbt. Weil ein Thema IN die Tabellen der Palette schreibt,
--      ergibt dieselbe Option die neue Farbe.
--   2. WER MEHR WEISS, MELDET SICH (St.BeiWechsel): ein Haken, der
--      gesetzt ist, ein Knopf in Akzentfarbe, die Spur eines Reglers.
--      Diese Rueckrufe laufen NACH Schritt 1 und stellen den Zustand
--      wieder her, den der pauschale Anstrich ueberdeckt hat.
--
-- Jeder Rueckruf in pcall: einer, der wirft, soll die anderen nicht
-- um ihre Farbe bringen.
-------------------------------------------------
local flaechen = setmetatable({}, {__mode = "k"})
local wechsel = {}

function St.BeiWechsel(fn)
    if type(fn) ~= "function" then return false end
    wechsel[#wechsel + 1] = fn
    return true
end

function St.Umfaerben()
    local zahl = 0
    for ziel, optionen in pairs(flaechen) do
        St.Grund(ziel, optionen.flaeche or St.FARBE.flaeche)
        if optionen.rand ~= false then
            St.RandFarbe(ziel, type(optionen.rand) == "table"
                and optionen.rand or St.FARBE.rand)
        end
        zahl = zahl + 1
    end
    for _, fn in ipairs(wechsel) do pcall(fn) end
    return zahl, #wechsel
end

-- Waehlen, anwenden, umfaerben -- der eine Ruf fuer die Oberflaeche.
function St.ThemaWechseln(name)
    if not St.ThemaSetzen(name) then return false end
    St.ThemaAnwenden()
    St.Umfaerben()
    return true
end

function St.Flaeche(ziel, optionen)
    if type(ziel) ~= "table" then return nil end
    optionen = optionen or {}
    -- KEIN "x and false or y" für den Rand: in Lua gibt das IMMER y,
    -- weil false die und-Kette nicht uebersteht. Geschrieben stand es
    -- so, und rand = false legte trotzdem einen Rand an -- der Lauf
    -- hat es beim ersten Durchgang gefangen.
    local rand = St.FARBE.rand
    if optionen.rand == false then
        rand = false
    elseif type(optionen.rand) == "table" then
        rand = optionen.rand
    end
    -- GEMERKT FUER DEN THEMENWECHSEL (0.117.2): womit diese Flaeche
    -- gebaut wurde. Schwach gehalten -- ein Rahmen, den es nicht mehr
    -- gibt, soll hier nicht weiterleben.
    flaechen[ziel] = optionen
    return A.Rundrahmen(ziel, {
        radius = optionen.radius or St.RADIUS,
        randDicke = St.RAND,
        hintergrund = optionen.flaeche or St.FARBE.flaeche,
        rand = rand,
        ebene = optionen.ebene,
    })
end

-- Die Form eines schon gekleideten Rahmens, oder nil.
function St.Form(ziel)
    return (type(ziel) == "table") and ziel._sanaRundrahmen or nil
end

-- Fläche umfaerben, ohne die Form herumreichen zu müssen.
function St.Grund(ziel, farbe)
    local form = St.Form(ziel)
    if not form or type(farbe) ~= "table" then return false end
    form:Hintergrund(farbe[1], farbe[2], farbe[3], farbe[4])
    return true
end

function St.RandFarbe(ziel, farbe)
    local form = St.Form(ziel)
    if not form then return false end
    if farbe == nil then
        form:Rand(nil)
        return true
    end
    if type(farbe) ~= "table" then return false end
    form:Rand(farbe[1], farbe[2], farbe[3], farbe[4])
    return true
end

-------------------------------------------------
-- Die beiden Zeichen
--
-- Haken und Pfeil liegen als weisse Grafiken in Media/Rund und werden
-- hier eingefärbt. Weiß und eingefärbt statt zwei Dateien in zwei
-- Farben: der Haken ist weiß, der Pfeil grau, und unter der Maus
-- ändern beide ihre Farbe -- mit festen Farben braeuchte es vier
-- Dateien.
--
-- art: "haken", "pfeil" oder "kehre".
-------------------------------------------------
function St.Zeichen(ziel, art, groesse, lage)
    if type(ziel) ~= "table" then return nil end
    local tex = W.Ruf(ziel.CreateTexture, ziel, nil, lage or "ARTWORK")
    if not tex then return nil end
    local datei = St.PFEIL
    if art == "haken" then datei = St.HAKEN
    elseif art == "kehre" then datei = St.KEHRE end
    tex:SetTexture(datei)
    local n = (type(groesse) == "number" and groesse > 0)
        and groesse or St.ZEICHEN
    S.kern.pixel.Groesse(tex, n, n)
    return tex
end

-- Was dieser Client vom Stil trägt -- für /sana und die Prüfung.
-- Das gewaehlte Thema in die Palette schreiben. Gibt den Namen zurueck.
function St.ThemaAnwenden()
    thema = St.ThemaFinden(St.ThemaName()) or St.THEMEN[1]
    for _, feld in ipairs(THEMA_FELDER) do
        local von, nach = thema[feld], St.FARBE[feld]
        if type(von) == "table" and type(nach) == "table" then
            nach[1], nach[2], nach[3] = von[1], von[2], von[3]
            nach[4] = von[4] or 1
        end
    end
    akzent = nil
    return thema.name
end

function St.Bericht()
    local r, g, b, a = St.Akzent(1)
    return {
        ("Akzentfarbe: %.2f %.2f %.2f, Deckkraft %.2f"):format(r, g, b, a),
        "runde Ecken: " .. (A.KannRunden() and "ja" or "nein -- eckig"),
    }
end

return St
