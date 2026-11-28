--[[
Werkzeug-preset.lua: baut Kern/Preset.lua aus einer SavedVariables-Datei.

    lua5.1 Werkzeug-preset.lua <.../SavedVariables/Sana.lua> [Stand] > Kern/Preset.lua

WOZU (0.81.0). Verlangt: "mein aktuelles Profil, das auch nicht durch
ein Reset oder Löschen der SavedVariables gelöscht [wird], es soll als
Initialprofil mitgeliefert werden" -- damit neue Anwender "erstmal das
Preset laden, um etwas Brauchbares an der Hand zu haben".

Ein Addon kann seine eigenen Dateien nicht schreiben. Was mit dem Addon
kommen soll, muss also IN einer Addon-Datei stehen -- und die baut
dieses Werkzeug, außerhalb des Spiels, aus dem, was das Spiel
gespeichert hat. Es gehört nicht ins Spielpaket (Werkzeug-verteilen.sh
lässt "Werkzeug-*" aus).

WAS HINEINKOMMT, UND WAS NICHT. Hinein kommt, was das AUSSEHEN ausmacht.
Draußen bleibt, was zum Rechner oder zum Charakter gehört:

    skala        wie viele Bildpunkte eine Einheit auf DIESEM Schirm ist
    fenster      Größe und Lage des Einstellungsfensters
    minimap      der Knopf an der Minimap
    designer     wo die Vorschau schwebt, die Lupe
    schriften    (leer)
    rahmen.*.klick   die Klickbelegung -- sie gehört dem Klickprofil
                     des Charakters (Kern/Klickprofil.lua) und nennt
                     Zauber EINER Klasse
    reichweite.zauber   die Zauberwahl je Klasse

Die LAGE der Rahmen (charaktere.*.position, gruppe.position) kommt mit:
sie ist Teil dessen, was "brauchbar" heißt. Sie ist gegen die Bildmitte
bzw. den unteren Rand gemerkt; auf einem anderen Schirm rückt man sie
über die Seite "Anordnen" zurecht.

NICHT GEWANDERT. Die Daten stehen so da, wie sie gespeichert waren.
Wird das Preset geladen, läuft es beim Anmelden durch Sp.Wandern wie
jedes andere Profil -- ein Preset aus einer älteren Fassung ist also
ein altes Profil und kein Sonderfall.

DETERMINISTISCH: Schlüssel sortiert, Zahlen auf vier Stellen. Zweimal
dieselbe Eingabe gibt zweimal dieselbe Datei -- sonst zeigte git bei
jedem Lauf alles als geändert.
]]
local pfad, stand = arg[1], arg[2] or os.date("%Y-%m-%d")
if not pfad then
    io.stderr:write("Aufruf: lua5.1 Werkzeug-preset.lua <SavedVariables/Sana.lua> [Stand]\n")
    os.exit(2)
end
local umgebung = {}
local laden = assert(loadfile(pfad))
setfenv(laden, umgebung)
laden()
local db = assert(umgebung.SanaDB, "keine SanaDB in " .. pfad)

local OBEN = {"vorlagen", "rahmen", "gruppe", "gruppenziel",
              "gruppenbegleiter", "gruppentanks", "boss", "eigen",
              "charaktere",
              "deckkraft", "reichweite"}
-- 0.84.0: HAT DER AUTOR IM SPIEL "/sana preset schreiben" GESAGT, steht
-- der gewollte Stand in SanaProfile.preset -- dann ist DAS die Quelle,
-- nicht das, was beim Abmelden gerade aktiv war.
local eigen = type(umgebung.SanaProfile) == "table" and umgebung.SanaProfile.preset or nil
if type(eigen) == "table" and type(eigen.daten) == "table" then
    db = eigen.daten
    if not arg[2] and type(eigen.stand) == "string" then stand = eigen.stand end
    io.stderr:write("Quelle: SanaProfile.preset (Stand " .. tostring(eigen.stand) .. ")\n")
else
    io.stderr:write("Quelle: SanaDB (kein /sana preset schreiben gefunden)\n")
end
local daten = {}
for _, k in ipairs(OBEN) do daten[k] = db[k] end

-- Was auch innerhalb davon draußen bleibt. Auf einer KOPIE: die
-- Eingabe wird nicht angefasst.
local function Kopie(t)
    if type(t) ~= "table" then return t end
    local n = {}
    for k, v in pairs(t) do n[k] = Kopie(v) end
    return n
