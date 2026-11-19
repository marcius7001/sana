--[[
portrait3d_dry: der Kopf als 3D-Modell (Module/Portrait3D.lua).

Verlangt (0.87.0): "einen Portraitindikator bitte noch mit dem 3D
animierten Bild des Charakters (Kopf)".

  1. Angemeldet, in beiden Ladedateien, im Katalog.
  2. Am Knopf: ein PlayerModel über der Fläche, die Einheit gesetzt,
     die Kamera auf dem Kopf, das flache Bild darunter weg.
  3. Die Ereignisse bringen es.
  4. DER RÜCKFALL: unsichtbare Einheit, leeres Modell, werfendes
     SetUnit, Client ohne PlayerModel -- überall steht das flache Bild.
  5. EIN Modell je Teil, nicht je Auffrischen.
  6. Der Vorrat: nach dem Lösen ist das Modell weg und die Fläche da.
  7. Der Designer zeigt die Portraitreihen für diese Quelle nicht.
  8. Der Bericht.

WAS DIE ATTRAPPE NICHT KANN: zeichnen. Ob der Kopf gut im Bild sitzt,
ob er sich bewegt, wie er über dem Knopf liegt -- das zeigt nur das
Spiel.
]]
local WURZEL = os.getenv("SANA") or ".."
local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")
local TOC = os.getenv("TOC") or "Sana.toc"
local KARG = os.getenv("KARG") == "1"
local DATEIEN = Stube.AusToc(WURZEL, TOC)

local fehler = 0
local function melde(t) print("FEHLER: " .. t) fehler = fehler + 1 end
local function pruefe(t, ist, soll)
    if ist ~= soll then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
    end
end
local function wahr(t, ist) if not ist then melde(t) end end
local function nah(t, ist, soll)
    if type(ist) ~= "number" or math.abs(ist - soll) > 1e-6 then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
    end
end

local function FeuernIn(w, ereignis, ...)
    local n = 0
    for _, f in ipairs(w.rahmen or {}) do
        if f._ereignisse and f._ereignisse[ereignis] and f._skripte
            and f._skripte.OnEvent then
            local ok, err = pcall(f._skripte.OnEvent, f, ereignis, ...)
            if not ok then melde(ereignis .. " wirft: " .. tostring(err)) end
            n = n + 1
        end
    end
    return n
end

-- Eine Welt mit EINEM 3D-Portrait in der Gruppenvorlage.
local function Welt(zusatz)
    local w = {print = function() end, gruppe = 5, leben = 70,
        lebenMax = 100, name = "Nolaf", klasse = "PRIEST", kraftTyp = 0,
        kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
        verbunden = true, rolle = "HEALER"}
    for k, v in pairs(zusatz or {}) do w[k] = v end
    local S, u = Stube.Laden(WURZEL, DATEIEN, w)
    FeuernIn(w, "PLAYER_LOGIN")
    FeuernIn(w, "PLAYER_ENTERING_WORLD")
    local V, MI = S.kern.vorlage, S.module.indikatoren
    local neu = V.Hinzufuegen("gruppe", {
        kennung = "p3d", art = "symbol", quelle = "portrait3d",
        anker = "TOPLEFT", x = 2, y = -2, breite = 40, hoehe = 40,
        farbe = {1, 1, 1, 1}, an = true, wert = "",
    })
    local kennung = type(neu) == "table" and neu.kennung or nil
    pcall(MI.LauscherStellen)
    FeuernIn(w, "PORTRAITS_UPDATED")
    local function Teil(nr)
        local k = S.rahmen.gruppe.knoepfe[nr or 1]
        for _, e in ipairs((k and k.teile.indikatoren) or {}) do
            if e.eintrag and e.eintrag.kennung == kennung then return e.teil, k end
        end
        return nil, k
    end
    return S, u, w, Teil, neu
end

-------------------------------------------------
-- 1. Angemeldet
-------------------------------------------------
for _, toc in ipairs({"Sana.toc", "Sana_Camelot.toc"}) do
    local f = assert(io.open(WURZEL .. "/" .. toc))
    local t = f:read("*a")
    f:close()
    wahr("1 Module/Portrait3D.lua steht nicht in " .. toc,
        t:find("Module\\Portrait3D.lua", 1, true) ~= nil)
    -- NACH Portrait.lua: der Rückfall ruft dessen Füllfunktion.
    local a = t:find("Module\\Portrait.lua", 1, true)
    local b = t:find("Module\\Portrait3D.lua", 1, true)
    wahr("1 " .. toc .. ": Portrait3D lädt vor Portrait", a and b and a < b)
