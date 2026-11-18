--[==[
Trockenlauf 0.149.0: Profil nach Ort, und Fenster ausblenden.

Verlangt: "Bedingungen setzen, dass beim Betreten ein bestimmtes Profil
geladen wird und ausgewählte Addons ausgeblendet werden" -- "beides gern,
mit dem Hinweis, dass die Rahmenliste experimentell ist".

  1. Der Ort: IsInInstance -> welt, dungeon, schlachtzug ...
  2. Eine Regel wechselt beim Betreten; ohne Regel bleibt, was ist.
  3. Beim Verlassen zurück auf das Profil von vorher -- auch über zwei
     Regeln hinweg.
  4. Gewechselt wird nur beim ORTSWECHSEL: wer von Hand wählt, behält es.
  5. Abgeschaltet tut die Automatik nichts.
  6. Im Kampf nach dem Kampf.
  7. Ein gelöschtes Profil fällt aus den Regeln.
  8. Fenster ausblenden: verstecken, wieder zeigen, nur was zu sehen
     war; ein Fenster, das sich selbst wieder zeigt; geschützte im
     Kampf; abgewiesene Namen.
  9. Die Lasche und der Befehl.

Umgebungsvariablen: SANA, TOC, KARG.
]==]
local WURZEL = os.getenv("SANA") or ".."
local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")
local TOC = os.getenv("TOC") or "Sana.toc"
local KARG = os.getenv("KARG") == "1"

local fehler = 0
local function melde(t) print("FEHLER: " .. t) fehler = fehler + 1 end
local function pruefe(t, ist, soll)
    if ist ~= soll then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
    end
end
local function wahr(t, ist) if not ist then melde(t) end end

local welt = {
    print = function() end, gruppe = 0, leben = 70, lebenMax = 100,
    name = "Nolaf", reich = "Thrall", klasse = "PRIEST", kraftTyp = 0,
    kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
    verbunden = true, rolle = "HEALER", zauberBekannt = {}, zauberImBuch = {},
    vorhanden = {player = true},
}
local S, u = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)
-- Der Ort der Welt.
local instanz = "none"
u.IsInInstance = function() return instanz ~= "none", instanz end
local function Feuern(e, ...)
    local liste = {}
    for i, f in ipairs(welt.rahmen or {}) do liste[i] = f end
    for _, f in ipairs(liste) do
        if f._ereignisse and f._ereignisse[e] and f._skripte and f._skripte.OnEvent then
            pcall(f._skripte.OnEvent, f, e, ...)
        end
    end
end
Feuern("ADDON_LOADED", "Sana")
Feuern("PLAYER_LOGIN")
Feuern("PLAYER_ENTERING_WORLD")
S.kern.kampf.Nachholen()

local O, P, Kampf = S.kern.ortsprofil, S.kern.profil, S.kern.kampf
wahr("0 Kern/Ortsprofil.lua nicht geladen", type(O) == "table")
if type(O) ~= "table" then print("---- ortsprofil_dry: " .. fehler .. " Fehler") os.exit(1) end
for _, toc in ipairs({"Sana.toc", "Sana_Camelot.toc"}) do
    local t = io.open(WURZEL .. "/" .. toc):read("*a")
    wahr("0 " .. toc .. " lädt die Datei nicht", t:find("Kern\\Ortsprofil.lua", 1, true) ~= nil)
end
local function Betreten(art)
    instanz = art
    Feuern("PLAYER_ENTERING_WORLD")
    Kampf.Nachholen()
end

-- 1. Der Ort
for art, ort in pairs({none = "welt", party = "dungeon", raid = "schlachtzug",
    pvp = "schlachtfeld", arena = "arena", scenario = "szenario"}) do
    instanz = art
    pruefe("1 Ort bei " .. art, O.Ort(), ort)
