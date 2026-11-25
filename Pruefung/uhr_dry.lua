--[==[
Trockenlauf 0.168.22: die Uhr am Statustext ("Tot 3:20") über einen
stehenden Takt hinweg (zweite Revision, Prüfer 1, 3.7; sein Beleg 13).

Eine Uhr verfällt, wenn länger als DAUER_LUECKE niemand hinsah (0.168.8)
-- und hingesehen wird vom Sekundentakt. Steht der Takt selbst
(Ladebildschirm), begann die Uhr eines die ganze Zeit sichtbaren Toten
danach bei 0:00.

  1. Mit Takt läuft die Uhr.
  2. Der Takt stand 20 s: die Uhr läuft weiter.
  3. Auch wenn nach der Pause zuerst ein Ereignis auffrischt.
  4. Der alte Fund hält: wen bei laufendem Takt niemand ansah, der
     beginnt neu -- und ohne Texte mit Uhr gibt es keine Brücke.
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

local welt = {print = function() end, gruppe = 5, leben = 0, lebenMax = 100, tot = true,
    kraft = 40, name = "Priester", reich = "Thrall", klasse = "PRIEST",
    kraftTyp = 0, kraftToken = "MANA", zeiger = {0, 0}, zeit = 100,
    keineVorlagen = KARG, verbunden = true, rolle = "HEALER",
    zauberBekannt = {}, zauberImBuch = {}}
local S, u = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)
local function Feuern(e, ...)
    local liste = {}
    for i, f in ipairs(welt.rahmen or {}) do liste[i] = f end
    for _, f in ipairs(liste) do
        if f._ereignisse and f._ereignisse[e] and f._skripte and f._skripte.OnEvent then
            pcall(f._skripte.OnEvent, f, e, ...)
        end
    end
end
Feuern("ADDON_LOADED", "Sana")
Feuern("PLAYER_LOGIN")
Feuern("PLAYER_ENTERING_WORLD", true, false)
Feuern("GROUP_ROSTER_UPDATE")
local K, Kampf, V, Z = S.rahmen.knopf, S.kern.kampf, S.kern.vorlage, S.module.zustand
Kampf.Nachholen()

local e = V.NeuerEintrag("uhrprobe")
e.art, e.quelle, e.an, e.zustandDauer = "text", "status", true, true
V.Hinzufuegen("gruppe", e)
Kampf.Nachholen()
local knopf = nil
for k in pairs(K.alle) do
    if k.rahmen == "gruppe" and k.zustand.charakter == "party1" then knopf = k end
end
wahr("0 kein Gruppenknopf auf party1 -- der Lauf prüfte nichts", knopf ~= nil)
local function Text()
    for _, st in ipairs(knopf.teile.indikatoren or {}) do
        if st.eintrag.kennung == "uhrprobe" then
            return st.teil.region._text
        end
    end
end

if knopf then
    K.Auffrischen(knopf)
    wahr("0 kein Text mit Uhr -- der Lauf prüfte nichts", Z.ZeitTeile() > 0)
    -- 1.
    for _ = 1, 200 do welt.zeit = welt.zeit + 1 Z.Ticken() end
    pruefe("1 nach 200 s mit Takt", Text(), "Tot 3:20")
    -- 2. Der Takt stand 20 s.
    welt.zeit = welt.zeit + 20
    Z.Ticken()
    pruefe("2 nach 20 s ohne Takt beginnt die Uhr neu", Text(), "Tot 3:40")
    -- 3. Wieder eine Pause, und zuerst kommt ein Ereignis.
    welt.zeit = welt.zeit + 30
    K.Auffrischen(knopf)
    pruefe("3 das Auffrischen nach der Pause beginnt die Uhr neu", Text(), "Tot 4:10")
    Z.Ticken()
    pruefe("3 der Takt danach", Text(), "Tot 4:10")
    -- 4a. Bei LAUFENDEM Takt sah niemand "focus" an: neu.
    pruefe("4a zuerst gesehen", Z.Dauer("Tot", "focus"), 0)
    for _ = 1, 60 do welt.zeit = welt.zeit + 1 Z.Ticken() end
    pruefe("4a wen niemand ansah, der läuft weiter", Z.Dauer("Tot", "focus"), 0)
    -- Und eine Pause macht daraus keinen durchgehend Angesehenen.
    -- (Drei Schläge: noch nicht weggefegt, aber beim letzten Schlag
    -- schon nicht mehr angesehen.)
    Z.Dauer("Tot", "focus")
    for _ = 1, 3 do welt.zeit = welt.zeit + 1 Z.Ticken() end
    welt.zeit = welt.zeit + 20
    Z.Ticken()
    pruefe("4a die Brücke trägt auch den, den beim letzten Schlag niemand ansah",
        Z.Dauer("Tot", "focus"), 0)
end

-- 4b. OHNE Texte mit Uhr gibt es keine Brücke (der Fund aus 0.168.8).
do
    V.Entfernen("gruppe", "uhrprobe")
    Kampf.Nachholen()
    Z.Ticken()
    pruefe("4b es gibt noch Texte mit Uhr", Z.ZeitTeile(), 0)
    for k in pairs(Z.seit) do Z.seit[k] = nil end
    pruefe("4b zuerst gesehen", Z.Dauer("Tot", "target"), 0)
    welt.zeit = welt.zeit + 3
    pruefe("4b angesehen läuft die Uhr", Z.Dauer("Tot", "target"), 3)
    welt.zeit = welt.zeit + 600
    pruefe("4b zehn Minuten sah niemand hin, und die Uhr lief weiter", Z.Dauer("Tot", "target"), 0)
end

print("---- uhr_dry: " .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
