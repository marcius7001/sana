--[[
Kampf: was im Kampf verboten ist, wird hier aufgeschoben.

Im Kampf sind auf einem geschützten Rahmen gesperrt: SetAttribute,
RegisterUnitWatch, Show/Hide -- und, was leicht vergessen wird, auch die
Geometrie: SetPoint, ClearAllPoints, SetSize, SetWidth, SetHeight.

Vorher hatte jedes Stück seinen eigenen PLAYER_REGEN_ENABLED-Lauscher,
und die Anordnung hatte gar keinen. Folge: ein Knopf, der im Kampf
entsteht, bekam nach dem Kampf zwar seine Charakter, aber keinen
Ankerpunkt -- und blieb unsichtbar, bis zufällig außerhalb des Kampfes
etwas an der Gruppe geschah.

Darum eine Stelle für alle. Der Schlüssel sorgt dafür, dass dieselbe
Arbeit nicht zehnmal vorgemerkt wird.
]]
local _, S = ...
local Kampf = {}
S.kern.kampf = Kampf

local offen = {}
Kampf.offen = offen

-- DIE REIHENFOLGE, in der vorgemerkt wurde. Neu in 0.22.0, und aus
-- einem GEMESSENEN Grund: bis dahin lief Nachholen über pairs, und
-- pairs ist in Lua ungeordnet. Das war folgenlos, solange die
-- vorgemerkten Stücke nichts voneinander wussten -- jedes legte
-- seinen eigenen Anker oder seine eigene Charakter.
--
-- Mit der globalen Skala ist das vorbei. Kern/Skala merkt für einen
-- Wechsel sechs SetScale vor UND ein Auffrischen, das die Teile am
-- Knopf auf das NEUE Bildpunktgitter stellt. Läuft das Auffrischen
-- zuerst, stellt es sie auf das ALTE -- und der Skalenwechsel bleibt
-- verwaschen, bis zufällig etwas anderes die Geometrie anfasst.
-- Gemessen in Pruefung/naht_dry.lua, Gegenprobe N05.
--
-- offen BLEIBT die Karte, und zwar unverändert: Module/Indikatoren
-- fragt mit dem Schlüssel nach ("steht für diesen Knopf noch etwas
-- offen?"), Kern/Skala zählt sie im Bericht, Pruefung/rahmen_dry
-- zählt sie. Daneben die Folge, und ein Schlüssel steht darin nur
-- EINMAL -- sonst liefe dieselbe Arbeit mehrfach, wenn sie
-- zwischendurch neu vorgemerkt wird (wer den Regler im Kampf bewegt,
-- merkt jede Raste vor).
local folge = {}
Kampf.folge = folge

function Kampf.Frei()
    return not InCombatLockdown()
end

-- Führt fn sofort aus, wenn kein Kampf läuft. Sonst wird es unter
-- schlüssel vorgemerkt und nach dem Kampf einmal nachgeholt.
-- Rückgabe: true, wenn es sofort geschehen ist.
function Kampf.Aufschieben(schluessel, fn)
    if Kampf.Frei() then
        offen[schluessel] = nil
        fn()
        return true
    end
    if offen[schluessel] == nil then folge[#folge + 1] = schluessel end
    offen[schluessel] = fn
    return false
end

function Kampf.Nachholen()
    if not Kampf.Frei() then return false end
    -- Erst einsammeln, DANN leeren, DANN laufen lassen -- in der
    -- Folge, in der vorgemerkt wurde. Ein Stück, das beim Laufen
    -- selbst etwas vormerkt, findet dann einen leeren Tisch; wir sind
    -- frei, es läuft also ohnehin sofort.
    local nachzuholen = {}
    for i = 1, #folge do
        local fn = offen[folge[i]]
        if fn then nachzuholen[#nachzuholen + 1] = fn end
    end
    wipe(offen)
    for i = #folge, 1, -1 do folge[i] = nil end
    for i = 1, #nachzuholen do nachzuholen[i]() end
    return true
end

local lauscher = CreateFrame("Frame")
lauscher:RegisterEvent("PLAYER_REGEN_ENABLED")
lauscher:SetScript("OnEvent", function() Kampf.Nachholen() end)
