--[==[
Trockenlauf 0.168.6: der Kampfblock der Revision von 0.168.1.

  1. Die Folge des Nachholens: wer im Kampf dazukommt, hat nach dem
     Kampf die Größe der Vorlage, und der Halter ist für alle bemessen.
  2. Kampf.Aufschieben rückt eine wiederholte Vormerkung ans Ende;
     Kampf.Verwerfen nimmt eine zurück.
  3. Kampf.Nachholen: ein Stück, das wirft, reißt die anderen nicht
     mit -- und der Wurf geht an den Fehlerhandler.
  4. Eine Modulschleife ebenso.
  5. Die Skala: mehrere Rasten im Kampf laufen auf.
  6. Ein Zug, der in den Kampf hineinreicht, endet bei Kampfbeginn --
     am Halter (der Bufftracker: bufftracker_dry 7b).
  7. Blizzards Rahmen: an und wieder aus im Kampf merkt nichts vor.
]==]
local WURZEL = os.getenv("SANA") or ".."
local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")
local TOC = os.getenv("TOC") or "Sana.toc"
local KARG = os.getenv("KARG") == "1"
local fehler = 0
local function melde(t) print("FEHLER: " .. t) fehler = fehler + 1 end
local function pruefe(t, ist, soll)
    if ist ~= soll then melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll)) end
end
local function wahr(t, ist) if not ist then melde(t) end end
local function nah(t, ist, soll)
    if type(ist) ~= "number" or math.abs(ist - soll) > 0.6 then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet etwa " .. tostring(soll))
    end
end

local welt = {
    print = function() end, gruppe = 3, leben = 70, lebenMax = 100, kraft = 40,
    name = "Nolaf", reich = "Thrall", klasse = "PRIEST", kraftTyp = 0,
    kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
    verbunden = true, rolle = "HEALER", zauberBekannt = {}, zauberImBuch = {},
}
local S, u = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)
local function Feuern(e, ...)
    local liste = {}
    for i, f in ipairs(welt.rahmen or {}) do liste[i] = f end
    for _, f in ipairs(liste) do
        if f._ereignisse and f._ereignisse[e] and f._skripte and f._skripte.OnEvent then
            local ok, wie = pcall(f._skripte.OnEvent, f, e, ...)
            if not ok then melde(e .. " wirft: " .. tostring(wie)) end
        end
    end
end
local function Sauber(was)
    for _, v in ipairs(Stube.verboten) do melde(was .. ": VERBOTEN " .. v) end
    Stube.verboten = {}
end
Feuern("ADDON_LOADED", "Sana")
Feuern("PLAYER_LOGIN")
Feuern("PLAYER_ENTERING_WORLD", true, false)
Feuern("GROUP_ROSTER_UPDATE")
local Kampf, G, K, V, Sk = S.kern.kampf, S.rahmen.gruppe, S.rahmen.knopf,
    S.kern.verschieben, S.kern.skala
Kampf.Nachholen()
Sauber("Anmelden")

-------------------------------------------------
-- 1. Wer im Kampf dazukommt
-------------------------------------------------
do
    local vorlage = S.kern.vorlage.Holen("gruppe")
    local vb, vh = vorlage.breite, vorlage.hoehe
    vorlage.breite, vorlage.hoehe = 150, 60
    G.Aufbauen()
    Kampf.Nachholen()
    pruefe("1 drei Knöpfe vor dem Kampf", G.Belegte(), 3)
    local b0, h0 = G.knoepfe[1]:GetWidth(), G.knoepfe[1]:GetHeight()
    local halterVorher = G.Halter():GetHeight()

    welt.kampf = true
    Feuern("PLAYER_REGEN_DISABLED")
    Feuern("GROUP_ROSTER_UPDATE")      -- im Kampf, nichts Neues: merkt das Auslegen vor
    welt.gruppe = 5
    Feuern("GROUP_ROSTER_UPDATE")      -- zwei kommen dazu
    Sauber("1 im Kampf")
    -- Das Auslegen steht HINTER der Größenarbeit der neuen Knöpfe.
    local ort = {}
    for i, s in ipairs(Kampf.folge) do ort[s] = i end
    wahr("1 INSTRUMENT: das Auslegen ist nicht vorgemerkt", ort["gruppe:auslegen"] ~= nil)
    for s, i in pairs(ort) do
        if s:find("^knopf:groesse:") then
            wahr("1 " .. s .. " steht hinter dem Auslegen", i < (ort["gruppe:auslegen"] or 0))
        end
    end
    welt.kampf = false
    Feuern("PLAYER_REGEN_ENABLED")
    Kampf.Nachholen()
    Sauber("1 nach dem Kampf")
    pruefe("1 fünf Knöpfe nach dem Kampf", G.Belegte(), 5)
    for i = 1, 5 do
        local k = G.knoepfe[i]
        nah("1 Knopf " .. i .. " Breite", k and k:GetWidth(), b0)
        nah("1 Knopf " .. i .. " Höhe", k and k:GetHeight(), h0)
    end
    wahr("1 der Halter ist nicht gewachsen (" .. tostring(halterVorher) .. " -> "
        .. tostring(G.Halter():GetHeight()) .. ")",
        G.Halter():GetHeight() > halterVorher + h0)
    vorlage.breite, vorlage.hoehe = vb, vh
    welt.gruppe = 5
    G.Aufbauen()
    Kampf.Nachholen()
