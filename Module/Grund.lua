--[[
Der Eckradius eines Knopfes -- und damit der Besitzer seiner Maske.

DER NAME "GRUND" IST EIN REST, und er bleibt ausdrücklich stehen. Bis
zu diesem Rückbau hat dieses Modul wirklich einen Grund gemalt:
Hintergrundfläche, 1-Pixel-Rand und Schlagschatten. Das ist weg -- der
Hintergrund ist ein Indikator geworden (Art "kasten", Katalogeintrag
"Hintergrund" im Designer), und Rand und Schatten sind Einstellungen
dieses Eintrags.

UMBENANNT WIRD SIE TROTZDEM NICHT: das würde S.module.grund, die Zeile
in beiden TOC, den Befehl /sana rund und die Trockenläufe anfassen, und
das alles für ein Wort. Was die Datei HEUTE tut, steht in diesem Kopf;
der Dateiname sagt nur, wo sie herkommt.

WAS GEBLIEBEN IST, ist genau eine Zahl: der Eckradius des KNOPFES. Er
ist keine Eigenschaft eines Indikators, sondern die Form des Knopfes
selbst -- die Maske, die Lebensbalken, Auren und jede andere Fülltextur
an den vier Ecken beschneidet, gilt für alle zugleich. Sie in einen
Eintrag zu legen hieße, dass zwei Einträge sich über die Form des
Knopfes streiten könnten.

Eigenes Modul und nicht in Rahmen/Knopf.lua, damit der Knopf schmal
bleibt und nichts über das Aussehen weiß -- dieselbe Trennung wie beim
Namen.

Es muss VOR allen Modulen stehen, die sich an die Maske anhängen
(Module/Lebensbalken.lua, Module/Ressourcenbalken.lua, die Indikatoren):
siehe MaskeStellen weiter unten. Darum die erste Zeile im Modulblock
beider TOC.
]]
local _, S = ...
local M = {}
S.module.grund = M

local K = S.rahmen.knopf
local W = S.kern.werte
local Sp = S.kern.speicher

local VORGABE = {
    radius = 4,
}

-- Je Rahmen, seit 0.7.1. Der Knopf kennt seinen Rahmen; ohne Angabe
-- fällt Sp.Rahmenteil auf den Gruppenrahmen zurück, und das ist der
-- Weg für den Bericht.
local function Einstellung(rahmen)
    local t = Sp.Rahmenteil(rahmen, "aussehen")
    if type(t) ~= "table" then return VORGABE end
    Sp.Auffuellen(t, VORGABE)
    return t
end
M.Einstellung = Einstellung

-- DER BESITZER DES MASKENRADIUS (0.54.0)
--
-- Bis 0.53.0 war das Module/Lebensbalken: es rief A.Maske mit dem
-- Radius, alle anderen hingen sich nur an (A.Maske ohne Radius).
-- Seit der Lebensbalken ein INDIKATOR ist, kann er fehlen -- und dann
-- hätte die Maske keinen Besitzer mehr. Wer sich als erster anhängt,
-- bekäme sie mit dem Rückfallradius 4, und der Regler "Eckradius"
-- würde scheinbar nicht mehr wirken. Genau das war der Fehler in
-- 0.9.2 (Begründung in Kern/Aussehen.lua bei A.Maske).
--
-- DIESES MODUL IST DER RICHTIGE BESITZER: es läuft auf JEDEM Knopf,
-- und es lädt in der TOC vor allen, die sich anhängen. "EINE Maske je
-- Knopf heißt auch EIN Radius" -- und der eine, der ihn setzt, ist
-- der, den es immer gibt. Seit der Grund nichts mehr malt, ist das
-- der ganze Zweck dieses Moduls.
--
-- Die Maske entsteht hier auch dann, wenn sich niemand anhängt. Das
-- kostet eine Maskentextur je Knopf und ist der Preis dafür, dass der
-- Radius einen Besitzer hat.
local function MaskeStellen(knopf, e)
    local A = S.kern.aussehen
    if not A or type(A.Maske) ~= "function" then return end
    if not knopf.flaeche then return end
    local maske = A.Maske(knopf.flaeche, W.Zahl(e and e.radius) or VORGABE.radius)
    if maske then knopf.teile.grundMaske = maske end
end

-- KEINE KAMPFAUFSCHIEBUNG MEHR, und S.kern.kampf ist damit aus dieser
-- Datei verschwunden. Gebraucht hat sie nur der Rundrahmen: er war ein
-- KIND des geschützten Knopfes, und ein Kind erbt dessen Schutz --
-- SetAllPoints darauf ist im Kampf gesperrt. Die Maske brauchte sie
-- nie: eine Maskentextur ist kein Rahmen und erbt keinen Schutz
-- (dieselbe Begründung steht in Module/Lebensbalken bei GlanzStellen),
-- und genau darum stand MaskeStellen schon vorher VOR der
-- Aufschiebung. Jetzt ist nur noch das übrig, was ohnehin sofort lief.
local function Anlegen(knopf)
    MaskeStellen(knopf, Einstellung(knopf.rahmen))
end

-- Dasselbe wie Anlegen, und das steht hier nur einmal: eine Maske, die
-- es schon gibt, stellt A.Maske nach -- "neu" und "nachstellen" sind
-- für dieses Modul derselbe Vorgang.
local function Auffrischen(knopf, charakter, was)
    if was ~= nil and was ~= "aussehen" and was ~= "groesse" then return end
    Anlegen(knopf)
end

K.ModulAnmelden("grund", Anlegen, Auffrischen)

function M.Bericht(rahmen)
    local e = Einstellung(rahmen)
    local mit = 0
    for knopf in pairs(K.alle) do
        if knopf.teile.grundMaske then mit = mit + 1 end
    end
    local A = S.kern.aussehen
    return {
        "Rahmen: " .. tostring(rahmen or Sp.RAHMEN_VORGABE),
        "Radius: " .. tostring(e.radius),
        "Knöpfe mit Maske: " .. mit,
        "runde Ecken möglich: " .. tostring(
            A and A.KannRunden and A.KannRunden() or false),
        "Hintergrund, Rand und Schatten sind ein Indikator geworden"
            .. " -- im Designer über den Katalog anlegen.",
    }
end
