--[==[
Trockenlauf 0.143.0: die Manaampel (Module/Manaampel.lua).

Verlangt: "eine Tank-Ampel, mit der das Heilermana überwacht werden
kann: 100-80 % grün, 80-30 % gelb, 30-0 % rot" -- "Role Healer, Mana
überwachen, als Indikator".

  1. Eingetragen: beide Ladedateien, die Quelle mit ihren Arten, der
     Katalog, der Name der Quelle, der Befehl.
  2. Die Stufen: 80 und 30, in beiden Bereichen (0..1 und 0..100).
  3. Die Kurve sagt dasselbe wie die Stufen -- ausgewertet, wie der
     Client eine lineare Farbkurve auswertet, an vielen Stellen.
  4. Am Knopf: ein Heiler bekommt grün, gelb, rot; wer kein Heiler ist,
     nichts; eine UNLESBARE Rolle zeigt; Tote und Abwesende nichts.
  5. Der Wert geht UNGELESEN durch: UnitPowerPercent wird mit Kurve
     und für MANA (0) gefragt.
  6. Ohne Farbkurve: nur ein lesbarer Wert färbt, ein geheimer nichts.
  7. Die Vorschau des Designers (kein Charakter): grün.
  8. Die Farbenblind-Palette.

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
    verbunden = true, rolle = "NONE",
    vorhanden = {player = true},
    rollen = {party1 = "HEALER", party2 = "TANK", party3 = "DAMAGER",
        party4 = "HEALER"},
}
local S, u = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)

