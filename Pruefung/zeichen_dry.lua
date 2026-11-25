--[==[
Trockenlauf 0.168.28: die drei kleinen Zeichen "Assistent",
"Haupttank", "Hauptassistent" und der Zustand "DND" im Status.

  1. Angemeldet: Quellen, Arten, Namen, Vorgaben.
  2. Assistent: der Wahrheitswert geht in SetAlphaFromBoolean, das
     Bild ist Blizzards.
  3. Assistent geheim: der Geheimwert kommt unangesehen an.
  4. Haupttank und Hauptassistent: je die eigene Zuweisung, das
     eigene Bild.
  5. Außerhalb des Schlachtzugs (die Abfrage gibt nichts): aus, und
     kein nil in SetAlphaFromBoolean.
  6. Die Zuweisung ist geheim: unangesehen durchgereicht.
  7. Ein Client ohne die Funktionen: aus, kein Fehler.
  8. Ein eigener Texturpfad geht vor.
  9. DND steht im Status -- nach AFK, und geheim schweigt er.
 10. Die Vorschau des Designers.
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

local DREI = {"assistent", "haupttank", "hauptassistent"}
local BILD = {
    assistent = "Interface\\GroupFrame\\UI-Group-AssistantIcon",
    haupttank = "Interface\\GroupFrame\\UI-Group-MainTankIcon",
    hauptassistent = "Interface\\GroupFrame\\UI-Group-MainAssistIcon",
}

local function Welt(zusatz)
    local welt = {print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
        kraft = 40, name = "Priester", klasse = "PRIEST", kraftTyp = 0,
        kraftToken = "MANA", zeiger = {0, 0}, zeit = 100, keineVorlagen = KARG,
        verbunden = true, rolle = "HEALER", zauberBekannt = {}, zauberImBuch = {}}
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
    for _, q in ipairs(DREI) do
        local e = V.NeuerEintrag("z" .. q)
        e.art, e.quelle, e.an = "symbol", q, true
        e.breite, e.hoehe = 12, 12
        V.Hinzufuegen("gruppe", e)
    end
    local e = V.NeuerEintrag("zstatus")
    e.art, e.quelle, e.an = "text", "status", true
    V.Hinzufuegen("gruppe", e)
    S.kern.kampf.Nachholen()
    local function Teil(nr, q)
        local k = S.rahmen.gruppe.knoepfe[nr]
        for _, st in ipairs((k and k.teile.indikatoren) or {}) do
            if st.eintrag and st.eintrag.kennung == "z" .. q then return st.teil, st.eintrag end
        end
        return nil
    end
    return S, u, welt, Feuern, Teil
end

local S, u, welt, Feuern, Teil = Welt()
local Z, I = S.module.zustand, S.rahmen.indikator
local k1 = S.rahmen.gruppe.knoepfe[1]
local T1 = k1 and k1.zustand.charakter
wahr("0 kein Gruppenknopf -- der Lauf prüfte nichts", type(T1) == "string")

-- 1. Angemeldet.
do
    local f = assert(io.open(WURZEL .. "/Oberflaeche/Designer.lua", "rb"))
    local t = f:read("*a") f:close()
    for _, q in ipairs(DREI) do
        local inListe, inOrdnung = false, false
        for _, x in ipairs(I.QUELLEN) do if x == q then inListe = true end end
        for _, x in ipairs(Z.ORDNUNG) do if x == q then inOrdnung = true end end
        wahr("1 die Quelle " .. q .. " ist nicht angemeldet", inListe)
        wahr("1 die Quelle " .. q .. " fehlt in der Reihenfolge des Designers", inOrdnung)
        wahr("1 kein Füller für " .. q, type(Z.FUELLEN[q]) == "function")
        wahr("1 kein Name für " .. q .. " im Designer", t:find('["' .. q .. '"] = "', 1, true) ~= nil)
        wahr("1 keine Vorgabe für " .. q, t:find('quelle = "' .. q .. '"', 1, true) ~= nil)
        pruefe("1 das Bild von " .. q, Z.ZEICHEN[q] and Z.ZEICHEN[q].datei, BILD[q])
    end
end

local A, eA = Teil(1, "assistent")
local HT = Teil(1, "haupttank")
local HA = Teil(1, "hauptassistent")
local ST = Teil(1, "status")
wahr("0 die Indikatoren sind nicht gebaut", A and HT and HA and ST)

local function Bool(teil) return teil.region._alphaBool and teil.region._alphaBool[1] end

if A and HT and HA and ST then
    -- 2. Assistent.
    welt.assistent = {[T1] = true}
    A.region._alphaBool = nil
    Feuern("GROUP_ROSTER_UPDATE")
    S.kern.kampf.Nachholen()
    wahr("2 Assistent: kein SetAlphaFromBoolean", A.region._alphaBool ~= nil)
    pruefe("2 Assistent: Wahrheitswert", Bool(A), true)
    pruefe("2 Assistent: Bild", A.region._textur, BILD.assistent)
    welt.assistent = {}
    Feuern("PARTY_LEADER_CHANGED")
    pruefe("2 kein Assistent mehr, nach PARTY_LEADER_CHANGED", Bool(A), false)
    local t2 = Teil(2, "assistent")
    welt.assistent = {[T1] = true}
    Feuern("GROUP_ROSTER_UPDATE")
    S.kern.kampf.Nachholen()
    if t2 then pruefe("2 der Nachbar ist auch Assistent", Bool(t2), false) end

    -- 3. Geheim.
    welt.identitaetGeheim = true
    A.region._alphaBool = nil
    Feuern("PARTY_LEADER_CHANGED")
    S.kern.kampf.Nachholen()
    pruefe("3 Assistent geheim: der Wert wurde angesehen", Bool(A), "GEHEIM")
    welt.identitaetGeheim = false

    -- 5. Außerhalb des Schlachtzugs: die Abfrage gibt nichts.
    HT.region._alphaBool, HA.region._alphaBool = nil, nil
    Feuern("GROUP_ROSTER_UPDATE")
    S.kern.kampf.Nachholen()
    pruefe("5 ohne Schlachtzug: Haupttank", Bool(HT), false)
    pruefe("5 ohne Schlachtzug: Hauptassistent", Bool(HA), false)
    pruefe("5 ohne Schlachtzug wurde geworfen", S.kern.kampf.geworfen or 0, 0)

    -- 4. Haupttank und Hauptassistent.
    welt.zuweisung = {[T1] = "MAINTANK"}
    Feuern("GROUP_ROSTER_UPDATE")
    S.kern.kampf.Nachholen()
    pruefe("4 Haupttank", Bool(HT), true)
    pruefe("4 Haupttank ist auch Hauptassistent", Bool(HA), false)
    pruefe("4 Haupttank: Bild", HT.region._textur, BILD.haupttank)
    welt.zuweisung = {[T1] = "MAINASSIST"}
    Feuern("GROUP_ROSTER_UPDATE")
    S.kern.kampf.Nachholen()
    pruefe("4 Hauptassistent", Bool(HA), true)
    pruefe("4 Hauptassistent ist auch Haupttank", Bool(HT), false)
    pruefe("4 Hauptassistent: Bild", HA.region._textur, BILD.hauptassistent)

    -- 6. Die Zuweisung ist geheim.
    welt.zuweisungGeheim = true
    Feuern("GROUP_ROSTER_UPDATE")
    S.kern.kampf.Nachholen()
    pruefe("6 Zuweisung geheim: der Wert wurde angesehen", Bool(HT), "GEHEIM")
    welt.zuweisungGeheim = nil

    -- 8. Ein eigener Texturpfad geht vor.
    S.kern.vorlage.Setzen("gruppe", "zassistent", "wert", "Interface\\Eigen\\Bild")
    S.kern.kampf.Nachholen()
    local A8 = Teil(1, "assistent")
    wahr("8 der Indikator ist weg", A8 ~= nil)
    if A8 then
        Feuern("GROUP_ROSTER_UPDATE")
        S.kern.kampf.Nachholen()
        pruefe("8 der eigene Pfad wurde überschrieben", A8.region._textur, "Interface\\Eigen\\Bild")
    end

    -- 9. DND im Status.
    local function Text() return ST.region._text or "" end
    u.UnitIsAFK = function() return false end
    welt.dnd = {[T1] = true}
    Feuern("PLAYER_FLAGS_CHANGED", T1)
    pruefe("9 DND", Text(), "DND")
    u.UnitIsAFK = function() return true end
    Feuern("PLAYER_FLAGS_CHANGED", T1)
    pruefe("9 AFK geht vor DND", Text(), "AFK")
    u.UnitIsAFK = function() return false end
    welt.dnd = {}
    Feuern("PLAYER_FLAGS_CHANGED", T1)
    pruefe("9 DND vorbei", Text(), "")
    welt.dndGeheim = true
    Feuern("PLAYER_FLAGS_CHANGED", T1)
    pruefe("9 geheimes DND zeigt etwas", Text(), "")
    pruefe("9 geheimes DND warf", S.kern.kampf.geworfen or 0, 0)
    welt.dndGeheim = nil

    -- 10. Die Vorschau.
    for _, q in ipairs(DREI) do
        local teil, e = Teil(1, q)
        if teil then
            local ok, wie = pcall(Z.FUELLEN[q], teil, {art = "symbol", quelle = q}, nil)
            wahr("10 die Vorschau von " .. q .. " wirft: " .. tostring(wie), ok)
            pruefe("10 die Vorschau von " .. q .. ": Bild", teil.region._textur, BILD[q])
            pruefe("10 die Vorschau von " .. q .. " ist unsichtbar", teil.region._alpha, 1)
        end
    end
end

-- 7. Ein Client ohne die Funktionen.
do
    local S7, u7, w7, Feuern7, Teil7 = Welt({ohneAssistent = true, ohneZuweisung = true})
    u7.UnitIsDND = nil
    Feuern7("GROUP_ROSTER_UPDATE")
    Feuern7("PLAYER_FLAGS_CHANGED", "player")
    S7.kern.kampf.Nachholen()
    pruefe("7 ohne die Funktionen wurde geworfen", S7.kern.kampf.geworfen or 0, 0)
    for _, q in ipairs(DREI) do
        local t = Teil7(1, q)
        wahr("7 " .. q .. " nicht gebaut", t ~= nil)
        if t then
            local b = t.region._alphaBool and t.region._alphaBool[1]
            wahr("7 " .. q .. " ist ohne die Funktion an", b == false or t.region._alpha == 0)
        end
    end
end

print("---- zeichen_dry: " .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
