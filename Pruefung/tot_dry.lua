--[==[
Trockenlauf 0.157.1: bei Tod stehen Leben und Ressource auf 0.

Verlangt: "bei Tod sollte Gesundheitstext, -balken sowie
Ressourcenbalken und -text auf 0 gesetzt werden".

  1. Lebendig: Balken und Texte tragen die Werte des Clients.
  2. Stirbt (UNIT_HEALTH): alle vier auf 0 -- auch die Ressource, für
     die beim Sterben kein eigenes Ereignis kommt.
  3. Nur der betroffene Charakter wird neu gestellt.
  4. Ohne Wechsel kein zweites Neustellen der Ressource.
  5. Lebt wieder: die Werte des Clients sind zurück.
  6. Geist zählt wie tot.
  7. Unlesbare Antwort: nicht tot -- der Wert des Clients steht da.
  8. Ein Ressourcenereignis am Toten lässt den Balken auf 0.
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

local V, MI, W = S.kern.vorlage, S.module.indikatoren, S.kern.werte
local tl = V.Hinzufuegen("gruppe", {kennung = "tLeben", art = "text", quelle = "leben",
    anker = "CENTER", x = 0, y = 0, breite = 40, hoehe = 12, farbe = {1, 1, 1, 1},
    an = true, wert = ""})
local tk = V.Hinzufuegen("gruppe", {kennung = "tKraft", art = "text", quelle = "kraft",
    anker = "CENTER", x = 0, y = -12, breite = 40, hoehe = 12, farbe = {1, 1, 1, 1},
    an = true, wert = ""})
-- Weder Lebens- noch Ressourcenbalken stehen in jeder Vorgabe: je
-- einen anlegen (Art und Quelle heißen wie der Satz am Knopf).
V.Hinzufuegen("gruppe", {art = "lebensbalken", kennung = "tLB", quelle = "lebensbalken",
    anker = "TOPLEFT", x = 0, y = 0, breite = 0, hoehe = 20, ebene = "flaeche"})
V.Hinzufuegen("gruppe", {art = "ressourcen", kennung = "tRB", quelle = "ressourcen",
    anker = "BOTTOMLEFT", x = 0, y = 0, breite = 0, hoehe = 4, ebene = "flaeche"})
pcall(MI.LauscherStellen)
S.rahmen.knopf.AlleAuffrischen("indikatoren")
S.kern.kampf.Nachholen()

local function Knopf(einheit)
    for _, k in ipairs(S.rahmen.gruppe.knoepfe) do
        if k.zustand.charakter == einheit then return k end
    end
end
local function Balken(k, name)
    local satz = k.teile[name]
    if type(satz) ~= "table" then return nil end
    return satz[name == "lebensbalken" and "tLB" or "tRB"]
end
local function Text(k, kennung)
    for _, e in ipairs(k.teile.indikatoren or {}) do
        if e.eintrag and e.eintrag.kennung == kennung then return e.teil.region:GetText() end
    end
    return "(kein Indikator)"
end
local k1, k2 = Knopf("party1"), Knopf("party2")
wahr("0 Knöpfe für party1 und party2", k1 and k2)
wahr("0 W.Tot fehlt", type(W.Tot) == "function")
if not (k1 and k2) then print("---- tot_dry: " .. fehler .. " FEHLER") os.exit(1) end
local lb, rb = Balken(k1, "lebensbalken"), Balken(k1, "ressourcen")
wahr("0 Lebensbalken und Ressourcenbalken da", lb and rb)
local kL, kK = tl.kennung, tk.kennung

-- 1. Lebendig
Feuern("UNIT_HEALTH", "party1"); Feuern("UNIT_POWER_UPDATE", "party1", "MANA")
pruefe("1 Lebensbalken", lb._wert, 70)
pruefe("1 Ressourcenbalken", rb._wert, 40)
pruefe("1 Lebenstext", Text(k1, kL), "70")
pruefe("1 Ressourcentext", Text(k1, kK), "40")
pruefe("1 W.Tot", W.Tot("party1"), false)

-- 2. Stirbt: NUR ein Lebensereignis, keines für die Ressource
local rufe = 0
local roh = rb.SetValue
rb.SetValue = function(self, ...) rufe = rufe + 1 return roh(self, ...) end
welt.tot = true
Feuern("UNIT_HEALTH", "party1")
pruefe("2 Lebensbalken auf 0", lb._wert, 0)
pruefe("2 Ressourcenbalken auf 0", rb._wert, 0)
pruefe("2 Lebenstext auf 0", Text(k1, kL), "0")
pruefe("2 Ressourcentext auf 0", Text(k1, kK), "0")
pruefe("2 der Höchstwert bleibt", select(2, lb:GetMinMaxValues()), 100)

-- 3. Der Nachbar wurde nicht angefasst
pruefe("3 party2 Lebensbalken unberührt", Balken(k2, "lebensbalken")._wert, 70)
pruefe("3 party2 Ressourcenbalken unberührt", Balken(k2, "ressourcen")._wert, 40)

-- 4. Ohne Wechsel kein zweites Neustellen der Ressource
local davor = rufe
Feuern("UNIT_HEALTH", "party1")
Feuern("UNIT_HEALTH", "party1")
pruefe("4 Ressource ohne Wechsel neu gestellt", rufe, davor)

-- 8. Ein Ressourcenereignis am Toten
welt.kraft = 55
Feuern("UNIT_POWER_UPDATE", "party1", "MANA")
pruefe("8 Ressourcenbalken bleibt 0", rb._wert, 0)
pruefe("8 Ressourcentext bleibt 0", Text(k1, kK), "0")

-- 5. Lebt wieder
welt.tot = false
welt.leben = 35
Feuern("UNIT_HEALTH", "party1")
pruefe("5 Lebensbalken zurück", lb._wert, 35)
pruefe("5 Ressourcenbalken zurück", rb._wert, 55)
pruefe("5 Lebenstext zurück", Text(k1, kL), "35")
pruefe("5 Ressourcentext zurück", Text(k1, kK), "55")

-- 6. Geist (hat beim Client 1 Leben)
welt.geist = true
welt.leben = 1
Feuern("UNIT_HEALTH", "party1")
pruefe("6 Geist: Lebensbalken 0", lb._wert, 0)
pruefe("6 Geist: Lebenstext 0", Text(k1, kL), "0")
pruefe("6 Geist: Ressourcenbalken 0", rb._wert, 0)
welt.geist = false
welt.leben = 80
Feuern("UNIT_HEALTH", "party1")
pruefe("6 danach wieder da", lb._wert, 80)

-- 7. Unlesbar: nicht tot
local alt = u.UnitIsDeadOrGhost
u.UnitIsDeadOrGhost = function() return "GEHEIM" end
pruefe("7 unlesbar ist nicht tot", W.Tot("party1"), false)
Feuern("UNIT_HEALTH", "party1")
pruefe("7 unlesbar: der Wert des Clients", lb._wert, 80)
u.UnitIsDeadOrGhost = function() error("wirft") end
pruefe("7 wirft: nicht tot", W.Tot("party1"), false)
pruefe("7 ohne Charakter", W.Tot(nil), false)
u.UnitIsDeadOrGhost = alt
rb.SetValue = roh

print(fehler == 0 and "---- tot_dry: alles gut" or ("---- tot_dry: " .. fehler .. " FEHLER"))
os.exit(fehler == 0 and 0 or 1)