end

-------------------------------------------------
-- 2. Aufschieben rückt ans Ende, Verwerfen nimmt zurück
-------------------------------------------------
do
    welt.kampf = true
    local spur = {}
    Kampf.Aufschieben("probe:a", function() spur[#spur + 1] = "a1" end)
    Kampf.Aufschieben("probe:b", function() spur[#spur + 1] = "b" end)
    Kampf.Aufschieben("probe:a", function() spur[#spur + 1] = "a2" end)
    Kampf.Aufschieben("probe:c", function() spur[#spur + 1] = "c" end)
    pruefe("2 Verwerfen meldet", Kampf.Verwerfen("probe:c"), true)
    pruefe("2 Verwerfen ohne Vormerkung", Kampf.Verwerfen("probe:gibtsnicht"), false)
    pruefe("2 c ist nicht mehr offen", Kampf.offen["probe:c"], nil)
    local n = 0
    for _, s in ipairs(Kampf.folge) do if s == "probe:a" then n = n + 1 end end
    pruefe("2 ein Schlüssel steht einmal in der Folge", n, 1)
    welt.kampf = false
    Kampf.Nachholen()
    pruefe("2 die Folge der letzten Aufrufe", table.concat(spur, ","), "b,a2")
    -- Außerhalb des Kampfes läuft es sofort, und nichts bleibt liegen.
    local lief = false
    pruefe("2 außerhalb sofort", Kampf.Aufschieben("probe:d", function() lief = true end), true)
    pruefe("2 außerhalb gelaufen", lief, true)
    pruefe("2 nichts offen", next(Kampf.offen), nil)
    pruefe("2 Folge leer", #Kampf.folge, 0)
end

-------------------------------------------------
-- 3. Ein Wurf beim Nachholen
-------------------------------------------------
do
    welt.kampf = true
    local spur = {}
    Kampf.Aufschieben("probe:1", function() spur[#spur + 1] = 1 end)
    Kampf.Aufschieben("probe:2", function() error("Probewurf") end)
    Kampf.Aufschieben("probe:3", function() spur[#spur + 1] = 3 end)
    welt.kampf = false
    Stube.wurfErwartet = true
    Stube.gemeldet = {}
    local vorher = Kampf.geworfen
    local ok = pcall(Kampf.Nachholen)
    Stube.wurfErwartet = nil
    pruefe("3 Nachholen wirft selbst", ok, true)
    pruefe("3 das Stück vor dem Wurf", spur[1], 1)
    pruefe("3 das Stück NACH dem Wurf", spur[2], 3)
    pruefe("3 gezählt", Kampf.geworfen, vorher + 1)
    pruefe("3 an den Fehlerhandler", #Stube.gemeldet, 1)
    wahr("3 der Fehlerhandler bekam die Meldung nicht: " .. tostring(Stube.gemeldet[1]),
        tostring(Stube.gemeldet[1]):find("Probewurf", 1, true))
    pruefe("3 nichts offen", next(Kampf.offen), nil)
    -- Getrennt reicht Argumente durch und meldet den Ausgang.
    local bekam
    pruefe("3 Getrennt ohne Wurf", Kampf.Getrennt(function(a, b) bekam = a .. b end, "x", "y"), true)
    pruefe("3 Getrennt reicht durch", bekam, "xy")
end

-------------------------------------------------
-- 4. Eine Modulschleife
-------------------------------------------------
do
    local danach = 0
    K.ModulAnmelden("probeWirft", nil, function() error("Modulwurf") end)
    K.ModulAnmelden("probeDanach", nil, function() danach = danach + 1 end)
    Stube.wurfErwartet = true
    Stube.gemeldet = {}
    local ok = pcall(K.Auffrischen, G.knoepfe[1])
    Stube.wurfErwartet = nil
    pruefe("4 das Auffrischen wirft selbst", ok, true)
    wahr("4 das Modul NACH dem werfenden lief nicht", danach >= 1)
    wahr("4 nichts an den Fehlerhandler", #Stube.gemeldet >= 1)
    -- Die Probe wieder entschärfen: die Module bleiben angemeldet.
    for _, m in ipairs(K.module or {}) do
        if m.name == "probeWirft" or m.name == "probeDanach" then m.auffrischen = nil end
    end
end

-------------------------------------------------
-- 5. Die Skala
-------------------------------------------------
do
    local h = G.Halter()
    h:ClearAllPoints()
    h:SetPoint("CENTER", u.UIParent, "CENTER", 300, 150)
    V.LageMerken(h)
    local function Stand()
        local _, _, _, x, y = h:GetPoint(1)
        local e
        for _, g in ipairs(V.griffe) do if g.ziel == h then e = g.speicher end end
        local pos = e and e.position or {}
        return x, y, pos[3], pos[4]
    end
    local alt = Sk.Wert and Sk.Wert() or 1
    welt.kampf = true
    Sk.Stellen(1.2)
    Sk.Stellen(1.5)
    Sauber("5 Skala im Kampf")
    welt.kampf = false
    Kampf.Nachholen()
    Sauber("5 Skala nach dem Kampf")
    local x, y, sx, sy = Stand()
    nah("5 Skala gesetzt", h:GetScale(), 1.5)
    wahr("5 INSTRUMENT: keine gespeicherte Lage", type(sx) == "number" and type(sy) == "number")
    if type(sx) == "number" then
        nah("5 lebend x = gespeichert x", x, sx)
        nah("5 lebend y = gespeichert y", y, sy)
        nah("5 x ist umgerechnet", sx, 200)
    end
    pruefe("5 kein Faktor bleibt liegen", next(Sk.faktorOffen), nil)
    -- zurück
    Sk.Stellen(alt or 1)
    Kampf.Nachholen()
end

-------------------------------------------------
-- 6. Ein Zug, der in den Kampf hineinreicht
-------------------------------------------------
do
    wahr("6 INSTRUMENT: keine Griffe", type(V.griffe) == "table" and #V.griffe > 0)
    local e = V.griffe[1]
    local griff, ziel = e.griff, e.ziel
    local gestoppt = 0
    local roh = ziel.StopMovingOrSizing
    rawset(ziel, "StopMovingOrSizing", function(s, ...) gestoppt = gestoppt + 1 return roh(s, ...) end)
    griff._skripte.OnDragStart(griff)
    pruefe("6 der Zug läuft", V.Zieht(), true)
    -- Der Kampf beginnt bei gehaltener Maustaste.
    welt.kampf = true
    Feuern("PLAYER_REGEN_DISABLED")
    pruefe("6 bei Kampfbeginn beendet", gestoppt, 1)
    pruefe("6 kein Zug mehr", V.Zieht(), false)
    pruefe("6 der Merker ist weg", griff.sanaZieht, nil)
    Sauber("6 Kampfbeginn")
    -- Das Loslassen im Kampf tut nichts mehr.
    local ok, wie = pcall(griff._skripte.OnDragStop, griff)
    wahr("6 das Loslassen im Kampf wirft: " .. tostring(wie), ok)
    pruefe("6 im Kampf nicht noch einmal gestoppt", gestoppt, 1)
    Sauber("6 Loslassen im Kampf")
    -- Im Kampf beginnt kein neuer.
    griff._skripte.OnDragStart(griff)
    pruefe("6 im Kampf beginnt kein Zug", V.Zieht(), false)
    welt.kampf = false
    -- Ein gewöhnlicher Zug geht weiter wie immer.
    griff._skripte.OnDragStart(griff)
    griff._skripte.OnDragStop(griff)
    pruefe("6 gewöhnlicher Zug gestoppt", gestoppt, 2)
    pruefe("6 danach kein Zug", V.Zieht(), false)
    rawset(ziel, "StopMovingOrSizing", nil)
end
-- Der Bufftracker: bufftracker_dry, Abschnitt 7b -- dort steht ein Fenster.

-------------------------------------------------
-- 7. Blizzards Rahmen: an und wieder aus im Kampf
-------------------------------------------------
do
    local E = S.rahmen.charakter
    local f = u.CreateFrame("Frame", "ProbeBlizz")
    u._G["ProbeBlizz"] = f
    u.ProbeBlizz = f
    local schluessel = "charakter:blizz:ProbeBlizz"
    welt.kampf = true
    pruefe("7 im Kampf vorgemerkt, nicht getan", E.BlizzSchalten("ProbeBlizz", true), false)
    wahr("7 INSTRUMENT: nichts vorgemerkt", Kampf.offen[schluessel] ~= nil)
    -- ... und wieder zurück: der Zustand stimmt schon, die Vormerkung gilt nicht mehr.
    pruefe("7 zurückgenommen", E.BlizzSchalten("ProbeBlizz", false), true)
    pruefe("7 nach dem Zurücknehmen ist noch etwas vorgemerkt", Kampf.offen[schluessel], nil)
    Sauber("7 Blizzard-Rahmen")
    welt.kampf = false
    Kampf.Nachholen()
    pruefe("7 der Rahmen ist nach dem Kampf versteckt", f:IsShown(), true)
end

print("---- kampfblock_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " FEHLER")))
os.exit(fehler > 0 and 1 or 0)
