--[==[
Trockenlauf 0.168.2: die Aggroauswertung nach der Revision.

  1. Der Verteiler entscheidet JE QUELLE, wer aufgefrischt wird:
     UNIT_THREAT_SITUATION_UPDATE füllt nur den Knopf des Betroffenen
     -- den Aggrorahmen UND die Prozentanzeige.
  2. UNIT_THREAT_LIST_UPDATE (Token des Gegners): die Prozentanzeige an
     allen, der Aggrorahmen an keinem Gruppenknopf.
  3. Zielwechsel: beide an allen.
  4. Der Maschinenweg wird unsichtbar, wenn der Client lesbar nichts
     liefert -- die Farbe des alten Ziels bleibt nicht stehen.
  5. Das Prädikat: unlesbar heißt "geheim", fehlend heißt "lesbar".
  6. Prädikat sagt "lesbar", die Stufe ist trotzdem geheim: die
     Maschine färbt, die Anzeige bleibt nicht dunkel.
  7. I.QuelleAlle je Ereignis.
  8. Ein neues, leeres Profil bekommt den Vorgabe-Indikator; wer ihn
     dort löscht, bekommt ihn nicht zurück.
  9. Die toten Schlüssel stehen nicht mehr in den Vorgaben.
]==]
local WURZEL = os.getenv("SANA") or ".."
local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")
local TOC = os.getenv("TOC") or "Sana.toc"
local KARG = os.getenv("KARG") == "1"
local fehler = 0
local function pruefe(t, ist, soll)
    if ist ~= soll then
        print("FEHLER: " .. t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
        fehler = fehler + 1
    end
end
local function wahr(t, ist) pruefe(t, ist and true or false, true) end

local welt = {
    print = function() end, gruppe = 5, leben = 70, lebenMax = 100, kraft = 40,
    name = "Nolaf", reich = "Thrall", klasse = "PRIEST", kraftTyp = 0,
    kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
    verbunden = true, rolle = "HEALER", zauberBekannt = {}, zauberImBuch = {},
}
local S, u = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)

-- Die Bedrohungs-API. Gezählt wird, FUER WEN gefragt wurde: das ist
-- die Füllung, von aussen gesehen.
local stufeGefragt, detailGefragt = {}, {}
local lage = {stufe = 3, stufeGeheim = false, praedikat = false, tankt = true,
              prozent = 50, nichts = false}