end
instanz = "neueArt"
pruefe("1 eine unbekannte Art in einer Instanz ist nicht die Welt", O.Ort(), nil)
instanz = "none"
pruefe("1 sechs Orte", #O.ORTE, 6)

-- 2. Regeln
wahr("2 Profile anlegen", P.Neu("Dungeon") and P.Neu("Raid") and P.Neu("Hand"))
pruefe("2 Vorgabe: aus", O.An(), false)
pruefe("2 Regel auf ein Profil, das es nicht gibt", O.RegelStellen("dungeon", "Nirgends"), false)
pruefe("2 Regel auf einen Ort, den es nicht gibt", O.RegelStellen("mond", "Dungeon"), false)
pruefe("2 Regel Dungeon", O.RegelStellen("dungeon", "Dungeon"), true)
pruefe("2 Regel Schlachtzug", O.RegelStellen("schlachtzug", "Raid"), true)
-- 5. Abgeschaltet tut sie nichts.
Betreten("party")
pruefe("5 abgeschaltet gewechselt", P.Aktiv(), "Standard")
Betreten("none")
O.AnStellen(true)
pruefe("2 an", O.An(), true)
pruefe("2 in der Welt ohne Regel bleibt es", P.Aktiv(), "Standard")
Betreten("party")
pruefe("2 Dungeon betreten", P.Aktiv(), "Dungeon")
pruefe("2 zurück gemerkt", O.Ablage().zurueck, "Standard")
-- 3. Von Regel zu Regel, dann hinaus.
Betreten("raid")
pruefe("3 Schlachtzug betreten", P.Aktiv(), "Raid")
pruefe("3 zurück bleibt das Profil von vorher", O.Ablage().zurueck, "Standard")
Betreten("pvp")
pruefe("3 ein Ort ohne Regel gibt das vorige zurück", P.Aktiv(), "Standard")
pruefe("3 zurück ist verbraucht", O.Ablage().zurueck, nil)
Betreten("none")
pruefe("3 in der Welt bleibt es", P.Aktiv(), "Standard")
-- 4. Von Hand gewählt bleibt, bis der Ort wechselt.
Betreten("party")
P.Wechseln("Hand")
Feuern("ZONE_CHANGED_NEW_AREA"); Kampf.Nachholen()
pruefe("4 derselbe Ort fasst nach", P.Aktiv(), "Hand")
Feuern("PLAYER_ENTERING_WORLD"); Kampf.Nachholen()
pruefe("4 derselbe Ort fasst nach (zweites Ereignis)", P.Aktiv(), "Hand")
Betreten("none")
pruefe("4 hinaus: zurück auf das von vorher", P.Aktiv(), "Standard")
-- Eine Regel für die Welt gilt wie jede andere.
O.RegelStellen("welt", "Hand")
pruefe("4b Regel am eigenen Ort wirkt sofort", P.Aktiv(), "Hand")
O.RegelStellen("welt", nil)
pruefe("4b Regel weg: zurück", P.Aktiv(), "Standard")
-- 6. Im Kampf nach dem Kampf.
welt.kampf = true
instanz = "raid"; Feuern("PLAYER_ENTERING_WORLD")
pruefe("6 im Kampf getauscht", P.Aktiv(), "Standard")
welt.kampf = false; Kampf.Nachholen()
pruefe("6 nach dem Kampf", P.Aktiv(), "Raid")
Betreten("none")
pruefe("6 und wieder hinaus", P.Aktiv(), "Standard")
-- 7. Gelöschtes Profil.
pruefe("7 löschen", (P.Loeschen("Raid")), true)
Betreten("raid")
pruefe("7 eine Regel auf ein gelöschtes Profil wechselt", P.Aktiv(), "Standard")
pruefe("7 aufgeräumt", O.Aufraeumen(), 1)
pruefe("7 die Regel ist weg", O.Regel("schlachtzug"), nil)
Betreten("none")
-- Abschalten lässt, was geladen ist.
Betreten("party")
pruefe("5b Dungeon", P.Aktiv(), "Dungeon")
O.AnStellen(false)
pruefe("5b abschalten wechselt nicht zurück", P.Aktiv(), "Dungeon")
Betreten("none")
pruefe("5b abgeschaltet: bleibt", P.Aktiv(), "Dungeon")
P.Wechseln("Standard")

-- 8. Fenster ausblenden
local function Fenster(name, gezeigt, geschuetzt)
    local f = Stube.Attrappe("Frame", name)
    f._gezeigt = gezeigt
    f.IsProtected = function() return geschuetzt and true or false end
    u._G[name] = f
    u[name] = f
    return f
end
local details = Fenster("DetailsFenster", true)
local karte = Fenster("KartenAddon", false)
local leiste = Fenster("GeschuetzteLeiste", true, true)
pruefe("8 Namen lesen", table.concat(O.Namen("A, B;C  A\nD"), "|"), "A|B|C|D")
pruefe("8 UIParent wird abgewiesen", (O.Rahmen("UIParent")), nil)
pruefe("8 WorldFrame wird abgewiesen", (O.Rahmen("WorldFrame")), nil)
pruefe("8 ein eigener Rahmen wird abgewiesen", (O.Rahmen(S.PRAEFIX .. "Gruppe")), nil)
pruefe("8 ein unbekannter Name", (O.Rahmen("GibtEsNicht")), nil)
u._G["KeinRahmen"] = 5
pruefe("8 was kein Rahmen ist", (O.Rahmen("KeinRahmen")), nil)
O.RahmenStellen("DetailsFenster, KartenAddon; GeschuetzteLeiste GibtEsNicht UIParent")
pruefe("8 gespeichert, bereinigt", O.Ablage().rahmen,
    "DetailsFenster, KartenAddon, GeschuetzteLeiste, GibtEsNicht, UIParent")
pruefe("8 ohne Haken bleibt es zu sehen", details:IsShown(), true)
O.RahmenAnStellen(true)
pruefe("8 in der Welt bleibt es zu sehen", details:IsShown(), true)
Betreten("party")
pruefe("8 im Dungeon versteckt", details:IsShown(), false)
pruefe("8 das geschützte außerhalb des Kampfes auch", leiste:IsShown(), false)
-- Ein Addon zeigt sein Fenster von selbst wieder.
details:Show()
pruefe("8 ein Fenster, das sich wieder zeigt, bleibt versteckt", details:IsShown(), false)
-- Was vorher nicht zu sehen war, wird beim Verlassen NICHT gezeigt --
-- es sei denn, das Addon wollte es inzwischen zeigen.
Betreten("none")
pruefe("8 beim Verlassen wieder da", details:IsShown(), true)
pruefe("8 das geschützte wieder da", leiste:IsShown(), true)
pruefe("8 was vorher versteckt war, wird nicht gezeigt", karte:IsShown(), false)
details:Hide(); details:Show()
pruefe("8 draußen greift der Haken nicht", details:IsShown(), true)
-- Wo: nur in Schlachtzügen.
O.WoStellen("schlachtzug")
Betreten("party")
pruefe("8 nur Schlachtzug: im Dungeon zu sehen", details:IsShown(), true)
Betreten("raid")
pruefe("8 nur Schlachtzug: im Schlachtzug versteckt", details:IsShown(), false)
pruefe("8 unbekanntes Wo", O.WoStellen("überall"), false)
-- Geschützt im Kampf: aufgeschoben.
Betreten("none")
welt.kampf = true
instanz = "raid"; Feuern("PLAYER_ENTERING_WORLD")
pruefe("8 ungeschützt geht auch im Kampf", details:IsShown(), false)
pruefe("8 geschützt im Kampf angefasst", leiste:IsShown(), true)
leiste:Show()
pruefe("8 der Haken fasst im Kampf kein geschütztes an", leiste:IsShown(), true)
welt.kampf = false; Kampf.Nachholen()
pruefe("8 nach dem Kampf versteckt", leiste:IsShown(), false)
-- Aus dem Feld gestrichen: wieder da, auch mitten in der Instanz.
O.RahmenStellen("GeschuetzteLeiste")
pruefe("8 gestrichen: wieder zu sehen", details:IsShown(), true)
pruefe("8 das andere bleibt versteckt", leiste:IsShown(), false)
-- Haken weg: alles wieder da.
O.RahmenAnStellen(false)
pruefe("8 Haken weg", leiste:IsShown(), true)
Betreten("none")
wahr("8 der Bericht wirft", (pcall(O.Bericht)))
local bericht = table.concat(O.Bericht(), "\n")
wahr("8 der Bericht nennt den Ort nicht", bericht:find("Ort: welt", 1, true) ~= nil)
wahr("8 der Bericht nennt das Fenster nicht", bericht:find("GeschuetzteLeiste", 1, true) ~= nil)

-- 9. Die Lasche
local F = S.oberflaeche.fenster
pruefe("9 die Lasche öffnet", F.Oeffnen("orte"), true)
pruefe("9 sie gehört zur Seite Profile", F.Jetzt(), "profile")
local fach = F.LascheInhalt("profile", "orte")
wahr("9 kein Inhalt", type(fach) == "table")
if type(fach) == "table" then
    pruefe("9 sieben Listen (sechs Orte, einmal Wo)", #Stube.Bausteine(fach, "liste"), 7)
    pruefe("9 zwei Haken", #Stube.Bausteine(fach, "haken"), 2)
    pruefe("9 ein Feld für die Namen", #Stube.Bausteine(fach, "kasten", "Rahmennamen"), 1)
    local hoch = fach:GetHeight()
    wahr("9 die Lasche ist höher als 440: " .. tostring(hoch),
        type(hoch) == "number" and hoch <= 440)
    -- Die Ortslisten sind gesperrt, solange die Automatik aus ist.
    local dungeon = Stube.Bausteine(fach, "liste", "Dungeon")[1]
    pruefe("9 ohne Haken gesperrt", dungeon and dungeon._gesperrt, true)
    O.AnStellen(true); F.Alles(fach)
    pruefe("9 mit Haken frei", dungeon and dungeon._gesperrt, false)
    if dungeon and dungeon.liste and dungeon.liste.Klicken and not KARG then
        wahr("9 Profil in der Liste wählbar", dungeon.liste:Klicken("Hand"))
        pruefe("9 die Liste stellt die Regel", O.Regel("dungeon"), "Hand")
    end
    -- Das Wort "experimentell" steht auf der Seite.
    local quelle = io.open(WURZEL .. "/Oberflaeche/Fenster.lua"):read("*a")
    wahr("9 \"experimentell\" steht nicht in der Überschrift",
        quelle:find('F.Ueberschrift(inhalt, "Fenster ausblenden (experimentell)")', 1, true) ~= nil)
    wahr("9 \"Experimentell\" steht nicht im Hinweis",
        quelle:find("|cffffd100Experimentell.|r", 1, true) ~= nil)
end

print(fehler == 0 and "---- ortsprofil_dry: alles gut"
    or ("---- ortsprofil_dry: " .. fehler .. " Fehler"))
os.exit(fehler == 0 and 0 or 1)
