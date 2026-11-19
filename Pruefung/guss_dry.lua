--[[
Trockenlauf 0.129.0: der Designer "wie aus einem Guss".

  1. Die Beschriftung eines Reglers sitzt auf der Mitte seiner Kopfzeile
     -- auf derselben Höhe wie die einer Liste oder eines Hakens
     daneben.
  2. Über einer Abschnittsüberschrift liegt Luft, außer ganz oben.
  3. Keine Quelle steht mit ihrem rohen Namen in der Liste "Inhalt".
  4. "Fester Text" heißt nur bei einem Text so.
  5. Die Auren haben auf "Anzeige" die Überschrift "Aussehen".
]]
local WURZEL = os.getenv("SANA") or ".."
local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")

local fehler = 0
local function melde(t) print("FEHLER: " .. t) fehler = fehler + 1 end
local function pruefe(t, ist, soll)
    if ist ~= soll then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
    end
end
local function wahr(t, ist) if not ist then melde(t) end end

local KARG = os.getenv("KARG") == "1"
local DATEIEN = Stube.Ladeliste(WURZEL, os.getenv("TOC") or "Sana.toc",
    "Module/Zustand.lua", "Module/Ressourcenbalken.lua")
local welt = {print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
              name = "Nolaf", klasse = "PRIEST", kraftTyp = 0,
              kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
              rolle = "HEALER", anfuehrer = true, bereit = "ready",
              stufe = 80, einstufung = "elite", marker = {["raid1"] = 3}}
local S, u = Stube.Laden(WURZEL, DATEIEN, welt)
for _, f in ipairs(welt.rahmen or {}) do
    for _, e in ipairs({"PLAYER_LOGIN", "PLAYER_ENTERING_WORLD"}) do
        if f._ereignisse and f._ereignisse[e] and f._skripte
            and f._skripte.OnEvent then
            pcall(f._skripte.OnEvent, f, e)
        end
    end
end
local V = S.kern.vorlage
local D = S.oberflaeche.designer
local F = S.oberflaeche.fenster
pruefe("0 Designer öffnet nicht", F.Oeffnen("designer"), true)
local ART = D.Vorlagenart()
local function Leeren()
    local liste = V.Indikatoren(ART)
    for i = #liste, 1, -1 do V.Entfernen(ART, liste[i].kennung) end
end
local function Y(w) return (select(5, w:GetPoint(1))) end
-- Mit Schlupf: P.Punkt rastet auf das Bildpunktgitter.
local function nahe(t, ist, soll)
    if type(ist) ~= "number" or math.abs(ist - soll) > 0.6 then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
    end
end

-------------------------------------------------
-- 1. Die Beschriftung des Reglers
-------------------------------------------------
Leeren()
local text = D.AusKatalog("Namenstext")
wahr("1 kein Namenstext", type(text) == "table")
do
    local r = D.ReiheMit("versatz")
    local marke = r and r.links and r.links.marke
    wahr("1 der Regler hat keine Beschriftung", type(marke) == "table")
    if type(marke) == "table" then
        local p = {marke:GetPoint(1)}
        pruefe("1 Ankerpunkt der Beschriftung", p[1], "LEFT")
        pruefe("1 Bezugspunkt der Beschriftung", p[3], "TOPLEFT")
        pruefe("1 Höhe der Beschriftung", p[5], -12)
        pruefe("1 F.REGLER_KOPFMITTE", F.REGLER_KOPFMITTE, 12)
    end
end

-------------------------------------------------
-- 2. Luft über den Abschnitten
-------------------------------------------------
do
    local inhalt, art = D.ReiheMit("inhalt"), D.ReiheMit("art")
    local wo, punkt = D.ReiheMit("wo"), D.ReiheMit("punkt")
    -- 0.157.2: nicht mehr bündig an der Oberkante, sondern um
    -- D.OBEN_LUFT darunter (gemeldet mit Bild: zu nah am Fensterrand).
    pruefe("2 die erste Überschrift hat nicht die Luft nach oben",
        Y(inhalt.links), -D.OBEN_LUFT)
    wahr("2 die Luft nach oben ist zu knapp", D.OBEN_LUFT >= 6)
    -- Art liegt 24 + 6 unter "Was wird gezeigt": dort ist KEINE Luft,
    -- die erste Überschrift ist kein Absatz.
    nahe("2 Art", Y(art.links), Y(inhalt.links) - 24 - 6)
    -- "Wo": Reihe (24) + Reihenluft (6) + Abschnittsluft.
    nahe("2 Wo", Y(wo.links), Y(art.links) - 24 - 6 - D.KOPF_LUFT)
    wahr("2 die Abschnittsluft ist null", D.KOPF_LUFT >= 8)
    -- und UNTER der Überschrift nur die gewöhnliche Luft
    nahe("2 Punkt", Y(punkt.links), Y(wo.links) - 20 - 6)
    local aus = D.ReiheMit("aussehen")
    wahr("2 Aussehen ist kein Abschnitt", aus.kopf == true)
    pruefe("2 Punkt gilt als Abschnitt", punkt.kopf, false)
    local n = 0
    for _, r in ipairs(D.reihen) do if r.kopf then n = n + 1 end end
    wahr("2 zu wenige Abschnitte (" .. n .. ")", n >= 10)
end

-------------------------------------------------
-- 3. und 4. Die Liste "Inhalt"
-------------------------------------------------
do
    local feld
    for _, f in ipairs(V.FELDER) do if f.name == "quelle" then feld = f end end
    wahr("3 zu wenige Quellen", feld and #feld.werte >= 20)
    for _, wert in ipairs(feld and feld.werte or {}) do
        local name = D.QUELLE_NAME[wert]
        wahr("3 die Quelle " .. wert .. " hat keinen Namen",
            type(name) == "string" and name ~= "" and name ~= wert)
    end
    local function Fest()
        for _, e in ipairs(D.QuellenTexte()) do
            if e.wert == "fest" then return e.text end
        end
        return nil
    end
    pruefe("4 bei einem Text", Fest(), "Fester Text")
    Leeren()
    local zier = D.AusKatalog("Zierrahmen")
    wahr("4 kein Zierrahmen", type(zier) == "table")
    if type(zier) == "table" then
        pruefe("4 der Zierrahmen ist kein Rahmen", zier.art, "rahmen")
        pruefe("4 bei einem Rahmen", Fest(), "Immer sichtbar")
    end
end

-------------------------------------------------
-- 5. Auren: "Aussehen" auf "Anzeige"
-------------------------------------------------
Leeren()
local buffs = D.AusKatalog("Buffs")
if type(buffs) == "table" then
    local aus, wo = D.ReiheMit("aussehen"), D.ReiheMit("wo")
    pruefe("5 Aussehen fehlt bei den Auren",
        aus.links:IsShown() and true or false, true)
    wahr("5 Aussehen steht nicht unter Wo", Y(aus.links) < Y(wo.links))
else
    print("   | karg: keine Auren, Abschnitt 5 entfällt")
end

print("---- guss_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