end

local S, u, welt, Teil, eintrag = Welt()
local I = S.rahmen.indikator
local M = S.module.portrait3d
local P = S.module.portrait
wahr("1 Module/Portrait3D.lua nicht geladen", type(M) == "table")
if type(M) ~= "table" then
    print("---- portrait3d_dry: " .. fehler .. " Fehler")
    os.exit(1)
end
pruefe("1 die Quelle heißt nicht portrait3d", M.QUELLE, "portrait3d")
wahr("1 der Eintrag ist nicht angelegt", type(eintrag) == "table")
pruefe("1 die Quelle ist auf fest zurückgefallen",
    type(eintrag) == "table" and eintrag.quelle, "portrait3d")
do
    local inListe = false
    for _, q in ipairs(I.QUELLEN) do if q == "portrait3d" then inListe = true end end
    wahr("1 nicht in I.QUELLEN", inListe)
    local arten = I.QuellenArten("portrait3d") or {}
    pruefe("1 trägt die Art symbol nicht", arten["symbol"], true)
    pruefe("1 trägt die Art text", arten["text"], nil)
    -- NICHT in der Liste der flachen: sonst zeigte der Designer Form,
    -- Zoom und Grau, und nichts davon wirkte.
    for _, q in ipairs(P.ORDNUNG) do
        wahr("1 portrait3d steht in Module/Portrait.ORDNUNG", q ~= "portrait3d")
    end
    -- Der Katalog.
    local D = S.oberflaeche and S.oberflaeche.designer
    local gefunden
    for _, e in ipairs((D and D.KATALOG) or {}) do
        if type(e.vorgabe) == "table" and e.vorgabe.quelle == "portrait3d" then
            gefunden = e
        end
    end
    wahr("1 kein Katalogeintrag", gefunden ~= nil)
    if gefunden then
        pruefe("1 der Katalogname", gefunden.name, "Port" .. "r\195\164t (3D)")
        pruefe("1 die Art im Katalog", gefunden.vorgabe.art, "symbol")
    end
    -- Angemeldete Ereignisse.
    local function Angemeldet(ereignis)
        for _, f in ipairs(welt.rahmen or {}) do
            if f._ereignisse and f._ereignisse[ereignis] then return true end
        end
        return false
    end
    for _, e in ipairs({"UNIT_MODEL_CHANGED", "UNIT_PORTRAIT_UPDATE", "PORTRAITS_UPDATED"}) do
        wahr("1 " .. e .. " ist nicht angemeldet", Angemeldet(e))
    end
end

-------------------------------------------------
-- 2. Am Knopf
-------------------------------------------------
local teil, knopf = Teil(1)
wahr("2 kein Teil am Knopf", teil ~= nil)
if not teil then
    print("---- portrait3d_dry: " .. fehler .. " Fehler")
    os.exit(1)
end
local m = teil._sanaModell
wahr("2 kein Modell am Teil", type(m) == "table")
if type(m) == "table" then
    pruefe("2 kein PlayerModel", m._art, "PlayerModel")
    pruefe("2 das Modell hängt nicht am Knopf", m._eltern, teil.eltern)
    pruefe("2 die Einheit ist nicht gesetzt", m._einheit, "player")
    pruefe("2 die Kamera sitzt nicht auf dem Kopf", m._zoom, 1)
    pruefe("2 das Modell ist nicht gezeigt", m._gezeigt, true)
    pruefe("2 das flache Bild scheint darunter durch", teil.region._alpha, 0)
    -- Die Kamera kommt NACH SetUnit: ein neues Modell stellt sie zurück.
    m._zoom = nil
    m._skripte.OnShow(m)
    pruefe("2 OnShow stellt die Kamera nicht", m._zoom, 1)
    m._zoom = nil
    m._skripte.OnSizeChanged(m)
    pruefe("2 OnSizeChanged stellt die Kamera nicht", m._zoom, 1)
    -- Das flache Bild ist trotzdem GEFUELLT -- es ist der Rückfall.
    pruefe("2 das flache Bild darunter fehlt",
        teil.region._portrait and teil.region._portrait[1], "player")
