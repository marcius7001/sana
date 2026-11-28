--[[
Was sich geändert hat -- in den Worten für den Spieler (0.138.0).

Verlangt: "Was wir noch brauchen ist ein Begrüßungsfenster für den
Start und bei Updates ein Hinweisfenster das kurz beschreibt was
geändert wurde."

HIER STEHEN NUR DIE DATEN und die Frage "was ist neu seit Version X".
Das Fenster selbst baut Oberflaeche/Willkommen.lua.

DIE LISTE: neueste Version zuerst, je Version wenige kurze Zeilen. Sie
wird VON HAND gepflegt, mit jeder Version eine Zeile oder ein Eintrag
-- der Changelog ist dafür zu lang und spricht zum Entwickler. Nicht
jede Version braucht einen Eintrag: was der Spieler nicht merkt, steht
nicht hier. Die Zeilen sind deutsch und werden beim Zeigen übersetzt
(Kern/Sprache, Werkzeug-sprache.py) -- ohne Namen des Addons im Text.

ERSTER START ODER UPDATE? Gemerkt wird KONTOWEIT die Version, deren
Fenster zuletzt gezeigt wurde (SanaProfile.neuGesehen):
  * Es gab beim Laden weder SanaDB noch SanaProfile -> erster Start,
    das Begrüßungsfenster.
  * Es gab Daten, aber keinen Vermerk -> ein Konto von vor 0.138.0:
    ein Update.
  * Der Vermerk ist älter als die eigene Version -> ein Update.
Ob es Daten gab, steht nur bei ADDON_LOADED fest: danach legt der
erste, der fragt, die Tabellen an (Kern/Profil, Kern/Speicher), und
PLAYER_LOGIN hören viele.
]]
local addonName, S = ...

local N = {}
S.kern.neuigkeiten = N

-- Höchstens so viele Versionen zeigt das Fenster; sind es mehr, sagt
-- es das in einer Zeile.
N.HOECHSTENS = 5

