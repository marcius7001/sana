--[==[
Trockenlauf 0.119.0: die Seite "Allgemein" mit sechs Laschen.

  1. Die Leiste hat acht Seiten; keine der sechs alten steht noch
     darin, "allgemein" steht vorn.
  2. Sechs Laschen in der verlangten Folge, mit kurzen Namen.
  3. Jede baut ohne Fehler und hat Bausteine.
  4. F.Oeffnen mit dem ALTEN Schlüssel öffnet die Seite und wählt die
     Lasche; ein unbekannter Schlüssel bleibt falsch.
  5. Die Befehle finden sie, deutsch und englisch.
  6. Auffrischen einer Modullasche trifft etwas.
  7. Die Info-Symbole einer Lasche fragen nach "seite.lasche".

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

local welt = {print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
    name = "Nolaf", reich = "Thrall", klasse = "PRIEST", kraftTyp = 0,
    kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
    verbunden = true, rolle = "HEALER"}
local S, u = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)
for _, e in ipairs({"PLAYER_LOGIN", "PLAYER_ENTERING_WORLD"}) do
    for _, f in ipairs(welt.rahmen or {}) do
        if f._ereignisse and f._ereignisse[e] and f._skripte and f._skripte.OnEvent then
            pcall(f._skripte.OnEvent, f, e)
        end
    end
end
local F, MS = S.oberflaeche.fenster, S.oberflaeche.modulseiten
local SECHS = {"gruppe", "schlachtzug", "gruppentanks", "gruppenbegleiter",
    "eigen", "bufftracker", "reichweite"}  -- sieben seit 0.130.0
local NAMEN = {"Gruppe", "Schlachtzug", "Tanks", "Begleiter", "Eigene Fenster", "Bufftracker", "Reichweite"}

-------------------------------------------------
-- 1.
-------------------------------------------------
do
    local seiten = F.Seiten()
    pruefe("1 Zahl der Seiten", #seiten, 9)  -- 9 seit 0.120.0: "start"
    local erste = seiten[1]
    pruefe("1 Allgemein steht nicht vorn",
        type(erste) == "table" and erste.schluessel or erste, "allgemein")
    for _, k in ipairs(SECHS) do
        pruefe("1 " .. k .. " ist noch eine Seite", F.seiten[k], nil)
        pruefe("1 " .. k .. " gehört nicht zu allgemein", F.LascheVon(k), "allgemein")
    end
    pruefe("1 Titel", F.seiten["allgemein"] and F.seiten["allgemein"].titel, "Allgemein")
end

-------------------------------------------------
-- 2. und 3.
-------------------------------------------------
pruefe("2 Allgemein öffnet", F.Oeffnen("allgemein"), true)
do
    local liste = F.Laschenliste("allgemein")
    pruefe("2 Zahl der Laschen", #liste, 8)  -- acht seit 0.154.0: "Aktionsliste"
    for i, k in ipairs(SECHS) do
        pruefe("2 Lasche " .. i, liste[i] and liste[i].schluessel, k)
        pruefe("2 Name " .. i, liste[i] and liste[i].text, NAMEN[i])
    end
    pruefe("2 die erste ist gewählt", F.LascheJetzt("allgemein"), "gruppe")
    local kaputt = {}
    for k, v in pairs(F.laschenFehler or {}) do kaputt[#kaputt + 1] = k .. ": " .. v end
    pruefe("3 Laschen mit Fehler: " .. table.concat(kaputt, " | "), #kaputt, 0)
    for _, k in ipairs(SECHS) do
        local fach = F.LascheInhalt("allgemein", k)
        wahr("3 " .. k .. " hat kein Fach", type(fach) == "table")
        wahr("3 " .. k .. " ist leer",
            type(fach) == "table" and #(fach._sanaBausteine or {}) >= 2)
        local t = F.Teil(k)
        wahr("3 F.Teil(" .. k .. ")", t and t.gebaut and t.inhalt == fach)
    end
end

-------------------------------------------------
-- 4.
-------------------------------------------------
for _, k in ipairs(SECHS) do
    F.Oeffnen("profile")
    pruefe("4 Oeffnen(" .. k .. ")", F.Oeffnen(k), true)
    pruefe("4 Seite nach " .. k, F.Jetzt(), "allgemein")
    pruefe("4 Lasche nach " .. k, F.LascheJetzt("allgemein"), k)
    pruefe("4 IstOffen(" .. k .. ")", F.IstOffen(k), true)
    -- Sichtbar ist GENAU dieses Fach.
    local faecher = F.seiten["allgemein"].inhalt._sanaLaschenFaecher
    local sichtbar = 0
    for name, fach in pairs(faecher or {}) do
        if fach.halter:IsShown() then
            sichtbar = sichtbar + 1
            pruefe("4 sichtbar nach " .. k, name, k)
        end
    end
    pruefe("4 genau ein Fach sichtbar nach " .. k, sichtbar, 1)
end
pruefe("4 unbekannter Schlüssel", F.Oeffnen("gibtesnicht"), false)
pruefe("4 IstOffen für eine andere Lasche", F.IstOffen("gruppe"), false)
-- "klick" ist eine SEITE und zugleich eine Lasche von "profile": die
-- Seite gewinnt.
pruefe("4 klick öffnet", F.Oeffnen("klick"), true)
pruefe("4 klick bleibt die Seite", F.Jetzt(), "klick")

-------------------------------------------------
-- 5.
-------------------------------------------------
do
    local sana = u.SlashCmdList["SANA"]
    for _, fall in ipairs({{"seite schlachtzug", "schlachtzug"},
        {"page raid", "schlachtzug"}, {"page tanks", "gruppentanks"},
        {"page pets", "gruppenbegleiter"}, {"page range", "reichweite"},
        {"seite bufftracker", "bufftracker"}, {"page group", "gruppe"}}) do
        F.Oeffnen("profile")
        local ok, err = pcall(sana, fall[1])
        wahr("5 /sana " .. fall[1] .. " wirft: " .. tostring(err), ok)
        pruefe("5 /sana " .. fall[1], F.IstOffen(fall[2]), true)
    end
    F.Oeffnen("profile")
    pcall(sana, "page general")
    pruefe("5 /sana page general", F.Jetzt(), "allgemein")
end

-------------------------------------------------
-- 6.
-------------------------------------------------
wahr("6 Auffrischen(reichweite) trifft nichts", (MS.Auffrischen("reichweite") or 0) > 0)
wahr("6 Auffrischen(bufftracker) trifft nichts", (MS.Auffrischen("bufftracker") or 0) > 0)

-------------------------------------------------
-- 7.
-------------------------------------------------
do
    local H = S.oberflaeche.hilfe
    wahr("7 Hilfetexte der Tanks stehen nicht unter allgemein.gruppentanks",
        type(H["allgemein.gruppentanks"]) == "table")
    pruefe("7 alter Schlüssel", H["gruppentanks"], nil)
    -- Seit 0.119.1 hat jede Lasche ihre Texte: gefragt hat sie, wenn
    -- ein Baustein ihres Fachs sein Symbol trägt.
    local function Hat(fach)
        for _, bst in ipairs(fach and fach._sanaBausteine or {}) do
            if type(bst.info) == "table" or type(bst.infoText) == "string" then return true end
            for _, f2 in ipairs(bst._sanaFaecher or {}) do
                if Hat(f2) then return true end
            end
        end
        return false
    end
    for _, k in ipairs(SECHS) do
        wahr("7 die Lasche " .. k .. " hat keine Info-Symbole",
            Hat(F.LascheInhalt("allgemein", k)))
        wahr("7 keine Texte für allgemein." .. k, type(H["allgemein." .. k]) == "table")
    end
    pruefe("7 hilfeSeite bleibt gesetzt", F.hilfeSeite, nil)
    local L = S.kern.sprache
    _G = u
    u.SanaProfile = u.SanaProfile or {}
    L.Setzen(L.EN); L.Festlegen()
    pruefe("7 englisch", L.T("Allgemein"), "General")
    L.Setzen(L.DE); L.Festlegen()
end

-------------------------------------------------
-- DIE LEISTE ZEIGT, WAS OFFEN IST (0.132.1). Gemeldet mit Bild:
-- "Gruppe ist geöffnet, aber der Fokus liegt noch auf Eigene Fenster".
-------------------------------------------------
do
    local inh = F.seiten["allgemein"].inhalt
    local reihe = inh._sanaLaschenReihe
    wahr("L keine Laschenreihe gemerkt", type(reihe) == "table"
        and type(reihe.knoepfe) == "table")
    local function Markiert()
        local t = {}
        for _, k in ipairs(reihe and reihe.knoepfe or {}) do
            if k.sanaFarbe == "akzent" then t[#t + 1] = k.sanaWert end
        end
        return table.concat(t, ",")
    end
    local function Sichtbar()
        local t = {}
        for schluessel, fach in pairs(inh._sanaLaschenFaecher or {}) do
            if fach.halter:IsShown() then t[#t + 1] = schluessel end
        end
        table.sort(t)
        return table.concat(t, ",")
    end
    -- a) Über den Befehl/Sprungknopf: F.Oeffnen einer Lasche.
    for _, k in ipairs({"eigen", "gruppe", "reichweite", "gruppentanks"}) do
        pruefe("L " .. k .. " öffnet nicht", F.Oeffnen(k), true)
        pruefe("L " .. k .. ": falsches Fach", Sichtbar(), k)
        pruefe("L " .. k .. ": die Markierung liegt woanders", Markiert(), k)
    end
    -- b) Über den Klick auf die Lasche selbst.
    for _, knopf in ipairs(reihe and reihe.knoepfe or {}) do
        knopf._skripte.OnClick(knopf)
        pruefe("L Klick " .. tostring(knopf.sanaWert) .. ": falsches Fach",
            Sichtbar(), knopf.sanaWert)
        pruefe("L Klick " .. tostring(knopf.sanaWert)
            .. ": die Markierung liegt woanders", Markiert(), knopf.sanaWert)
    end
    -- c) F.LascheWaehlen direkt.
    F.LascheWaehlen("allgemein", "eigen")
    pruefe("L LascheWaehlen: Markierung", Markiert(), "eigen")
    F.LascheWaehlen("allgemein", "gruppe")
    pruefe("L LascheWaehlen zurück: Markierung", Markiert(), "gruppe")
end

if fehler == 0 then print("alles gut") else print(fehler .. " Fehler") os.exit(1) end