u.UnitThreatSituation = function(charakter, mob)
    if mob == nil then stufeGefragt[#stufeGefragt + 1] = tostring(charakter) end
    if lage.stufeGeheim then return "GEHEIM" end
    return lage.stufe
end
u.UnitDetailedThreatSituation = function(unit, mob)
    detailGefragt[#detailGefragt + 1] = tostring(unit) .. ">" .. tostring(mob)
    if lage.nichts then return end
    return lage.tankt, lage.stufe, lage.prozent, lage.prozent, 1000
end
u.GetThreatStatusColor = function() return 1, 0.5, 0, 1 end
u.C_Secrets = u.C_Secrets or {}
u.C_Secrets.ShouldUnitThreatStateBeSecret = function() return lage.praedikat end

-- Feuern MELDET einen Wurf des Handlers (die Revision fand 55 Helfer,
-- die ihn schlucken).
local function Feuern(e, ...)
    local liste = {}
    for i, f in ipairs(welt.rahmen or {}) do liste[i] = f end
    for _, f in ipairs(liste) do
        if f._ereignisse and f._ereignisse[e] and f._skripte and f._skripte.OnEvent then
            local ok, wie = pcall(f._skripte.OnEvent, f, e, ...)
            if not ok then
                print("FEHLER: " .. e .. " wirft: " .. tostring(wie))
                fehler = fehler + 1
            end
        end
    end
end
Feuern("ADDON_LOADED", "Sana")
Feuern("PLAYER_LOGIN")
Feuern("PLAYER_ENTERING_WORLD")
Feuern("GROUP_ROSTER_UPDATE")
S.kern.kampf.Nachholen()

local V, MI, I, A = S.kern.vorlage, S.module.indikatoren, S.rahmen.indikator, S.module.aggro
local Sp, P = S.kern.speicher, S.kern.profil

wahr("0 der Vorgabe-Indikator steht in der Gruppenvorlage", V.Finden("gruppe", "aggro"))
local eProz = V.Hinzufuegen("gruppe", {kennung = "tProz", art = "text",
    quelle = "aggroprozent", anker = "TOPRIGHT", x = 0, y = 0, breite = 36,
    hoehe = 11, farbe = {0.2, 0.4, 0.6, 1}, an = true, wert = ""})
pcall(MI.LauscherStellen)
S.rahmen.knopf.AlleAuffrischen("indikatoren")
S.kern.kampf.Nachholen()

local function Knopf(einheit)
    for _, k in ipairs(S.rahmen.gruppe.knoepfe) do
        if k.zustand.charakter == einheit then return k end
    end
end
local function Teil(k, quelle)
    for _, x in ipairs(k.teile.indikatoren or {}) do
        if x.eintrag and x.eintrag.quelle == quelle then return x.teil end
    end
end
local k1, k2 = Knopf("party1"), Knopf("party2")
wahr("0 Knöpfe", k1 and k2)
if not (k1 and k2) then print("---- aggroverteiler_dry: " .. fehler .. " FEHLER") os.exit(1) end
local ring1, ring2 = Teil(k1, "aggro"), Teil(k2, "aggro")
wahr("0 Aggrorahmen an beiden", ring1 and ring2 and ring1.kanten and ring1.kanten[1])
wahr("0 Prozenttext an beiden", Teil(k1, "aggroprozent") and Teil(k2, "aggroprozent"))
if fehler > 0 then print("---- aggroverteiler_dry: " .. fehler .. " FEHLER") os.exit(1) end

local function Leeren() stufeGefragt, detailGefragt = {}, {} end
local function Zaehl(liste, muster)
    local n = 0
    for _, z in ipairs(liste) do if z:find(muster) then n = n + 1 end end
    return n
end

-------------------------------------------------
-- 1. Der Betroffene, und nur der
-------------------------------------------------
Leeren()
Feuern("UNIT_THREAT_SITUATION_UPDATE", "party1")
pruefe("1 Rahmen: party1 gefragt", Zaehl(stufeGefragt, "^party1$"), 1)
pruefe("1 Rahmen: sonst niemand gefragt", #stufeGefragt, 1)
pruefe("1 Prozent: party1 gefragt", Zaehl(detailGefragt, "^party1>target$"), 1)
pruefe("1 Prozent: party2 NICHT gefragt", Zaehl(detailGefragt, "^party2>"), 0)

-------------------------------------------------
-- 2. Der Token des Gegners
-------------------------------------------------
Leeren()
Feuern("UNIT_THREAT_LIST_UPDATE", "target")
pruefe("2 Rahmen: kein Gruppenknopf gefragt", Zaehl(stufeGefragt, "^party"), 0)
pruefe("2 Prozent: party1", Zaehl(detailGefragt, "^party1>target$"), 1)
pruefe("2 Prozent: party2", Zaehl(detailGefragt, "^party2>target$"), 1)

-------------------------------------------------
-- 3. Zielwechsel
-------------------------------------------------
Leeren()
Feuern("PLAYER_TARGET_CHANGED")
pruefe("3 Rahmen: party1", Zaehl(stufeGefragt, "^party1$"), 1)
pruefe("3 Rahmen: party2", Zaehl(stufeGefragt, "^party2$"), 1)
pruefe("3 Prozent: party2", Zaehl(detailGefragt, "^party2>target$"), 1)

-------------------------------------------------
-- 4. Der Maschinenweg wird unsichtbar
-------------------------------------------------
local kante = ring1.kanten[1]
lage.praedikat, lage.stufeGeheim, lage.tankt, lage.nichts = true, true, "GEHEIM", false
kante._vertex = nil
Feuern("UNIT_THREAT_SITUATION_UPDATE", "party1")
pruefe("4 die Maschine färbt", ring1.maschine, true)
wahr("4 Scheitelfarbe gesetzt", kante._vertex ~= nil)
if type(kante._farbe) == "table" then
    pruefe("4 Grundfarbe sichtbar", kante._farbe[4], 1)
end
-- Das Ziel ist weg: lesbar nichts.
lage.nichts = true
Feuern("PLAYER_TARGET_CHANGED")
pruefe("4 ohne Ziel: Maschinenmerker gelöst", ring1.maschine, nil)
wahr("4 ohne Ziel: gefärbt", type(kante._farbe) == "table")
if type(kante._farbe) == "table" then
    pruefe("4 ohne Ziel: unsichtbar", kante._farbe[4], 0)
end
lage.nichts = false

-------------------------------------------------
-- 5. Das Prädikat
-------------------------------------------------
lage.praedikat = "GEHEIM"
pruefe("5 unlesbares Prädikat heißt geheim", A.GeheimJetzt("party1"), true)
lage.praedikat = true
pruefe("5 Prädikat wahr", A.GeheimJetzt("party1"), true)
lage.praedikat = false
pruefe("5 Prädikat falsch", A.GeheimJetzt("party1"), false)
local alt = u.C_Secrets.ShouldUnitThreatStateBeSecret
u.C_Secrets.ShouldUnitThreatStateBeSecret = nil
pruefe("5 ohne Prädikat lesbar", A.GeheimJetzt("party1"), false)
u.C_Secrets.ShouldUnitThreatStateBeSecret = alt

-------------------------------------------------
-- 6. Prädikat "lesbar", Stufe trotzdem geheim: nicht dunkel
-------------------------------------------------
lage.praedikat, lage.stufeGeheim, lage.tankt = false, true, "GEHEIM"
-- vorher sichtbar ohne Maschine
ring1.maschine = nil
kante._vertex = nil
Feuern("UNIT_THREAT_SITUATION_UPDATE", "party1")
pruefe("6 die Maschine übernimmt", ring1.maschine, true)
wahr("6 Scheitelfarbe gesetzt", kante._vertex ~= nil)
if type(kante._farbe) == "table" then
    pruefe("6 nicht auf Alpha 0 gefärbt", kante._farbe[4], 1)
end
-- und zurück: lesbar, ohne Bedrohung
lage.stufeGeheim, lage.stufe = false, 0
Feuern("UNIT_THREAT_SITUATION_UPDATE", "party1")
pruefe("6 lesbar ohne Aggro: Maschine gelöst", ring1.maschine, nil)
if type(kante._farbe) == "table" then
    pruefe("6 lesbar ohne Aggro: unsichtbar", kante._farbe[4], 0)
end
-- lesbar mit Aggro
lage.stufe = 3
Feuern("UNIT_THREAT_SITUATION_UPDATE", "party1")
if type(kante._farbe) == "table" then
    pruefe("6 lesbar mit Aggro: sichtbar", kante._farbe[4], 1)
end

-------------------------------------------------
-- 7. I.QuelleAlle je Ereignis
-------------------------------------------------
pruefe("7 Prozent, Liste", I.QuelleAlle("aggroprozent", "UNIT_THREAT_LIST_UPDATE"), true)
pruefe("7 Prozent, Lage", I.QuelleAlle("aggroprozent", "UNIT_THREAT_SITUATION_UPDATE"), false)
pruefe("7 Prozent, ohne Ereignis", I.QuelleAlle("aggroprozent"), false)
pruefe("7 Rahmen, Liste", I.QuelleAlle("aggro", "UNIT_THREAT_LIST_UPDATE"), false)
-- Eine Quelle mit alle = true gilt weiter für jedes Ereignis.
I.QuelleAnmelden("probeAlle", {fuellen = function() end, alle = true})
pruefe("7 alle = true, mit Ereignis", I.QuelleAlle("probeAlle", "IRGENDWAS"), true)
pruefe("7 alle = true, ohne Ereignis", I.QuelleAlle("probeAlle"), true)
pruefe("7 unbekannte Quelle", I.QuelleAlle("gibtsnicht", "X"), false)
local hatZiel = false
for _, e in ipairs(I.QuellenEreignisse("aggro") or {}) do
    if e == "PLAYER_TARGET_CHANGED" then hatZiel = true end
end
wahr("7 der Rahmen hört auf den Zielwechsel", hatZiel)

-------------------------------------------------
-- 8. Ein neues Profil
-------------------------------------------------
wahr("8 Leer anlegen", (P.Neu("Leer")))
pruefe("8 wechseln", (P.Wechseln("Leer")), true)
S.kern.kampf.Nachholen()
pruefe("8 Leer aktiv", P.Aktiv(), "Leer")
wahr("8 das leere Profil hat den Aggrorahmen", V.Finden("gruppe", "aggro"))
pruefe("8 der Merker liegt im Profil", Sp.Rahmenteil("gruppe", "aggro").gelegt, true)
-- Löschen, weg und zurück: er kommt nicht wieder.
wahr("8 entfernen", V.Entfernen("gruppe", "aggro"))
pruefe("8 zurück", (P.Wechseln("Standard")), true)
S.kern.kampf.Nachholen()
wahr("8 Standard hat ihn noch", V.Finden("gruppe", "aggro"))
pruefe("8 wieder nach Leer", (P.Wechseln("Leer")), true)
S.kern.kampf.Nachholen()
pruefe("8 gelöscht bleibt gelöscht", V.Finden("gruppe", "aggro") and true or false, false)
local gelaufen = false
for _, s in ipairs(S.ProfilSchritte or {}) do
    if s == "aggro.vorgabe" then gelaufen = true end
    wahr("8 Schritt mit Fehler: " .. s, not s:find("FEHLER", 1, true))
end
wahr("8 der Schritt aggro.vorgabe ist gelaufen", gelaufen)

-------------------------------------------------
-- 9. Die toten Schlüssel
-------------------------------------------------
local neu = Sp.Rahmenteil("gruppe", "aggro")
pruefe("9 abStufe in einem neuen Profil", neu.abStufe, nil)
pruefe("9 statusFarbe in einem neuen Profil", neu.statusFarbe, nil)
pruefe("9 A.Einstellung legt sie nicht an", A.Einstellung("gruppe").abStufe, nil)

print("---- aggroverteiler_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " FEHLER")))
os.exit(fehler > 0 and 1 or 0)
