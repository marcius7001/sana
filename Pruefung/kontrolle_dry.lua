--[==[
Trockenlauf 0.168.26: der Indikator "Kontrollverlust" (Quelle
"kontrolle") -- betäubt, in Furcht, verwandelt, zum Schweigen gebracht.

Die Schnittstelle ist C_LossOfControl
(Blizzard_APIDocumentationGenerated/LossOfControlDocumentation.lua): die
ZAEHLUNG je Einheit trägt keine Geheimmarke, die Daten des einzelnen
Effekts können geheim sein -- außer priority (NeverSecret).

  1. Angemeldet: Quelle, Arten, Ereignisse, Name im Designer, Vorgaben.
  2. Kein Effekt: Symbol, Rand und Text zeigen nichts.
  3. Ein Effekt: das Symbol des Zaubers, der Text des Spiels, der Rand.
  4. Mehrere: der mit der höchsten priority gewinnt.
  5. Er endet: alles wieder weg -- und der Nachbar blieb unberührt.
  6. Geheime Daten: nichts wird angefasst; Symbol und Text gehen
     unangesehen in die Senken, gewählt wird weiter nach priority.
  7. Ein Client ohne die Schnittstelle: nichts, kein Fehler.
  8. Die Vorschau des Designers (ohne Einheit) zeigt ein Beispiel.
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

local function Welt(zusatz)
    local welt = {print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
        kraft = 40, name = "Priester", klasse = "PRIEST", kraftTyp = 0,
        kraftToken = "MANA", zeiger = {0, 0}, zeit = 100, keineVorlagen = KARG,
        verbunden = true, rolle = "HEALER", zauberBekannt = {}, zauberImBuch = {},
        kontrolle = {}}
    for k, v in pairs(zusatz or {}) do welt[k] = v end
    local S, u = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)
    local function Feuern(e, ...)
        local liste = {}
        for i, f in ipairs(welt.rahmen or {}) do liste[i] = f end
        for _, f in ipairs(liste) do
            if f._ereignisse and f._ereignisse[e] and f._skripte and f._skripte.OnEvent then
                local ok, wie = pcall(f._skripte.OnEvent, f, e, ...)
                if not ok then melde(e .. " wirft: " .. tostring(wie)) end
            end
        end
    end
    Feuern("ADDON_LOADED", "Sana")
    Feuern("PLAYER_LOGIN")
    Feuern("PLAYER_ENTERING_WORLD", true, false)
    Feuern("GROUP_ROSTER_UPDATE")
    S.kern.kampf.Nachholen()
    -- Drei Indikatoren mit der Quelle, je einer je Art.
    local V = S.kern.vorlage
    for _, art in ipairs({"symbol", "text", "kasten"}) do
        local e = V.NeuerEintrag("k" .. art)
        e.art, e.quelle, e.an = art, "kontrolle", true
        V.Hinzufuegen("gruppe", e)
    end
    S.kern.kampf.Nachholen()
    local function Teil(nr, art)
        local k = S.rahmen.gruppe.knoepfe[nr]
        for _, st in ipairs((k and k.teile.indikatoren) or {}) do
            if st.eintrag and st.eintrag.kennung == "k" .. art then return st.teil, k end
        end
        return nil, k
    end
    return S, u, welt, Feuern, Teil
end

local S, u, welt, Feuern, Teil = Welt()
local Z, I = S.module.zustand, S.rahmen.indikator
local k1 = S.rahmen.gruppe.knoepfe[1]
local k2 = S.rahmen.gruppe.knoepfe[2]
local T1, T2 = k1 and k1.zustand.charakter, k2 and k2.zustand.charakter
wahr("0 keine zwei Gruppenknöpfe -- der Lauf prüfte nichts", type(T1) == "string" and type(T2) == "string")

-- 1. Angemeldet.
do
    local inListe = false
    for _, q in ipairs(I.QUELLEN) do if q == "kontrolle" then inListe = true end end
    wahr("1 die Quelle kontrolle ist nicht angemeldet", inListe)
    wahr("1 kein Füller", type(Z.FUELLEN["kontrolle"]) == "function")
    local inOrdnung = false
    for _, q in ipairs(Z.ORDNUNG) do if q == "kontrolle" then inOrdnung = true end end
    wahr("1 die Quelle steht nicht in der Reihenfolge des Designers", inOrdnung)
    local D = S.oberflaeche and S.oberflaeche.designer
    if type(D) == "table" and type(D.QUELLE_NAME) == "table" then
        pruefe("1 der Name im Designer", D.QUELLE_NAME["kontrolle"], "Kontrollverlust")
    end
    do
        local f = assert(io.open(WURZEL .. "/Oberflaeche/Designer.lua", "rb"))
        local t = f:read("*a") f:close()
        wahr("1 der Texturpfad wird für das Symbol angeboten (D.OHNE_PFAD)",
            t:find("kontrolle = true,", 1, true) ~= nil)
    end
    -- Die beiden Ereignisse des Arena-Rahmens.
    local gehoert = {}
    for _, f in ipairs(welt.rahmen or {}) do
        for e in pairs(f._ereignisse or {}) do gehoert[e] = true end
    end
    wahr("1 LOSS_OF_CONTROL_UPDATE ist nicht angemeldet", gehoert["LOSS_OF_CONTROL_UPDATE"])
    wahr("1 LOSS_OF_CONTROL_ADDED ist nicht angemeldet", gehoert["LOSS_OF_CONTROL_ADDED"])
    local f = assert(io.open(WURZEL .. "/Oberflaeche/Designer.lua", "rb"))
    local t = f:read("*a") f:close()
    wahr("1 die Vorgabe Kontrollverlust-Symbol fehlt", t:find('"Kontrollverlust-Symbol"', 1, true) ~= nil)
    wahr("1 die Vorgabe Kontrollverlust (Rand) fehlt", t:find('"Kontrollverlust (Rand)"', 1, true) ~= nil)
end

local sym, txt, kas = Teil(1, "symbol"), Teil(1, "text"), Teil(1, "kasten")
local sym2 = Teil(2, "symbol")
wahr("0 die drei Indikatoren sind nicht gebaut", sym and txt and kas and sym2)
local function Alpha(t) return t and t.region._alpha end
local function Text(t) return t and t.region._text end
local function Bild(t) return t and (t.region._textur or t.region._pfad or t.region._tex) end

if sym and txt and kas and sym2 then
    -- 2. Kein Effekt.
    Feuern("LOSS_OF_CONTROL_UPDATE", T1)
    pruefe("2 ohne Effekt steht das Symbol", Alpha(sym), 0)
    pruefe("2 ohne Effekt steht der Rand", Alpha(kas), 0)
    pruefe("2 ohne Effekt steht ein Text", Text(txt), "")

    -- 3. Ein Effekt.
    welt.kontrolle[T1] = {{locType = "STUN", spellID = 853, displayText = "Betäubt",
        iconTexture = 135963, priority = 5}}
    Feuern("LOSS_OF_CONTROL_ADDED", T1, 1)
    pruefe("3 betäubt und das Symbol fehlt -- das Ereignis kam nicht an oder die "
        .. "Zählung wird nicht gelesen", Alpha(sym), 1)
    pruefe("3 nicht das Symbol des Zaubers", Bild(sym), 135963)
    pruefe("3 nicht der Text des Spiels", Text(txt), "Betäubt")
    pruefe("3 betäubt und der Rand fehlt", Alpha(kas), 1)
    pruefe("3 der Nachbar zeigt das Symbol", Alpha(sym2), 0)

    -- 4. Mehrere: die höchste priority gewinnt, gleich an welcher Stelle.
    welt.kontrolle[T1] = {
        {locType = "ROOT", spellID = 339, displayText = "Bewegungsunfähig", iconTexture = 136100, priority = 2},
        {locType = "FEAR", spellID = 5782, displayText = "Furcht", iconTexture = 136183, priority = 9},
        {locType = "SILENCE", spellID = 15487, displayText = "Stille", iconTexture = 136164, priority = 4}}
    Feuern("LOSS_OF_CONTROL_UPDATE", T1)
    pruefe("4 nicht der Effekt mit der höchsten priority (Text)", Text(txt), "Furcht")
    pruefe("4 nicht der Effekt mit der höchsten priority (Symbol)", Bild(sym), 136183)

    -- 5. Er endet.
    welt.kontrolle[T1] = nil
    Feuern("LOSS_OF_CONTROL_UPDATE", T1)
    pruefe("5 vorbei und das Symbol steht noch", Alpha(sym), 0)
    pruefe("5 vorbei und der Text steht noch", Text(txt), "")
    pruefe("5 vorbei und der Rand steht noch", Alpha(kas), 0)

    -- 6. Geheime Daten (im Kampf).
    welt.kontrolleGeheim = true
    welt.kontrolle[T1] = {
        {locType = "ROOT", spellID = 339, displayText = "Bewegungsunfähig", iconTexture = 136100, priority = 2},
        {locType = "STUN", spellID = 853, displayText = "Betäubt", iconTexture = 135963, priority = 7}}
    local geworfen = S.kern.kampf.geworfen or 0
    Feuern("LOSS_OF_CONTROL_ADDED", T1, 2)
    pruefe("6 geheime Daten: das Symbol fehlt", Alpha(sym), 1)
    pruefe("6 geheime Daten: der Rand fehlt", Alpha(kas), 1)
    pruefe("6 geheime Daten: das Symbol ging nicht unangesehen in die Senke", Bild(sym), "GEHEIM")
    pruefe("6 geheime Daten: der Text ging nicht unangesehen in die Senke", Text(txt), "GEHEIM")
    pruefe("6 geheime Daten: es wurde geworfen", (S.kern.kampf.geworfen or 0) - geworfen, 0)
    welt.kontrolleGeheim = nil
    welt.kontrolle[T1] = nil
    Feuern("LOSS_OF_CONTROL_UPDATE", T1)

    -- 8. Die Vorschau des Designers: ohne Einheit ein Beispiel.
    local e = {art = "text", quelle = "kontrolle", farbe = {1, 1, 1, 1}}
    local ok, wie = pcall(Z.FUELLEN["kontrolle"], txt, e, nil)
    wahr("8 die Vorschau wirft: " .. tostring(wie), ok)
    wahr("8 die Vorschau zeigt keinen Beispieltext", type(Text(txt)) == "string" and Text(txt) ~= "")
    ok, wie = pcall(Z.FUELLEN["kontrolle"], sym, {art = "symbol", quelle = "kontrolle"}, nil)
    wahr("8 die Vorschau des Symbols wirft: " .. tostring(wie), ok)
    wahr("8 die Vorschau zeigt kein Bild", type(Bild(sym)) == "string" and Bild(sym) ~= "")
    pruefe("8 die Vorschau ist unsichtbar", Alpha(sym), 1)
end

-- 7. Ein Client ohne die Schnittstelle.
do
    local S7, u7, w7, Feuern7, Teil7 = Welt({ohneKontrolle = true})
    local t = Teil7(1, "symbol")
    wahr("7 kein Symbol gebaut", t ~= nil)
    local g = S7.kern.kampf.geworfen or 0
    Feuern7("LOSS_OF_CONTROL_UPDATE", S7.rahmen.gruppe.knoepfe[1].zustand.charakter)
    if t then pruefe("7 ohne die Schnittstelle steht das Symbol", t.region._alpha, 0) end
    pruefe("7 ohne die Schnittstelle wurde geworfen", (S7.kern.kampf.geworfen or 0) - g, 0)
end

print("---- kontrolle_dry: " .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