end
-- JEDER Knopf der Gruppe, mit seiner eigenen Einheit.
do
    local einheiten = {}
    for nr = 1, 5 do
        local t = Teil(nr)
        local mm = t and t._sanaModell
        if mm and mm._einheit then einheiten[mm._einheit] = true end
    end
    local n = 0
    for _ in pairs(einheiten) do n = n + 1 end
    wahr("2 nicht jeder Knopf zeigt seine eigene Einheit (" .. n .. ")", n >= 5)
end

-------------------------------------------------
-- 3. Die Ereignisse bringen es
-------------------------------------------------
if type(m) == "table" then
    for _, fall in ipairs({{"UNIT_MODEL_CHANGED", "player"},
                           {"UNIT_PORTRAIT_UPDATE", "player"},
                           {"PORTRAITS_UPDATED"}}) do
        m._einheit, m._zoom = nil, nil
        wahr("3 " .. fall[1] .. " erreicht niemanden",
            FeuernIn(welt, fall[1], fall[2]) > 0)
        pruefe("3 " .. fall[1] .. " setzt die Einheit nicht", m._einheit, "player")
        pruefe("3 " .. fall[1] .. " stellt die Kamera nicht", m._zoom, 1)
    end
end

-------------------------------------------------
-- 5. EIN Modell je Teil
-------------------------------------------------
do
    local vorher = #(welt.modelle or {})
    for _ = 1, 4 do FeuernIn(welt, "PORTRAITS_UPDATED") end
    pruefe("5 je Auffrischen entsteht ein neues Modell", #(welt.modelle or {}), vorher)
    pruefe("5 das Teil hat sein Modell gewechselt", Teil(1)._sanaModell, m)
end

-------------------------------------------------
-- 4. Der Rückfall
-------------------------------------------------
-- a) Eine Einheit, die der Client nicht darstellt.
if type(m) == "table" then
    welt.unsichtbar = {player = true}
    local gesetzt = m._gesetzt
    FeuernIn(welt, "PORTRAITS_UPDATED")
    pruefe("4a unsichtbar: das Modell steht noch da", m._gezeigt, false)
    pruefe("4a unsichtbar: das flache Bild ist weg", teil.region._alpha, 1)
    pruefe("4a unsichtbar: SetUnit wird trotzdem gerufen", m._gesetzt, gesetzt)
    welt.unsichtbar = nil
    FeuernIn(welt, "PORTRAITS_UPDATED")
    pruefe("4a wieder sichtbar: das Modell kommt nicht zurück", m._gezeigt, true)
    pruefe("4a wieder sichtbar: das flache Bild bleibt", teil.region._alpha, 0)

    -- b) SetUnit gelingt, aber es lädt nichts.
    welt.modellLeer = {player = true}
    FeuernIn(welt, "PORTRAITS_UPDATED")
    pruefe("4b leer: das Modell steht noch da", m._gezeigt, false)
    pruefe("4b leer: das flache Bild ist weg", teil.region._alpha, 1)
    welt.modellLeer = nil
    -- ERST WIEDER ZEIGEN: sonst stuende das Modell aus b) schon
    -- versteckt da, und "c) versteckt es" waere ohne Zutun wahr.
    FeuernIn(welt, "PORTRAITS_UPDATED")
    pruefe("4c Ausgangslage: das Modell ist nicht gezeigt", m._gezeigt, true)

    -- c) SetUnit wirft.
    welt.modellWirft = true
    FeuernIn(welt, "PORTRAITS_UPDATED")
    pruefe("4c wirft: das Modell steht noch da", m._gezeigt, false)
    pruefe("4c wirft: das flache Bild ist weg", teil.region._alpha, 1)
    welt.modellWirft = nil
    FeuernIn(welt, "PORTRAITS_UPDATED")
    pruefe("4d Ausgangslage: das Modell ist nicht gezeigt", m._gezeigt, true)

    -- d) UnitIsVisible ist nicht zu lesen: dann WIRD es versucht.
    welt.sichtbarWirft = true
    FeuernIn(welt, "PORTRAITS_UPDATED")
    pruefe("4d unlesbar: es wird nicht versucht", m._gezeigt, true)
    welt.sichtbarWirft = nil
    FeuernIn(welt, "PORTRAITS_UPDATED")
