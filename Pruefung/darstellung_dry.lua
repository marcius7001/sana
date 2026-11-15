--[==[
Trockenlauf 0.115.0: die Darstellung eines Buffs (Feld "darstellung")
und der Restzeit-Balken (Feld "restBalken").

  1. Fünf Formdateien, 32 x 32; die Liste in Kern/Aussehen und die
     Werte des Feldes in Kern/Vorlage nennen dieselben fünf.
  2. I.AurenBild malt Fläche, Verlauf und Form -- und NICHTS für das
     Zaubersymbol und nichts an einem Debuff-Indikator.
  3. Am ECHTEN Weg (initializeFrame des Buff-Indikators): ohne
     Einstellung bleibt alles wie bisher; mit Form liegt eine zweite
     Textur da und das Zaubersymbol ist durchsichtig; mit Restzeit-
     Balken bekommt Blizzard eine StatusBar über SetDurationBar,
     Richtung "Restzeit".
  4. Darstellung, Balken und (nur wenn gemalt) die Farbe sind Baufelder.
  5. Das Abbild im Designer malt dieselbe Darstellung und die Striche.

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

local welt = {
    print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
    name = "Nolaf", reich = "Thrall", klasse = "PRIEST", kraftTyp = 0,
    kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
    verbunden = true, rolle = "HEALER",
}
local S, u = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)
for _, e in ipairs({"PLAYER_LOGIN", "PLAYER_ENTERING_WORLD"}) do
    for _, f in ipairs(welt.rahmen or {}) do
        if f._ereignisse and f._ereignisse[e] and f._skripte and f._skripte.OnEvent then
            pcall(f._skripte.OnEvent, f, e)
        end
    end
end
local A, V, I = S.kern.aussehen, S.kern.vorlage, S.rahmen.indikator
local AU, G = S.module.auren, S.rahmen.gruppe

-------------------------------------------------
-- 1. Dateien und Listen
-------------------------------------------------
local FORMEN = {"quadrat", "kreis", "raute", "dreieck", "stern"}
pruefe("1 Zahl der Formen", #(A.AURENFORMEN or {}), 5)
for i, n in ipairs(FORMEN) do
    pruefe("1 Form " .. i, (A.AURENFORMEN or {})[i], n)
    local pfad = A.FormPfad(n)
    wahr("1 kein Pfad für " .. n, type(pfad) == "string")
    if type(pfad) == "string" then
        local datei = pfad:match("Media\\Formen\\(.+)$")
        local f = datei and io.open(WURZEL .. "/Media/Formen/" .. datei, "rb")
        wahr("1 Datei fehlt: " .. tostring(datei), f ~= nil)
        if f then
            local kopf = f:read(18)
            f:close()
            pruefe("1 Breite " .. n, kopf:byte(13) + kopf:byte(14) * 256, 32)
            pruefe("1 Höhe " .. n, kopf:byte(15) + kopf:byte(16) * 256, 32)
            pruefe("1 Bittiefe " .. n, kopf:byte(17), 32)
        end
    end
end
pruefe("1 unbekannte Form hat einen Pfad", A.FormPfad("herz"), nil)
do
    local feld
    for _, f in ipairs(V.FELDER) do if f.name == "darstellung" then feld = f end end
    wahr("1 Feld darstellung fehlt", feld ~= nil)
    if feld then
        pruefe("1 Zahl der Werte", #feld.werte, 8)
        pruefe("1 Vorgabe ist das Zaubersymbol", feld.werte[1], "symbol")
        for i, n in ipairs(FORMEN) do pruefe("1 Wert " .. n, feld.werte[3 + i], n) end
    end
    local e = V.NeuerEintrag("probe")
    pruefe("1 Vorgabe darstellung", e.darstellung, "symbol")
    pruefe("1 Vorgabe restBalken", e.restBalken, false)
end

-------------------------------------------------
-- 2. Die Malfunktion
-------------------------------------------------
local ROT = {0.8, 0.2, 0.1, 1}
local function Buff(d) return {quelle = "aurenBuffs", darstellung = d, farbe = ROT} end
do
    local t = Stube.Attrappe("Texture")
    pruefe("2 Zaubersymbol wird gemalt", I.AurenBild(t, Buff("symbol")), false)
    pruefe("2 Debuff wird gemalt",
        I.AurenBild(t, {quelle = "aurenDebuffs", darstellung = "kreis", farbe = ROT}), false)
    pruefe("2 Debuff: Darstellung",
        I.AurenDarstellung({quelle = "aurenDebuffs", darstellung = "kreis"}), "symbol")
    pruefe("2 unbekannter Wert", I.AurenDarstellung(Buff("herz")), "symbol")

    pruefe("2 Fläche gemalt", I.AurenBild(t, Buff("flaeche")), true)
    pruefe("2 Fläche: Rot", t._farbe and t._farbe[1], 0.8)
    pruefe("2 Fläche: kein Verlauf", t._gradient, nil)

    pruefe("2 Verlauf gemalt", I.AurenBild(t, Buff("verlauf")), true)
    wahr("2 Verlauf: SetGradient nicht gerufen", t._gradient ~= nil)

    -- Danach eine Form auf DERSELBEN Textur: der Verlauf muss weg sein.
    pruefe("2 Stern gemalt", I.AurenBild(t, Buff("stern")), true)
    pruefe("2 Stern: Datei", t._textur, A.FormPfad("stern"))
    pruefe("2 Stern: Verlauf geerbt", t._gradient, nil)
    pruefe("2 Stern: Scheitelfarbe", t._vertex and t._vertex[2], 0.2)
end
pruefe("2 Balkenhöhe 18", I.RestBalkenHoehe(18), 3)
pruefe("2 Balkenhöhe 8", I.RestBalkenHoehe(8), 2)

-------------------------------------------------
-- 3. Der echte Weg
-------------------------------------------------
local knopf = G.knoepfe[1]
local KB = "aurenbuffs"
wahr("3 Aurenbehälter gehen nicht", AU.Kann())
AU.Anwenden(knopf)
local function Optionen()
    local b = (AU.behaelter[knopf] or {})[KB]
    local g = b and b.rahmen and b.rahmen._gruppen and b.rahmen._gruppen["buffs"]
    return g and g.optionen or nil
end
local function Ausstatten()
    AU.Anwenden(knopf)
    local o = Optionen()
    wahr("3 keine Gruppe buffs", type(o) == "table")
    if type(o) ~= "table" then return nil end
    local ak = Stube.Attrappe("AuraButton")
    local ok, f = pcall(o.initializeFrame, ak)
    wahr("3 initializeFrame wirft: " .. tostring(f), ok)
    local rufe = {}
    for _, r in ipairs(ak._rufe or {}) do rufe[r.name] = r end
    return ak, rufe
end
local function Texturen(ak)
    local sichtbar, symbol = {}, nil
    for _, t in ipairs(ak._regionen or {}) do
        if t._textur and tostring(t._textur):find("Formen", 1, true) then
            sichtbar[#sichtbar + 1] = t
        end
        if t._farbe and t._farbe[1] == 0.8 then sichtbar[#sichtbar + 1] = t end
    end
    return sichtbar
end
do
    local ak, rufe = Ausstatten()
    if ak then
        pruefe("3 Vorgabe: eigene Textur", #Texturen(ak), 0)
        pruefe("3 Vorgabe: Restzeit-Balken", rufe.SetDurationBar, nil)
        wahr("3 Vorgabe: SetIcon fehlt", rufe.SetIcon ~= nil)
        local symbol = rufe.SetIcon and rufe.SetIcon[1]
        wahr("3 Vorgabe: Zaubersymbol ausgeblendet",
            symbol and (symbol._alpha == nil or symbol._alpha == 1))
    end

    wahr("3 darstellung setzen", V.Setzen("gruppe", KB, "darstellung", "raute"))
    wahr("3 farbe setzen", V.Setzen("gruppe", KB, "farbe", ROT))
    ak, rufe = Ausstatten()
    if ak then
        local eigene = Texturen(ak)
        pruefe("3 Raute: eigene Textur", #eigene, 1)
        pruefe("3 Raute: Datei", eigene[1] and eigene[1]._textur, A.FormPfad("raute"))
        local symbol = rufe.SetIcon and rufe.SetIcon[1]
        wahr("3 Raute: SetIcon fehlt (Blizzard braucht es)", symbol ~= nil)
        pruefe("3 Raute: Zaubersymbol noch sichtbar", symbol and symbol._alpha, 0)
        wahr("3 Raute: eigene Textur ist das Zaubersymbol", eigene[1] ~= symbol)
    end

    wahr("3 restBalken setzen", V.Setzen("gruppe", KB, "restBalken", true))
    ak, rufe = Ausstatten()
    if ak then
        local r = rufe.SetDurationBar
        wahr("3 SetDurationBar nicht gerufen", r ~= nil)
        if r then
            local leiste, wahl = r[1], r[2]
            wahr("3 keine StatusBar gereicht", type(leiste) == "table")
            pruefe("3 Balken ist kein Kind des Aurenknopfs",
                leiste and leiste._eltern, ak)
            pruefe("3 Richtung",
                type(wahl) == "table" and wahl.direction,
                u.Enum.StatusBarTimerDirection.RemainingTime)
            pruefe("3 Balkenhöhe", leiste and leiste._hoehe,
                I.RestBalkenHoehe(18))
        end
    end

    -- Zurück: nichts bleibt hängen.
    V.Setzen("gruppe", KB, "darstellung", "symbol")
    V.Setzen("gruppe", KB, "restBalken", false)
    ak, rufe = Ausstatten()
    if ak then
        pruefe("3 zurück: eigene Textur", #Texturen(ak), 0)
        pruefe("3 zurück: Restzeit-Balken", rufe.SetDurationBar, nil)
    end
end

-------------------------------------------------
-- 4. Baufelder
-------------------------------------------------
do
    local function E(d, rest, farbe)
        return {quelle = "aurenBuffs", darstellung = d, restBalken = rest,
            farbe = farbe or {1, 1, 1, 1}, symbolGroesse = 18}
    end
    local grund = AU.Abdruck(E("symbol", false))
    wahr("4 Darstellung ist kein Baufeld", AU.Abdruck(E("kreis", false)) ~= grund)
    wahr("4 Restzeit-Balken ist kein Baufeld", AU.Abdruck(E("symbol", true)) ~= grund)
    pruefe("4 Farbe baut neu, obwohl nichts gemalt wird",
        AU.Abdruck(E("symbol", false, ROT)), grund)
    wahr("4 Farbe der Form ist kein Baufeld",
        AU.Abdruck(E("kreis", false, ROT)) ~= AU.Abdruck(E("kreis", false)))
    wahr("4 Farbe des Balkens ist kein Baufeld",
        AU.Abdruck(E("symbol", true, ROT)) ~= AU.Abdruck(E("symbol", true)))
    -- Gleiche Farbe in einer NEUEN Tabelle: derselbe Abdruck.
    pruefe("4 Abdruck hängt an der Tabellenadresse",
        AU.Abdruck(E("kreis", false, {0.8, 0.2, 0.1, 1})),
        AU.Abdruck(E("kreis", false, {0.8, 0.2, 0.1, 1})))
end

-------------------------------------------------
-- 5. Das Abbild
-------------------------------------------------
do
    local eltern = Stube.Attrappe("Frame")
    local e = V.NeuerEintrag("abbild")
    e.art, e.quelle = "auren", "aurenBuffs"
    e.darstellung, e.farbe, e.restBalken = "kreis", ROT, true
    local teil = I.Anlegen(eltern, e)
    wahr("5 kein Abbild", type(teil) == "table")
    if type(teil) == "table" then
        I.Stellen(teil, e, knopf)
        local k = teil.kaestchen and teil.kaestchen[1]
        pruefe("5 Kästchen zeigt den Kreis", k and k._textur, A.FormPfad("kreis"))
        local s = teil.reststriche and teil.reststriche[1]
        wahr("5 kein Strich", s ~= nil)
        pruefe("5 Strich in der Farbe", s and s._farbe and s._farbe[1], 0.8)

        e.darstellung, e.restBalken = "symbol", false
        I.Stellen(teil, e, knopf)
        pruefe("5 zurück: Datei bleibt", k and k._textur, nil)
        wahr("5 zurück: Strich bleibt sichtbar", s and s._versteckt ~= false and not (s.IsShown and s:IsShown()))
    end
end

if fehler == 0 then print("alles gut") else print(fehler .. " Fehler") os.exit(1) end
