--[==[
Trockenlauf 0.168.8: Anzeigen, die stehenblieben (Revision von 0.168.1,
Block 3).

  1. Der Farbverlauf des Lebensbalkens folgt UNIT_HEALTH.
  2. Gruppenwechsel im Kampf bei gleichem Token: Name und Farbe sofort.
  3. Das Grau des 2D-Portraits folgt Tod und Belebung.
  4. Die Uhr eines Zustands verfällt, wenn niemand hinsieht, und die
     Merkliste wird gefegt.
  5. Der Zauberbalken sieht bei gleichem Token nach.
  6. Die Zielzahl wird leer, wenn dieser Charakter nicht nachzuschlagen
     ist.
  7. Ein Text aus dem Vorrat behält keine Höhe, ein Symbol keinen
     Ausschnitt.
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

local welt = {print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
    kraft = 40, name = "Priester", reich = "Thrall", klasse = "PRIEST",
    kraftTyp = 0, kraftToken = "MANA", zeiger = {0, 0}, zeit = 100,
    keineVorlagen = KARG, verbunden = true, rolle = "HEALER",
    zauberBekannt = {}, zauberImBuch = {}}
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
local I, V, K, Z = S.rahmen.indikator, S.kern.vorlage, S.rahmen.knopf, S.module.zustand
local Kampf = S.kern.kampf
Kampf.Nachholen()

local function Knopf(token, rahmen)
    for k in pairs(K.alle) do
        if k.zustand.charakter == token and k.rahmen == (rahmen or "gruppe") then return k end
    end
end
local function Teil(knopf, quelle)
    for _, st in ipairs(knopf.teile.indikatoren or {}) do
        if st.eintrag.quelle == quelle then return st.teil, st.eintrag end
    end
end

-------------------------------------------------
-- 1. Der Farbverlauf
-------------------------------------------------
do
    local KEN
    for _, e in ipairs(V.Indikatoren("gruppe") or {}) do
        if e.art == "lebensbalken" and e.an ~= false then KEN = e.kennung break end
    end
    if not KEN then
        local e = V.NeuerEintrag("revleben")
        e.art, e.quelle, e.an = "lebensbalken", "lebensbalken", true
        V.Hinzufuegen("gruppe", e)
        KEN = "revleben"
    end
    V.Setzen("gruppe", KEN, "verlauf", true)
    welt.prozent, welt.leben = 1.0, 100
    K.AlleAuffrischen("indikatoren"); K.AlleAuffrischen()
    local k = Knopf("player")
    local b = k and k.teile.lebensbalken and k.teile.lebensbalken[KEN]
    wahr("1 INSTRUMENT: kein Lebensbalken", b ~= nil)
    if b then
        local tex = b:GetStatusBarTexture()
        local voll = tex._vertex and tex._vertex[1]
        wahr("1 INSTRUMENT: der Verlauf färbt nicht", voll ~= nil)
        welt.prozent, welt.leben = 0.10, 10
        Feuern("UNIT_HEALTH", "player")
        local wenig = tex._vertex and tex._vertex[1]
        wahr("1 die Farbe folgt UNIT_HEALTH nicht (" .. tostring(voll) .. " -> " .. tostring(wenig) .. ")",
            wenig ~= voll)
        K.Auffrischen(k)
        pruefe("1 das Vollauffrischen sagt dasselbe", tex._vertex and tex._vertex[1], wenig)
        -- und zurück
        welt.prozent, welt.leben = 1.0, 100
        Feuern("UNIT_HEALTH", "player")
        pruefe("1 zurück auf voll", tex._vertex and tex._vertex[1], voll)
        -- Ohne Verlauf fasst UNIT_HEALTH die Farbe nicht an.
        V.Setzen("gruppe", KEN, "verlauf", false)
        K.AlleAuffrischen("indikatoren"); K.AlleAuffrischen()
        k = Knopf("player")
        b = k.teile.lebensbalken[KEN]
        tex = b:GetStatusBarTexture()
        local fest = tex._vertex and tex._vertex[1]
        welt.prozent, welt.leben = 0.10, 10
        Feuern("UNIT_HEALTH", "player")
        pruefe("1 ohne Verlauf bleibt die Farbe", tex._vertex and tex._vertex[1], fest)
    end
    welt.prozent, welt.leben = nil, 70
end

-------------------------------------------------
-- 2. Gruppenwechsel im Kampf, gleicher Token
-------------------------------------------------
do
    local e = V.NeuerEintrag("revname")
    e.art, e.quelle, e.klassenfarbe, e.an = "text", "name", true, true
    V.Hinzufuegen("gruppe", e)
    welt.name, welt.klasse = "Priester", "PRIEST"
    Feuern("GROUP_ROSTER_UPDATE")
    Kampf.Nachholen()
    local k = Knopf("party2")
    local teil = Teil(k, "name")
    wahr("2 INSTRUMENT: kein Namenstext", teil ~= nil)
    if teil then
        pruefe("2 vor dem Kampf", teil.region:GetText(), "Priester")
        welt.kampf = true
        welt.name, welt.klasse = "Krieger", "WARRIOR"   -- party2 ist jetzt jemand anderes
        Stube.verboten = {}
        Feuern("GROUP_ROSTER_UPDATE")
        pruefe("2 im Kampf sofort der neue Name", teil.region:GetText(), "Krieger")
        pruefe("2 dabei nichts Verbotenes", #Stube.verboten, 0)
        -- Ein ANDERER Token bleibt aufgeschoben: das ist geschützt.
        pruefe("2 anderer Token im Kampf: aufgeschoben", K.Charakter(k, "party3"), false)
        pruefe("2 der Token ist im Kampf noch der alte", k.zustand.charakter, "party2")
        Kampf.Verwerfen("knopf:charakter:" .. tostring(k:GetName()))
        welt.kampf = false
        Feuern("PLAYER_REGEN_ENABLED")
        Kampf.Nachholen()
        pruefe("2 nach dem Kampf", teil.region:GetText(), "Krieger")
    end
    V.Entfernen("gruppe", "revname")
    welt.name, welt.klasse = "Priester", "PRIEST"
end

-------------------------------------------------
-- 3. Das Grau des 2D-Portraits
-------------------------------------------------
if I.QuelleTraegt("portrait", "symbol") then
    local e = V.NeuerEintrag("revport")
    e.art, e.quelle, e.portraitGrauTot, e.an = "symbol", "portrait", true, true
    V.Hinzufuegen("gruppe", e)
    welt.tot = false
    Feuern("GROUP_ROSTER_UPDATE")
    Kampf.Nachholen()
    local k = Knopf("party2")
    local teil = k and Teil(k, "portrait")
    wahr("3 INSTRUMENT: kein Portrait", teil ~= nil)
    if teil then
        local gefragt = 0
        local roh = u.SetPortraitTexture
        if roh then u.SetPortraitTexture = function(...) gefragt = gefragt + 1 return roh(...) end end
        pruefe("3 lebend", teil.region._entfaerbt and true or false, false)
        welt.tot = true
        Feuern("UNIT_HEALTH", "party2"); Feuern("UNIT_FLAGS", "party2")
        pruefe("3 gestorben: grau", teil.region._entfaerbt and true or false, true)
        welt.tot = false
        Feuern("UNIT_HEALTH", "party2"); Feuern("UNIT_FLAGS", "party2")
        pruefe("3 belebt: farbig", teil.region._entfaerbt and true or false, false)
        pruefe("3 das Bild wird dabei nicht neu geholt", gefragt, 0)
        if roh then u.SetPortraitTexture = roh end
        -- Ein fremder Token fasst es nicht an.
        welt.tot = true
        Feuern("UNIT_HEALTH", "party4")
        pruefe("3 ein fremder Token", teil.region._entfaerbt and true or false, false)
        welt.tot = false
        -- Zurück in den Vorrat: der Lauscher kennt das Teil nicht mehr.
        V.Entfernen("gruppe", "revport")
        K.AlleAuffrischen("indikatoren")
        pruefe("3 nach dem Lösen nicht mehr wach", S.module.portrait.grauWach[teil], nil)
    else
        V.Entfernen("gruppe", "revport")
    end
    -- Ohne den Haken wird nichts geweckt.
    local wach = 0
    for _ in pairs(S.module.portrait.grauWach) do wach = wach + 1 end
    pruefe("3 ohne Haken ist niemand wach", wach, 0)
elseif not KARG then
    melde("3 INSTRUMENT: keine Quelle portrait")
end

-------------------------------------------------
-- 4. Die Uhr eines Zustands
-------------------------------------------------
do
    for k in pairs(Z.seit) do Z.seit[k] = nil end
    welt.zeit = 1000
    pruefe("4 zuerst gesehen", Z.Dauer("Tot", "target"), 0)
    -- Der Takt sieht jede Sekunde hin: die Uhr läuft.
    for t = 1001, 1010 do welt.zeit = t; Z.Dauer("Tot", "target") end
    pruefe("4 angesehen läuft die Uhr", Z.Dauer("Tot", "target"), 10)
    -- Genau an der Grenze gilt sie noch.
    welt.zeit = 1010 + Z.DAUER_LUECKE
    pruefe("4 an der Grenze", Z.Dauer("Tot", "target"), 10 + Z.DAUER_LUECKE)
    -- Zehn Minuten sah niemand hin: neu.
    welt.zeit = 2000
    pruefe("4 nach der Lücke beginnt sie neu", Z.Dauer("Tot", "target"), 0)
    -- Fegen: was niemand ansieht, fliegt.
    Z.Dauer("AFK", "party3")
    welt.zeit = 2003
    Z.Dauer("Tot", "target")
    Z.SeitFegen()
    local n = 0
    for _ in pairs(Z.seit) do n = n + 1 end
    pruefe("4 vor der Lücke bleibt beides", n, 2)
    welt.zeit = 2007
    Z.Dauer("Tot", "target")
    Z.SeitFegen()
    n = 0
    for _ in pairs(Z.seit) do n = n + 1 end
    pruefe("4 nach der Lücke ist der Unbesehene weg", n, 1)
    for k in pairs(Z.seit) do Z.seit[k] = nil end
end

-------------------------------------------------
-- 5. Der Zauberbalken bei gleichem Token
-------------------------------------------------
do
    local F = S.module.faehigkeiten
    local q = assert(io.open(WURZEL .. "/Module/Faehigkeitenbalken.lua", "rb")):read("*a"):gsub("\r\n", "\n")
    wahr("5 bei gleichem Token wird nicht nachgesehen",
        q:find("        if b.angemeldet == charakter then\n", 1, true)
        and q:find("            Nachsehen(b, charakter)\n        else\n            Anmelden(b, charakter)", 1, true))
end

-------------------------------------------------
-- 6. Die Zielzahl
-------------------------------------------------
do
    local fuellen = I.quellen["zielzahl"] and I.quellen["zielzahl"].fuellen
    if type(fuellen) == "function" then
        local text = u.CreateFrame("Frame"):CreateFontString()
        local teil = {art = "text", region = text}
        local eintrag = {art = "text", quelle = "zielzahl"}
        local roh = u.UnitGUID
        u.UnitGUID = function(einheit) return "guid-" .. tostring(einheit) end
        if Z.KarteVeralten then Z.KarteVeralten() end
        fuellen(teil, eintrag, "party2")
        local vorher = text:GetText()
        wahr("6 INSTRUMENT: keine Zahl (" .. tostring(vorher) .. ")", tonumber(vorher) ~= nil)
        -- Derselbe Token, aber DIESER Charakter ist nicht zu lesen.
        u.UnitGUID = function(einheit)
            if einheit == "party2" then return "GEHEIM" end
            return "guid-" .. tostring(einheit)
        end
        text:SetText("7")
        fuellen(teil, eintrag, "party2")
        pruefe("6 unlesbar: leer statt der alten Zahl", text:GetText(), "")
        u.UnitGUID = roh
    elseif not KARG then
        melde("6 INSTRUMENT: keine Quelle zielzahl")
    end
end

-------------------------------------------------
-- 7. Aus dem Vorrat: Texthöhe und Ausschnitt
-------------------------------------------------
do
    local eltern = u.CreateFrame("Frame", nil, u.UIParent)
    eltern:SetSize(100, 40)
    local hoch = {kennung = "tHoch", art = "text", quelle = "fest", anker = "CENTER",
        x = 0, y = 0, breite = 0, hoehe = 20, farbe = {1, 1, 1, 1}, an = true, wert = "x"}
    local teil = I.Anlegen(eltern, hoch)
    I.Stellen(teil, hoch, eltern)
    wahr("7 Höhe gesetzt (" .. tostring(teil.region:GetHeight()) .. ")",
        math.abs(teil.region:GetHeight() - 20) < 0.6)
    I.Loesen(teil)
    local auto = {kennung = "tAuto", art = "text", quelle = "fest", anker = "CENTER",
        x = 0, y = 0, breite = 0, hoehe = 0, farbe = {1, 1, 1, 1}, an = true, wert = "x"}
    local wieder = I.Anlegen(eltern, auto)
    pruefe("7 INSTRUMENT: der Vorrat gibt dasselbe Teil", wieder == teil, true)
    I.Stellen(wieder, auto, eltern)
    pruefe("7 automatisch nimmt die Höhe zurück", wieder.region:GetHeight(), 0)
    I.Loesen(wieder)

    -- Ein Symbol mit einem Ausschnitt (wie eine Zielmarkierung).
    local sym = {kennung = "sA", art = "symbol", quelle = "fest", anker = "CENTER",
        x = 0, y = 0, breite = 16, hoehe = 16, farbe = {1, 1, 1, 1}, an = true,
        wert = "Interface\\Icons\\INV_Misc_QuestionMark"}
    local s1 = I.Anlegen(eltern, sym)
    I.Stellen(s1, sym, eltern)
    s1.region:SetTexCoord(0, 0.25, 0, 0.25)
    I.Loesen(s1)
    local s2 = I.Anlegen(eltern, sym)
    pruefe("7 INSTRUMENT: der Vorrat gibt dasselbe Symbol", s2 == s1, true)
    I.Stellen(s2, sym, eltern)
    local c = s2.region._coord
    wahr("7 INSTRUMENT: der Ausschnitt ist nicht zu lesen", type(c) == "table" and c[1] ~= nil)
    if type(c) == "table" and c[1] ~= nil then
        pruefe("7 Ausschnitt links", c[1], 0)
        pruefe("7 Ausschnitt rechts", c[2], 1)
    end
end

print("---- anzeige_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " FEHLER")))
os.exit(fehler > 0 and 1 or 0)
