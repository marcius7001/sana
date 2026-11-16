--[==[
Trockenlauf Gesundheitswarnung (0.123.0, Module/Warnung).

  1. Die Quelle ist angemeldet, für Rand und Kasten, und steht in
     beiden Ladedateien.
  2. Vorschau: voll sichtbar, in der Farbe des Indikators.
  3. Am Charakter: das Ergebnis der Kurve geht UNGELESEN in SetAlpha
     aller vier Kanten -- geprüft mit einem Wert, der jeden Vergleich
     wirft.
  4. Die Kurve: linear, vier Punkte, Kante an der Schwelle, gestreckt
     mit der Skala des Lebensbalkens desselben Rahmens. Je (Skala,
     Schwelle) eine, nicht bei jedem Füllen eine neue.
  5. Tote und Abwesende: Deckkraft 0, die Kurve wird nicht gefragt.
  6. Ohne Kurven: Vergleich, solange lesbar; sonst bleibt alles stehen.
  7. Animation über die Felder der Bedrohung; Lösen räumt beides.
  8. Kasten und Zierrahmen bekommen die Deckkraft auch.
  9. Vorlage, Katalog, Designerreihen, Befehl.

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
local welt = {print = function(...) gedruckt[#gedruckt + 1] = table.concat({...}, " ") end,
    gruppe = 5, leben = 70, lebenMax = 100,
    name = "Nolaf", reich = "Thrall", klasse = "PRIEST", kraftTyp = 0,
    kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
    verbunden = true, tot = false, geist = false, rolle = "HEALER"}
local S, u = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)
for _, f in ipairs(welt.rahmen or {}) do
    if f._ereignisse and f._ereignisse["PLAYER_LOGIN"] and f._skripte and f._skripte.OnEvent then
        pcall(f._skripte.OnEvent, f, "PLAYER_LOGIN")
    end
end

local Wa, I, V, A = S.module.warnung, S.rahmen.indikator, S.kern.vorlage, S.kern.aussehen
wahr("0 kein Modul", type(Wa) == "table")

-- Ein Wert, den man nicht ansehen darf: jeder Vergleich und jede
-- Rechnung wirft. Nur weiterreichen geht.
local function Wirft() error("GEHEIMWERT GELESEN", 2) end
local GEHEIM = setmetatable({}, {__lt = Wirft, __le = Wirft, __add = Wirft,
    __sub = Wirft, __mul = Wirft, __div = Wirft, __unm = Wirft,
    __concat = Wirft, __tostring = Wirft, __call = Wirft})

local eltern = u.CreateFrame("Frame")
local function Neu(zusatz)
    local e = {kennung = "w" .. tostring(math.random(1e9)), art = "rahmen",
        quelle = "warnung", anker = "TOPLEFT", x = 0, y = 0, breite = 0, hoehe = 0,
        farbe = {0.2, 0.4, 0.6, 1}, an = true, warnSchwelle = 35, aggroEffekt = "aus",
        aggroTempo = 100, aggroGleichtakt = true}
    for k, v in pairs(zusatz or {}) do e[k] = v end
    local t = I.Anlegen(eltern, e)
    I.Stellen(t, e, eltern)
    return t, e
end
local function Alphas(t)
    local a = {}
    -- Die Stufe steht im ALPHA DER FARBE (0.123.5) -- der einzige Weg,
    -- der in der Sichtprobe unter der laufenden Animation ausblendete.
    for i = 1, 4 do
        local v = t.kanten and t.kanten[i] and t.kanten[i]._farbe
        a[i] = v and v[4]
    end
    return a
end
local function Alle(t, soll)
    local a = Alphas(t)
    return a[1] == soll and a[2] == soll and a[3] == soll and a[4] == soll
end
local function Kurvenzahl() return #(welt.prozentKurven or {}) end

-------------------------------------------------
-- 1. Anmeldung
-------------------------------------------------
do
    local da = false
    for _, q in ipairs(I.QUELLEN or {}) do if q == "warnung" then da = true end end
    wahr("1 die Quelle ist nicht angemeldet", da)
    local arten = I.QuellenArten("warnung") or {}
    wahr("1 Arten", arten.rahmen == true and arten.kasten == true and arten.text == nil)
    local ev = I.QuellenEreignisse("warnung") or {}
    local hat = {}
    for _, e in ipairs(ev) do hat[e] = true end
    wahr("1 UNIT_HEALTH fehlt", hat["UNIT_HEALTH"])
    wahr("1 UNIT_CONNECTION fehlt", hat["UNIT_CONNECTION"])
    for _, toc in ipairs({"Sana.toc", "Sana_Camelot.toc"}) do
        local f = assert(io.open(WURZEL .. "/" .. toc, "rb"))
        local s = f:read("*a"); f:close()
        local a = s:find("Module\\Aggro.lua", 1, true)
        local w = s:find("Module\\Warnung.lua", 1, true)
        wahr("1 " .. toc .. ": Warnung fehlt oder steht vor Aggro", a and w and w > a)
    end
end

-------------------------------------------------
-- 2. Vorschau
-------------------------------------------------
local t, e = Neu()
do
    wahr("2 kein Rahmen mit vier Kanten", type(t.kanten) == "table" and #t.kanten == 4)
    local vorher = Kurvenzahl()
    -- Ein Teil aus dem Vorrat kann unsichtbar ankommen.
    Wa.Deckkraft(t, 0)
    wahr("2 Deckkraft greift nicht", Alle(t, 0))
    I.Fuellen(t, e, nil, "gruppe")
    wahr("2 Vorschau nicht voll sichtbar", Alle(t, 1))
    pruefe("2 die Vorschau fragt keine Kurve", Kurvenzahl(), vorher)
    local f = t.kanten[1]._farbe or {}
    wahr("2 Vorschau nicht in der Farbe des Indikators: " .. tostring(f[1]) .. "/" .. tostring(f[2]),
        f[1] == 0.2 and f[2] == 0.4 and f[3] == 0.6)
end

-------------------------------------------------
-- 3. Ungelesen in die Deckkraft
-------------------------------------------------
do
    welt.prozent = GEHEIM
    local ok, err = pcall(I.Fuellen, t, e, "player", "gruppe")
    wahr("3 das Füllen hat den Geheimwert angefasst: " .. tostring(err), ok)
    wahr("3 der Kurvenwert steht nicht auf allen vier Kanten", Alle(t, GEHEIM))
    pruefe("3 über die Kurve gezählt", Wa.perKurve, 1)
    pruefe("3 nicht über den Vergleich", Wa.perVergleich, 0)
    welt.prozent = 0
    I.Fuellen(t, e, "player", "gruppe")
    wahr("3 ein neuer Wert kommt nicht an", Alle(t, 0))
end

-------------------------------------------------
-- 4. Die Kurve: beide Bereiche in einer (0.123.2)
-------------------------------------------------
do
    local k = welt.prozentKurven[#welt.prozentKurven]
    wahr("4 keine Kurve gereicht", type(k) == "table")
    pruefe("4 Kurvenart linear", k._typ, u.Enum.LuaCurveType.Linear)
    pruefe("4 acht Punkte", #k._punkte, 8)
    local p = k._punkte
    for i = 2, #p do
        wahr("4 Punkt " .. i .. " liegt nicht rechts vom vorigen", p[i][1] > p[i - 1][1])
    end
    -- Was die Kurve an einer Stelle sagt -- linear zwischen den Punkten.
    local function Wert(pk, x)
        if x <= pk[1][1] then return pk[1][2] end
        for i = 2, #pk do
            if x <= pk[i][1] then
                local t = (x - pk[i - 1][1]) / (pk[i][1] - pk[i - 1][1])
                return pk[i - 1][2] + (pk[i][2] - pk[i - 1][2]) * t
            end
        end
        return pk[#pk][2]
    end
    -- Schwelle 35. Bereich 0..1:
    pruefe("4 [0..1] 10 % warnt nicht", Wert(p, 0.10), 1)
    pruefe("4 [0..1] 34 % warnt nicht", Wert(p, 0.34), 1)
    pruefe("4 [0..1] 35 % warnt", Wert(p, 0.35), 0)
    pruefe("4 [0..1] 80 % warnt", Wert(p, 0.80), 0)
    pruefe("4 [0..1] voll warnt", Wert(p, 1.0), 0)
    -- Bereich 0..100:
    pruefe("4 [0..100] 10 % warnt nicht", Wert(p, 10), 1)
    pruefe("4 [0..100] 34 % warnt nicht", Wert(p, 34), 1)
    pruefe("4 [0..100] 35 % warnt", Wert(p, 35), 0)
    pruefe("4 [0..100] 80 % warnt", Wert(p, 80), 0)
    pruefe("4 [0..100] voll warnt", Wert(p, 100), 0)
    -- Dieselbe Regel für den lesbaren Wert.
    for _, f in ipairs({{0.1, true}, {0.34, true}, {0.35, false}, {1, false},
        {10, true}, {34.9, true}, {35, false}, {100, false}}) do
        pruefe("4 Warnt(" .. f[1] .. ")", Wa.Warnt(f[1], 35), f[2])
        pruefe("4 Kurve und Vergleich sind sich bei " .. f[1] .. " nicht einig",
            Wert(p, f[1]) == 1, f[2])
    end
    -- Auch an den Rändern des erlaubten Bereichs bleibt sie geordnet.
    for _, sw in ipairs({5, 50, 95}) do
        local q = Wa.Punkte(sw)
        for i = 2, #q do
            wahr("4 Schwelle " .. sw .. ": Punkt " .. i .. " nicht aufsteigend", q[i][1] > q[i - 1][1])
        end
        pruefe("4 Schwelle " .. sw .. ": voll [0..1]", Wert(q, 1), 0)
        pruefe("4 Schwelle " .. sw .. ": voll [0..100]", Wert(q, 100), 0)
        pruefe("4 Schwelle " .. sw .. ": knapp darunter [0..100]", Wert(q, sw - 1), 1)
        pruefe("4 Schwelle " .. sw .. ": knapp darunter [0..1]", Wert(q, (sw - 1) / 100), 1)
    end

    -- Dieselbe Schwelle: dieselbe Kurve, keine neue.
    I.Fuellen(t, e, "player", "gruppe")
    wahr("4 je Füllen eine neue Kurve", welt.prozentKurven[#welt.prozentKurven] == k)
    e.warnSchwelle = 50
    I.Fuellen(t, e, "player", "gruppe")
    local k2 = welt.prozentKurven[#welt.prozentKurven]
    wahr("4 andere Schwelle, dieselbe Kurve", k2 ~= k)
    pruefe("4 Schwelle 50: 40 % warnt nicht", Wert(k2._punkte, 0.4), 1)
    e.warnSchwelle = 35
    pruefe("4 Schwelle begrenzt unten", Wa.Schwelle({warnSchwelle = 1}), 5)
    pruefe("4 Schwelle begrenzt oben", Wa.Schwelle({warnSchwelle = 400}), 95)
    pruefe("4 Schwelle ohne Angabe", Wa.Schwelle({}), 35)
    -- Die Einstellung am Lebensbalken wird nicht mehr gefragt.
    pruefe("4 es gibt noch eine Skalierung", Wa.Skala, nil)
end

-------------------------------------------------
-- 5. Tote und Abwesende
-------------------------------------------------
do
    welt.prozent = 1
    I.Fuellen(t, e, "player", "gruppe")
    wahr("5 Ausgangslage", Alle(t, 1))
    local vorher = Kurvenzahl()
    welt.tot = true
    I.Fuellen(t, e, "player", "gruppe")
    wahr("5 ein Toter warnt", Alle(t, 0))
    pruefe("5 für einen Toten wird die Kurve gefragt", Kurvenzahl(), vorher)
    welt.tot = false
    I.Fuellen(t, e, "player", "gruppe")
    wahr("5 wieder lebendig warnt er nicht wieder", Alle(t, 1))
    vorher = Kurvenzahl()
    welt.verbunden = false
    I.Fuellen(t, e, "player", "gruppe")
    wahr("5 ein Abwesender warnt", Alle(t, 0))
    pruefe("5 für einen Abwesenden wird die Kurve gefragt", Kurvenzahl(), vorher)
    welt.verbunden = true
end

-------------------------------------------------
-- 6. Ohne Kurven, und wenn alles wirft
-------------------------------------------------
do
    -- Wirft die Abfrage, bleibt stehen, was galt.
    welt.prozent = 1
    I.Fuellen(t, e, "player", "gruppe")
    welt.prozentWirft = true
    welt.prozent = 0
    local ok = pcall(I.Fuellen, t, e, "player", "gruppe")
    wahr("6 das Füllen wirft mit", ok)
    wahr("6 nach einem Wurf steht nicht mehr der letzte Wert", Alle(t, 1))
    welt.prozentWirft = false

    -- Ein Client ohne Zahlkurven: Vergleich, solange lesbar.
    local erzeuger = u.C_CurveUtil.CreateCurve
    u.C_CurveUtil.CreateCurve = nil
    local e2 = {}
    for k, v in pairs(e) do e2[k] = v end
    e2.warnSchwelle = 40                       -- eine Kurve, die es noch nicht gibt
    local vergleiche = Wa.perVergleich
    welt.prozent = 0.2
    I.Fuellen(t, e2, "player", "gruppe")
    wahr("6 ohne Kurve: 20 % warnt nicht", Alle(t, 1))
    welt.prozent = 0.8
    I.Fuellen(t, e2, "player", "gruppe")
    wahr("6 ohne Kurve: 80 % warnt", Alle(t, 0))
    welt.prozent = 0.4
    I.Fuellen(t, e2, "player", "gruppe")
    wahr("6 ohne Kurve: genau an der Schwelle warnt", Alle(t, 0))
    welt.prozent = 20
    I.Fuellen(t, e2, "player", "gruppe")
    wahr("6 ohne Kurve: 20 von 100 warnt nicht", Alle(t, 1))
    welt.prozent = 80
    I.Fuellen(t, e2, "player", "gruppe")
    wahr("6 ohne Kurve: 80 von 100 warnt", Alle(t, 0))
    pruefe("6 über den Vergleich gezählt", Wa.perVergleich, vergleiche + 5)
    -- Ein gescheiterter Bau wird gemerkt, nicht bei jedem Füllen
    -- wiederholt -- auch wenn der Erzeuger wieder da ist.
    u.C_CurveUtil.CreateCurve = erzeuger
    local vorher = Kurvenzahl()
    I.Fuellen(t, e2, "player", "gruppe")
    pruefe("6 ein gescheiterter Bau wird wiederholt", Kurvenzahl(), vorher)
    -- Geheim und keine Kurve: nichts anfassen.
    welt.prozent = 0.1
    I.Fuellen(t, e2, "player", "gruppe")
    wahr("6 Ausgangslage geheim", Alle(t, 1))
    local alt = S.kern.werte.Lesbar
    S.kern.werte.Lesbar = function(w) if w == 0.9 then return false end return alt(w) end
    welt.prozent = 0.9
    I.Fuellen(t, e2, "player", "gruppe")
    S.kern.werte.Lesbar = alt
    wahr("6 ein unlesbarer Wert wurde verglichen", Alle(t, 1))
    local z = Wa.Bericht()
    wahr("6 Bericht zu kurz", type(z) == "table" and #z >= 7)
    wahr("6 der unlesbare Wert ist nicht gezählt", Wa.unlesbar >= 1)
    wahr("6 der Wurf ist nicht gezählt", Wa.geworfen >= 1 and Wa.letzterFehler ~= nil)
    wahr("6 kein Setter gezählt", Wa.setzerGut > 0)
    pruefe("6 abgelehnte Setter", Wa.setzerSchlecht, 0)
    -- Lehnt der Setter ab, wird das gezählt und nicht verschluckt.
    local kante = t.kanten[1]
    local echt = kante.SetColorTexture
    kante.SetColorTexture = function() error("kein Geheimwert erlaubt") end
    wahr("6 Deckkraft meldet die Ablehnung nicht", Wa.Deckkraft(t, 0) == false)
    kante.SetColorTexture = echt
    pruefe("6 die Ablehnung ist gezählt", Wa.setzerSchlecht, 1)
    wahr("6 der Grund fehlt", tostring(Wa.letzterFehler):find("kein Geheimwert", 1, true) ~= nil)
end

-------------------------------------------------
-- 7. Animation und Lösen
-------------------------------------------------
do
    local tp, ep = Neu({aggroEffekt = "pulsieren"})
    welt.prozent = 0.5
    I.Fuellen(tp, ep, "player", "gruppe")
    local g = tp.sanaAggroAnim
    wahr("7 keine Animation angelegt", g ~= nil)
    wahr("7 die Animation läuft nicht", g and g:IsPlaying())
    wahr("7 die Stufe steht nicht auf den Kanten", Alle(tp, 0.5))
    -- Die Animation spielt den RAHMEN, die Stufe die Texturen.
    wahr("7 die Stufe steht auf dem Rahmen statt auf den Kanten", tp.region._alpha ~= 0.5)
    -- SetAlpha der Linien bleibt unangetastet: nur die Scheitelfarbe.
    wahr("7 die Stufe steht in SetAlpha der Kante", tp.kanten[1]._alpha ~= 0.5)
    wahr("7 die Stufe steht in der Scheitelfarbe", (tp.kanten[1]._vertex or {})[4] ~= 0.5)
    wahr("7 die Farbe selbst ging verloren", tp.kanten[1]._farbe[1] == 0.2
        and tp.kanten[1]._farbe[2] == 0.4 and tp.kanten[1]._farbe[3] == 0.6)
    I.Loesen(tp)
    wahr("7 nach dem Lösen läuft die Animation weiter", not (g and g:IsPlaying()))
    pruefe("7 nach dem Lösen ist der Rahmen nicht voll", tp.region._alpha, 1)

    local ta, ea = Neu({aggroEffekt = "aus"})
    I.Fuellen(ta, ea, "player", "gruppe")
    wahr("7 \"aus\" spielt trotzdem", not (ta.sanaAggroAnim and ta.sanaAggroAnim:IsPlaying()))
end

-------------------------------------------------
-- 8. Kasten und Zierrahmen
-------------------------------------------------
do
    local tk, ek = Neu({art = "kasten", breite = 0, hoehe = 3, anker = "TOP"})
    welt.prozent = 0.25
    I.Fuellen(tk, ek, "player", "gruppe")
    wahr("8 kein Kasten", tk.flaeche ~= nil)
    pruefe("8 die Fläche des Kastens", tk.flaeche and (tk.flaeche._farbe or {})[4], 0.25)

    -- Ein Zierrahmen wird nur an der festen Quelle gezeichnet; an der
    -- Warnung gibt es keinen, der neben der Stufe stehenbliebe.
    local tz, ez = Neu({zierrahmen = "Gold"})
    I.Fuellen(tz, ez, "player", "gruppe")
    wahr("8 an der Warnung steht ein sichtbarer Zierrahmen",
        tz.zier == nil or not tz.zier:IsShown())
    wahr("8 die Kanten tragen die Stufe nicht", Alle(tz, 0.25))
end

-------------------------------------------------
-- 8a. Das Alpha der eingestellten Farbe steckt in der Kurve (0.123.5)
-------------------------------------------------
do
    local th, eh = Neu({farbe = {1, 0, 0, 0.5}})
    I.Fuellen(th, eh, nil, "gruppe")
    wahr("8a Vorschau zeigt nicht das Alpha der Farbe", Alle(th, 0.5))
    welt.prozent = 0.77
    I.Fuellen(th, eh, "player", "gruppe")
    local k = welt.prozentKurven[#welt.prozentKurven]
    pruefe("8a die Kurve liefert unter der Schwelle nicht 0,5", k._punkte[1][2], 0.5)
    pruefe("8a zweiter Bereich", k._punkte[5][2], 0.5)
    pruefe("8a über der Schwelle nicht 0", k._punkte[3][2], 0)
    wahr("8a der Kurvenwert kommt nicht an", Alle(th, 0.77))
    -- Ohne Kurve: lesbar und unter der Schwelle -> das Alpha der Farbe.
    local erzeuger = u.C_CurveUtil.CreateCurve
    u.C_CurveUtil.CreateCurve = nil
    eh.warnSchwelle = 60                       -- eine Kurve, die es noch nicht gibt
    welt.prozent = 0.1
    I.Fuellen(th, eh, "player", "gruppe")
    u.C_CurveUtil.CreateCurve = erzeuger
    wahr("8a ohne Kurve nicht das Alpha der Farbe", Alle(th, 0.5))
    -- Ein Lauflicht pulsiert an der Warnung stattdessen.
    local tl, el = Neu({aggroEffekt = "lauflicht"})
    welt.prozent = 0.3
    I.Fuellen(tl, el, "player", "gruppe")
    wahr("8a Lauflicht: keine Alpha-Animation", tl.sanaAggroAnim and tl.sanaAggroAnim:IsPlaying())
    wahr("8a Lauflicht: das Lauflicht läuft",
        not (tl.sanaAggroLauf and tl.sanaAggroLauf:IsPlaying()))
    pruefe("8a der Eintrag wurde umgeschrieben", el.aggroEffekt, "lauflicht")
    wahr("8a Lauflicht: die Stufe fehlt", Alle(tl, 0.3))
end

-------------------------------------------------
-- 8b. Die Rahmendicke (0.123.1): "es fehlt die Rahmendicke"
-------------------------------------------------
do
    local function Dicken(tt)
        return tt.kanten[1]:GetHeight(), tt.kanten[2]:GetHeight(),
            tt.kanten[3]:GetWidth(), tt.kanten[4]:GetWidth()
    end
    -- Die Maße sind auf Bildpunkte gerastet (Kern/Pixel): verglichen
    -- wird darum mit der Dicke EINES Bildpunkts, nicht mit der Zahl.
    local t1 = Neu()
    local px = (Dicken(t1))
    local function Punkte(tt)
        local o, un, l, r = Dicken(tt)
        local function n(v) return math.floor(v / px + 0.5) end
        return n(o), n(un), n(l), n(r)
    end
    wahr("8b ohne Angabe keine Linie", px > 0 and px < 2)
    local o, un, l, r = Punkte(t1)
    wahr("8b ohne Angabe nicht ein Bildpunkt", o == 1 and un == 1 and l == 1 and r == 1)
    o, un, l, r = Punkte(Neu({randDicke = 3}))
    wahr("8b Dicke 3 kommt nicht an allen vier Kanten an: " .. o .. "/" .. un .. "/" .. l .. "/" .. r,
        o == 3 and un == 3 and l == 3 and r == 3)
    local acht = (Dicken(Neu({randDicke = 8})))
    pruefe("8b begrenzt nach oben", (Dicken(Neu({randDicke = 99}))), acht)
    wahr("8b Dicke 8 ist nicht stärker als Dicke 6", acht > (Dicken(Neu({randDicke = 6}))))
    pruefe("8b begrenzt nach unten", (Punkte(Neu({randDicke = 0}))), 1)
    -- Auch an den anderen Rahmen, nicht nur an der Warnung.
    pruefe("8b die Bedrohung nimmt die Dicke", (Punkte(Neu({quelle = "aggro", randDicke = 4}))), 4)
    -- Ein Teil aus dem Vorrat: nach dick wieder dünn.
    local tw, ew = Neu({randDicke = 5})
    ew.randDicke = 1
    I.Stellen(tw, ew, eltern)
    pruefe("8b nach 5 wieder 1", (Punkte(tw)), 1)
    local neu = V.Hinzufuegen("gruppe", {kennung = "w_dick", art = "rahmen",
        quelle = "warnung", anker = "TOPLEFT", x = 0, y = 0, breite = 0, hoehe = 0,
        farbe = {1, 0, 0, 1}, an = true})
    pruefe("8b Vorgabe der Dicke", neu and neu.randDicke, 1)
    pruefe("8b Dicke 8 setzen", (V.Setzen("gruppe", "w_dick", "randDicke", 8)), true)
    pruefe("8b Dicke 8 gelesen", (V.Finden("gruppe", "w_dick") or {}).randDicke, 8)
    V.Entfernen("gruppe", "w_dick")
    local f = assert(io.open(WURZEL .. "/Oberflaeche/Designer.lua", "rb"))
    local d = f:read("*a"); f:close()
    wahr("8b der Regler fehlt im Designer",
        d:find('ZahlRegler(rechtsFach, "Rahmendicke", "randDicke"', 1, true) ~= nil)
    wahr("8b kein Hilfetext",
        type(S.oberflaeche.hilfe["designer"]["Rahmendicke"]) == "string")
end

-------------------------------------------------
-- 9. Vorlage, Katalog, Designer, Befehl
-------------------------------------------------
do
    local D = S.oberflaeche.designer
    local kat
    for _, k in ipairs(D.KATALOG) do
        if k.name == "Gesundheitswarnung (Rand)" then kat = k end
    end
    wahr("9 nicht im Katalog", kat ~= nil)
    if kat then
        pruefe("9 Katalog: Quelle", kat.vorgabe.quelle, "warnung")
        pruefe("9 Katalog: Art", kat.vorgabe.art, "rahmen")
        pruefe("9 Katalog: Schwelle", kat.vorgabe.warnSchwelle, 35)
        pruefe("9 Katalog: pulsiert", kat.vorgabe.aggroEffekt, "pulsieren")
        local neu = V.Hinzufuegen("gruppe", kat.vorgabe)
        wahr("9 lässt sich nicht hinzufügen", type(neu) == "table")
        local k = neu and neu.kennung
        pruefe("9 Schwelle setzen", (V.Setzen("gruppe", k, "warnSchwelle", 50)), true)
        pruefe("9 Schwelle gelesen", (V.Finden("gruppe", k) or {}).warnSchwelle, 50)
        pruefe("9 Unsinn als Schwelle", (V.Setzen("gruppe", k, "warnSchwelle", "viel")), false)
        V.Entfernen("gruppe", k)
    end
    local neuOhne = V.Hinzufuegen("gruppe", {kennung = "w_ohne", art = "rahmen",
        quelle = "warnung", anker = "TOPLEFT", x = 0, y = 0, breite = 0, hoehe = 0,
        farbe = {1, 0, 0, 1}, an = true})
    pruefe("9 Vorgabe der Schwelle", neuOhne and neuOhne.warnSchwelle, 35)
    pruefe("9 Vorgabe der Animation bleibt aus", neuOhne and neuOhne.aggroEffekt, "aus")
    V.Entfernen("gruppe", "w_ohne")

    local f = assert(io.open(WURZEL .. "/Oberflaeche/Designer.lua", "rb"))
    local d = f:read("*a"); f:close()
    wahr("9 Reihe warnSchwelle fehlt", d:find('Reihe("warnSchwelle"', 1, true) ~= nil)
    wahr("9 die Animation gilt nicht für die Warnung",
        d:find("linksGilt = D.IstBlinkbar", 1, true) ~= nil
        and d:find("rechtsGilt = D.IstBlinkbar", 1, true) ~= nil)
    local H = S.oberflaeche.hilfe
    wahr("9 kein Hilfetext zur Schwelle", type(H["designer"]["Warnt unter (%)"]) == "string")

    gedruckt = {}
    local ok, err = pcall(u.SlashCmdList["SANA"], "warnung")
    wahr("9 /sana warnung wirft: " .. tostring(err), ok)
    wahr("9 /sana warnung druckt nichts", #gedruckt >= 4)
end

-------------------------------------------------
-- 10. Die Sichtprobe (0.123.3)
-------------------------------------------------
do
    local warten = {}
    u.C_Timer = u.C_Timer or {}
    u.C_Timer.After = function(sek, fn) warten[#warten + 1] = {sek, fn} end
    for k in pairs(Wa.teile) do Wa.teile[k] = nil end
    gedruckt = {}
    pruefe("10 Probe ohne Indikator", Wa.Probe(), false)
    wahr("10 ohne Indikator keine Auskunft", #gedruckt == 1)

    local tp, ep = Neu()
    welt.prozent = 0.6
    I.Fuellen(tp, ep, "player", "gruppe")
    wahr("10 Ausgangslage", Alle(tp, 0.6))
    local n = 0
    for _ in pairs(Wa.teile) do n = n + 1 end
    pruefe("10 ein Indikator gemerkt", n, 1)

    gedruckt = {}
    pruefe("10 Probe startet", Wa.Probe(), true)
    pruefe("10 sechs Schritte und das Ende geplant", #warten, 7)
    pruefe("10 eine zweite Probe daneben", Wa.Probe(), false)
    table.sort(warten, function(a, b) return a[1] < b[1] end)
    wahr("10 die Schritte liegen keine drei Sekunden auseinander",
        warten[2][1] - warten[1][1] == 3 and warten[7][1] - warten[6][1] == 3)

    -- Schritt 1: der ganze Indikator ist versteckt.
    warten[1][2]()
    wahr("10 Schritt 1 versteckt den Indikator nicht", not tp.region:IsShown())
    -- Während der Probe fasst ein Ereignis die Anzeige nicht an.
    welt.prozent = 0.9
    I.Fuellen(tp, ep, "player", "gruppe")
    wahr("10 ein Ereignis hat die Probe überschrieben", not tp.region:IsShown())
    -- Schritt 2: wieder da, SetAlpha 0 auf den Linien.
    warten[2][2]()
    wahr("10 Schritt 2 zeigt den Indikator nicht wieder", tp.region:IsShown())
    pruefe("10 Schritt 2: SetAlpha der Linie", tp.kanten[1]._alpha, 0)
    wahr("10 Schritt 2 fasst die Scheitelfarbe an", Alle(tp, 1))
    -- Schritt 3: Farbe mit Alpha 0, SetAlpha zurück.
    warten[3][2]()
    pruefe("10 Schritt 3: SetAlpha ist nicht zurück", tp.kanten[1]._alpha, 1)
    pruefe("10 Schritt 3: Alpha der Farbe", (tp.kanten[4]._farbe or {})[4], 0)
    -- Schritt 4: Scheitelfarbe 0, Farbe zurück.
    warten[4][2]()
    pruefe("10 Schritt 4: die Farbe ist nicht zurück", (tp.kanten[1]._farbe or {})[4], 1)
    pruefe("10 Schritt 4 setzt die Scheitelfarbe nicht", (tp.kanten[3]._vertex or {})[4], 0)
    -- Schritt 5: alles sichtbar, keine Animation.
    warten[5][2]()
    pruefe("10 Schritt 5: Scheitelfarbe nicht zurück", (tp.kanten[3]._vertex or {})[4], 1)
    wahr("10 Schritt 5: der Rand ist nicht voll sichtbar", Alle(tp, 1))
    wahr("10 Schritt 5: die Animation läuft",
        not (tp.sanaAggroAnim and tp.sanaAggroAnim:IsPlaying()))
    -- Schritt 6: eine Kurve, die immer 0 liefert, in SetAlpha.
    welt.prozent = 0.6
    warten[6][2]()
    local k = welt.prozentKurven[#welt.prozentKurven]
    wahr("10 Schritt 6: keine Kurve aus lauter Nullen",
        #k._punkte == 3 and k._punkte[1][2] == 0 and k._punkte[2][2] == 0 and k._punkte[3][2] == 0)
    wahr("10 Schritt 6: der Kurvenwert steht nicht im Alpha der Farbe", Alle(tp, 0.6))
    pruefe("10 Schritt 6 fasst SetAlpha an", tp.kanten[2]._alpha, 1)
    wahr("10 die Probe läuft nicht mehr", Wa.probeLaeuft == true)
    welt.prozent = 0.25
    warten[7][2]()
    pruefe("10 nach dem Ende läuft sie noch", Wa.probeLaeuft, false)
    wahr("10 nach dem Ende wird nicht neu gefüllt", Alle(tp, 0.25))
    pruefe("10 nach dem Ende steht SetAlpha nicht auf 1", tp.kanten[2]._alpha, 1)
    wahr("10 nach dem Ende ist der Indikator versteckt", tp.region:IsShown())
    wahr("10 zu wenig angesagt: " .. #gedruckt, #gedruckt >= 8)
    for i = 1, 6 do
        local da = false
        for _, z in ipairs(gedruckt) do if z:find(i .. "/6", 1, true) then da = true end end
        wahr("10 Schritt " .. i .. " wurde nicht angesagt", da)
    end
    gedruckt = {}
    warten = {}
    pcall(u.SlashCmdList["SANA"], "warnung probe")
    pruefe("10 /sana warnung probe plant nichts", #warten, 7)
    for i = 1, 7 do warten[i][2]() end
    local z = Wa.Bericht()
    local hat = false
    for _, zeile in ipairs(z) do if zeile:find("player: Kurve", 1, true) then hat = true end end
    wahr("10 der Bericht nennt den Weg je Charakter nicht", hat)
    local lage = false
    for _, zeile in ipairs(z) do
        if zeile:find("player an ", 1, true) and zeile:find("sichtbar", 1, true) then lage = true end
    end
    wahr("10 der Bericht nennt die Lage je Indikator nicht", lage)
end

print("---- warnung_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
