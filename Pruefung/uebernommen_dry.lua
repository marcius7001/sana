--[==[
Trockenlauf 0.161.0: "Übernommen" als Farbmarke, "Totgestellt" im
Statustext.

  1. Die Quelle "uebernommen" ist angemeldet, für Kasten, Rahmen, Text;
     der Katalog bietet Rand und Fläche, beide lila.
  2. Nicht übernommen: unsichtbar. Übernommen (UNIT_FACTION): sichtbar,
     in der Farbe des Indikators; nur der Betroffene.
  3. Eigene Farbe: die des Eintrags gilt.
  4. Geheime Antwort: die Maschine entscheidet (SetAlphaFromBoolean),
     kein Wurf; ohne die Methode bleibt die Marke aus.
  5. Totgestellt: Statustext "Totgestellt", nicht "Tot", nicht schwer;
     Balken und Texte behalten ihre Werte (W.Tot = false).
  6. Wirklich tot bleibt "Tot" und 0.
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
local bezaubert, gestellt = {}, {}
u.UnitIsCharmed = function(e) return bezaubert[e] or false end
u.UnitIsFeignDeath = function(e) return gestellt[e] or false end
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

local V, MI, W, I, Z = S.kern.vorlage, S.module.indikatoren, S.kern.werte,
    S.rahmen.indikator, S.module.zustand
local D = S.oberflaeche.designer

-- 1. Angemeldet, Katalog
local inListe = false
for _, q in ipairs(I.QUELLEN) do if q == "uebernommen" then inListe = true end end
wahr("1 Quelle nicht angemeldet", inListe)
for _, art in ipairs({"kasten", "rahmen", "text"}) do
    wahr("1 Art " .. art .. " nicht erlaubt", I.QuelleTraegt and I.QuelleTraegt("uebernommen", art))
end
wahr("1 Art symbol erlaubt", not (I.QuelleTraegt and I.QuelleTraegt("uebernommen", "symbol")))
pruefe("1 Name im Designer", D.QUELLE_NAME["uebernommen"], "Übernommen")
local rand, flaeche
for _, k in ipairs(D.KATALOG) do
    if k.name == "Übernommen (Rand)" then rand = k.vorgabe end
    if k.name == "Übernommen (Fläche)" then flaeche = k.vorgabe end
end
wahr("1 Katalog: Rand und Fläche", rand and flaeche)
if rand and flaeche then
    -- lila: mehr Blau als Grün, Rot dazwischen
    local f = rand.randFarbe
    wahr("1 Rand ist nicht lila", f[3] > f[1] and f[1] > f[2] and f[4] == 1)
    f = flaeche.farbe
    wahr("1 Fläche ist nicht lila und halb durchsichtig",
        f[3] > f[1] and f[1] > f[2] and f[4] > 0.2 and f[4] < 0.7)
end

local marke = V.Hinzufuegen("gruppe", {kennung = "tUeb", art = "kasten",
    quelle = "uebernommen", anker = "TOPLEFT", x = 0, y = 0, breite = 0, hoehe = 0,
    farbe = {0.64, 0.21, 0.93, 0.45}, kastenRadius = 0, randAn = false,
    randDicke = 1, randFarbe = {0, 0, 0, 1}, an = true, ebene = "flaeche"})
local status = V.Hinzufuegen("gruppe", {kennung = "tStatus", art = "text",
    quelle = "status", anker = "CENTER", x = 0, y = 0, breite = 80, hoehe = 12,
    farbe = {1, 1, 1, 1}, an = true, wert = ""})
V.Hinzufuegen("gruppe", {art = "lebensbalken", kennung = "tLB", quelle = "lebensbalken",
    anker = "TOPLEFT", x = 0, y = 0, breite = 0, hoehe = 20, ebene = "flaeche"})
V.Hinzufuegen("gruppe", {kennung = "tLeben", art = "text", quelle = "leben",
    anker = "CENTER", x = 0, y = 12, breite = 40, hoehe = 12, farbe = {1, 1, 1, 1},
    an = true, wert = ""})
pcall(MI.LauscherStellen)
S.rahmen.knopf.AlleAuffrischen("indikatoren")
S.kern.kampf.Nachholen()

local function Knopf(einheit)
    for _, k in ipairs(S.rahmen.gruppe.knoepfe) do
        if k.zustand.charakter == einheit then return k end
    end
end
local function Region(k, kennung)
    for _, e in ipairs(k.teile.indikatoren or {}) do
        if e.eintrag and e.eintrag.kennung == kennung then return e.teil.region end
    end
end
local k1, k2 = Knopf("party1"), Knopf("party2")
wahr("0 Knöpfe", k1 and k2)
if not (k1 and k2) then print("---- uebernommen_dry: " .. fehler .. " FEHLER") os.exit(1) end
local m1, m2 = Region(k1, marke.kennung), Region(k2, marke.kennung)
wahr("0 Marken an beiden Knöpfen", m1 and m2)

-- 2. Nicht übernommen / übernommen
-- DIE ATTRAPPE RECHNET SetAlphaFromBoolean NICHT AUS; gemessen wird,
-- WAS an die Maschine ging.
local function Leuchtet(r) return r._alphaBool and r._alphaBool[1] end
Feuern("UNIT_FACTION", "party1"); Feuern("UNIT_FACTION", "party2")
pruefe("2 frei: leuchtet", Leuchtet(m1), false)
bezaubert.party1 = true
Feuern("UNIT_FACTION", "party1")
pruefe("2 übernommen: leuchtet nicht", Leuchtet(m1), true)
pruefe("2 der Nachbar leuchtet mit", Leuchtet(m2), false)
bezaubert.party1 = nil
Feuern("UNIT_FLAGS", "party1")
pruefe("2 wieder frei", Leuchtet(m1), false)

-- 3. Eigene Farbe
marke.farbe = {0.1, 0.9, 0.2, 0.6}
bezaubert.party1 = true
S.rahmen.knopf.AlleAuffrischen("indikatoren"); S.kern.kampf.Nachholen()
m1 = Region(k1, marke.kennung)
-- Ein Kasten ist ein Rahmen aus Teilflächen; die Füllung ist eine
-- davon. Gesucht wird die, die genau die Farbe des Eintrags trägt.
local farbe = {}
for _, r in ipairs(m1._regionen or {}) do
    for _, feld in ipairs({"_farbe", "_vertex"}) do
        local f = r[feld]
        if type(f) == "table" and f[1] == 0.1 and f[2] == 0.9 then farbe = f end
    end
    if os.getenv("ZEIG") then print(r._farbe and r._farbe[1], r._farbe and r._farbe[2], r._vertex and r._vertex[1], r._vertex and r._vertex[2]) end
end
pruefe("3 eigene Farbe: rot", farbe[1], 0.1)
pruefe("3 eigene Farbe: grün", farbe[2], 0.9)
pruefe("3 leuchtet", Leuchtet(m1), true)
bezaubert.party1 = nil

-- 4. Geheime Antwort
u.UnitIsCharmed = function() return "GEHEIM" end
local ok = pcall(Feuern, "UNIT_FACTION", "party1")
wahr("4 geheim wirft", ok)
pruefe("4 geheim: der Geheimwert ging an die Maschine", Leuchtet(m1), "GEHEIM")
u.UnitIsCharmed = function(e) return bezaubert[e] or false end
Feuern("UNIT_FACTION", "party1")

-- 5. Totgestellt
local function Status(k) local r = Region(k, status.kennung) return r and r:GetText() or "?" end
local lb = k1.teile.lebensbalken and k1.teile.lebensbalken["tLB"]
local function LebenText(k) local r = Region(k, "tLeben") return r and r:GetText() or "?" end
welt.tot = true              -- so meldet es der Client womöglich auch im Totstellen
gestellt.party1 = true
Feuern("UNIT_HEALTH", "party1"); Feuern("UNIT_FLAGS", "party1")
pruefe("5 Statustext", Status(k1), "Totgestellt")
local wort, schwer = Z.StatusWort("party1")
pruefe("5 Wort", wort, "Totgestellt")
pruefe("5 nicht schwer", schwer, false)
pruefe("5 W.Tot", W.Tot("party1"), false)
pruefe("5 Lebensbalken behält den Wert", lb and lb._wert, 70)
pruefe("5 Lebenstext behält den Wert", LebenText(k1), "70")
-- der Nachbar ist wirklich tot
Feuern("UNIT_HEALTH", "party2"); Feuern("UNIT_FLAGS", "party2")
pruefe("6 der Nachbar ist tot", Status(k2), "Tot")
pruefe("6 W.Tot beim Nachbarn", W.Tot("party2"), true)
pruefe("6 Lebenstext des Nachbarn 0", LebenText(k2), "0")
-- steht wieder auf
gestellt.party1 = nil
welt.tot = false
Feuern("UNIT_HEALTH", "party1"); Feuern("UNIT_FLAGS", "party1")
pruefe("5 danach kein Statuswort", Status(k1) == "Totgestellt", false)
-- unlesbar / fehlend
u.UnitIsFeignDeath = function() return "GEHEIM" end
pruefe("5 unlesbar ist nicht totgestellt", W.Totgestellt("party1"), false)
u.UnitIsFeignDeath = nil
pruefe("5 ohne die Funktion nicht totgestellt", W.Totgestellt("party1"), false)

print(fehler == 0 and "---- uebernommen_dry: alles gut" or ("---- uebernommen_dry: " .. fehler .. " FEHLER"))
os.exit(fehler == 0 and 0 or 1)
