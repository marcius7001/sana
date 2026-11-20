--[==[
Trockenlauf 0.162.0: die Bedrohung in Prozent.

  1. Die Quelle "aggroprozent" ist angemeldet, nur für Text; Katalog.
  2. Freundliches Unitframe: (charakter, "target") -- die Bedrohung des
     Charakters bei MEINEM Ziel. Gerundet, mit Prozentzeichen.
  3. Angreifbares Unitframe: ("player", charakter) -- MEINE Bedrohung.
  4. Nichts geliefert (kein Ziel, keine Bedrohung): leer.
  5. Geheim: ungelesen an SetFormattedText, kein Wurf.
  6. Ohne die Funktion des Clients: leer, kein Wurf.
  7. Zielwechsel und Bedrohungsereignis frischen ALLE Knöpfe auf.
  8. Die Farbe des Eintrags gilt; die Vorschau zeigt ein Beispiel.
]==]
local WURZEL = os.getenv("SANA") or ".."
local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")
local TOC = os.getenv("TOC") or "Sana.toc"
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
    kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = os.getenv("KARG") == "1",
    verbunden = true, rolle = "HEALER", zauberBekannt = {}, zauberImBuch = {},
}
local S, u = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)
-- Die Bedrohungs-API, wie Blizzards Doku sie beschreibt:
-- isTanking, status, scaledPercentage, rawPercentage, rawThreat.
local prozent, gefragt = {}, {}
u.UnitDetailedThreatSituation = function(unit, mob)
    gefragt[#gefragt + 1] = unit .. ">" .. tostring(mob)
    local p = prozent[unit .. ">" .. tostring(mob)]
    if p == nil then return end
    return false, 1, p, p, 1000
end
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
Feuern("PLAYER_ENTERING_WORLD")
Feuern("GROUP_ROSTER_UPDATE")
S.kern.kampf.Nachholen()

local V, MI, I, A = S.kern.vorlage, S.module.indikatoren, S.rahmen.indikator, S.module.aggro
local D = S.oberflaeche.designer

-- 1. Angemeldet
local inListe = false
for _, q in ipairs(I.QUELLEN) do if q == "aggroprozent" then inListe = true end end
wahr("1 Quelle nicht angemeldet", inListe)
wahr("1 Text nicht erlaubt", I.QuelleTraegt("aggroprozent", "text"))
wahr("1 Kasten erlaubt", not I.QuelleTraegt("aggroprozent", "kasten"))
pruefe("1 Name im Designer", D.QUELLE_NAME["aggroprozent"], "Bedrohung in Prozent")
local kat
for _, k in ipairs(D.KATALOG) do if k.name == "Bedrohung (Prozent)" then kat = k.vorgabe end end
wahr("1 Katalogeintrag fehlt", kat and kat.art == "text" and kat.quelle == "aggroprozent")

local e = V.Hinzufuegen("gruppe", {kennung = "tProz", art = "text", quelle = "aggroprozent",
    anker = "TOPRIGHT", x = 0, y = 0, breite = 36, hoehe = 11, farbe = {0.2, 0.4, 0.6, 1},
    an = true, wert = ""})
pcall(MI.LauscherStellen)
S.rahmen.knopf.AlleAuffrischen("indikatoren")
S.kern.kampf.Nachholen()
local function Knopf(einheit)
    for _, k in ipairs(S.rahmen.gruppe.knoepfe) do
        if k.zustand.charakter == einheit then return k end
    end
end
local function Region(k)
    for _, x in ipairs(k.teile.indikatoren or {}) do
        if x.eintrag and x.eintrag.kennung == e.kennung then return x.teil.region end
    end
end
local k1, k2 = Knopf("party1"), Knopf("party2")
wahr("0 Knöpfe", k1 and k2)
if not (k1 and k2) then print("---- aggroprozent_dry: " .. fehler .. " FEHLER") os.exit(1) end
local r1, r2 = Region(k1), Region(k2)
wahr("0 Texte an beiden", r1 and r2)

-- 4. Nichts geliefert
Feuern("PLAYER_TARGET_CHANGED")
pruefe("4 ohne Bedrohung leer", r1:GetText(), "")

-- 2. Freundlich: gegen MEIN Ziel, gerundet
prozent["party1>target"] = 86.6
prozent["party2>target"] = 12.2
gefragt = {}
Feuern("UNIT_THREAT_LIST_UPDATE", "target")
pruefe("2 gerundet mit Prozentzeichen", r1:GetText(), "87%")
-- 7. das Ereignis trug den Token des GEGNERS -- trotzdem beide Knöpfe
pruefe("7 auch der andere Knopf", r2:GetText(), "12%")
local sah = table.concat(gefragt, " ")
wahr("2 gefragt wird nicht (charakter, target): " .. sah, sah:find("party1>target", 1, true))
prozent["party1>target"] = 100
Feuern("UNIT_THREAT_SITUATION_UPDATE", "party1")
pruefe("2 hundert", r1:GetText(), "100%")
-- Zielwechsel: neues Ziel, neue Zahlen
prozent["party1>target"] = 40
Feuern("PLAYER_TARGET_CHANGED")
pruefe("7 nach Zielwechsel", r1:GetText(), "40%")
-- wieder nichts
prozent["party1>target"] = nil
Feuern("PLAYER_TARGET_CHANGED")
pruefe("4 wieder leer", r1:GetText(), "")

-- 3. Angreifbar: MEINE Bedrohung bei diesem Gegner
pruefe("3 freundlich: Paar", table.concat({A.ProzentPaar("party1")}, ">"), "party1>target")
welt.angreifbar = {target = true}
pruefe("3 angreifbar: Paar", table.concat({A.ProzentPaar("target")}, ">"), "player>target")
welt.angreifbar = nil

-- 8. Farbe und Vorschau
local f = r1._textFarbe or r1._farbe or {}
pruefe("8 Farbe des Eintrags: rot", f[1], 0.2)
pruefe("8 Farbe des Eintrags: blau", f[3], 0.6)
local probe = {region = r2}
A.ProzentFuellen(probe, e, nil)
pruefe("8 Vorschau zeigt ein Beispiel", r2:GetText(), "87%")

-- 5. Geheim
u.UnitDetailedThreatSituation = function() return "GEHEIM", "GEHEIM", "GEHEIM", "GEHEIM", "GEHEIM" end
-- Die Marke der Stube ist eine Zeichenkette; an "%.0f" scheitert sie
-- dort, im Client ist ein Geheimwert eine Zahl. Gemessen wird darum,
-- WAS an SetFormattedText ging: der Wert selbst, ungelesen.
local ging = nil
local roh = r1.SetFormattedText
r1.SetFormattedText = function(self, f, wert) ging = {f, wert} self._text = "<" .. tostring(wert) .. ">" end
local ok = pcall(Feuern, "UNIT_THREAT_LIST_UPDATE", "target")
wahr("5 geheim wirft", ok)
wahr("5 geheim: nichts ging an den Text", type(ging) == "table")
if ging then
    pruefe("5 das Format rundet in der Maschine", ging[1], "%.0f%%")
    pruefe("5 der Geheimwert ging ungelesen hinein", ging[2], "GEHEIM")
end
r1.SetFormattedText = roh

-- 6. Ohne die Funktion / wirft
u.UnitDetailedThreatSituation = nil
ok = pcall(Feuern, "UNIT_THREAT_LIST_UPDATE", "target")
wahr("6 ohne die Funktion wirft", ok)
pruefe("6 ohne die Funktion leer", r1:GetText(), "")
u.UnitDetailedThreatSituation = function() error("wirft") end
ok = pcall(Feuern, "UNIT_THREAT_LIST_UPDATE", "target")
wahr("6 wirft die Funktion, wirft das Addon", ok)
pruefe("6 dann leer", r1:GetText(), "")

print(fehler == 0 and "---- aggroprozent_dry: alles gut" or ("---- aggroprozent_dry: " .. fehler .. " FEHLER"))
os.exit(fehler == 0 and 0 or 1)