end
-- e) Ein Client ohne PlayerModel: das flache Bild, kein Fehler.
do
    local S2, u2, w2, Teil2 = Welt({ohneModell = true})
    local t2 = Teil2(1)
    wahr("4e ohne PlayerModel: kein Teil", t2 ~= nil)
    if t2 then
        pruefe("4e ohne PlayerModel: ein Modell am Teil", t2._sanaModell, false)
        pruefe("4e ohne PlayerModel: das flache Bild fehlt",
            t2.region._portrait and t2.region._portrait[1], "player")
        pruefe("4e ohne PlayerModel: die Fläche ist unsichtbar", t2.region._alpha, 1)
    end
    -- Und es wird nicht bei jedem Auffrischen neu versucht.
    FeuernIn(w2, "PORTRAITS_UPDATED")
    pruefe("4e ohne PlayerModel: neu versucht", t2 and t2._sanaModell, false)
end
-- f) Ein Client, dem SetPortraitZoom fehlt: kein halbes Modell.
do
    local S3, u3, w3, Teil3 = Welt({ohneMethode = {SetPortraitZoom = true}})
    local t3 = Teil3(1)
    if t3 then
        pruefe("4f ohne SetPortraitZoom: ein Modell am Teil", t3._sanaModell, false)
        pruefe("4f ohne SetPortraitZoom: die Fläche ist unsichtbar", t3.region._alpha, 1)
    end
end