N.LISTE = {
    {version = "0.168.33", zeilen = {
        "Die Zauberleiste kennt jetzt aufgeladene Zauber (Rufer): Der Balken füllt sich, statt sich zu leeren, und wo die nächste Stufe beginnt, sitzt eine Marke.",
    }},
    {version = "0.168.32", zeilen = {
        "Neue Indikatoren im Designer: Totem 1 bis 4 (am eigenen Charakter), Sprachchat-Symbol, Ehrenstufe und Kampfzahlen. Die Rolle zeigt im Fahrzeug sofort das Fahrzeugzeichen.",
        "Die Unitframes nehmen jetzt Pings an: Wer ein Unitframe anpingt, pingt den Charakter, und ein angepingter Charakter trägt das Ping-Zeichen.",
    }},
    {version = "0.168.31", zeilen = {
        "Behoben: Nach dem Laden des Presets erbten Gruppenbegleiter, Tanks und eigene Fenster den Klickzauber der Gruppe nicht. Das wird beim Anmelden einmal nachgeholt.",
    }},
    {version = "0.168.30", zeilen = {
        "Angetippte Gegner sind grau: Wo „Reaktionsfarbe (NPC)“ angehakt ist, wird ein Gegner grau, den ein anderer zuerst getroffen hat.",
        "Die Ressourcenleiste zeigt in Bosskämpfen mit Sonderleiste die alternative Kraft eines Gruppenmitglieds (in Graubeige), wie Blizzards Schlachtzugsfenster.",
    }},
    {version = "0.168.29", zeilen = {
        "Der Katalog im Designer ist jetzt nach Gruppen geteilt (Texte, Leisten, Auren, Gruppe und Rollen, Zustand, Hervorhebung, Aussehen) und klappt zur Seite auf – er passt damit auch auf Full HD.",
    }},
    {version = "0.168.28", zeilen = {
        "Drei neue Zeichen im Designer: Assistent, Haupttank und Hauptassistent. Und der Status zeigt jetzt auch „DND“ (Bitte nicht stören), nach AFK.",
    }},
    {version = "0.168.27", zeilen = {
        "Neue Indikatoren „Private Aura 1“ und „Private Aura 2“: ein Platz am Unitframe, an den das Spiel die privaten Auren der Bosskämpfe selbst zeichnet. Im Designer unter den Vorgaben.",
    }},
    {version = "0.168.26", zeilen = {
        "Neuer Indikator „Kontrollverlust“: zeigt, wenn jemand betäubt, in Furcht, verwandelt oder zum Schweigen gebracht ist -- als Symbol, Text oder Rand. Im Designer unter den Vorgaben.",
    }},
    {version = "0.168.25", zeilen = {
        "Bannbare Debuffs: das Blinken des Symbols ist einstellbar -- zwei neue Regler im Designer, „Blinkdauer“ und „Blinktiefe“.",
    }},
    {version = "0.168.24", zeilen = {
        "Wer beim Einladen außer Reichweite war, bekommt seine Klassenfarbe jetzt, sobald das Spiel seine Daten hat. Ein Buff, der einen fremden überschreibt, wird auch dann erkannt, wenn er neu ist.",
    }},
    {version = "0.168.23", zeilen = {
        "Bannbare Debuffs: neuer Haken „Symbol blinkt“ im Designer -- das Symbol blinkt, solange ein entfernbarer Debuff anliegt.",
    }},
    {version = "0.168.22", zeilen = {
        "Statustext mit Uhr: „Tot 3:20“ beginnt nach einem Ladebildschirm nicht mehr bei 0:00. Tanks, Begleiter und eigene Fenster arbeiten bei Gruppenereignissen ohne Änderung sparsamer.",
    }},
    {version = "0.168.21", zeilen = {
        "Tanks, Begleiter und eigene Fenster: wechselt im Kampf, wer hinter einem Unitframe steht (anderer Dämon, Ersatztank), zeigt es sofort den Neuen statt bis zum Kampfende den Vorgänger.",
    }},
    {version = "0.168.20", zeilen = {
        "Verschieben: im Kampf verschwinden die Griffe jetzt und nehmen keine Klicks mehr weg -- wer das Verschieben anließ, kann wieder heilen. Nach dem Kampf stehen sie wieder da.",
    }},
    {version = "0.168.19", zeilen = {
        "Bearbeitungsmodus: öffnet man von dort Schnelltasten oder Einstellungen, gehen Auswahlrahmen und Feld jetzt mit. Passt das Feld nicht zweispaltig neben das Fenster des Spiels, wird es einspaltig.",
    }},
    {version = "0.168.18", zeilen = {
        "Gruppe: geht im Kampf jemand und kommt im selben Kampf Ersatz, bleibt sein Unitframe danach nicht mehr leer. Nach einem Ladebildschirm werden alle Unitframes wieder ganz aufgefrischt.",
    }},
    {version = "0.168.15", zeilen = {
        "Bearbeitungsmodus: ein angeklicktes Unitframe öffnet jetzt einen kleinen Dialog -- eigene Skalierung als Regler, „In die Bildmitte“ und ein Knopf zu den Einstellungen.",
    }},
    {version = "0.168.14", zeilen = {
        "Bearbeitungsmodus: neben dem Fenster des Spiels steht jetzt ein Feld mit einem Haken je Unitframe -- ohne Haken zeigt es dort keinen Auswahlrahmen.",
    }},
    {version = "0.168.13", zeilen = {
        "Bearbeitungsmodus: diese Unitframes tragen dort jetzt denselben Auswahlrahmen wie die Elemente des Spiels -- blau, angeklickt gelb mit Namen -- und lassen sich daran ziehen.",
    }},
    {version = "0.168.12", zeilen = {
        "Verschieben: öffnest du den Bearbeitungsmodus des Spiels, lassen sich auch diese Unitframes an den blauen Flächen ziehen. Beim Schließen verschwinden die Flächen wieder.",
    }},
    {version = "0.168.11", zeilen = {
        "Klickzauber: neuer Haken „Ziel“ je Belegung -- wählt die angeklickte Einheit zusätzlich als Ziel an, bevor der Zauber gewirkt wird.",
    }},
    {version = "0.168.9", zeilen = {
        "Schlachtzug: weniger Arbeit bei Gruppenereignissen. Wer schon auf seinem Unitframe steht, wird nicht mehr bei jeder Änderung der Gruppe neu aufgebaut. Gruppenziele frischen nur auf, was sie zeigen.",
    }},
    {version = "0.168.8", zeilen = {
        "Anzeige: der Farbverlauf des Lebensbalkens folgt jetzt dem Leben. Rückt im Kampf jemand in der Gruppe nach, stimmen Name und Farbe sofort. Das graue Portrait folgt Tod und Belebung.",
    }},
    {version = "0.168.7", zeilen = {
        "Profile: ein neues, leeres Profil hat jetzt von Anfang an Buffs, Debuffs und Entfernbares. Beim Anmelden gelten Aktionsliste und Auren des eigenen Profils, nicht die des Charakters davor.",
    }},
    {version = "0.168.6", zeilen = {
        "Im Kampf: wer während des Kampfes in die Gruppe kommt, hat danach ein Unitframe in richtiger Größe. Ein Verschieben, das in den Kampf hineinreicht, endet sauber bei Kampfbeginn.",
    }},
    {version = "0.168.3", zeilen = {
        "Designer aufgeräumt: Felder stehen nur noch dort, wo sie wirken (Text, Texturpfad, Senkrecht stapeln); die wirkungslose „Randfarbe“ bei Debuffs ist weg. Die Hilfe nennt jetzt alle Befehle.",
        "Statustext: „Trinkt“ geht jetzt vor „AFK“ -- wer trinkt, ohne den AFK-Status zu verlassen, wird als trinkend gezeigt.",
    }},
    {version = "0.168.2", zeilen = {
        "Aggroanzeige: der Rahmen bleibt im Kampf nicht mehr stehen, wenn das Ziel wechselt oder wegfällt. Ein neues Profil hat ihn von Anfang an, und im Schlachtzug fällt viel Rechenarbeit weg.",
    }},
    {version = "0.168.0", zeilen = {
        "Namenstext und andere Textindikatoren: eigene Schriftfarbe je Klasse -- zum Beispiel dunkle Schrift für Priester auf dem hellen Klassenbalken.",
    }},
    {version = "0.167.0", zeilen = {
        "Designer: „Aussehen je Zauber“ ist jetzt ein Ablauf in zwei Schritten -- Zauber wählen, Darstellung und Farbe festlegen. Eine Liste statt zwei, und eine Zeile zeigt, was schon eingerichtet ist.",
    }},
    {version = "0.166.0", zeilen = {
        "Aurenindikatoren: neu „Füllrichtung“ und „Umbruch nach“ -- Buffs und Debuffs können von rechts nach links oder nach oben wachsen und nach einer festen Zahl umbrechen.",
    }},
    {version = "0.165.1", zeilen = {
        "Schnellschalter am Minimapknopf: dazu das Tankfenster.",
    }},
    {version = "0.165.0", zeilen = {
        "Rechtsklick auf den Minimapknopf öffnet jetzt Schnellschalter: Unitframes verschieben, Ziel des Mitglieds und Aktionsliste.",
    }},
    {version = "0.164.0", zeilen = {
        "Klickzauber: neuer Haken „Stopp“ je Belegung -- bricht vor dem Zauber ab, was du gerade wirkst, etwa das Schießen mit dem Zauberstab.",
    }},
    {version = "0.163.0", zeilen = {
        "Bufftracker: je Buff lässt sich „Nur ich selbst“ wählen -- für Buffs wie Inneres Feuer, die nur auf den eigenen Charakter gehen.",
    }},
    {version = "0.162.0", zeilen = {
        "Neu im Katalog: „Bedrohung (Prozent)“ -- die Bedrohung als Zahl, an Gruppenframes gegen dein Ziel, an Ziel und Boss deine eigene.",
    }},
    {version = "0.161.0", zeilen = {
        "Neu im Katalog: „Übernommen“ als Rand oder Fläche -- markiert bezauberte Mitspieler lila, die Farbe ist frei wählbar. Der Statustext zeigt „Totgestellt“ statt „Tot“.",
    }},
    {version = "0.160.0", zeilen = {
        "„Buff auch von anderen zeigen“ wirkt jetzt nur bei Charakteren, die den Buff selbst wirken können. Das mitgelieferte Preset trägt keine Bufflisten mehr.",
    }},
    {version = "0.159.0", zeilen = {
        "Die Bossplätze stehen nicht mehr in der Gruppenvorschau. Sie haben eine eigene: „Vorschau der Bosse“ auf der Lasche „Bosse“, mit Reiter.",
    }},
    {version = "0.158.0", zeilen = {
        "Das Raster im Designer läuft jetzt über das ganze Templatefenster, und mit „Raster dunkel“ zeichnet es schwarz statt weiß.",
    }},
    {version = "0.157.0", zeilen = {
        "Der Bufftracker wählt den Rang jetzt nach der Stufe des Ziels, wie die Klickzauber -- derselbe Schalter auf der Klickseite gilt für beide.",
    }},
    {version = "0.156.0", zeilen = {
        "Das 3D-Porträt kann bei Tod oder offline schwarzweiß werden: zwei Haken am Indikator im Designer. Bei einem vorhandenen 3D-Porträt bitte einmal setzen.",
    }},
    {version = "0.155.1", zeilen = {
        "Das mitgelieferte Preset ist auf dem Stand vom 18.11.2026 -- mit eigenen Templates für Schlachtzug, Tanks, Begleiter und Boss.",
    }},
    {version = "0.155.0", zeilen = {
        "Die Aktionsliste hat ein neues Fenster: Titelleiste, Kopfzeile mit Spalten, und am Griff rechts unten lässt es sich in Breite und Höhe ziehen.",
    }},
    {version = "0.154.0", zeilen = {
        "Neu und zum Einschalten: die Aktionsliste. Ein kleines Fenster schreibt jeden eigenen Zauber mit Uhrzeit, Ziel und Ausgang mit -- Lasche „Aktionsliste“ auf „Allgemein“.",
        "Die Sprachauswahl steht jetzt auf „Einstellungen“ statt bei den Profilen.",
    }},
    {version = "0.153.0", zeilen = {
        "Auch die Gruppe hat einen Reiter zum Ziehen: Haken „Gruppe mit Reiter“ auf der Lasche „Gruppe“.",
    }},
    {version = "0.152.0", zeilen = {
        "Klickzauber mit „Max. Rang“ nehmen bei Gruppenmitgliedern mit zu niedriger Stufe automatisch den höchsten Rang, den das Mitglied annimmt.",
    }},
    {version = "0.151.0", zeilen = {
        "Fenster mit Titelreiter lassen sich am Reiter ziehen -- außerhalb des Kampfes, ohne Bearbeitungsmodus.",
    }},
    {version = "0.150.0", zeilen = {
        "Zwei neue Texte im Katalog des Designers zeigen, zu wem ein Begleiter gehört: „Besitzer des Begleiters“ und „Name mit Besitzer“.",
    }},
    {version = "0.149.0", zeilen = {
        "Profil nach Ort: Seite „Profile“, Lasche „Nach Ort“ -- je Ort (Dungeon, Schlachtzug, Schlachtfeld ...) ein Profil, das beim Betreten geladen wird.",
        "Experimentell: an denselben Orten lassen sich Fenster anderer Addons ausblenden.",
    }},
    {version = "0.148.0", zeilen = {
        "Die Seite „Profile“ hat eine Auswahlliste für Löschen und Export -- gelöscht und exportiert wird das dort gewählte Profil.",
    }},
    {version = "0.147.0", zeilen = {
        "Profile wechseln ohne /reload: die Auswahl auf der Seite „Profile“ wirkt sofort, im Kampf nach dem Kampf.",
    }},
    {version = "0.146.0", zeilen = {
        "Zurück-Knopf rechts oben im Fenster: führt zur zuletzt gezeigten Seite oder Lasche -- etwa nach einem Sprung aus „Erste Schritte“.",
    }},
    {version = "0.145.0", zeilen = {
        "Neuer Indikator „Boss-Debuffs“ im Katalog des Designers: zeigt groß, was der Client als Boss-Debuff kennzeichnet.",
        "Eigene Fenster lassen sich auf Schlachtzugsgruppen begrenzen -- Feld „Schlachtzugsgruppen“ auf der Lasche „Eigene Fenster“.",
    }},
    {version = "0.144.0", zeilen = {
        "Eigene Fenster lassen sich nach Rollen sortieren -- Haken „Nach Rollen sortieren“ auf der Lasche „Eigene Fenster“.",
    }},
    {version = "0.143.1", zeilen = {
        "Die Grenzen der Manaampel sind einstellbar: im Designer „Grün ab“ und „Gelb ab“.",
    }},
    {version = "0.143.0", zeilen = {
        "Neu: der Indikator „Manaampel (Heiler)“ im Designer -- grün ab 80 %, gelb ab 30 %, darunter rot. Für Tanks, die das Mana ihrer Heiler im Blick behalten wollen.",
    }},
    {version = "0.142.0", zeilen = {
        "Neu auf der Seite „Vererbung“: „Als eigen übernehmen“ löst die Vererbung und behält die geerbten Werte -- eine Grundeinstellung einrichten, dann einzelne Unitframes anpassen.",
    }},
    {version = "0.141.0", zeilen = {
        "Neu: Französisch, Spanisch und Russisch. Die Sprache folgt dem Client; von Hand wählbar auf der Seite „Profile“.",
    }},
    {version = "0.140.0", zeilen = {
        "Die Sprache wechselt sofort, ohne /reload -- Seite „Profile“, Auswahl „Sprache“.",
    }},
    {version = "0.139.1", zeilen = {
        "Die Seite „Klickzauber“ ist kompakter: deutlich mehr Belegungen passen ohne Rollen ins Fenster.",
    }},
    {version = "0.139.0", zeilen = {
        "Komfort: + und - an den Reglern laufen weiter, solange die Maustaste gedrückt bleibt.",
        "Eingabefelder übernehmen den Text auch beim Verlassen des Feldes, nicht nur mit Enter. Escape verwirft weiterhin.",
    }},
    {version = "0.138.0", zeilen = {
        "Neu: dieses Fenster. Nach einem Update zeigt es kurz, was sich geändert hat; abschalten lässt es sich auf der Seite „Einstellungen“.",
    }},
    {version = "0.137.2", zeilen = {
        "Behoben: nach einem Zielwechsel im Kampf zeigte das Ziel noch die Buffs und Debuffs des vorigen Ziels.",
    }},
    {version = "0.137.0", zeilen = {
        "Neu: Bossrahmen für bis zu fünf Bosse, mit eigenem Template. Einschalten auf der Seite „Unitframes“, Lasche „Bosse“.",
    }},
    {version = "0.136.0", zeilen = {
        "Eigene Fenster lassen sich aus einem anderen Profil holen -- etwa von einem anderen Charakter.",
    }},
    {version = "0.135.0", zeilen = {
        "Alle Skalierungen stehen jetzt an einem Ort: Seite „Unitframes“, Lasche „Skalierung“.",
    }},
    {version = "0.134.0", zeilen = {
        "Schriften und Balkentexturen anderer Addons stehen zur Auswahl, wenn eines davon LibSharedMedia lädt.",
    }},
    {version = "0.132.0", zeilen = {
        "Gruppenfenster können ihren Titel als Reiter zeigen.",
    }},
    {version = "0.131.0", zeilen = {
        "Jedes Gruppenfenster lässt sich für allein, 5er-Gruppe und Schlachtzug ein- und ausschalten.",
    }},
    {version = "0.130.0", zeilen = {
        "Neu: eigene Fenster -- beliebig viele, jedes mit eigenem Template, etwa ein zweites Fenster nur zum Entfluchen.",
    }},
}

