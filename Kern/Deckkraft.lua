--[[
Deckkraft: die EINE Stelle, die über die Sichtbarkeit eines Knopfes
entscheidet.

Im Vorbild haben Reichweite, Ausblender und Todeszustand unabhängig
voneinander SetAlpha gerufen -- und sich gegenseitig überschrieben.
Hier meldet jede Quelle nur einen Wunsch an; wer den niedrigsten Wunsch
hat, gewinnt. Gesetzt wird genau hier, nirgends sonst.

  S.kern.deckkraft.Wunsch(knopf, "reichweite", 0.45)
  S.kern.deckkraft.Wunsch(knopf, "reichweite", nil)   -- Wunsch zurück

DURCHSCHEINEND, NICHT ABGEDUNKELT (0.30.0)
=====================================================================
0.29.0 hatte hier zwei Abblendarten: die Deckkraft und einen
"Schleier" -- eine schwarze Fläche über dem Knopf, deren Deckkraft
stieg, während der Knopf selbst voll sichtbar blieb. Gebaut war sie
gegen einen Farbbefund ("in großem Zielframe wird die Farbe Braun zu
gelb beim abblenden"). Sie ist WIEDER WEG, und das ist eine
Entscheidung des Nutzers: "eigentlich reicht es doch die Opazität
entsprechend zu verändern also ausser Reichweite wird durchscheinend".

DER EINFACHE WEG, nachgesehen statt ausgedacht
---------------------------------------------------------------------
Unitframe-Addons blenden den KNOPF SELBST: SetAlpha auf einen Zielwert
um 0,45, Übergang eine Viertelsekunde. Kein Schleier, keine Lage
darüber, kein Trick. Die Blende dahinter ist dort meist ein eigener
OnUpdate-Verwalter (so in ElvUI) -- Sana macht dasselbe Ergebnis über
Blizzards Animationssystem, was der sauberere Weg ist (siehe unten).

UND DIE GELBE FARBE BLEIBT -- das ist kein Versehen
---------------------------------------------------------------------
Durchscheinend heißt, dass sich die Knopffarbe mit dem Boden mischt:
was man sieht, ist ziel · Knopffarbe + (1-ziel) · Landschaft. Braun
über glühendem Boden ergibt gelb, über einem dunklen Torbogen bleibt es
braun -- derselbe Code, zwei Farben. Der Vorgänger hat das genauso; sein
bgAlpha steht auf 1 und seiner auf 0,9, aber das sind 11 Prozent und
erklärt nichts. Es ist, was Durchsichtigkeit TUT, und wer sie will,
nimmt es mit. Wer das nicht will, braucht eine Lage darüber -- und
genau die wollte der Nutzer nicht.

DIE ÜBERBLENDUNG (0.27.0)
=====================================================================
Gemeldet: "das umschalten bzw. ablenden erfolgt sehr hart ohne
Übergang". Die Schnittstelle dafür gab es seit der ersten Fassung
(D.Dauer) -- nur hat sie niemand gesetzt, und der Weg darunter war
eine Falle. Beides ist jetzt behoben.

WARUM NICHT UIFrameFadeIn / UIFrameFadeOut
---------------------------------------------------------------------
Bis 0.26.0 stand genau das hier. Es wäre im Spiel ein Fehler gewesen,
und zwar ein böser: UIFrameFade ruft

    frame:Show()

(Blizzard_SharedXMLBase/FrameUtil.lua:361, in beiden Quellbäumen
byteidentisch). Sanas Knöpfe sind GESCHÜTZT, und ihre Sichtbarkeit
gehört RegisterUnitWatch:

  * Ein Lua-Show auf einem geschützten Rahmen ist IM KAMPF VERBOTEN --
    ein Lua-Fehler mitten im Kampf, bei jedem Wechsel der Reichweite.
  * Und selbst außerhalb des Kampfes übergeht es den Zustandstreiber:
    ein Knopf ohne Einheit, der versteckt sein soll, würde sichtbar.

Ein Riegel davor (Show nur auf ungeschützten Rahmen) wäre eine
Blende, die auf geschützten Rahmen genau das NICHT tut, wofür der
Aufruf da ist. Sana braucht den Riegel nicht, weil es Show gar nicht
anfasst.

Die Zeile hat nie zugeschlagen, weil D.Dauer nie gesetzt wurde -- ein
Rückfall, den kein Lauf betritt, und genau die Sorte toter Code, die
Regel 13 wegnimmt.

WAS STATTDESSEN: DAS ANIMATIONSSYSTEM
---------------------------------------------------------------------
Belegt, in BEIDEN Quellbäumen byteidentisch (die vier Dateien
SimpleAnimatableObject-, SimpleAnimGroup-, SimpleAnim- und
SimpleAnimAlphaAPIDocumentation sind Byte für Byte dieselben), und --
das ist der Punkt -- in keiner davon steht ein einziges
IsProtectedFunction. Also auch im Kampf auf einem geschützten Knopf
erlaubt, und es rührt Show/Hide nicht an.

    gruppe = knopf:CreateAnimationGroup()      -- SecretArguments = "NotAllowed"
    anim   = gruppe:CreateAnimation("Alpha")
    anim:SetFromAlpha(jetzt)                   -- SecretArgumentsAddAspect = Alpha
    anim:SetToAlpha(ziel)
    anim:SetDuration(dauer)
    gruppe:SetToFinalAlpha(true)
    gruppe:Play()

SetToFinalAlpha(true) IST NICHT ZIERDE: ohne das springt der Rahmen
nach dem Lauf auf den Wert zurück, den er vorher hatte -- also genau
auf den, von dem weg geblendet wurde.

EINE GRUPPE JE KNOPF, und sie wird wiederverwendet. Je Wechsel eine
neue anzulegen hieße, an einem Knopf Hunderte Gruppen aufzuhäufen;
CreateAnimationGroup hat kein Gegenstück zum Abräumen.

DIE FALLE IM RÜCKGABEWEG
---------------------------------------------------------------------
SetFromAlpha und SetToAlpha tragen

    SecretArgumentsAddAspect = { Enum.SecretAspect.Alpha }

(SimpleAnimAlphaAPIDocumentation.lua:38 und :49, beide Bäume). Gibt
ihnen irgendwer einen geheimen Wert, ist GetAlpha auf diesem Rahmen
danach GEHEIM -- und hier wird GetAlpha gelesen, um zu wissen, wo die
Blende anfangen soll. Sana gibt nur gewöhnliche Zahlen hinein, aber
der Rahmen gehört nicht Sana allein. Darum geht das Lesen durch
W.Lesbar; ein roher "or 1" dahinter hätte geworfen. Dieselbe Marke
trägt SetAlphaFromBoolean, und dort ist es dieselbe Falle.

WIE LANGE
---------------------------------------------------------------------
Global, weil Deckkraft global ist: dieselbe Dauer gilt für jede Quelle,
die je einen Wunsch anmeldet (heute die Reichweite, morgen ein
Ausblender). D.Dauer(knopf, s) bleibt für den Knopf, der abweichen
soll -- 0 heißt "hart setzen".
]]
local _, S = ...
local D = {}
S.kern.deckkraft = D

local W = S.kern.werte

-- DIE LETZTE RETTUNG, und sie ist KEINE zweite Vorgabe. Die Vorgabe
-- steht in Kern/Speicher (["deckkraft"]["dauer"]); zwei Vorgaben für
-- dieselbe Zahl machen die Prüfung blind (Regel 11), und
-- Pruefung/deckkraft_dry.lua misst die echte darum gegen Sp.Laden auf
-- einer LEEREN Datenbank. Was hier steht, ist der Wert für "es gibt
-- gar keinen lesbaren Abschnitt" -- eine verdorbene SanaDB, ein Stand
-- ohne Kern/Speicher.
local RETTUNG = 0.25
D.RETTUNG = RETTUNG

-- Die Grenzen des Reglers, über einen ganzzahligen Nenner: geteilt
-- ergibt 5/20 bitgleich dasselbe Doppel wie das Literal 0,25.
local RASTER = 20
D.MIN = 0
D.MAX = 1
D.SCHRITT = 1 / RASTER
D.RASTER = RASTER

-------------------------------------------------
-- Die Einstellung
--
-- Kern/Deckkraft lädt VOR Kern/Speicher (TOC-Zeile 14 gegen 15).
-- Darum wird der Speicher erst beim LESEN gefragt und nicht beim
-- Laden gegriffen -- genau wie es Kern/Skala mit Kern/Verschieben
-- hält.
-------------------------------------------------
function D.GlobaleDauer()
    local Sp = S.kern.speicher
    if type(Sp) ~= "table" or type(Sp.Teil) ~= "function" then
        return RETTUNG
    end
    local t = W.Ruf(Sp.Teil, "deckkraft")
    local d = (type(t) == "table") and W.Zahl(t["dauer"]) or nil
    if type(d) ~= "number" or d < D.MIN or d > D.MAX then return RETTUNG end
    return d
end

function D.DauerStellen(sekunden)
    local Sp = S.kern.speicher
    if type(Sp) ~= "table" or type(Sp.Teil) ~= "function" then
        return D.GlobaleDauer()
    end
    local t = W.Ruf(Sp.Teil, "deckkraft")
    local d = W.Zahl(sekunden)
    if type(t) ~= "table" or type(d) ~= "number" then return D.GlobaleDauer() end
    -- Erst rasten, dann klemmen: umgekehrt kann das Runden wieder aus
    -- den Grenzen hinausführen.
    d = math.floor(d * RASTER + 0.5) / RASTER
    if d < D.MIN then d = D.MIN end
    if d > D.MAX then d = D.MAX end
    t["dauer"] = d
    return d
end

-- Die Dauer, die für DIESEN Knopf gilt. Ein Knopf, der hart schalten
-- soll, bekommt D.Dauer(knopf, 0).
local function DauerFuer(knopf)
    local d = knopf._deckkraftDauer
    if type(d) == "number" then return d end
    return D.GlobaleDauer()
end
D.DauerFuer = DauerFuer

-------------------------------------------------
-- Die Blende
-------------------------------------------------
local function Anhalten(knopf)
    local g = knopf._blendGruppe
    if type(g) == "table" and type(g.Stop) == "function" then
        W.Gelingt(g.Stop, g)
    end
end

local function Hart(knopf, ziel)
    Anhalten(knopf)
    W.Gelingt(knopf.SetAlpha, knopf, ziel)
end

-- Einmal je Knopf anlegen, danach wiederverwenden. Gibt nil, wenn
-- dieser Client den Apparat nicht ganz hat -- dann wird hart gesetzt.
-- Gefragt wird nach JEDER Methode, die unten gebraucht wird: ein
-- Client, der CreateAnimationGroup hat, aber kein SetToFinalAlpha,
-- würde sonst blenden und danach zurückspringen.
local function Blender(knopf)
    if knopf._blendAlpha ~= nil then return knopf._blendAlpha or nil end
    knopf._blendAlpha = false      -- einmal versucht, nicht wieder

    if type(knopf.CreateAnimationGroup) ~= "function" then return nil end
    local gruppe = W.Ruf(knopf.CreateAnimationGroup, knopf)
    if type(gruppe) ~= "table"
        or type(gruppe.CreateAnimation) ~= "function"
        or type(gruppe.Play) ~= "function"
        or type(gruppe.Stop) ~= "function"
        or type(gruppe.SetToFinalAlpha) ~= "function" then
        return nil
    end
    local anim = W.Ruf(gruppe.CreateAnimation, gruppe, "Alpha")
    if type(anim) ~= "table"
        or type(anim.SetFromAlpha) ~= "function"
        or type(anim.SetToAlpha) ~= "function"
        or type(anim.SetDuration) ~= "function" then
        return nil
    end

    -- OHNE DAS SPRINGT ER ZURÜCK. SimpleAnimGroupAPIDocumentation
    -- :349, beide Bäume: SetToFinalAlpha(bool).
    W.Gelingt(gruppe.SetToFinalAlpha, gruppe, true)

    knopf._blendGruppe = gruppe
    knopf._blendAlpha = anim
    return anim
end
D.Blender = Blender

-- WER MITGEHEN MUSS (0.159.1). Ein Kind des Knopfes folgt dessen
-- Deckkraft von selbst -- ein 3D-MODELL nicht: gemeldet, dass das
-- 3D-Portrait außer Reichweite voll deckend stehen bleibt. Es hat
-- seine eigene Deckkraft (SetModelAlpha) und muss sie gesagt bekommen.
-- Darum darf sich hier anmelden, wer bei jedem Stellen gerufen werden
-- will: fn(knopf, wert, dauer).
local hoerer = {}
function D.BeiFahren(fn)
    if type(fn) == "function" then hoerer[#hoerer + 1] = fn end
end
local function Melden(knopf, wert, dauer)
    for i = 1, #hoerer do pcall(hoerer[i], knopf, wert, dauer) end
end

local function Fahren(knopf, wert, dauer)
    if type(knopf) ~= "table" then return end
    Melden(knopf, wert, dauer)

    if type(dauer) ~= "number" or dauer <= 0 then
        Hart(knopf, wert)
        return
    end

    local anim = Blender(knopf)
    if not anim then
        Hart(knopf, wert)
        return
    end

    -- ERST ANHALTEN, DANN LESEN. Zwei Läufe auf demselben Rahmen
    -- überlagern sich, und der Startwert soll der sein, auf dem der
    -- Rahmen JETZT steht -- mitten in einer Blende ist das irgendwo
    -- zwischen alt und neu, und ein Sprung dorthin wäre genau das
    -- Harte, gegen das die Blende gebaut ist.
    Anhalten(knopf)

    -- DURCH W.Lesbar: SetFromAlpha/SetToAlpha tragen
    -- SecretArgumentsAddAspect = Alpha, und danach ist GetAlpha auf
    -- diesem Rahmen geheim. Ein roher "or 1" hätte geworfen.
    local jetzt = W.Ruf(knopf.GetAlpha, knopf)
    if not W.Lesbar(jetzt) or type(jetzt) ~= "number" then jetzt = 1 end

    if jetzt == wert then
        Hart(knopf, wert)
        return
    end

    W.Gelingt(anim.SetFromAlpha, anim, jetzt)
    W.Gelingt(anim.SetToAlpha, anim, wert)
    W.Gelingt(anim.SetDuration, anim, dauer)
    if not W.Gelingt(knopf._blendGruppe.Play, knopf._blendGruppe) then
        -- Wirft Play, bleibt der Rahmen sonst auf dem Startwert stehen.
        Hart(knopf, wert)
    end
end

-------------------------------------------------
-- DIE GRUNDDECKKRAFT (0.86.0)
--
-- Verlangt: "einen generellen Opacity-Regler für die Unitframegruppen".
-- EIN Wert für alle Unitframes von Sana: so durchscheinend stehen sie,
-- wenn sonst niemand etwas will.
--
-- MALGENOMMEN, NICHT MITGEBOTEN. Die Wünsche (Reichweite ...) gewinnen
-- untereinander über das Minimum; die Grunddeckkraft wird danach
-- DARAUFGERECHNET. Böte sie als weiterer Wunsch mit, verschwände bei
-- Grund 0,50 und Reichweite 0,45 der Unterschied "außer Reichweite" --
-- und der ist das, wofür die Anzeige da ist. So steht ein Unitframe
-- außerhalb auf 0,50 * 0,45.
--
-- Was _deckkraftZiel nennt, bleibt der WUNSCH (ohne Grund): Bericht
-- und Prüfungen lesen ihn so. Was wirklich gesetzt ist, steht in
-- _deckkraftGesetzt.
--
-- NICHT BIS NULL: ein unsichtbares Unitframe nimmt weiter Klicks an,
-- und ein Regler am Anschlag sähe aus wie ein Fehler.
-------------------------------------------------
D.GRUND_MIN = 4 / RASTER       -- 0,20
D.GRUND_MAX = 1
D.GRUND_SCHRITT = 1 / RASTER

function D.Grund()
    local Sp = S.kern.speicher
    if type(Sp) ~= "table" or type(Sp.Teil) ~= "function" then return 1 end
    local t = W.Ruf(Sp.Teil, "deckkraft")
    local g = (type(t) == "table") and W.Zahl(t["grund"]) or nil
    if type(g) ~= "number" or g < D.GRUND_MIN or g > D.GRUND_MAX then return 1 end
    return g
end

local function Stellen(knopf, hart)
    local w = knopf._deckkraft
    local ziel = 1
    if w then
        for _, wert in pairs(w) do
            if type(wert) == "number" and wert < ziel then ziel = wert end
        end
    end
    local gesetzt = ziel * D.Grund()

    if knopf._deckkraftGesetzt == gesetzt then return end
    knopf._deckkraftZiel = ziel
    knopf._deckkraftGesetzt = gesetzt

    Fahren(knopf, gesetzt, hart and 0 or DauerFuer(knopf))
end
D.Stellen = Stellen

-- Stellt die Grunddeckkraft und zieht ALLE Knöpfe nach -- hart: der
-- Regler wird gezogen, und eine Blende je Rastpunkt liefe dem Zeiger
-- hinterher. Gibt zurück, was gilt.
function D.GrundStellen(wert)
    local Sp = S.kern.speicher
    if type(Sp) ~= "table" or type(Sp.Teil) ~= "function" then return D.Grund() end
    local t = W.Ruf(Sp.Teil, "deckkraft")
    local g = W.Zahl(wert)
    if type(t) ~= "table" or type(g) ~= "number" then return D.Grund() end
    g = math.floor(g * RASTER + 0.5) / RASTER
    if g < D.GRUND_MIN then g = D.GRUND_MIN end
    if g > D.GRUND_MAX then g = D.GRUND_MAX end
    t["grund"] = g
    D.AlleStellen(true)
    return g
end

function D.AlleStellen(hart)
    local K = S.rahmen and S.rahmen.knopf
    for knopf in pairs((K and K.alle) or {}) do
        Stellen(knopf, hart)
    end
end

function D.Wunsch(knopf, quelle, wert)
    if not knopf then return end
    knopf._deckkraft = knopf._deckkraft or {}
    knopf._deckkraft[quelle] = wert
    Stellen(knopf)
end

-- Wie lange ein Wechsel dauern darf, NUR FÜR DIESEN KNOPF. nil heißt
-- "nimm die globale Einstellung", 0 heißt "hart setzen".
function D.Dauer(knopf, sekunden)
    knopf._deckkraftDauer = sekunden
end

-- Zurücksetzen heißt zurücksetzen: hart, und eine laufende Blende wird
-- angehalten. Ein Knopf, der gerade aus der Gruppe fliegt, soll nicht
-- noch eine Viertelsekunde nachblenden.
function D.Zuruecksetzen(knopf)
    knopf._deckkraft = nil
    knopf._deckkraftZiel = nil
    -- Auf die GRUNDDECKKRAFT, nicht auf 1: ein Knopf ohne Wünsche
    -- steht dort, wo alle stehen.
    local g = D.Grund()
    knopf._deckkraftGesetzt = g
    Hart(knopf, g)
    Melden(knopf, g, 0)
end

-------------------------------------------------
-- Bericht: /sana deckkraft
-------------------------------------------------
function D.Bericht()
    local z = {}
    z[#z + 1] = string.format("Übergang: %.2f s%s", D.GlobaleDauer(),
        D.GlobaleDauer() <= 0 and " (hart)" or "")
    z[#z + 1] = string.format("Grunddeckkraft: %.2f%s", D.Grund(),
        D.Grund() >= 1 and " (voll)" or "")
    z[#z + 1] = "Rettungswert: " .. RETTUNG .. " s, Grenzen "
        .. D.MIN .. " bis " .. D.MAX .. " s"

    local K = S.rahmen and S.rahmen.knopf
    local n, blend, gedaempft = 0, 0, 0
    for knopf in pairs((K and K.alle) or {}) do
        n = n + 1
        if knopf._blendAlpha then blend = blend + 1 end
        local ziel = knopf._deckkraftZiel
        if type(ziel) == "number" and ziel < 1 then gedaempft = gedaempft + 1 end
    end
    z[#z + 1] = string.format("Knöpfe: %d, davon mit Blende %d, gedämpft %d",
        n, blend, gedaempft)

    -- WELCHE QUELLEN GERADE EINEN WUNSCH HABEN. Wer "alles ist grau"
    -- meldet, soll hier lesen, WER das will -- Deckkraft ist die eine
    -- Stelle, die es weiß.
    local quellen = {}
    for knopf in pairs((K and K.alle) or {}) do
        for quelle, wert in pairs(knopf._deckkraft or {}) do
            if type(wert) == "number" then
                quellen[quelle] = (quellen[quelle] or 0) + 1
            end
        end
    end
    local liste = {}
    for quelle, anzahl in pairs(quellen) do
        liste[#liste + 1] = quelle .. " (" .. anzahl .. ")"
    end
    table.sort(liste)
    z[#z + 1] = "Wünsche: " .. (#liste > 0 and table.concat(liste, ", ")
        or "keine")
    return z
end

return D