-------------------------------------------------
-- 6. Der Vorrat
-------------------------------------------------
do
    local halter = u.CreateFrame("Frame", nil, u.UIParent)
    local e1 = {kennung = "vorrat3d", art = "symbol", quelle = "portrait3d",
        anker = "TOPLEFT", x = 0, y = 0, breite = 40, hoehe = 40,
        farbe = {1, 1, 1, 1}, an = true, wert = "", ebene = "ueber"}
    local t = I.Vorschau(halter, e1, halter, "gruppe")
    wahr("6 keine Vorschau", t ~= nil)
    if t then
        local mm = t._sanaModell
        -- DIE VORSCHAU DES DESIGNERS zeigt den echten Kopf (seit 0.42.0
        -- fasst sie den Charakter an, den die Vorlagenart meint).
        wahr("6 die Vorschau hat kein Modell", type(mm) == "table")
        if type(mm) == "table" then
            pruefe("6 die Vorschau zeigt nicht den Spieler", mm._einheit, "player")
            pruefe("6 die Vorschau zeigt das Modell nicht", mm._gezeigt, true)
            I.Loesen(t)
            pruefe("6 nach dem Lösen steht das Modell noch", mm._gezeigt, false)
            pruefe("6 nach dem Lösen trägt es noch die Einheit", mm._einheit, nil)
            pruefe("6 nach dem Lösen bleibt die Fläche unsichtbar", t.region._alpha, 1)
            -- Dasselbe Teil, jetzt als FLACHES Portrait: kein Modell darüber.
            local e2 = {kennung = "vorrat2d", art = "symbol", quelle = "portrait",
                anker = "TOPLEFT", x = 0, y = 0, breite = 26, hoehe = 26,
                farbe = {1, 1, 1, 1}, an = true, wert = "", ebene = "ueber"}
            local t2 = I.Vorschau(halter, e2, halter, "gruppe")
            pruefe("6 der Vorrat gibt ein anderes Teil heraus", t2, t)
            if t2 then
                pruefe("6 über dem flachen Portrait steht das Modell", mm._gezeigt, false)
                pruefe("6 das flache Portrait ist unsichtbar", t2.region._alpha, 1)
                I.Loesen(t2)
            end
            -- Und zurück auf 3D: DASSELBE Modell, kein zweites.
            local vorher = #(welt.modelle or {})
            local t3 = I.Vorschau(halter, e1, halter, "gruppe")
            if t3 == t then
                pruefe("6 beim zweiten Mal entsteht ein neues Modell",
                    #(welt.modelle or {}), vorher)
                pruefe("6 beim zweiten Mal kommt das Modell nicht", mm._gezeigt, true)
            end
            if t3 then I.Loesen(t3) end
        end
    end
end

-------------------------------------------------
-- 7. Der Designer zeigt die Portraitreihen nicht
-------------------------------------------------
do
    local q = assert(io.open(WURZEL .. "/Oberflaeche/Designer.lua")):read("*a")
    -- Die Reihen hängen an P.ORDNUNG und P.EINHEIT -- und dort steht
    -- die Quelle nicht (Abschnitt 1). Hier nur, dass niemand sie im
    -- Designer von Hand dazugeschrieben hat.
    local stelle = q:find("local function IstPortrait()", 1, true)
    wahr("7 IstPortrait nicht gefunden -- nichts geprüft", stelle ~= nil)
    if stelle then
        local rumpf = q:sub(stelle, stelle + 400)
        wahr("7 IstPortrait nennt portrait3d", rumpf:find("portrait3d", 1, true) == nil)
    end
end

-------------------------------------------------
-- 9. Schwarzweiß bei tot oder offline (0.156.0)
--
-- Verlangt: "kann man den Indikator Portrait 3D auch auf schwarz weiss
-- umfärben wenn der Charakter tot ist, deaktivierbar".
-------------------------------------------------
do
    local S9, u9, w9, Teil9, e9 = Welt()
    local M9 = S9.module.portrait3d
    local function Lauscht(ereignis)
        for _, f in ipairs(w9.rahmen or {}) do
            if f._ereignisse and f._ereignisse[ereignis] and f._skripte
                and f._skripte.OnEvent and f._sanaGrauProbe == nil then
                -- nur der Lauscher dieses Moduls trägt KEINE anderen
                if not f._ereignisse["PLAYER_LOGIN"] and not f._ereignisse["UNIT_MAXHEALTH"]
                    and not f._ereignisse["UNIT_AURA"] and not f._ereignisse["UNIT_POWER_UPDATE"] then
                    local n = 0
                    for _ in pairs(f._ereignisse) do n = n + 1 end
                    if n <= 3 then return true end
                end
            end
        end
        return false
    end
    local function Wache()
        local n = 0
        for _ in pairs(M9.wach) do n = n + 1 end
        return n
    end
    local teil, knopf = Teil9(1)
    local m = teil and teil._sanaModell
    wahr("9 kein Modell -- nichts geprüft", type(m) == "table")
    if type(m) == "table" then
        local einheit = m._einheit
        -- a) Ohne Haken: farbig, nicht wach, nichts angemeldet.
        w9.tot = true
        FeuernIn(w9, "PORTRAITS_UPDATED")
        pruefe("9a ohne Haken grau", m._grau, 0)
        pruefe("9a ohne Haken wach", Wache(), 0)
        pruefe("9a ohne Haken Ereignisse angemeldet", Lauscht("UNIT_CONNECTION"), false)
        w9.tot = false

        -- b) Haken an, lebendig: farbig, wach, angemeldet.
        e9.portraitGrauTot = true
        FeuernIn(w9, "PORTRAITS_UPDATED")
        pruefe("9b lebendig grau", m._grau, 0)
        wahr("9b nicht wach", Wache() >= 1)
        pruefe("9b Ereignisse nicht angemeldet", Lauscht("UNIT_CONNECTION"), true)

        -- c) Stirbt: grau -- und das Modell wird dafür NICHT neu geladen.
        local geladen = m._gesetzt
        w9.tot = true
        FeuernIn(w9, "UNIT_HEALTH", einheit)
        pruefe("9c tot nicht grau", m._grau, 1)
        pruefe("9c Modell neu geladen", m._gesetzt, geladen)
        -- noch ein Ereignis: nichts zu tun, nichts gesetzt
        local gesetzt = m._grauGesetzt
        FeuernIn(w9, "UNIT_HEALTH", einheit)
        pruefe("9c ohne Wechsel erneut gesetzt", m._grauGesetzt, gesetzt)

        -- d) Fremde Einheit: dieses Modell bleibt.
        w9.tot = false
        FeuernIn(w9, "UNIT_HEALTH", "raid39")
        pruefe("9d fremde Einheit stellt um", m._grau, 1)
        -- e) Lebt wieder: farbig.
        FeuernIn(w9, "UNIT_FLAGS", einheit)
        pruefe("9e lebendig bleibt grau", m._grau, 0)

        -- f) Geheime Einheit: nicht verglichen, alle gestellt, kein Wurf.
        w9.tot = true
        FeuernIn(w9, "UNIT_HEALTH", "GEHEIM")
        pruefe("9f geheime Einheit stellt nicht", m._grau, 1)
        w9.tot = false
        FeuernIn(w9, "UNIT_HEALTH", einheit)

        -- g) Das Füllen setzt hart -- auch wenn der Client beim Neuladen
        -- vergessen hätte.
        w9.tot = true
        FeuernIn(w9, "UNIT_HEALTH", einheit)
        m._grau = 0                      -- der Client hat es verworfen
        FeuernIn(w9, "PORTRAITS_UPDATED")
        pruefe("9g Füllen setzt nicht hart", m._grau, 1)
        w9.tot = false

        -- h) Offline: eigener Haken.
        e9.portraitGrauTot = false
        e9.portraitGrauOffline = true
        w9.verbunden = false
        FeuernIn(w9, "PORTRAITS_UPDATED")
        pruefe("9h offline nicht grau", m._grau, 1)
        w9.verbunden = true
        FeuernIn(w9, "UNIT_CONNECTION", einheit)
        pruefe("9h verbunden bleibt grau", m._grau, 0)

        -- i) Haken wieder aus: farbig und nicht mehr wach.
        e9.portraitGrauOffline = false
        w9.tot = true
        FeuernIn(w9, "PORTRAITS_UPDATED")
        pruefe("9i abgeschaltet trotzdem grau", m._grau, 0)
        wahr("9i abgeschaltet noch wach", M9.wach[m] == nil)
        w9.tot = false

        -- j) Lösen: farbig zurück in den Vorrat.
        e9.portraitGrauTot = true
        w9.tot = true
        FeuernIn(w9, "PORTRAITS_UPDATED")
        pruefe("9j vor dem Lösen grau", m._grau, 1)
        M9.Loesen(teil)
        pruefe("9j gelöst bleibt grau", m._grau, 0)
        wahr("9j gelöst noch wach", M9.wach[m] == nil)
        w9.tot = false
    end

    -- k) Ein Client ohne SetDesaturation: kein Wurf, das Modell steht.
    local S2, _, w2, Teil2, e2 = Welt({ohneEntsaettigung = true})
    e2.portraitGrauTot = true
    w2.tot = true
    FeuernIn(w2, "PORTRAITS_UPDATED")
    local t2 = Teil2(1)
    local m2 = t2 and t2._sanaModell
    wahr("9k ohne die Methode kein Modell", type(m2) == "table" and m2:IsShown())
    FeuernIn(w2, "UNIT_HEALTH", m2 and m2._einheit)

    -- l) Der Designer: die zwei Haken für diese Quelle, der Katalog an.
    local q = assert(io.open(WURZEL .. "/Oberflaeche/Designer.lua")):read("*a")
    local ab = q:find('Reihe("pGrau"', 1, true)
    wahr("9l Reihe pGrau fehlt", ab ~= nil)
    if ab then
        local stueck = q:sub(ab, ab + 420)
        wahr("9l Haken tot", stueck:find('"portraitGrauTot"', 1, true) ~= nil)
        wahr("9l Haken offline", stueck:find('"portraitGrauOffline"', 1, true) ~= nil)
        wahr("9l links gilt für beide Portraitarten",
            stueck:find("linksGilt = D.MitGrau", 1, true) ~= nil)
        wahr("9l rechts gilt für beide Portraitarten",
            stueck:find("rechtsGilt = D.MitGrau", 1, true) ~= nil)
    end
    -- Form, Rundung, Zoom bleiben dem flachen Bild
    local form = q:find('Reihe("pForm"', 1, true)
    wahr("9l pForm gilt für das 3D-Portrait",
        form and q:sub(form, form + 420):find("MitGrau", 1, true) == nil)
    local D9 = S9.oberflaeche and S9.oberflaeche.designer
    wahr("9l D.IstPortrait3D fehlt", type(D9) == "table" and type(D9.IstPortrait3D) == "function")
    wahr("9l D.MitGrau fehlt", type(D9) == "table" and type(D9.MitGrau) == "function")
    local kat = q:find('{name = "Porträt (3D)"', 1, true)
    wahr("9l Katalog schaltet tot-grau nicht ein",
        kat and q:sub(kat, kat + 420):find("portraitGrauTot = true", 1, true) ~= nil)
    -- der Bericht nennt es
    local text = table.concat(M9.Bericht(), "\n")
    wahr("9 Bericht nennt schwarzweiss", text:find("schwarzweiss", 1, true) ~= nil)