-- "0.119.1" -> 0, 119, 1. Alles andere: nil.
function N.Zahlen(text)
    if type(text) ~= "string" then return nil end
    local a, b, c = text:match("^(%d+)%.(%d+)%.(%d+)$")
    if not a then return nil end
    return tonumber(a), tonumber(b), tonumber(c)
end

-- Ist "neu" höher als "alt"? Unlesbares ist nie höher.
function N.Neuer(neu, alt)
    local a1, b1, c1 = N.Zahlen(neu)
    local a2, b2, c2 = N.Zahlen(alt)
    if not a1 or not a2 then return false end
    if a1 ~= a2 then return a1 > a2 end
    if b1 ~= b2 then return b1 > b2 end
    return c1 > c2
end

-- Die Einträge NACH "seit" (nil: alle) und nicht über der eigenen
-- Version -- eine Liste, die der Version vorauseilt, verspricht nichts.
-- Zweite Rückgabe: wie viele es über N.HOECHSTENS hinaus gäbe.
function N.Seit(seit, eigene)
    local treffer, mehr = {}, 0
    for _, e in ipairs(N.LISTE) do
        local neu = seit == nil or N.Neuer(e.version, seit)
        local gilt = eigene == nil or not N.Neuer(e.version, eigene)
        if neu and gilt then
            if #treffer < N.HOECHSTENS then
                treffer[#treffer + 1] = e
            else
                mehr = mehr + 1
            end
        end
    end
    return treffer, mehr
end

-------------------------------------------------
-- Der Vermerk
-------------------------------------------------
local function Profil()
    local p = _G.SanaProfile
    return type(p) == "table" and p or nil
end

function N.Gesehen()
    local p = Profil()
    local v = p and p["neuGesehen"]
    return (type(v) == "string" and N.Zahlen(v)) and v or nil
end

function N.Merken()
    local p = Profil()
    if p then p["neuGesehen"] = S.VERSION end
end

-- Das Fenster nach einem Update: Vorgabe AN.
function N.An()
    local p = Profil()
    return not (p and p["neuAus"] == true)
end

function N.Setzen(an)
    local p = Profil()
    if not p then return false end
    p["neuAus"] = (an == false) and true or nil
    return true
end

-- nil: beim Laden nicht festgestellt (ADDON_LOADED kam nicht).
N.frisch = nil

-- Was beim Start zu zeigen ist: "willkommen", "neu" (mit den Einträgen)
-- oder nil. ENTSCHEIDET NUR -- gemerkt wird beim Zeigen.
function N.Faellig()
    if N.frisch == true then return "willkommen" end
    local gesehen = N.Gesehen()
    if gesehen and not N.Neuer(S.VERSION, gesehen) then return nil end
    if not N.An() then return nil end
    local liste, mehr = N.Seit(gesehen, S.VERSION)
    if #liste == 0 then return nil end
    return "neu", liste, mehr
end

local lauscher = CreateFrame("Frame")
N.lauscher = lauscher
lauscher:RegisterEvent("ADDON_LOADED")
lauscher:SetScript("OnEvent", function(_, _, name)
    if name ~= addonName then return end
    N.frisch = (_G.SanaDB == nil and _G.SanaProfile == nil)
    lauscher:UnregisterEvent("ADDON_LOADED")
end)

function N.Bericht()
    local z = {}
    z[#z + 1] = "eigene Version: " .. tostring(S.VERSION)
        .. "   zuletzt gezeigt: " .. tostring(N.Gesehen())
        .. "   erster Start: " .. tostring(N.frisch)
        .. "   nach Updates zeigen: " .. tostring(N.An())
    local art, liste, mehr = N.Faellig()
    z[#z + 1] = "fällig: " .. tostring(art)
        .. (liste and ("   Einträge: " .. #liste .. " (+" .. tostring(mehr) .. ")") or "")
    z[#z + 1] = "Einträge in der Liste: " .. #N.LISTE
    return z
end