-- DER CLIENT, NACHGEBAUT: eine lineare Farbkurve auswerten.
local function Auswerten(kurve, x)
    local p = kurve._punkte
    if x <= p[1][1] then return p[1][2] end
    for i = 2, #p do
        if x <= p[i][1] then
            local a, b = p[i - 1], p[i]
            local t = (b[1] == a[1]) and 1 or (x - a[1]) / (b[1] - a[1])
            local function M(k) return a[2][k] + (b[2][k] - a[2][k]) * t end
            return {r = M("r"), g = M("g"), b = M("b")}
        end
    end
    return p[#p][2]
end
-- CreateColor der Stube gibt, was sie gibt; hier eine Farbe mit
-- lesbaren Feldern und GetRGBA, wie der Client.
u._G.CreateColor = function(r, g, b, a)
    local c = {r = r, g = g, b = b, a = a or 1}
    c.GetRGBA = function(self) return self.r, self.g, self.b, self.a or 1 end
    return c
end
local mana = {}             -- [einheit] = Anteil, oder "GEHEIM"
local gefragt = {}
local wirftMitKurve = false
u._G.UnitPowerPercent = function(einheit, typ, unmod, kurve)
    gefragt[#gefragt + 1] = {einheit, typ, unmod, kurve}
    local m = mana[einheit] or 1
    if kurve ~= nil then
        if wirftMitKurve then error("gesperrt") end
        local c = Auswerten(kurve, m == "GEHEIM" and 0.5 or m)
        local f = {r = c.r, g = c.g, b = c.b}
        f.GetRGBA = function(self) return self.r, self.g, self.b, 1 end
        return f
    end
    return m
end

for _, f in ipairs(welt.rahmen or {}) do
    for _, e in ipairs({"PLAYER_LOGIN", "PLAYER_ENTERING_WORLD"}) do
        if f._ereignisse and f._ereignisse[e] and f._skripte
            and f._skripte.OnEvent then
            pcall(f._skripte.OnEvent, f, e)
        end
    end
end
local M = S.module.manaampel
local I = S.rahmen.indikator
wahr("0 kein Modul", type(M) == "table")
if type(M) ~= "table" then print("1 Fehler") os.exit(1) end

local function Lies(pfad)
    local d = assert(io.open(WURZEL .. "/" .. pfad, "rb"))
    local t = d:read("*a"); d:close()
    return t
end
local function Nahe(a, b) return math.abs(a - b) < 0.02 end
local function IstFarbe(r, g, b, f)
    return type(r) == "number" and Nahe(r, f[1]) and Nahe(g, f[2]) and Nahe(b, f[3])
end

-------------------------------------------------
-- 1. Eingetragen
-------------------------------------------------
do
    for _, toc in ipairs({"Sana.toc", "Sana_Camelot.toc"}) do
        wahr("1 " .. toc .. " lädt Module\\Manaampel.lua nicht",
            Lies(toc):find("Module\\Manaampel.lua", 1, true) ~= nil)
    end
    local drin = false
    for _, q in ipairs(I.QUELLEN) do if q == "manaampel" then drin = true end end
    wahr("1 die Quelle ist nicht angemeldet", drin)
    local arten = I.QuellenArten("manaampel")
    wahr("1 Arten", type(arten) == "table" and arten.kasten and arten.rahmen
        and not arten.text)
    local D = S.oberflaeche.designer
    local eintrag = nil
    for _, e in ipairs(D.KATALOG) do
        if e.vorgabe and e.vorgabe.quelle == "manaampel" then eintrag = e end
    end
    wahr("1 kein Katalogeintrag", eintrag ~= nil)
    if eintrag then
        pruefe("1 Katalog: Name", eintrag.name, "Manaampel (Heiler)")
        pruefe("1 Katalog: Art", eintrag.vorgabe.art, "kasten")
        -- Rund: der Radius ist die halbe Kante.
        pruefe("1 Katalog: rund", eintrag.vorgabe.kastenRadius,
            eintrag.vorgabe.breite / 2)
        pruefe("1 Katalog: quadratisch", eintrag.vorgabe.breite, eintrag.vorgabe.hoehe)
    end
    pruefe("1 Name der Quelle", D.QUELLE_NAME["manaampel"], "Heilermana")
    gedruckt = {}
    u.SlashCmdList["SANA"]("mana")
    wahr("1 /sana mana sagt nichts zum Kurvenweg",
        table.concat(gedruckt, "\n"):find("Kurvenweg", 1, true) ~= nil)
    local ereignisse = table.concat(M.GueltigeEreignisse(), ",")
    wahr("1 UNIT_POWER_UPDATE fehlt", ereignisse:find("UNIT_POWER_UPDATE", 1, true))
    wahr("1 PLAYER_ROLES_ASSIGNED fehlt",
        ereignisse:find("PLAYER_ROLES_ASSIGNED", 1, true))
end

-------------------------------------------------
-- 2. Die Stufen
-------------------------------------------------
do
    pruefe("2 Grenze grün", M.GRUEN, 80)
    pruefe("2 Grenze gelb", M.GELB, 30)
    local FAELLE = {
        {1, "gruen"}, {0.8, "gruen"}, {0.7999, "gelb"}, {0.5, "gelb"},
        {0.3, "gelb"}, {0.2999, "rot"}, {0.01, "rot"}, {0, "rot"},
        {100, "gruen"}, {80, "gruen"}, {79.9, "gelb"}, {30, "gelb"},
        {29.9, "rot"}, {5, "rot"},
    }
    for _, f in ipairs(FAELLE) do
        pruefe("2 Stufe bei " .. f[1], M.Stufe(f[1]), f[2])
    end
end

-------------------------------------------------
-- 3. Die Kurve sagt dasselbe
-------------------------------------------------
do
    local k = M.Kurve()
    wahr("3 keine Kurve", k ~= nil)
    if k then
        pruefe("3 Typ der Kurve", k._typ, u._G.Enum.LuaCurveType.Linear)
        local P = M.Palette()
        local geprueft, falsch = 0, 0
        local function Probe(x)
            -- Nicht AUF der steilen Kante messen: dort mischt die
            -- Kurve zwei Farben, und das ist gewollt.
            local c = Auswerten(k, x)
            local f = P[M.Stufe(x)]
            geprueft = geprueft + 1
            if not IstFarbe(c.r, c.g, c.b, f) then
                falsch = falsch + 1
                if falsch <= 5 then melde("3 die Kurve weicht ab bei " .. x) end
            end
        end
        for i = 0, 100 do
            local x = i / 100
            if i ~= 30 and i ~= 80 then Probe(x) end
            Probe(x + 0.004)
        end
        Probe(0.2990); Probe(0.3001); Probe(0.7990); Probe(0.8001)
        for i = 2, 200 do
            local x = i / 2
            if x ~= 30 and x ~= 80 then Probe(x) end
        end
        Probe(29.9); Probe(30.01); Probe(79.9); Probe(80.01)
        wahr("3 zu wenige Proben", geprueft > 400)
    end
end

-------------------------------------------------
-- 4. bis 8. Am Knopf
-------------------------------------------------
local function Teil()
    local f = Stube.Attrappe("Texture")
    return {art = "kasten", flaeche = f, region = Stube.Attrappe("Frame")}, f
end
-- Die Texturattrappe führt die Farbe aus SetColorTexture in _farbe.
local function Letzte(f)
    local c = f._farbe
    if type(c) ~= "table" then return nil end
    return c[1], c[2], c[3], c[4]
end
do
    local P = M.FARBEN
    local teil, f = Teil()
    local eintrag = {farbe = {1, 1, 1, 1}}
    -- 4. Ein Heiler, drei Stufen.
    for _, fall in ipairs({{0.95, "gruen"}, {0.80, "gruen"}, {0.55, "gelb"},
        {0.30, "gelb"}, {0.12, "rot"}, {0, "rot"}}) do
        mana["party1"] = fall[1]
        M.Fuellen(teil, eintrag, "party1")
        local r, g, b, a = Letzte(f)
        wahr("4 Heiler bei " .. fall[1] .. " ist nicht " .. fall[2],
            IstFarbe(r, g, b, P[fall[2]]))
        pruefe("4 Deckkraft bei " .. fall[1], a, 1)
    end
    -- 5. Gefragt MIT Kurve, für Mana.
    local letzte = gefragt[#gefragt]
    pruefe("5 Einheit", letzte[1], "party1")
    pruefe("5 Typ ist nicht Mana", letzte[2], 0)
    wahr("5 ohne Kurve gefragt", letzte[4] ~= nil)
    -- Ein GEHEIMER Wert: die Kurve trägt ihn, nichts wird gelesen.
    mana["party1"] = "GEHEIM"
    local ok = pcall(M.Fuellen, teil, eintrag, "party1")
    wahr("5 ein geheimer Wert wirft", ok)
    wahr("5 ein geheimer Wert zeigt nichts", (select(4, Letzte(f))) == 1)
    mana["party1"] = 0.9

    -- Kein Heiler: nichts.
    for _, einheit in ipairs({"party2", "party3", "player"}) do
        mana[einheit] = 0.9
        M.Fuellen(teil, eintrag, einheit)
        pruefe("4 " .. einheit .. " ist kein Heiler und zeigt", (select(4, Letzte(f))), 0)
    end
    -- Die Rolle UNLESBAR: zeigen.
    welt.rollenGeheim = {party3 = true}
    M.Fuellen(teil, eintrag, "party3")
    pruefe("4 unlesbare Rolle versteckt", (select(4, Letzte(f))), 1)
    welt.rollenGeheim = nil
    -- Tot, abwesend.
    welt.tot = true
    M.Fuellen(teil, eintrag, "party1")
    pruefe("4 ein Toter zeigt", (select(4, Letzte(f))), 0)
    welt.tot = false
    welt.verbunden = false
    M.Fuellen(teil, eintrag, "party1")
    pruefe("4 ein Abwesender zeigt", (select(4, Letzte(f))), 0)
    welt.verbunden = true
    -- Die Deckkraft des Eintrags gilt.
    M.Fuellen(teil, {farbe = {1, 1, 1, 0.5}}, "party1")
    pruefe("4 die Deckkraft des Eintrags gilt nicht", (select(4, Letzte(f))), 0.5)

    -- 7. Die Vorschau.
    local t7, f7 = Teil()
    M.Fuellen(t7, eintrag, nil)
    local r, g, b, a = Letzte(f7)
    wahr("7 die Vorschau ist nicht grün", IstFarbe(r, g, b, P.gruen) and a == 1)

    -- Der Rand geht auch (Art "rahmen": vier Kanten).
    local kanten = {}
    for i = 1, 4 do kanten[i] = Stube.Attrappe("Texture") end
    mana["party4"] = 0.1
    M.Fuellen({art = "rahmen", kanten = kanten, region = Stube.Attrappe("Frame")},
        eintrag, "party4")
    for i = 1, 4 do
        local r4, g4, b4 = Letzte(kanten[i])
        wahr("4 Kante " .. i .. " ist nicht rot", IstFarbe(r4, g4, b4, P.rot))
    end

    -- 8. Farbenblind: eine andere Palette, eine eigene Kurve.
    local Dp = S.module.dispelbilder
    if type(Dp) == "table" and type(Dp.FarbenblindSetzen) == "function" then
        u._G.SanaProfile = u._G.SanaProfile or {}
        Dp.FarbenblindSetzen(true)
        mana["party1"] = 0.1
        M.Fuellen(teil, eintrag, "party1")
        r, g, b = Letzte(f)
        wahr("8 farbenblind: nicht die andere Palette",
            IstFarbe(r, g, b, M.FARBEN_BLIND.rot) and not IstFarbe(r, g, b, P.rot))

        -- 6. OHNE FARBKURVE -- gemessen an der blinden Palette nach
        -- einem Wechsel zurück, denn je Palette wird EINMAL gebaut.
        Dp.FarbenblindSetzen(false)
    end
end
-------------------------------------------------
-- 9. DIE GRENZEN SIND EINSTELLBAR (0.143.1)
--    "wir sollten die Stufen variabel machen in der Manaampel"
-------------------------------------------------
do
    local function G(e) local g, y = M.Grenzen(e) return g .. "/" .. y end
    pruefe("9 ohne Angabe", G({}), "80/30")
    pruefe("9 ohne Eintrag", G(nil), "80/30")
    pruefe("9 eigene", G({ampelGruen = 60, ampelGelb = 20}), "60/20")
    -- Gelb liegt immer UNTER grün.
    pruefe("9 verkehrt gestellt", G({ampelGruen = 30, ampelGelb = 50}), "30/29")
    pruefe("9 gleich gestellt", G({ampelGruen = 40, ampelGelb = 40}), "40/39")
    pruefe("9 außerhalb", G({ampelGruen = 150, ampelGelb = -5}), "99/1")
    pruefe("9 Unsinn", G({ampelGruen = "viel", ampelGelb = {}}), "80/30")
    pruefe("9 gebrochen", G({ampelGruen = 66.6, ampelGelb = 12.4}), "67/12")

    local P = M.FARBEN
    local teil, f = Teil()
    local eigen = {farbe = {1, 1, 1, 1}, ampelGruen = 60, ampelGelb = 20}
    local vorgabe = {farbe = {1, 1, 1, 1}}
    -- Dieselben Werte, andere Grenzen, andere Farbe.
    for _, fall in ipairs({{0.65, "gruen", "gelb"}, {0.25, "gelb", "rot"},
        {0.10, "rot", "rot"}, {0.90, "gruen", "gruen"}}) do
        mana["party1"] = fall[1]
        M.Fuellen(teil, eigen, "party1")
        local r, g, b = Letzte(f)
        wahr("9 eigene Grenzen bei " .. fall[1] .. ": nicht " .. fall[2],
            IstFarbe(r, g, b, P[fall[2]]))
        M.Fuellen(teil, vorgabe, "party1")
        r, g, b = Letzte(f)
        wahr("9 Vorgabe bei " .. fall[1] .. ": nicht " .. fall[3],
            IstFarbe(r, g, b, P[fall[3]]))
    end
    -- Je Grenzpaar EINE Kurve, und die wird wiederverwendet.
    local k1, k2 = M.Kurve(60, 20), M.Kurve(60, 20)
    wahr("9 dieselben Grenzen bauen zweimal", k1 ~= nil and k1 == k2)
    wahr("9 andere Grenzen teilen die Kurve", M.Kurve(60, 20) ~= M.Kurve(80, 30))
    local vorher = M.kurvenGebaut
    for _ = 1, 50 do M.Fuellen(teil, eigen, "party1") end
    pruefe("9 beim Füllen werden Kurven neu gebaut", M.kurvenGebaut, vorher)
    -- Die Kurve der eigenen Grenzen sagt, was die Stufen sagen.
    local falsch = 0
    for i = 0, 200 do
        local x = i / 200 + 0.0021
        if x < 1 then
            local c = Auswerten(k1, x)
            if not IstFarbe(c.r, c.g, c.b, P[M.Stufe(x, 60, 20)]) then
                falsch = falsch + 1
            end
        end
    end
    for i = 3, 199 do
        local x = i / 2 + 0.2
        local c = Auswerten(k1, x)
        if not IstFarbe(c.r, c.g, c.b, P[M.Stufe(x, 60, 20)]) then
            falsch = falsch + 1
        end
    end
    pruefe("9 die Kurve der eigenen Grenzen weicht ab", falsch, 0)
    -- Die Felder stehen in der Vorlage (sonst speichert sie niemand).
    local felder = {}
    for _, feld in ipairs(S.kern.vorlage.FELDER or {}) do felder[feld.name] = feld end
    if next(felder) then
        wahr("9 das Feld ampelGruen fehlt", felder["ampelGruen"] ~= nil)
        wahr("9 das Feld ampelGelb fehlt", felder["ampelGelb"] ~= nil)
    end
    wahr("9 kein Hilfetext zu Grün",
        type(S.oberflaeche.hilfe["designer"]["Grün ab (% Mana)"]) == "string")
    wahr("9 kein Hilfetext zu Gelb",
        type(S.oberflaeche.hilfe["designer"]["Gelb ab (% Mana)"]) == "string")
end

-- 6. Eine eigene Welt, in der es keine Farbkurve gibt.
do
    local welt2 = {}
    for k, v in pairs(welt) do welt2[k] = v end
    welt2.rahmen = nil
    welt2.keineFarbkurve = true
    local S2, u2 = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt2)
    local wert = 0.5
    u2._G.UnitPowerPercent = function(_, _, _, kurve)
        wahr("6 ohne Farbkurve wird MIT Kurve gefragt", kurve == nil)
        return wert
    end
    local M2 = S2.module.manaampel
    local teil, f = Teil()
    local eintrag = {farbe = {1, 1, 1, 1}}
    for _, fall in ipairs({{0.9, "gruen"}, {0.5, "gelb"}, {0.1, "rot"},
        {90, "gruen"}, {50, "gelb"}, {10, "rot"}}) do
        wert = fall[1]
        M2.Fuellen(teil, eintrag, "party1")
        local r, g, b, a = Letzte(f)
        wahr("6 lesbar " .. fall[1] .. " ist nicht " .. fall[2],
            IstFarbe(r, g, b, M2.FARBEN[fall[2]]) and a == 1)
    end
    wert = "GEHEIM"
    local ok = pcall(M2.Fuellen, teil, eintrag, "party1")
    wahr("6 ein geheimer Wert ohne Kurve wirft", ok)
    pruefe("6 ein geheimer Wert ohne Kurve zeigt", (select(4, Letzte(f))), 0)
    wahr("6 der Bericht nennt den Grund nicht",
        table.concat(M2.Bericht(), "\n"):find("CreateColorCurve fehlt", 1, true) ~= nil)
end

print(fehler == 0 and "---- manaampel_dry: alles gut"
    or ("---- manaampel_dry: " .. fehler .. " Fehler"))
os.exit(fehler == 0 and 0 or 1)