end

-------------------------------------------------
-- 10. Die Deckkraft des Modells folgt dem Knopf (0.159.1)
--
-- Gemeldet: außer Reichweite blendet das Unitframe ab, das 3D-Portrait
-- bleibt voll deckend.
-------------------------------------------------
do
    local S10, u10, w10, Teil10, e10 = Welt()
    local M10, Dk = S10.module.portrait3d, S10.kern.deckkraft
    local t1, k1 = Teil10(1)
    local t2, k2 = Teil10(2)
    local m1, m2 = t1 and t1._sanaModell, t2 and t2._sanaModell
    wahr("10 keine zwei Modelle -- nichts geprüft", type(m1) == "table" and type(m2) == "table")
    if type(m1) == "table" and type(m2) == "table" then
        pruefe("10 KnopfVon findet den Knopf", M10.KnopfVon(m1), k1)
        pruefe("10 anfangs voll deckend", m1._modellAlpha, 1)

        -- a) Hart: außer Reichweite steht das Modell auf demselben Wert.
        Dk.Dauer(k1, 0)
        Dk.Wunsch(k1, "reichweite", 0.45)
        pruefe("10a Modell geht nicht mit", m1._modellAlpha, 0.45)
        pruefe("10a der Nachbar wurde mitgenommen", m2._modellAlpha, 1)
        Dk.Wunsch(k1, "reichweite", nil)
        pruefe("10a zurück in Reichweite", m1._modellAlpha, 1)

        -- b) Mit Blende: derselbe Takt, in Schritten, am Ende genau.
        Dk.Dauer(k1, 0.2)
        Dk.Wunsch(k1, "reichweite", 0.45)
        local schritt = m1._skripte and m1._skripte.OnUpdate
        wahr("10b kein Takt für die Blende", type(schritt) == "function")
        if type(schritt) == "function" then
            pruefe("10b springt sofort", m1._modellAlpha, 1)
            schritt(m1, 0.1)
            wahr("10b nach der Hälfte nicht dazwischen: " .. tostring(m1._modellAlpha),
                m1._modellAlpha < 1 and m1._modellAlpha > 0.45)
            schritt(m1, 0.15)
            pruefe("10b am Ende nicht genau", m1._modellAlpha, 0.45)
            pruefe("10b der Takt läuft weiter", m1._skripte.OnUpdate, nil)
        end
        -- Mitten in der Blende umgedreht: vom Stand weiter, kein Sprung.
        -- Erst ganz zurück auf 1, dann halb hinunter (0,725), dann
        -- wieder hinauf -- begänne die Blende jedes Mal bei 1, stünde
        -- das Modell nach dem Umdrehen sofort wieder voll da.
        Dk.Wunsch(k1, "reichweite", nil)
        if type(m1._skripte.OnUpdate) == "function" then m1._skripte.OnUpdate(m1, 1) end
        pruefe("10b zurück auf voll", m1._modellAlpha, 1)
        Dk.Wunsch(k1, "reichweite", 0.45)
        if type(m1._skripte.OnUpdate) == "function" then
            m1._skripte.OnUpdate(m1, 0.1)
            local mitte = m1._modellAlpha
            wahr("10b halb hinunter steht nicht dazwischen: " .. tostring(mitte),
                mitte < 0.8 and mitte > 0.6)
            Dk.Wunsch(k1, "reichweite", nil)
            pruefe("10b beim Umdrehen gesprungen", m1._modellAlpha, mitte)
            m1._skripte.OnUpdate(m1, 0.002)
            wahr("10b die Blende beginnt nicht am Stand: " .. tostring(m1._modellAlpha)
                .. " statt nahe " .. tostring(mitte),
                math.abs(m1._modellAlpha - mitte) < 0.02)
            m1._skripte.OnUpdate(m1, 1)
            pruefe("10b nach dem Umdrehen am Ziel", m1._modellAlpha, 1)
        else
            melde("10b kein Takt beim Abblenden")
        end
        -- Für c): der Knopf steht außer Reichweite.
        Dk.Dauer(k1, 0)
        Dk.Wunsch(k1, "reichweite", 0.45)

        -- c) Neu gefüllt an einem Knopf außer Reichweite: hart auf den
        --    Stand des Knopfes.
        m1._modellAlpha = 1
        FeuernIn(w10, "PORTRAITS_UPDATED")
        pruefe("10c nach dem Füllen nicht auf dem Stand des Knopfes", m1._modellAlpha, 0.45)

        -- d) Die Grunddeckkraft ist mit drin.
        Dk.Dauer(k1, 0); Dk.Dauer(k2, 0)
        Dk.GrundStellen(0.5)
        nah("10d Grund mal Wunsch", m1._modellAlpha, 0.5 * 0.45)
        nah("10d der Nachbar auf der Grunddeckkraft", m2._modellAlpha, 0.5)
        Dk.GrundStellen(1)
        Dk.Wunsch(k1, "reichweite", nil)
        pruefe("10d wieder voll", m1._modellAlpha, 1)

        -- e) Zurücksetzen und Lösen: voll deckend.
        Dk.Wunsch(k1, "reichweite", 0.45)
        Dk.Zuruecksetzen(k1)
        pruefe("10e Zurücksetzen nimmt das Modell nicht mit", m1._modellAlpha, 1)
        M10.AlphaFahren(m1, 0.3, 0)
        M10.Loesen(t1)
        pruefe("10e gelöst nicht voll deckend", m1._modellAlpha, 1)
    end

    -- f) Ein Client ohne SetModelAlpha: kein Wurf.
    local S2, _, w2, Teil2 = Welt({ohneModellAlpha = true})
    local tt, kk = Teil2(1)
    local ok = pcall(S2.kern.deckkraft.Wunsch, kk, "reichweite", 0.45)
    wahr("10f ohne die Methode wirft das Stellen", ok)
    wahr("10f ohne die Methode kein Modell", tt and tt._sanaModell and tt._sanaModell:IsShown())
