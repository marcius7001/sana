--[==[
Trockenlauf 0.109.0: die Zierrahmen (Media/Zier, Feld "zierrahmen").

Vier Behauptungen:
  1. Sechs Dateien, 64 x 64, 32 Bit MIT Alpha -- die Mitte durchsichtig,
     der Rand deckend. Und jede steht in A.ZIERRAHMEN.
  2. A.ZierPfad kennt genau diese Namen.
  3. Ein Rahmen-Indikator mit zierrahmen zeigt EINE Textur in neun
     Teilen und versteckt seine vier Linien; die Farbe tönt sie; ohne
     das Feld sind die Linien wieder da.
  4. An einer Quelle mit eigenem Modul (Aggro) bleibt es bei den Linien.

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
local S = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)
for _, e in ipairs({"PLAYER_LOGIN", "PLAYER_ENTERING_WORLD"}) do
    for _, f in ipairs(welt.rahmen or {}) do
        if f._ereignisse and f._ereignisse[e] and f._skripte and f._skripte.OnEvent then
            pcall(f._skripte.OnEvent, f, e)
        end
    end
end
local A, V, K, I = S.kern.aussehen, S.kern.vorlage, S.rahmen.knopf, S.rahmen.indikator

-------------------------------------------------
-- 1. Die Dateien
-------------------------------------------------
local ORDNER = WURZEL .. "/Media/Zier/"
wahr("1 A.ZIERRAHMEN fehlt", type(A.ZIERRAHMEN) == "table")
pruefe("1 Zahl der Zierrahmen", #(A.ZIERRAHMEN or {}), 11)  -- 11 seit 0.122.0: Holz, Messing, Bronzefries
local inListe = {}
for _, n in ipairs(A.ZIERRAHMEN or {}) do inListe[n .. ".tga"] = true end
do
    local p = io.popen('ls "' .. ORDNER .. '" 2>/dev/null')
    local n = 0
    for name in p:lines() do
        if name:match("%.tga$") then
            n = n + 1
            wahr("1 " .. name .. " liegt im Ordner, steht aber nicht in der Liste",
                inListe[name])
        end
    end
    p:close()
    pruefe("1 Zahl der TGA im Ordner", n, 11)
end
local function Wort(d, i) return d:byte(i) + d:byte(i + 1) * 256 end
for _, n in ipairs(A.ZIERRAHMEN or {}) do
    local f = io.open(ORDNER .. n .. ".tga", "rb")
    wahr("1 " .. n .. ".tga fehlt", f ~= nil)
    if f then
        local d = f:read("*a"); f:close()
        -- Texel je Einheit: 1, bei fein gerenderten Rahmen mehr
        -- (A.ZIER_FEIN, 0.120.1). Alle Orte unten sind EINHEITEN.
        local fein = type(A.ZIER_FEIN) == "table" and A.ZIER_FEIN[n] or 1
        local EIN = type(A.ZIER_EINHEITEN) == "table" and A.ZIER_EINHEITEN[n] or 64
        local B = EIN * fein
        pruefe("1 " .. n .. ": Bildtyp", d:byte(3), 2)
        pruefe("1 " .. n .. ": Breite", Wort(d, 13), B)
        pruefe("1 " .. n .. ": Höhe", Wort(d, 15), B)
        pruefe("1 " .. n .. ": Bit je Texel", d:byte(17), 32)
        pruefe("1 " .. n .. ": Länge", #d, 18 + B * B * 4)
        local function Alpha(x, y) return d:byte(22 + (y * fein * B + x * fein) * 4) end
        -- Derselbe Ort von rechts unten gezählt: bei fein gerenderten
        -- Rahmen ist "Einheit 59" nicht das Spiegelbild von "Einheit 4".
        local function Gegen(x, y)
            return d:byte(22 + ((B - 1 - y * fein) * B + (B - 1 - x * fein)) * 4)
        end
        pruefe("1 " .. n .. ": die Mitte ist nicht durchsichtig", Alpha(EIN / 2, EIN / 2), 0)
        -- Die Mitte bleibt offen bis an den Rand der Ecke heran: sonst
        -- deckte der Rahmen den Knopf zu.
        pruefe("1 " .. n .. ": innen am Schnittrand nicht durchsichtig",
            Alpha(I.ZIER_RAND, I.ZIER_RAND), 0)
        local gekachelt = type(A.ZIER_GEKACHELT) == "table"
            and A.ZIER_GEKACHELT[n] == true
        if gekachelt then
            -- EINE KETTE (0.120.0) hat Lücken: deckend ist sie dort, wo
            -- ein Strang liegt. Geprüft wird darum, dass es auf jeder
            -- Kante IRGENDWO im Band deckt.
            local function Deckt(waagerecht, fest)
                for i = 20, EIN - 21 do
                    for q = 0, 9 do
                        local x, y = waagerecht and i or (fest == 0 and q or EIN - 1 - q),
                            waagerecht and (fest == 0 and q or EIN - 1 - q) or i
                        if Alpha(x, y) >= 250 then return true end
                    end
                end
                return false
            end
            wahr("1 " .. n .. ": die Kette deckt nirgends",
                Deckt(true, 0) and Deckt(true, 1) and Deckt(false, 0) and Deckt(false, 1))
        else
        wahr("1 " .. n .. ": das Band ist nicht deckend (" .. Alpha(4, 32) .. ")",
            Alpha(4, 32) >= 250 and Alpha(32, 4) >= 250
            and Gegen(4, 32) >= 250 and Gegen(32, 4) >= 250)
        end
        -- Die Kante ist über ihre Länge gleichförmig, sonst sähe man
        -- das Strecken: zwei Spalten im Mittelstück vergleichen.
        -- EINE GEKACHELTE KANTE muss stattdessen NAHTLOS sein: das
        -- Kantenstück (Texel 20 bis 43) wiederholt sich nach 12 -- 26
        -- und 38 liegen genau eine Windung auseinander, derselbe
        -- Vergleich trifft also auch sie.
        local gleich = true
        if gekachelt then
            -- NAHTLOS heißt: nach einer Windung (WINDUNG Einheiten)
            -- steht Texel für Texel dasselbe -- oben wie links, über
            -- das ganze Kantenstück.
            local p = (A.ZIER_WINDUNG and A.ZIER_WINDUNG[n] or 12) * fein
            local r = 20 * fein
            local function T(x, y, k) return d:byte(19 + (y * B + x) * 4 + k) end
            for i = r, B - r - p - 1 do
                for q = 0, r - 1 do
                    for k = 0, 3 do
                        if math.abs(T(i, q, k) - T(i + p, q, k)) > 2
                            or math.abs(T(q, i, k) - T(q, i + p, k)) > 2 then
                            gleich = false
                        end
                    end
                end
            end
            -- DIE NAHT SELBST: was am Anfang des Kantenstücks steht,
            -- steht auch gleich hinter seinem Ende -- so passt Kachel
            -- an Kachel und die letzte an die Ecke. Das gilt auch, wenn
            -- das Muster erst nach dem ganzen Stück wiederkehrt.
            local deckt = 0
            for q = 0, r - 1 do
                for k = 0, 3 do
                    if math.abs(T(r, q, k) - T(B - r, q, k)) > 2
                        or math.abs(T(q, r, k) - T(q, B - r, k)) > 2
                        or math.abs(T(r, B - 1 - q, k) - T(B - r, B - 1 - q, k)) > 2
                        or math.abs(T(B - 1 - q, r, k) - T(B - 1 - q, B - r, k)) > 2 then
                        gleich = false
                    end
                end
                if T(r, q, 3) >= 250 then deckt = deckt + 1 end
            end
            wahr("1 " .. n .. ": an der Naht liegt nichts", deckt > 0)
            pruefe("1 " .. n .. ": das Kantenstück fasst keine ganze Zahl Windungen",
                (B - 2 * r) % p, 0)
        else
        -- In Texeln; bei fein gerenderten Rahmen (0.122.0) über das
        -- GANZE Mittelstück und auch an den senkrechten Kanten.
        local r = 20 * fein
        for y = 0, B - 1 do
            for k = 0, 3 do
                local a = d:byte(19 + (y * B + 26 * fein) * 4 + k)
                local b = d:byte(19 + (y * B + 38 * fein) * 4 + k)
                if (y < r or y >= B - r) and math.abs(a - b) > 14 then gleich = false end
            end
        end
        if fein > 1 then
            for q = 0, r - 1 do
                for i = r, B - r - 1 do
                    for k = 0, 3 do
                        local function T(x, y) return d:byte(19 + (y * B + x) * 4 + k) end
                        if math.abs(T(i, q) - T(r, q)) > 2 or math.abs(T(q, i) - T(q, r)) > 2
                            or math.abs(T(i, B - 1 - q) - T(r, B - 1 - q)) > 2
                            or math.abs(T(B - 1 - q, i) - T(B - 1 - q, r)) > 2 then
                            gleich = false
                        end
                    end
                end
            end
        end
        end
        wahr("1 " .. n .. ": die Kante ist nicht gleichförmig", gleich)
    end
end

-------------------------------------------------
-- 2. Der Pfad
-------------------------------------------------
wahr("2 kein Pfad für Gold", type(A.ZierPfad("Gold")) == "string"
    and A.ZierPfad("Gold"):find("Media\\Zier\\Gold.tga", 1, true) ~= nil)
pruefe("2 ein Pfad für den leeren Namen", A.ZierPfad(""), nil)
pruefe("2 ein Pfad für einen fremden Namen", A.ZierPfad("..\\x"), nil)
pruefe("2 ein Pfad für eine Zahl", A.ZierPfad(7), nil)

-------------------------------------------------
-- 3. Am Indikator
-------------------------------------------------
local function TeilZu(kennung)
    local knopf = S.rahmen.gruppe.knoepfe[1]
    for _, st in ipairs(knopf.teile.indikatoren or {}) do
        if st.eintrag and st.eintrag.kennung == kennung then return st.teil end
    end
    return nil
end
wahr("3 kein Eintrag", V.Hinzufuegen("gruppe", {art = "rahmen",
    kennung = "zierprobe", quelle = "fest", farbe = {1, 1, 1, 1}}) ~= nil)
K.AlleAuffrischen("indikatoren")
local t = TeilZu("zierprobe")
wahr("3 kein Teil am Knopf", t ~= nil)
if t then
    pruefe("3 ohne das Feld steht schon ein Zierrahmen", t.zierAn, nil)
    wahr("3 ohne das Feld fehlen die Linien", t.kanten[1]:IsShown())
    pruefe("3 das Feld lässt sich nicht setzen",
        V.Setzen("gruppe", "zierprobe", "zierrahmen", "Gold"), true)
    pruefe("3 ein fremder Name lässt sich setzen",
        V.Setzen("gruppe", "zierprobe", "zierrahmen", "Blech") and true or false, false)
    K.AlleAuffrischen("indikatoren")
    t = TeilZu("zierprobe")
    pruefe("3 DER ZIERRAHMEN STEHT NICHT", t.zierAn, true)
    wahr("3 keine Textur", t.zier ~= nil and t.zier:IsShown())
    if t.zier then
        pruefe("3 die falsche Datei", t.zier._textur, A.ZierPfad("Gold"))
        local sl = t.zier._slice or {}
        pruefe("3 der Schnittrand links", sl[1], I.ZIER_RAND)
        pruefe("3 der Schnittrand unten", sl[4], I.ZIER_RAND)
        pruefe("3 Gold wird gekachelt statt gestreckt", t.zier._sliceModus, 0)
    end
    -- Die Kette wird gekachelt -- und zurück auf Gold wieder gestreckt:
    -- dieselbe Textur trüge sonst die Betriebsart des vorigen Rahmens.
    pruefe("3 Goldkette lässt sich nicht setzen",
        V.Setzen("gruppe", "zierprobe", "zierrahmen", "Goldkette"), true)
    K.AlleAuffrischen("indikatoren")
    t = TeilZu("zierprobe")
    pruefe("3 die Datei der Kette", t.zier and t.zier._textur, A.ZierPfad("Goldkette"))
    pruefe("3 DIE KETTE WIRD GESTRECKT", t.zier and t.zier._sliceModus, 1)
    -- Fein gerendert (0.120.1): eigene Textur auf einem Unterrahmen
    -- mit halber Skala, Schnittrand in Texeln doppelt.
    local kette, gold = t.zier, t.zierGrob
    wahr("3 die Kette hat keine eigene Textur", kette ~= nil and kette == t.zierFein
        and kette ~= gold)
    wahr("3 kein Unterrahmen", t.zierHalter ~= nil)
    pruefe("3 Skalierung des Unterrahmens", t.zierHalter and t.zierHalter._skala, 0.5)
    pruefe("3 Schnittrand der Kette in Texeln", (kette._slice or {})[1], 2 * I.ZIER_RAND)
    wahr("3 die Kette ist nicht zu sehen", kette:IsShown())
    -- Verankert am UNTERRAHMEN: am Indikator selbst wäre sie mit
    -- Schnittrand 40 doppelt so dick.
    wahr("3 die Kette hängt nicht am Unterrahmen", kette._alle == t.zierHalter)
    wahr("3 der Unterrahmen füllt den Indikator nicht", t.zierHalter._alle == t.region)
    wahr("3 GOLD STEHT NOCH UNTER DER KETTE", gold ~= nil and not gold:IsShown())
    local vk = kette._vertex or {}
    wahr("3 die Farbe tönt die Kette nicht", vk[1] ~= nil)
    -- Die Blattkette (0.121.0): vier Texel je Einheit auf DEMSELBEN
    -- Unterrahmen -- seine Skala muss mitgehen.
    pruefe("3 Blattkette lässt sich nicht setzen",
        V.Setzen("gruppe", "zierprobe", "zierrahmen", "Blattkette"), true)
    K.AlleAuffrischen("indikatoren")
    t = TeilZu("zierprobe")
    pruefe("3 die Datei der Blattkette", t.zier and t.zier._textur, A.ZierPfad("Blattkette"))
    pruefe("3 Skalierung für die Blattkette", t.zierHalter and t.zierHalter._skala, 0.25)
    pruefe("3 Schnittrand der Blattkette in Texeln", (t.zier._slice or {})[1], 4 * I.ZIER_RAND)
    pruefe("3 die Blattkette wird gestreckt", t.zier._sliceModus, 1)
    -- Die drei von 0.122.0. Holzleisten: gestreckt und mit Überstand
    -- -- 3 Einheiten, auf dem Unterrahmen also 12 Schritte.
    for _, name in ipairs({"Holzleisten", "Messingprofil", "Bronzefries"}) do
        pruefe("3 " .. name .. " lässt sich nicht setzen",
            V.Setzen("gruppe", "zierprobe", "zierrahmen", name), true)
        K.AlleAuffrischen("indikatoren")
        t = TeilZu("zierprobe")
        pruefe("3 " .. name .. ": Datei", t.zier and t.zier._textur, A.ZierPfad(name))
        pruefe("3 " .. name .. ": Skalierung", t.zierHalter and t.zierHalter._skala, 0.25)
        pruefe("3 " .. name .. ": Schnittrand", (t.zier._slice or {})[1], 4 * I.ZIER_RAND)
        pruefe("3 " .. name .. ": gekachelt oder gestreckt", t.zier._sliceModus,
            name == "Bronzefries" and 1 or 0)
        local pt = t.zier._punkte or {}
        if name == "Holzleisten" then
            pruefe("3 Holzleisten: zwei Ankerpunkte", #pt, 2)
            pruefe("3 Holzleisten: links oben am Unterrahmen", pt[1] and pt[1][2], t.zierHalter)
            pruefe("3 Holzleisten: Überstand links", pt[1] and pt[1][4], -12)
            pruefe("3 Holzleisten: Überstand oben", pt[1] and pt[1][5], 12)
            pruefe("3 Holzleisten: Überstand rechts", pt[2] and pt[2][4], 12)
            pruefe("3 Holzleisten: Überstand unten", pt[2] and pt[2][5], -12)
        else
            -- Nach den Holzleisten darf der Überstand nicht hängen bleiben.
            for _, p in ipairs(pt) do
                wahr("3 " .. name .. ": steht über", (p[4] or 0) == 0 and (p[5] or 0) == 0)
            end
        end
    end
    V.Setzen("gruppe", "zierprobe", "zierrahmen", "Goldkette")
    K.AlleAuffrischen("indikatoren")
    t = TeilZu("zierprobe")
    pruefe("3 zurück auf die Goldkette: Skalierung", t.zierHalter._skala, 0.5)
    pruefe("3 zurück auf die Goldkette: Schnittrand", (t.zier._slice or {})[1], 2 * I.ZIER_RAND)
    V.Setzen("gruppe", "zierprobe", "zierrahmen", "Gold")
    K.AlleAuffrischen("indikatoren")
    t = TeilZu("zierprobe")
    pruefe("3 nach der Kette bleibt Gold gekachelt", t.zier and t.zier._sliceModus, 0)
    wahr("3 nach der Kette gilt nicht wieder die grobe Textur", t.zier == gold
        and gold:IsShown())
    wahr("3 DIE KETTE STEHT NOCH UEBER GOLD", not kette:IsShown())
    pruefe("3 Schnittrand von Gold nach der Kette", (t.zier._slice or {})[1], I.ZIER_RAND)
    for i = 1, 4 do
        wahr("3 Linie " .. i .. " steht noch neben dem Zierrahmen",
            not t.kanten[i]:IsShown())
    end
    -- Die Farbe tönt.
    V.Setzen("gruppe", "zierprobe", "farbe", {1, 0.5, 0.25, 1})
    K.AlleAuffrischen("indikatoren")
    t = TeilZu("zierprobe")
    local vf = t.zier and t.zier._vertex or {}
    wahr("3 die Farbe tönt den Zierrahmen nicht (" .. tostring(vf[2]) .. ")",
        vf[1] == 1 and vf[2] == 0.5 and vf[3] == 0.25)
    -- Und zurück.
    V.Setzen("gruppe", "zierprobe", "zierrahmen", "")
    K.AlleAuffrischen("indikatoren")
    t = TeilZu("zierprobe")
    pruefe("3 der Zierrahmen lässt sich nicht abwählen", t.zierAn, nil)
    wahr("3 danach fehlen die Linien", t.kanten[1]:IsShown())
    wahr("3 danach steht die Textur noch da", not (t.zier and t.zier:IsShown()))

    -- 4. Mit einem Modul als Quelle: nie.
    V.Setzen("gruppe", "zierprobe", "zierrahmen", "Stahl")
    V.Setzen("gruppe", "zierprobe", "quelle", "aggro")
    K.AlleAuffrischen("indikatoren")
    t = TeilZu("zierprobe")
    wahr("4 kein Teil mit der Quelle aggro", t ~= nil)
    if t then
        pruefe("4 an der Quelle aggro steht ein Zierrahmen", t.zierAn, nil)
        wahr("4 an der Quelle aggro fehlen die Linien", t.kanten[1]:IsShown())
    end
end
V.Entfernen("gruppe", "zierprobe")

-------------------------------------------------
-- 5. Der Katalogeintrag (0.109.1) ergibt wirklich einen Zierrahmen
-------------------------------------------------
do
    local D = S.oberflaeche and S.oberflaeche.designer
    local vor
    for _, e in ipairs((D and D.KATALOG) or {}) do
        if e.name == "Zierrahmen" then vor = e.vorgabe end
    end
    wahr("5 kein Katalogeintrag \"Zierrahmen\"", type(vor) == "table")
    if type(vor) == "table" then
        local kopie = {}
        for k, v in pairs(vor) do kopie[k] = v end
        wahr("5 der Eintrag lässt sich nicht anlegen",
            V.Hinzufuegen("gruppe", kopie) ~= nil)
        K.AlleAuffrischen("indikatoren")
        local t5 = TeilZu(vor.kennung)
        wahr("5 kein Teil aus dem Katalogeintrag", t5 ~= nil)
        pruefe("5 DER KATALOGEINTRAG ZEIGT KEINEN ZIERRAHMEN",
            t5 and t5.zierAn, true)
        V.Entfernen("gruppe", vor.kennung)
    end
end

print("---- zier_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler > 0 and 1 or 0)
