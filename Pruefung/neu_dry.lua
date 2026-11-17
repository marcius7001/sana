--[==[
Trockenlauf 0.138.0: Begrüßungsfenster und "Was ist neu"
(Kern/Neuigkeiten.lua, Oberflaeche/Willkommen.lua).

  1. Eingetragen: beide Ladedateien, Befehlswörter.
  2. Die Liste: jede Version lesbar, absteigend, keine doppelt, jede
     Zeile übersetzt, kein Addonname im Text, keine Version über der
     der TOC -- und die Version der TOC hat einen Eintrag ODER die
     Liste beginnt darunter.
  3. N.Neuer und N.Seit: nur Neueres, höchstens N.HOECHSTENS, nichts
     über der eigenen Version.
  4. Was fällig ist: erster Start -> Begrüßung; Daten ohne Vermerk ->
     neu; Vermerk aktuell -> nichts; Vermerk älter -> nur das Neuere;
     abgeschaltet -> nichts, die Begrüßung trotzdem.
  5. ADDON_LOADED stellt den ersten Start fest; ein fremdes Addon nicht.
  6. Wk.Start: zeigt, merkt, zeigt nicht zweimal. Im Kampf: wartet,
     merkt nichts; nach dem Kampf kommt es.
  7. Das Fenster: symmetrisch (Knöpfe gleich breit, gleich weit von
     der Mitte), wächst mit dem Inhalt, Zeilen werden wiederverwendet,
     beide Knöpfe schließen, "Erste Schritte" öffnet die Seite, Escape.
  8. Die Befehle und der Haken auf der Seite "Einstellungen".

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

local gedruckt = {}
local welt = {
    print = function(...) gedruckt[#gedruckt + 1] = table.concat({...}, " ") end,
    gruppe = 0, leben = 70, lebenMax = 100,
    name = "Nolaf", reich = "Thrall", klasse = "PRIEST", kraftTyp = 0,
    kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
    verbunden = true, rolle = "DAMAGER",
    vorhanden = {player = true},
}
local S, u = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)
local function Feuern(ereignis, ...)
    for _, f in ipairs(welt.rahmen or {}) do
        if f._ereignisse and f._ereignisse[ereignis] and f._skripte
            and f._skripte.OnEvent then
            pcall(f._skripte.OnEvent, f, ereignis, ...)
        end
    end
end
local N = S.kern.neuigkeiten
local Wk = S.oberflaeche.willkommen
wahr("0 kein Modul", type(N) == "table" and type(Wk) == "table")
if type(N) ~= "table" or type(Wk) ~= "table" then print("1 Fehler") os.exit(1) end

local function Lies(pfad)
    local d = assert(io.open(WURZEL .. "/" .. pfad, "rb"))
    local t = d:read("*a"); d:close()
    return t
end
local TOCVERSION = Lies(TOC):match("## Version:%s*([%d%.]+)")

-------------------------------------------------
-- 5. ADDON_LOADED -- VOR dem Anmelden, wie im Spiel
-------------------------------------------------
pruefe("5 vor ADDON_LOADED", N.frisch, nil)
u._G.SanaDB, u._G.SanaProfile = nil, nil
Feuern("ADDON_LOADED", "AnderesAddon")
pruefe("5 ein fremdes Addon stellt etwas fest", N.frisch, nil)
Feuern("ADDON_LOADED", "Sana")
pruefe("5 ohne Daten kein erster Start", N.frisch, true)
-- Mit Daten: kein erster Start. (Der Lauscher hat sich abgemeldet;
-- neu anmelden, um die andere Richtung zu sehen.)
N.lauscher:RegisterEvent("ADDON_LOADED")
u._G.SanaProfile = {}
Feuern("ADDON_LOADED", "Sana")
pruefe("5 mit Daten ein erster Start", N.frisch, false)
u._G.SanaProfile = nil
N.frisch = true

Feuern("PLAYER_LOGIN")
-- PLAYER_ENTERING_WORLD erst unten, gezielt.

-------------------------------------------------
-- 1. Eingetragen
-------------------------------------------------
for _, toc in ipairs({"Sana.toc", "Sana_Camelot.toc"}) do
    local t = Lies(toc)
    wahr("1 " .. toc .. " lädt Kern\\Neuigkeiten.lua nicht",
        t:find("Kern\\Neuigkeiten.lua", 1, true) ~= nil)
    wahr("1 " .. toc .. " lädt Oberflaeche\\Willkommen.lua nicht",
        t:find("Oberflaeche\\Willkommen.lua", 1, true) ~= nil)
    wahr("1 " .. toc .. ": Willkommen steht vor Fenster",
        (t:find("Oberflaeche\\Fenster.lua", 1, true) or 1e9)
        < (t:find("Oberflaeche\\Willkommen.lua", 1, true) or 0))
end
pruefe("1 englisch whatsnew", S.BEFEHL_EN["whatsnew"], "neuigkeiten")
pruefe("1 englisch welcome", S.BEFEHL_EN["welcome"], "willkommen")

-------------------------------------------------
-- 2. Die Liste
-------------------------------------------------
do
    local L = S.kern.sprache
    u._G.SanaProfile = u._G.SanaProfile or {}
    local vorher = u._G.SanaProfile["sprache"]
    L.Setzen(L.EN); L.Festlegen()
    L.merken = true
    local gesehen, davor = {}, nil
    wahr("2 die Liste ist leer", #N.LISTE > 0)
    local function Text(t, wo)
        wahr("2 kein Text: " .. wo, type(t) == "string" and #t > 10)
        if type(t) ~= "string" then return end
        local en = L.T(t)
        wahr("2 nicht übersetzt: " .. t, en ~= t and not L.fehlt[t])
        wahr("2 der Addonname steht im Text: " .. t,
            t:find(S.NAME, 1, true) == nil or t:find("/sana", 1, true) ~= nil)
        wahr("2 länger als 200 Zeichen: " .. t, #t <= 200)
    end
    for i, e in ipairs(N.LISTE) do
        wahr("2 Version unlesbar: " .. tostring(e.version),
            N.Zahlen(e.version) ~= nil)
        wahr("2 doppelt: " .. tostring(e.version), not gesehen[e.version])
        gesehen[e.version] = true
        if davor then
            wahr("2 nicht absteigend bei " .. tostring(e.version),
                N.Neuer(davor, e.version))
        end
        davor = e.version
        wahr("2 keine Zeilen bei " .. tostring(e.version),
            type(e.zeilen) == "table" and #e.zeilen >= 1 and #e.zeilen <= 4)
        for _, t in ipairs(e.zeilen or {}) do Text(t, tostring(e.version)) end
        -- NICHTS ÜBER DER TOC: ein Eintrag für eine Version, die es
        -- nicht gibt, wird nie gezeigt.
        wahr("2 Eintrag über der TOC-Version: " .. tostring(e.version),
            not N.Neuer(e.version, TOCVERSION))
    end
    Text(Wk.WILLKOMMEN.einleitung, "Einleitung")
    for _, t in ipairs(Wk.WILLKOMMEN.zeilen) do Text(t, "Begrüßung") end
    for _, t in ipairs({"Willkommen", "Was ist neu", "Schließen", "Erste Schritte",
        "Ältere Änderungen stehen im Changelog.",
        "Zu dieser Version gibt es nichts zu berichten."}) do
        wahr("2 nicht übersetzt: " .. t, L.T(t) ~= t)
    end
    L.merken = false
    u._G.SanaProfile["sprache"] = vorher; L.Festlegen()
    u._G.SanaProfile = nil
end

-------------------------------------------------
-- 3. Neuer und Seit -- an einer eigenen Liste
-------------------------------------------------
local ECHT = N.LISTE
N.LISTE = {
    {version = "0.9.0", zeilen = {"neun"}},
    {version = "0.8.0", zeilen = {"acht"}},
    {version = "0.7.2", zeilen = {"sieben zwei"}},
    {version = "0.7.0", zeilen = {"sieben"}},
    {version = "0.6.0", zeilen = {"sechs"}},
    {version = "0.5.0", zeilen = {"fünf"}},
    {version = "0.4.0", zeilen = {"vier"}},
}
local function Versionen(liste)
    local t = {}
    for i, e in ipairs(liste or {}) do t[i] = e.version end
    return table.concat(t, ",")
end
do
    pruefe("3 Neuer 0.10.0 > 0.9.9", N.Neuer("0.10.0", "0.9.9"), true)
    pruefe("3 Neuer gleich", N.Neuer("0.7.0", "0.7.0"), false)
    pruefe("3 Neuer kleiner", N.Neuer("0.7.0", "0.7.1"), false)
    pruefe("3 Neuer 1.0.0 > 0.99.9", N.Neuer("1.0.0", "0.99.9"), true)
    pruefe("3 Neuer Unsinn", N.Neuer("quatsch", "0.1.0"), false)
    pruefe("3 Neuer gegen nil", N.Neuer("0.1.0", nil), false)
    local l, mehr = N.Seit("0.7.0", "0.9.0")
    pruefe("3 seit 0.7.0", Versionen(l), "0.9.0,0.8.0,0.7.2")
    pruefe("3 seit 0.7.0: mehr", mehr, 0)
    l, mehr = N.Seit("0.7.0", "0.8.0")
    pruefe("3 nichts über der eigenen Version", Versionen(l), "0.8.0,0.7.2")
    l, mehr = N.Seit(nil, "0.9.0")
    pruefe("3 alle: gekappt", #l, N.HOECHSTENS)
    pruefe("3 alle: die neuesten zuerst", l[1].version, "0.9.0")
    pruefe("3 alle: mehr", mehr, #N.LISTE - N.HOECHSTENS)
    pruefe("3 seit der neuesten", #N.Seit("0.9.0", "0.9.0"), 0)
end

-------------------------------------------------
-- 4. Was fällig ist
-------------------------------------------------
S.VERSION = "0.9.0"
do
    u._G.SanaProfile = {}
    N.frisch = true
    pruefe("4 erster Start", (N.Faellig()), "willkommen")
    N.frisch = false
    local art, l, mehr = N.Faellig()
    pruefe("4 Daten ohne Vermerk", art, "neu")
    pruefe("4 ohne Vermerk: Zahl", l and #l, N.HOECHSTENS)
    u._G.SanaProfile["neuGesehen"] = "0.9.0"
    pruefe("4 Vermerk aktuell", (N.Faellig()), nil)
    u._G.SanaProfile["neuGesehen"] = "0.9.5"
    pruefe("4 Vermerk neuer als die eigene (zurückgegangen)", (N.Faellig()), nil)
    u._G.SanaProfile["neuGesehen"] = "0.7.2"
    art, l = N.Faellig()
    pruefe("4 Vermerk älter", art, "neu")
    pruefe("4 Vermerk älter: nur das Neuere", Versionen(l), "0.9.0,0.8.0")
    -- Ein kaputter Vermerk gilt als keiner.
    u._G.SanaProfile["neuGesehen"] = "quatsch"
    pruefe("4 kaputter Vermerk", N.Gesehen(), nil)
    -- Abgeschaltet.
    u._G.SanaProfile["neuGesehen"] = "0.7.2"
    pruefe("4 Vorgabe: an", N.An(), true)
    N.Setzen(false)
    pruefe("4 abgeschaltet", N.An(), false)
    pruefe("4 abgeschaltet: fällig", (N.Faellig()), nil)
    N.frisch = true
    pruefe("4 abgeschaltet: die Begrüßung kommt trotzdem", (N.Faellig()), "willkommen")
    N.frisch = false
    N.Setzen(true)
    pruefe("4 wieder an", N.An(), true)
    pruefe("4 an schreibt keinen Schlüssel", u._G.SanaProfile["neuAus"], nil)
    -- Ein Update ohne Eintrag: nichts.
    S.VERSION = "0.9.1"
    u._G.SanaProfile["neuGesehen"] = "0.9.0"
    pruefe("4 Update ohne Eintrag", (N.Faellig()), nil)
    S.VERSION = "0.9.0"
end

-------------------------------------------------
-- 6. Start
-------------------------------------------------
do
    -- a) Erster Start, im Kampf: wartet.
    u._G.SanaProfile = {}
    N.frisch = true
    welt.kampf = true
    Feuern("PLAYER_ENTERING_WORLD")
    wahr("6 im Kampf gezeigt", not (Wk.rahmen and Wk.rahmen._gezeigt))
    pruefe("6 im Kampf gemerkt", N.Gesehen(), nil)
    welt.kampf = false
    Feuern("PLAYER_REGEN_ENABLED")
    wahr("6 nach dem Kampf kein Fenster", Wk.rahmen and Wk.rahmen._gezeigt)
    pruefe("6 Art", Wk.art, "willkommen")
    pruefe("6 gemerkt", N.Gesehen(), "0.9.0")
    pruefe("6 danach noch ein erster Start", N.frisch, false)
    -- b) Kein zweites Mal.
    Wk.Schliessen()
    Feuern("PLAYER_ENTERING_WORLD"); Feuern("PLAYER_REGEN_ENABLED")
    wahr("6 beim zweiten Betreten wieder da", not Wk.rahmen._gezeigt)
    -- c) Ein Update.
    u._G.SanaProfile["neuGesehen"] = "0.7.2"
    pruefe("6 Update", (Wk.Start()), "neu")
    pruefe("6 Update: Art", Wk.art, "neu")
    wahr("6 Update: kein Fenster", Wk.rahmen._gezeigt)
    pruefe("6 Update gemerkt", N.Gesehen(), "0.9.0")
    Wk.Schliessen()
    pruefe("6 gleich danach", (Wk.Start()), nil)
    wahr("6 gleich danach gezeigt", not Wk.rahmen._gezeigt)
    -- d) Abgeschaltet: nichts gezeigt, ABER gemerkt.
    u._G.SanaProfile["neuGesehen"] = "0.7.2"
    N.Setzen(false)
    pruefe("6 abgeschaltet", (Wk.Start()), nil)
    wahr("6 abgeschaltet gezeigt", not Wk.rahmen._gezeigt)
    pruefe("6 abgeschaltet: trotzdem gemerkt", N.Gesehen(), "0.9.0")
    N.Setzen(true)
end

-------------------------------------------------
-- 7. Das Fenster
-------------------------------------------------
do
    local f = Wk.WillkommenZeigen()
    local hochW = f:GetHeight()
    pruefe("7 Breite", math.floor(f:GetWidth() + 0.5), Wk.BREITE)
    pruefe("7 Begrüßung: Zeilen", Wk.gezeigt, #Wk.WILLKOMMEN.zeilen)
    -- Symmetrie: gleich breit, spiegelbildlich um die Mitte.
    local l, r = f.sanaLinks, f.sanaRechts
    pruefe("7 Knöpfe ungleich breit", l:GetWidth(), r:GetWidth())
    local pl, pr = l._punkte[1], r._punkte[1]
    pruefe("7 linker Knopf: Punkt", pl[1], "BOTTOMRIGHT")
    pruefe("7 rechter Knopf: Punkt", pr[1], "BOTTOMLEFT")
    pruefe("7 Bezugspunkt links", pl[3], "BOTTOM")
    pruefe("7 Bezugspunkt rechts", pr[3], "BOTTOM")
    pruefe("7 nicht spiegelbildlich", pl[4], -pr[4])
    pruefe("7 nicht gleich hoch", pl[5], pr[5])
    pruefe("7 Titel nicht mittig", f.sanaTitel._punkte[1][1], "TOP")
    -- Mehr Inhalt, höheres Fenster; weniger, niedrigeres.
    Wk.NeuZeigen(N.Seit(nil, "0.9.0"))
    local hochN = f:GetHeight()
    local zeilenN = Wk.gezeigt
    pruefe("7 neu: Zeilen (Kopf und Text je Version, dazu der Schluss)",
        zeilenN, 2 * N.HOECHSTENS + 1)
    wahr("7 das Fenster wächst nicht mit dem Inhalt", hochN > hochW)
    local gebaut = #Wk.zeilen
    Wk.NeuZeigen({N.LISTE[1]}, 0)
    pruefe("7 eine Version: Zeilen", Wk.gezeigt, 2)
    wahr("7 das Fenster schrumpft nicht", f:GetHeight() < hochN)
    pruefe("7 Zeilen neu gebaut statt wiederverwendet", #Wk.zeilen, gebaut)
    wahr("7 eine überzählige Zeile steht noch da",
        Wk.zeilen[3].text._gezeigt == false and Wk.zeilen[3].kopf._gezeigt == false)
    pruefe("7 Kopfzeile", Wk.zeilen[1].kopf._text, "Version 0.9.0")
    pruefe("7 Textzeile", Wk.zeilen[2].text._text, "neun")
    -- Nichts zu berichten.
    Wk.NeuZeigen({}, 0)
    pruefe("7 leer: eine Zeile", Wk.gezeigt, 1)
    -- Die Knöpfe.
    wahr("7 INSTRUMENT: nicht gezeigt", f._gezeigt)
    r._skripte.OnClick(r)
    wahr("7 Schließen schließt nicht", not f._gezeigt)
    Wk.WillkommenZeigen()
    l._skripte.OnClick(l)
    wahr("7 Erste Schritte schließt nicht", not f._gezeigt)
    local F = S.oberflaeche.fenster
    pruefe("7 Erste Schritte öffnet die Seite nicht", F.Jetzt(), "start")
    local drin = false
    for _, n in ipairs(u.UISpecialFrames) do
        if n == f:GetName() then drin = true end
    end
    wahr("7 Escape schließt nicht", drin)
end

-------------------------------------------------
-- 8. Befehle und Seite
-------------------------------------------------
do
    local f = Wk.rahmen
    Wk.Schliessen()
    u.SlashCmdList["SANA"]("neuigkeiten")
    wahr("8 /sana neuigkeiten", f._gezeigt and Wk.art == "neu")
    Wk.Schliessen()
    u.SlashCmdList["SANA"]("welcome")
    wahr("8 /sana welcome", f._gezeigt and Wk.art == "willkommen")
    Wk.Schliessen()
    gedruckt = {}
    u.SlashCmdList["SANA"]("whatsnew bericht")
    wahr("8 der Bericht zeigt das Fenster", not f._gezeigt)
    wahr("8 der Bericht nennt die Version nicht",
        table.concat(gedruckt, "\n"):find("0.9.0", 1, true) ~= nil)
    -- Die Seite: Haken und Knopf.
    local F = S.oberflaeche.fenster
    pruefe("8 die Seite öffnet nicht", F.Oeffnen("optionen"), true)
    local inh = F.seiten["optionen"].inhalt
    local haken = Stube.Bausteine(inh, "haken", "Nach einem Update zeigen, was neu ist")
    wahr("8 kein Haken auf der Seite", type(haken) == "table" and #haken == 1)
    local function Suche(eltern, text, tiefe)
        if type(eltern) ~= "table" or (tiefe or 0) > 12 then return nil end
        for _, kind in ipairs(eltern._kinder or {}) do
            if type(kind) == "table" then
                local t = kind.GetText and kind:GetText()
                if t == text and kind._skripte and kind._skripte.OnClick then
                    return kind
                end
                local tiefer = Suche(kind, text, (tiefe or 0) + 1)
                if tiefer then return tiefer end
            end
        end
        return nil
    end
    local knopf = Suche(inh, "Was ist neu")
    wahr("8 kein Knopf auf der Seite", knopf ~= nil)
    if knopf then
        knopf._skripte.OnClick(knopf)
        wahr("8 der Knopf zeigt nichts", f._gezeigt and Wk.art == "neu")
    end
end
N.LISTE = ECHT

print(fehler == 0 and "---- neu_dry: alles gut"
    or ("---- neu_dry: " .. fehler .. " Fehler"))
os.exit(fehler == 0 and 0 or 1)
