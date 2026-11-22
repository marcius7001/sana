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
    -- WER NOCH EINMAL VORMERKT, RUECKT ANS ENDE (0.168.6). Bis dahin
    -- behielt ein Schlüssel den Platz seiner ERSTEN Vormerkung. Folge
    -- (Revision, Fund 2.1): kam im Kampf jemand in die Gruppe, standen
    -- "knopf:groesse:N" und seine Geschwister HINTER dem längst
    -- vorgemerkten "gruppe:auslegen" -- das Auslegen maß den neuen
    -- Knopf richtig, und danach stellte ihn seine eigene, ältere
    -- Größenarbeit auf 100x40 zurück. Mit dem Rücken ist die Folge die
    -- der LETZTEN Aufrufe, also die, in der es ohne Kampf gelaufen
    -- wäre. Für Kern/Skala ändert sich nichts: wer den Regler bewegt,
    -- merkt jede Raste alle sieben Stücke in derselben Reihenfolge vor.
    if offen[schluessel] ~= nil then
        for i = #folge, 1, -1 do
            if folge[i] == schluessel then
                table.remove(folge, i)
                break
            end
        end
    end
    folge[#folge + 1] = schluessel
    offen[schluessel] = fn
    return false
end

-- Eine Vormerkung zurücknehmen (0.168.6): wer im Kampf erst A und dann
-- wieder das Alte verlangt, will nach dem Kampf NICHTS. Rückgabe: ob
-- etwas vorgemerkt war.
function Kampf.Verwerfen(schluessel)
    if offen[schluessel] == nil then return false end
    offen[schluessel] = nil
    for i = #folge, 1, -1 do
        if folge[i] == schluessel then
            table.remove(folge, i)
            break
        end
    end
    return true
end

-- EIN STUECK, DAS WERFEN DARF, OHNE DIE ANDEREN MITZUREISSEN (0.168.6).
-- Der Fehler geht an den Fehlerhandler des Clients -- er steht also im
-- Fehlerspeicher wie jeder andere --, aber die Schleife läuft weiter.
-- Rückgabe: ob es ohne Wurf lief.
Kampf.geworfen = 0
function Kampf.Getrennt(fn, ...)
    local ok, wie = pcall(fn, ...)
    if ok then return true end
    Kampf.geworfen = Kampf.geworfen + 1
    if type(geterrorhandler) == "function" then
        local okH, h = pcall(geterrorhandler)
        if okH and type(h) == "function" then pcall(h, wie) end
    end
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
    -- JEDES FUER SICH (0.168.6, Revision Fund 2.5): die Liste ist an
    -- dieser Stelle schon geleert -- warf ein Stück, liefen alle
    -- folgenden nicht mehr und waren auch nicht mehr vorgemerkt
    -- (Knöpfe ohne Einheit, verlorener Profilwechsel).
    for i = 1, #nachzuholen do Kampf.Getrennt(nachzuholen[i]) end
    return true
end

local lauscher = CreateFrame("Frame")
lauscher:RegisterEvent("PLAYER_REGEN_ENABLED")
lauscher:SetScript("OnEvent", function() Kampf.Nachholen() end)
