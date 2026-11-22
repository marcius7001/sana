--[==[
Trockenlauf 0.168.5: der Interpreter der Läufe und die zwei Fragen an
einen Geheimwert.

  1. Unter geheimlua/lua5.1-geheim wirft ADDON-Code, sobald er "GEHEIM"
     vergleicht, auf wahr prüft oder als Schlüssel benutzt -- und der
     Lauf selbst darf die Marke ansehen. Unter gewöhnlichem lua5.1
     entfällt dieser Abschnitt, laut.
  2. W.Lesbar und W.Nichts: die zwei Fragen, hinter denen verglichen
     werden darf -- und beide fassen den Wert selbst nicht an.
  3. Die Stellen, die die Revision von 0.168.1 fand, mit einem
     Geheimwert gefahren.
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

local G = "GEHEIM"

-- Ein Stück Addon-Code: geladen unter einem Namen, wie die Attrappe
-- ihn den Dateien gibt.
local function Addon(text)
    return assert(loadstring(text, "@Kern/Probe.lua"))
end
local scharf = not pcall(Addon("local x = ... return x == nil"), G)

-------------------------------------------------
-- 1. Der Interpreter
-------------------------------------------------
if scharf then
    local WIRFT = {
        ["== nil"] = "local x = ... return x == nil",
        ["~= nil"] = "local x = ... return x ~= nil",
        ["== Text"] = "local x = ... return x == 'a'",
        ["<"] = "local x = ... return x < 'a'",
        ["not"] = "local x = ... return not x",
        ["if"] = "local x = ... if x then return 1 end",
        ["or"] = "local x = ... return x or 1",
        ["and"] = "local x = ... return x and 1",
        ["Schlüssel lesen"] = "local x = ... local t = {} return t[x]",
        ["Schlüssel schreiben"] = "local x = ... local t = {} t[x] = 1",
        ["indizieren"] = "local x = ... return x.feld",
        ["Methode"] = "local x = ... return x:len()",
    }
    for name, text in pairs(WIRFT) do
        local ok, wie = pcall(Addon(text), G)
        pruefe("1 " .. name .. " wirft nicht", ok, false)
        wahr("1 " .. name .. ": die Meldung nennt den Geheimwert nicht: " .. tostring(wie),
            ok or tostring(wie):find("secret value", 1, true))
    end
    local DARF = {
        ["weiterreichen"] = "local x = ... local y = x return y",
        ["speichern"] = "local x = ... local t = {} t.wert = x return t.wert",
        ["type"] = "local x = ... return type(x)",
        ["als Argument"] = "local x = ... return select('#', x)",
        ["gewöhnlicher Wert"] = "local x = 'hallo' local t = {} return x == nil, not x, t[x], x:len()",
        ["nil"] = "local x = nil return x == nil, not x",
    }
    for name, text in pairs(DARF) do
        local ok, wie = pcall(Addon(text), G)
        wahr("1 " .. name .. " wirft: " .. tostring(wie), ok)
    end
    -- Der Lauf selbst und die Attrappe dürfen die Marke ansehen.
    wahr("1 der Lauf darf nicht vergleichen", pcall(function() return G == "GEHEIM", not G, ({})[G] end))
    wahr("1 Code der Attrappe darf nicht vergleichen",
        pcall(assert(loadstring("local x = ... return x == 'GEHEIM'", "@../Pruefung/stube.lua")), G))
    -- Ein Schnipsel ohne Dateinamen (loadstring im Spiel) zählt nicht als Addon-Datei.
    wahr("1 ein namenloser Schnipsel wirft", pcall(assert(loadstring("local x = ... return x == nil")), G))
else
    print("#### geheimlauf_dry: OHNE den Interpreter aus geheimlua/ -- Abschnitt 1 entfällt")
end

-------------------------------------------------
-- 2. W.Lesbar und W.Nichts
-------------------------------------------------
local welt = {
    print = function() end, gruppe = 5, leben = 70, lebenMax = 100, kraft = 40,
    name = "Nolaf", reich = "Thrall", klasse = "PRIEST", kraftTyp = 0,
    kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
    verbunden = true, rolle = "HEALER", zauberBekannt = {}, zauberImBuch = {},
}
local S, u = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)
local W, L = S.kern.werte, S.kern.sprache

local function Ruhig(t, fn, ...)
    local erg = {pcall(fn, ...)}
    if not erg[1] then melde(t .. " wirft: " .. tostring(erg[2])) end
    return erg[2], erg[3]
end
pruefe("2 Lesbar(GEHEIM)", Ruhig("2 Lesbar(GEHEIM)", W.Lesbar, G), false)
pruefe("2 Lesbar(nil)", Ruhig("2 Lesbar(nil)", W.Lesbar, nil), true)
pruefe("2 Lesbar(false)", Ruhig("2 Lesbar(false)", W.Lesbar, false), true)
pruefe("2 Lesbar(0)", Ruhig("2 Lesbar(0)", W.Lesbar, 0), true)
pruefe("2 Nichts(GEHEIM)", Ruhig("2 Nichts(GEHEIM)", W.Nichts, G), false)
pruefe("2 Nichts(nil)", Ruhig("2 Nichts(nil)", W.Nichts, nil), true)
pruefe("2 Nichts(false)", Ruhig("2 Nichts(false)", W.Nichts, false), false)
pruefe("2 Nichts('')", Ruhig("2 Nichts('')", W.Nichts, ""), false)
pruefe("2 Bool(GEHEIM, true)", Ruhig("2 Bool", W.Bool, G, true), true)
pruefe("2 Zahl(GEHEIM)", Ruhig("2 Zahl", W.Zahl, G), nil)
-- Ohne issecretvalue (ein Client vor den Geheimwerten) ist alles lesbar.
do
    local alt = u.issecretvalue
    u.issecretvalue = nil
    pruefe("2 ohne issecretvalue: Lesbar", Ruhig("2 ohne issecretvalue", W.Lesbar, "x"), true)
    pruefe("2 ohne issecretvalue: Nichts(nil)", Ruhig("2 ohne issecretvalue", W.Nichts, nil), true)
    u.issecretvalue = alt
end

-------------------------------------------------
-- 3. Die Fundstellen
-------------------------------------------------
-- Die Übersetzung: ein geheimer Text geht unangesehen durch -- in
-- JEDER Sprache, auch der deutschen (dort stand der Vergleich mit "").
for _, sprache in ipairs({"de", "en"}) do
    if L.Wechseln then pcall(L.Wechseln, sprache) end
    pruefe("3 L.T(GEHEIM) in " .. sprache, Ruhig("3 L.T in " .. sprache, L.T, G), G)
    pruefe("3 L.T('') in " .. sprache, Ruhig("3 L.T leer", L.T, ""), "")
    pruefe("3 L.T(nil) in " .. sprache, Ruhig("3 L.T nil", L.T, nil), nil)
end
if L.Wechseln then pcall(L.Wechseln, "de") end

-- Der Name eines Begleiters mit Besitzer: beide Namen dürfen geheim sein.
do
    local I = S.rahmen.indikator
    local fuellen = I.quellen["namebesitzer"] and I.quellen["namebesitzer"].fuellen
    if type(fuellen) == "function" then
        local alt = u.UnitName
        u.UnitName = function() return G end
        local text = u.CreateFrame("Frame"):CreateFontString()
        Ruhig("3 Name mit Besitzer, geheim", fuellen,
            {art = "text", region = text}, {art = "text", quelle = "namebesitzer"}, "partypet1")
        u.UnitName = alt
    end
end

-- Die Aktionsliste: Name und Ziel geheim, und der Bericht nennt sie so.
do
    local M = S.module.aktionen
    if type(M) == "table" and type(M.liste) == "table" and type(M.Bericht) == "function" then
        local vorher = #M.liste
        table.insert(M.liste, 1, {zeit = "12:00:00", name = G, ziel = G,
            ausgang = "laeuft", mal = 1, gesendet = true})
        local z = Ruhig("3 Bericht der Aktionsliste", M.Bericht)
        if type(z) == "table" then
            local sagt = table.concat(z, "\n")
            wahr("3 der Bericht nennt den Geheimwert nicht GEHEIM", sagt:find("GEHEIM -> GEHEIM", 1, true))
        end
        table.remove(M.liste, 1)
        pruefe("3 die Liste ist wieder wie vorher", #M.liste, vorher)
    end
end

-- Die Aktionsliste nimmt einen Zauber auf, dessen Name geheim ist.
do
    local M = S.module.aktionen
    if type(M) == "table" and type(M.Gesendet) == "function" and type(u.C_Spell) == "table" then
        local alt = u.C_Spell.GetSpellName
        u.C_Spell.GetSpellName = function() return G end
        local vorher = #M.liste
        Ruhig("3 Aktionsliste: Zauber mit geheimem Namen", M.Gesendet, "Ziel", "guid-probe", 774)
        u.C_Spell.GetSpellName = alt
        while #M.liste > vorher do table.remove(M.liste, 1) end
    end
end

-- Die Schlachtzugsgruppe: die Nummer darf geheim sein.
do
    local I = S.rahmen.indikator
    local fuellen = I.quellen["gruppennummer"] and I.quellen["gruppennummer"].fuellen
    if type(fuellen) == "function" then
        local altR, altI = u.GetRaidRosterInfo, u.UnitInRaid
        u.UnitInRaid = function() return 3 end
        u.GetRaidRosterInfo = function() return nil, nil, G end
        local text = u.CreateFrame("Frame"):CreateFontString()
        Ruhig("3 Gruppennummer, geheim", fuellen,
            {art = "text", region = text}, {art = "text", quelle = "gruppennummer"}, "target")
        u.GetRaidRosterInfo, u.UnitInRaid = altR, altI
    end
end

-- Ereignisse mit geheimen Antworten des Clients: Höchstgesundheit des
-- Heilrechners, Dauer eines Zaubers.
do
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
    Feuern("PLAYER_LOGIN")
    Feuern("PLAYER_ENTERING_WORLD", true, false)
    Feuern("GROUP_ROSTER_UPDATE")
    S.kern.kampf.Nachholen()
    local V = S.kern.vorlage
    for _, art in ipairs({"gruppe", "spieler"}) do
        V.Hinzufuegen(art, {kennung = "gHeil", art = "heilvorschau", quelle = "heilvorschau",
            anker = "CENTER", x = 0, y = 0, breite = 0, hoehe = 0, an = true})
        V.Hinzufuegen(art, {kennung = "gZauber", art = "faehigkeiten", quelle = "faehigkeiten",
            anker = "BOTTOM", x = 0, y = 0, breite = 0, hoehe = 8, an = true})
    end
    S.rahmen.knopf.AlleAuffrischen("indikatoren")
    S.kern.kampf.Nachholen()
    welt.vorschau = {hoechstes = G}
    for _, wer in ipairs({"player", "party1"}) do
        Feuern("UNIT_HEAL_PREDICTION", wer)
        Feuern("UNIT_MAXHEALTH", wer)
    end
    welt.vorschau = nil
    local altD = u.UnitCastingDuration
    if altD then
        u.UnitCastingDuration = function() return G end
        welt.zaubert = welt.zaubert or {player = true, party1 = true}
        for _, wer in ipairs({"player", "party1"}) do
            Feuern("UNIT_SPELLCAST_START", wer)
        end
        u.UnitCastingDuration = altD
    end
end

print("---- geheimlauf_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " FEHLER")))
os.exit(fehler > 0 and 1 or 0)