end

-------------------------------------------------
-- 8. Der Bericht
-------------------------------------------------
do
    local ok, z = pcall(M.Bericht)
    wahr("8 der Bericht wirft", ok)
    if ok then
        local text = table.concat(z, "\n")
        wahr("8 der Bericht sagt nicht angemeldet", text:find("angemeldet", 1, true) ~= nil
            and text:find("NICHT", 1, true) == nil)
        local n = tonumber(text:match("Modelle (%d+)"))
        wahr("8 der Bericht zählt keine Modelle", (n or 0) >= 5)
        local g = tonumber(text:match("gezeigt (%d+)"))
        wahr("8 der Bericht zählt keine gezeigten", (g or 0) >= 5)
    end
    local gesagt = {}
    welt.print = function(...) gesagt[#gesagt + 1] = tostring((...)) end
    local okB, err = pcall(u.SlashCmdList["SANA"], "portrait")
    wahr("8 /sana portrait wirft: " .. tostring(err), okB)
end

-------------------------------------------------
-- 9. (0.94.1) DIE MAUS FÜLLT DAS MODELL NICHT NEU
--
-- Gemeldet: "wenn ich mit der Maus über das 3D-Portrait hovere,
-- resettet sich die Animation". Jedes SetUnit beginnt die Animation von
-- vorn, und das Überfahren frischte bis 0.94.0 den ganzen Knopf auf.
-------------------------------------------------
do
    local t9, k9 = Teil(1)
    local m9 = t9 and t9._sanaModell
    local sk = type(k9) == "table" and k9._skripte or {}
    wahr("9 kein Modell am ersten Teil", type(m9) == "table")
    wahr("9 kein OnEnter-Haken am Knopf", type(sk["OnEnter_haken"]) == "function")
    wahr("9 kein OnLeave-Haken am Knopf", type(sk["OnLeave_haken"]) == "function")
    if type(m9) == "table" and type(sk["OnEnter_haken"]) == "function"
        and type(sk["OnLeave_haken"]) == "function" then
        local vorher = m9._gesetzt
        wahr("9 INSTRUMENT: das Modell wurde nie gesetzt", vorher >= 1)
        sk["OnEnter_haken"](k9)
        wahr("9 INSTRUMENT: der Knopf merkt die Maus nicht",
            k9.zustand and k9.zustand.mouseover == true)
        pruefe("9 DAS BETRETEN HAT DAS MODELL NEU GESETZT", m9._gesetzt, vorher)
        sk["OnLeave_haken"](k9)
        pruefe("9 das Verlassen hat das Modell neu gesetzt", m9._gesetzt, vorher)
    end
end

print("---- portrait3d_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler > 0 and 1 or 0)