end
daten = Kopie(daten)
for _, r in pairs(daten.rahmen or {}) do
    if type(r) == "table" then
        -- Nur die Belegung, nicht ihre Vererbung (0.168.31; der Grund
        -- steht in Kern/Profil.lua, P.PresetSchreiben).
        r.klick = nil
    end
end
if type(daten.reichweite) == "table" then daten.reichweite.zauber = nil end
-- DIE BUFFLISTEN JE INDIKATOR BLEIBEN DRAUSSEN (0.160.0). 0.155.1 hat
-- sie mitgenommen: "Mal der Wildnis" und "Dornen" als Ausnahmen von
-- "Nur eigene", "Lagervorteile" ausgeblendet -- die Listen eines
-- Druiden, ausgeliefert an jeden, der das Preset lädt. Welche Buffs
-- jemand sehen will, hängt an seinem Charakter, nicht am Aussehen.
local geleert = 0
local function ListenLeeren(t)
    if type(t) ~= "table" then return end
    for _, feld in ipairs({"auchFremde", "ausNamen"}) do
        if type(t[feld]) == "string" and t[feld] ~= "" then
            t[feld] = ""
            geleert = geleert + 1
        end
    end
    for _, v in pairs(t) do ListenLeeren(v) end
end
ListenLeeren(daten)
io.stderr:write("Bufflisten geleert: " .. geleert .. "\n")

local function Zahl(z)
    if z == math.floor(z) and math.abs(z) < 1e15 then
        return string.format("%d", z)
    end
    local s = string.format("%.4f", z)
    s = s:gsub("0+$", ""):gsub("%.$", "")
    return s
end
local function Schluessel(k)
    if type(k) == "number" then return "[" .. Zahl(k) .. "]" end
    if type(k) == "string" and k:match("^[%a_][%w_]*$") then return k end
    return "[" .. string.format("%q", tostring(k)) .. "]"
end
local aus = {}
local function Schreiben(w, tiefe)
    local e = string.rep("    ", tiefe)
    if type(w) == "table" then
        -- Eine lückenlose Liste als Liste, alles andere mit Schlüsseln.
        local n = #w
        local liste = n > 0
        if liste then
            local zahl = 0
            for _ in pairs(w) do zahl = zahl + 1 end
            liste = (zahl == n)
        end
        aus[#aus + 1] = "{\n"
        if liste then
            for i = 1, n do
                aus[#aus + 1] = e .. "    "
                Schreiben(w[i], tiefe + 1)
                aus[#aus + 1] = ",\n"
            end
        else
            local keys = {}
            for k in pairs(w) do keys[#keys + 1] = k end
            table.sort(keys, function(a, b)
                if type(a) == type(b) then return a < b end
                return type(a) == "number"
            end)
            for _, k in ipairs(keys) do
                aus[#aus + 1] = e .. "    " .. Schluessel(k) .. " = "
                Schreiben(w[k], tiefe + 1)
                aus[#aus + 1] = ",\n"
            end
        end
        aus[#aus + 1] = e .. "}"
    elseif type(w) == "number" then
        aus[#aus + 1] = Zahl(w)
    elseif type(w) == "boolean" then
        aus[#aus + 1] = tostring(w)
    else
        aus[#aus + 1] = string.format("%q", tostring(w))
    end
end

io.write([[
--[==[
Preset: das mitgelieferte Anfangsprofil.

ERZEUGT von Werkzeug-preset.lua -- NICHT VON HAND AENDERN. Wer das
Preset erneuern will, laesst das Werkzeug ueber die SavedVariables
laufen; dort steht auch, was hineinkommt und was nicht.

Diese Datei baut nichts und tut nichts -- S.kern.preset.Daten() gibt
bei jedem Aufruf eine frische Tabelle. Kern/Profil.lua ruft sie
(P.Preset, P.PresetLaden), wenn der Nutzer auf der Seite "Profile" das
Preset laedt: daraus wird ein NEUES Profil. Ein Reset oder geloeschte
SavedVariables nehmen es nicht mit -- es steht im Addon, nicht in der
Datenbank.
]==]
local _, S = ...
S.kern.preset = {
    name = "Preset",
]])
io.write(string.format("    stand = %q,\n", stand))
-- EINE FUNKTION, KEINE TABELLE: so steht das Preset nicht als
-- Tabelle im Speicher jedes Spielers, der es nie laedt, und jeder
-- Aufruf gibt eine FRISCHE -- zwei daraus geladene Profile teilen
-- sich nichts.
io.write("    Daten = function()\n        return ")
Schreiben(daten, 2)
io.write(table.concat(aus))
io.write("\n    end,\n}\n")
