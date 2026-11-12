--[[
Pixel: Größen und Punkte auf ganze Bildpunkte gerundet.

Ohne das sehen 1-Pixel-Ränder auf manchen Auflösungen aus wie 1,3
Pixel, also verwaschen. PixelUtil bringt das Spiel selbst mit; der
Rückfall hier greift nur auf Clients ohne.

Zwei verschiedene Rundungen, und das ist wichtig:

  Runde        für Versätze. Das Vorzeichen bleibt, -60 bleibt
               negativ.
  RundeGroesse für Breiten und Höhen. Mindestens ein Bildpunkt,
               sonst verschwindet ein dünner Rand ganz.

Beides in eine Funktion zu stecken war ein Fehler: das Mindestmass
klemmte jeden negativen Versatz auf einen halben Bildpunkt nach oben.

DIE SKALA GEHOERT IN DIE RUNDUNG (seit 0.22.0)
==============================================
Eine Skala ungleich 1 ändert, WAS EIN BILDPUNKT IST: ein Rahmen mit
Skala 1,7 stellt eine Rahmeneinheit mit 1,7 mal so vielen Bildpunkten
dar. Eine Rundung, die davon nichts weiß, rastet auf ein Gitter, das
es auf dem Schirm nicht gibt -- und genau das taten Runde und
RundeGroesse bis 0.21.0.

Blizzard macht es selbst vor, und zwar genau so:
PixelUtil.GetNearestPixelSize(uiUnitSize, layoutScale, minPixels)
rechnet Round((uiUnitSize * layoutScale) / f) * f / layoutScale
(Blizzard_SharedXML/PixelUtil.lua:8-27, in beiden Quellbäumen
zeichengleich), und PixelUtil.SetWidth/SetHeight/SetPoint geben als
layoutScale IMMER region:GetEffectiveScale() mit (:38-61).

Darum nehmen Runde und RundeGroesse jetzt eine Skala, und die
Rückfallwege unten geben dieselbe Zahl mit, die PixelUtil mitgeben
würde. Mit Skala 1 rechnen beide Zeile für Zeile wie vorher -- der
ganze Trockenlaufbestand von 0.21.0 vergleicht weiter gegen die
gleichen Werte.
]]
local _, S = ...
local P = {}
S.kern.pixel = P

-- 768 Rahmeneinheiten sind die Höhe des Schirms bei Skala 1. Der
-- Quotient ist also "wie viele Rahmeneinheiten ist ein Bildpunkt" --
-- und damit zugleich die Skala, bei der eine Einheit genau ein
-- Bildpunkt ist. Kern/Skala.lua rechnet seinen Vorschlag daraus; die
-- Zahl steht deshalb hier und nur hier.
--
-- GetPhysicalScreenSize GIBT ES (ScreenDocumentation.lua:19 in beiden
-- Quellbäumen, zwei Rückgaben, beide Nilable = false). Gerufen wird
-- trotzdem durch pcall: bis 0.21.0 stand hier ein roher Aufruf, und
-- auf einem Client ohne die Funktion wäre das ein "attempt to call a
-- nil value" in der vierten geladenen Datei -- also ein Addon, das
-- gar nicht erst startet. Dieselbe Sorgfalt wie bei GetMinimapShape,
-- das es wirklich nicht gibt.
local function Faktor()
    -- pcall gibt (ok, sizeX, sizeY) -- die Höhe ist der DRITTE Wert.
    --
    -- DURCH pcall UND NICHT DURCH Kann.schirmmass: hier stand erst
    -- beides, und eine eigene Gegenprobe (M19 der Runde) hat die
    -- Abfrage als UNBELEGT entlarvt -- pcall(nil) gibt in Lua 5.1
    -- schon false zurück ("attempt to call a nil value"), die Frage
    -- davor konnte also nichts mehr retten. Eine Zeile, die auf 0
    -- gesetzt grün bleibt, gehört weg.
    --
    -- Kann.schirmmass bleibt und ist nicht dasselbe: es ist die
    -- Antwort auf "kann dieser Client das?" für den Bericht
    -- (/sana kann, /sana skala), nicht ein Riegel vor diesem Aufruf.
    local ok, _, hoehe = pcall(GetPhysicalScreenSize)
    if not ok or type(hoehe) ~= "number" or hoehe <= 0 then return 1 end
    return 768 / hoehe
end
P.Faktor = Faktor

-- Eine brauchbare Skala, komme was wolle. Kein Wahrheitstest auf
-- einen Wert, der geheim sein darf: GetScale und GetEffectiveScale
-- tragen SecretReturnsForAspect = { Enum.SecretAspect.Scale }
-- (SimpleFrameAPIDocumentation.lua:620-632 und :381-393) -- geheim
-- werden sie erst, wenn jemand SetScale einen Geheimwert gibt, und
-- das tut Sana nicht. Gelesen wird trotzdem durch die Werte-Schale.
local function Skala(rahmen)
    if type(rahmen) ~= "table" or type(rahmen.GetEffectiveScale) ~= "function" then
        return 1
    end
    local W = S.kern.werte
    local s = W and W.Zahl(W.Ruf(rahmen.GetEffectiveScale, rahmen))
    if type(s) ~= "number" or s <= 0 then return 1 end
    return s
end
P.Skala = Skala

-- Das Gitter: wie viele RAHMENEINHEITEN ein Bildpunkt ist, wenn der
-- Rahmen die Skala skala trägt. skala ist freiwillig; ohne sie wird
-- mit 1 gerechnet, also genau wie bis 0.21.0.
local function Gitter(skala)
    if type(skala) ~= "number" or skala <= 0 then skala = 1 end
    return Faktor() / skala
end

function P.Runde(n, skala)
    if type(n) ~= "number" then return 0 end
    local g = Gitter(skala)
    return math.floor(n / g + 0.5) * g
end

function P.RundeGroesse(n, skala)
    if type(n) ~= "number" then return 0 end
    local g = Gitter(skala)
    return math.max(g, math.floor(n / g + 0.5) * g)
end

function P.Groesse(rahmen, breite, hoehe)
    if PixelUtil and PixelUtil.SetSize then
        PixelUtil.SetSize(rahmen, breite, hoehe)
    else
        local s = Skala(rahmen)
        rahmen:SetSize(P.RundeGroesse(breite, s), P.RundeGroesse(hoehe, s))
    end
end

function P.Punkt(rahmen, punkt, bezug, bezugPunkt, x, y)
    if PixelUtil and PixelUtil.SetPoint then
        PixelUtil.SetPoint(rahmen, punkt, bezug, bezugPunkt, x or 0, y or 0)
    else
        local s = Skala(rahmen)
        rahmen:SetPoint(punkt, bezug, bezugPunkt,
            P.Runde(x or 0, s), P.Runde(y or 0, s))
    end
end

function P.Breite(rahmen, breite)
    if PixelUtil and PixelUtil.SetWidth then
        PixelUtil.SetWidth(rahmen, breite)
    else
        rahmen:SetWidth(P.RundeGroesse(breite, Skala(rahmen)))
    end
end

function P.Hoehe(rahmen, hoehe)
    if PixelUtil and PixelUtil.SetHeight then
        PixelUtil.SetHeight(rahmen, hoehe)
    else
        rahmen:SetHeight(P.RundeGroesse(hoehe, Skala(rahmen)))
    end
end
