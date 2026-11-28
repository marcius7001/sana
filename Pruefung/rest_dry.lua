--[==[
Trockenlauf 0.168.32: der Rest von Blizzards Unitframes -- Totems,
Sprachchat, Ehrenstufe, Kampfzahlen, und das Fahrzeugzeichen der Rolle.

  1. Angemeldet: sieben Quellen, Arten, Namen, Vorgaben.
  2. Totems: nur am eigenen Charakter; Bild und Wahrheitswert gehen
     durch; der Nachbar bleibt aus; geheim wird durchgereicht.
  3. Sprachchat: wer spricht, über die GUID; wer aufhört; geheim
     bleibt aus.
  4. Ehrenstufe: die Zahl; 0 ist leer; geheim geht ungelesen durch.
  5. Kampfzahlen: Schaden, Heilung, Verfehlt -- Text und Farbe, und
     die Einblendung läuft; der Nachbar zeigt nichts.
  6. Ohne die Schnittstellen: aus, kein Fehler.
  7. Die Rolle hört auf die Fahrzeug-Ereignisse.
  8. Zurück in den Vorrat: aus den Merklisten.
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

local QUELLEN = {totem1 = "symbol", totem2 = "symbol", totem3 = "symbol", totem4 = "symbol",
    spricht = "symbol", ehre = "text", kampfzahl = "text"}

local function Welt(zusatz)
    local welt = {print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
        kraft = 40, name = "Schamane", klasse = "SHAMAN", kraftTyp = 0,
        kraftToken = "MANA", zeiger = {0, 0}, zeit = 100, keineVorlagen = KARG,
        verbunden = true, rolle = "HEALER", zauberBekannt = {}, zauberImBuch = {},
        guid = {player = "Player-1-A", party1 = "Player-1-B", party2 = "Player-1-C",
            party3 = "Player-1-D", party4 = "Player-1-E"}}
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
    local V = S.kern.vorlage
    for q, art in pairs(QUELLEN) do
        local e = V.NeuerEintrag("r" .. q)
        e.art, e.quelle, e.an = art, q, true
        e.breite, e.hoehe = 20, 20
        V.Hinzufuegen("gruppe", e)
    end
    S.kern.kampf.Nachholen()
    -- Der Knopf einer Einheit und darauf das Teil einer Quelle.
    local function Teil(einheit, q)
        for _, k in ipairs(S.rahmen.gruppe.knoepfe) do
            if k.zustand.charakter == einheit then
                for _, st in ipairs(k.teile.indikatoren or {}) do
                    if st.eintrag and st.eintrag.kennung == "r" .. q then return st.teil, st.eintrag end
                end
            end
        end
        return nil
    end
    return S, u, welt, Feuern, Teil
end

local S, u, welt, Feuern, Teil = Welt()
local Z, I = S.module.zustand, S.rahmen.indikator
local R = Z.rest
wahr("0 Z.rest fehlt", type(R) == "table")

-- 1. Angemeldet.
do
    local f = assert(io.open(WURZEL .. "/Oberflaeche/Designer.lua", "rb"))
    local t = f:read("*a") f:close()
    for q, art in pairs(QUELLEN) do
        local inListe, inOrdnung = false, false
        for _, x in ipairs(I.QUELLEN) do if x == q then inListe = true end end
        for _, x in ipairs(Z.ORDNUNG) do if x == q then inOrdnung = true end end
        wahr("1 die Quelle " .. q .. " ist nicht angemeldet", inListe)
        wahr("1 die Quelle " .. q .. " fehlt in der Reihenfolge des Designers", inOrdnung)
        wahr("1 kein Füller für " .. q, type(Z.FUELLEN[q]) == "function")
        wahr("1 kein Name für " .. q .. " im Designer", t:find('["' .. q .. '"] = "', 1, true) ~= nil)
        wahr("1 keine Vorgabe für " .. q, t:find('quelle = "' .. q .. '"', 1, true) ~= nil)
        wahr("1 " .. q .. " ist nicht gebaut", Teil("player", q) ~= nil)
    end
end

local function Bool(teil) return teil.region._alphaBool and teil.region._alphaBool[1] end

-- 2. Totems.
do
    local ich, e = Teil("player", "totem1")
    local zwei = Teil("player", "totem2")
    local nachbar = Teil("party1", "totem1")
    if ich and zwei and nachbar then
        Feuern("PLAYER_TOTEM_UPDATE", 1)
        pruefe("2 kein Totem, und doch an", Bool(ich), false)
        welt.totems = {[1] = {"Totem der Steinhaut", 136098}}
        Feuern("PLAYER_TOTEM_UPDATE", 1)
        pruefe("2 das Totem steht, und der Platz ist aus", Bool(ich), true)
        pruefe("2 das Bild des Totems", ich.region._textur, 136098)
        pruefe("2 der zweite Platz zeigt das erste Totem", Bool(zwei), false)
        nachbar.region._alphaBool = nil
        Feuern("PLAYER_TOTEM_UPDATE", 1)
        pruefe("2 der Nachbar bekam einen Wahrheitswert", nachbar.region._alphaBool, nil)
        pruefe("2 der Nachbar zeigt mein Totem", nachbar.region._alpha, 0)
        welt.totemGeheim = true
        Feuern("PLAYER_TOTEM_UPDATE", 1)
        pruefe("2 geheim: der Wert wurde angesehen", Bool(ich), "GEHEIM")
        welt.totemGeheim = nil
        welt.totems = nil
        Feuern("PLAYER_TOTEM_UPDATE", 1)
        pruefe("2 das Totem ist weg, und der Platz ist an", Bool(ich), false)
        -- Vorschau.
        local ok = pcall(Z.FUELLEN.totem1, ich, e, nil)
        wahr("2 die Vorschau wirft", ok)
        pruefe("2 die Vorschau zeigt kein Bild", ich.region._textur, R.TOTEM_BILD)
    end
end

-- 3. Sprachchat.
do
    local a = Teil("party1", "spricht")
    local b = Teil("party2", "spricht")
    if a and b then
        pruefe("3 niemand spricht, und doch an", a.region._alpha, 0)
        welt.stimme = {[7] = "Player-1-B"}
        Feuern("VOICE_CHAT_CHANNEL_MEMBER_SPEAKING_STATE_CHANGED", 7, 1, true)
        pruefe("3 er spricht, und das Zeichen ist aus", a.region._alpha, 1)
        pruefe("3 der Nachbar spricht mit", b.region._alpha, 0)
        pruefe("3 das Zeichen", a.region._atlas, R.SPRICHT_ATLAS)
        -- Ein Auffrischen dazwischen ändert nichts.
        Feuern("GROUP_ROSTER_UPDATE")
        S.kern.kampf.Nachholen()
        a = Teil("party1", "spricht") or a
        pruefe("3 nach dem Auffrischen ist das Zeichen weg", a.region._alpha, 1)
        Feuern("VOICE_CHAT_CHANNEL_MEMBER_SPEAKING_STATE_CHANGED", 7, 1, false)
        pruefe("3 er schweigt, und das Zeichen steht", a.region._alpha, 0)
        -- Geheim: nichts gemerkt.
        welt.stimmeGeheim = true
        Feuern("VOICE_CHAT_CHANNEL_MEMBER_SPEAKING_STATE_CHANGED", 7, 1, true)
        pruefe("3 geheim, und doch an", a.region._alpha, 0)
        welt.stimmeGeheim = nil
        -- Ein Unbekannter.
        Feuern("VOICE_CHAT_CHANNEL_MEMBER_SPEAKING_STATE_CHANGED", 99, 1, true)
        pruefe("3 ein Unbekannter spricht, und jemand zeigt es", a.region._alpha, 0)
    end
end

-- 4. Ehrenstufe.
do
    local a = Teil("party1", "ehre")
    if a then
        Feuern("HONOR_LEVEL_UPDATE")
        pruefe("4 Stufe 0 zeigt etwas", a.region._text or "", "")
        welt.ehre = {party1 = 37}
        Feuern("HONOR_LEVEL_UPDATE")
        pruefe("4 die Ehrenstufe", tostring(a.region._text), "37")
        welt.identitaetGeheim = true
        local ok = pcall(Z.FUELLEN.ehre, a, {art = "text"}, "party1")
        wahr("4 geheim wirft", ok)
        pruefe("4 geheim: nicht durchgereicht", a.region._text, "GEHEIM")
        welt.identitaetGeheim = false
    end
end

-- 5. Kampfzahlen.
do
    local a = Teil("party1", "kampfzahl")
    local b = Teil("party2", "kampfzahl")
    if a and b then
        pruefe("5 ohne Treffer sichtbar", a.region._alpha, 0)
        Feuern("UNIT_COMBAT", "party1", "WOUND", "", 250, 1)
        pruefe("5 Schaden: Text", tostring(a.region._text), "250")
        -- DIE ATTRAPPE HAT KEINE ZEITACHSE: Play() setzt sofort den
        -- Endwert. Gemessen wird darum an der Animation selbst.
        local g = a.sanaKampfAnim
        wahr("5 keine Einblendung gebaut", type(g) == "table")
        if type(g) == "table" then
            pruefe("5 die Einblendung wurde nicht gespielt", g._gespielt, 1)
            pruefe("5 sie beginnt nicht sichtbar", g._anims[1]._von, 1)
            pruefe("5 sie endet nicht unsichtbar", g._anims[1]._nach, 0)
        end
        local f = a.region._textFarbe or {}
        pruefe("5 körperlicher Schaden ist nicht weiss", (f[1] or 0) + (f[2] or 0) + (f[3] or 0), 3)
        wahr("5 die Einblendung läuft nicht", a.sanaKampfAnim and a.sanaKampfAnim._laeuft)
        pruefe("5 der Nachbar zeigt meinen Treffer", b.region._alpha, 0)
        wahr("5 der Nachbar bekam meinen Treffer als Text", tostring(b.region._text) ~= "250")
        pruefe("5 beim Nachbarn wurde eine Einblendung gebaut", b.sanaKampfAnim, nil)
        Feuern("UNIT_COMBAT", "party1", "WOUND", "", 80, 4)
        f = a.region._textFarbe or {}
        pruefe("5 Zauberschaden ist nicht gelb", f[3], 0)
        Feuern("UNIT_COMBAT", "party1", "HEAL", "", 500, 2)
        f = a.region._textFarbe or {}
        pruefe("5 Heilung: Text", tostring(a.region._text), "500")
        pruefe("5 Heilung ist nicht grün (rot)", f[1], 0)
        pruefe("5 Heilung ist nicht grün (grün)", f[2], 1)
        Feuern("UNIT_COMBAT", "party1", "WOUND", "", 0, 1)
        pruefe("5 verfehlt", a.region._text, "Verfehlt")
        Feuern("UNIT_COMBAT", "party1", "WOUND", "ABSORB", 0, 1)
        pruefe("5 absorbiert", a.region._text, "Absorbiert")
        Feuern("UNIT_COMBAT", "party1", "DODGE", "", 0, 1)
        pruefe("5 ausgewichen", a.region._text, "Ausgewichen")
        -- Ein Auffrischen während der Einblendung lässt sie stehen.
        Feuern("UNIT_COMBAT", "party1", "HEAL", "", 500, 2)
        a.region._alpha = 0.5       -- mitten im Verblassen
        Z.FUELLEN.kampfzahl(a, {art = "text"}, "party1")
        pruefe("5 das Auffrischen hat die laufende Einblendung gelöscht", a.region._alpha, 0.5)
        -- Ist sie vorbei, räumt das Auffrischen.
        a.sanaKampfAnim._laeuft = false
        Z.FUELLEN.kampfzahl(a, {art = "text"}, "party1")
        pruefe("5 nach der Einblendung steht die Zahl noch", a.region._alpha, 0)
    end
end

-- 8. Zurück in den Vorrat.
do
    local n1, n2 = 0, 0
    for _ in pairs(R.sprichtTeile) do n1 = n1 + 1 end
    for _ in pairs(R.kampfTeile) do n2 = n2 + 1 end
    wahr("8 keine Teile in den Merklisten -- nichts geprüft", n1 > 0 and n2 > 0)
    S.kern.vorlage.Entfernen("gruppe", "rspricht")
    S.kern.vorlage.Entfernen("gruppe", "rkampfzahl")
    S.kern.kampf.Nachholen()
    n1, n2 = 0, 0
    for _ in pairs(R.sprichtTeile) do n1 = n1 + 1 end
    for _ in pairs(R.kampfTeile) do n2 = n2 + 1 end
    pruefe("8 entfernt, und die Sprachliste hält noch Teile", n1, 0)
    pruefe("8 entfernt, und die Kampfliste hält noch Teile", n2, 0)
    pruefe("8 es wurde geworfen", S.kern.kampf.geworfen or 0, 0)
end

-- 7. Die Rolle hört auf das Fahrzeug.
do
    local e = Z.GueltigeEreignisse("rolle")
    local da = {}
    for _, x in ipairs(e) do da[x] = true end
    wahr("7 die Rolle hört nicht auf UNIT_ENTERED_VEHICLE", da["UNIT_ENTERED_VEHICLE"])
    wahr("7 die Rolle hört nicht auf UNIT_EXITED_VEHICLE", da["UNIT_EXITED_VEHICLE"])
end

-- 6. Ohne die Schnittstellen.
do
    local S6, u6, w6, Feuern6, Teil6 = Welt({ohneTotems = true, ohneEhre = true, ohneStimme = true,
        ohneAnimation = true})
    u6.CombatFeedbackText = nil
    Feuern6("PLAYER_TOTEM_UPDATE", 1)
    Feuern6("HONOR_LEVEL_UPDATE")
    Feuern6("VOICE_CHAT_CHANNEL_MEMBER_SPEAKING_STATE_CHANGED", 7, 1, true)
    Feuern6("UNIT_COMBAT", "party1", "WOUND", "", 250, 1)
    S6.kern.kampf.Nachholen()
    pruefe("6 ohne die Schnittstellen wurde geworfen", S6.kern.kampf.geworfen or 0, 0)
    local t = Teil6("player", "totem1")
    if t then pruefe("6 ohne GetTotemInfo ist der Platz an", t.region._alpha, 0) end
    local k = Teil6("party1", "kampfzahl")
    if k then pruefe("6 ohne Animation steht eine Zahl da", k.region._alpha, 0) end
    local s = Teil6("party1", "spricht")
    if s then pruefe("6 ohne Sprachchat ist das Zeichen an", s.region._alpha, 0) end
end

print("---- rest_dry: " .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
