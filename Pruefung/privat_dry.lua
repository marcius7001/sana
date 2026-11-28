--[==[
Trockenlauf 0.168.27: die Indikatoren "Private Aura 1" und "Private
Aura 2" (Quellen "privat", "privat2").

Private Auren liest kein Addon; das Spiel zeichnet sie an einen Platz,
den das Addon mit C_UnitAuras.AddPrivateAuraAnchor hergibt
(UnitAuraDocumentation.lua:40-53). Geprüft wird also nicht, WAS
erscheint, sondern ob der Platz richtig angemeldet ist.

  1. Angemeldet: Quellen, nur die Art Symbol, Namen, Vorgaben.
  2. Je Knopf ein Anker: Token des Knopfes, Nummer, Größe, ein Frame
     als parent; die Region selbst zeigt nichts.
  3. Dieselbe Einheit noch einmal: kein zweiter Anker.
  4. Die Einheit wechselt: der alte Anker geht, ein neuer kommt.
  5. Die Größe ändert sich: neu angelegt.
  6. Der Indikator wird entfernt: sein Anker auch.
  7. Ein Client ohne die Schnittstelle: nichts, kein Fehler.
  8. Der Client lehnt ab (nil): beim nächsten Auffrischen noch einmal.
  9. Die Vorschau des Designers: ein Bild, kein Anker.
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
    for _, q in ipairs({"privat", "privat2"}) do
        local e = V.NeuerEintrag("p" .. q)
        e.art, e.quelle, e.an = "symbol", q, true
        e.breite, e.hoehe = 24, 20
        V.Hinzufuegen("gruppe", e)
    end
    S.kern.kampf.Nachholen()
    local function Teil(nr, q)
        local k = S.rahmen.gruppe.knoepfe[nr]
        for _, st in ipairs((k and k.teile.indikatoren) or {}) do
            if st.eintrag and st.eintrag.kennung == "p" .. q then return st.teil, st.eintrag end
        end
        return nil
    end
    return S, u, welt, Feuern, Teil
end

local function Anker(welt, einheit, nummer)
    local n, treffer = 0, nil
    for _, a in pairs(welt.privatAnker or {}) do
        if a.unitToken == einheit and a.auraIndex == nummer then n = n + 1 treffer = a end
    end
    return n, treffer
end
local function Zahl(welt)
    local n = 0
    for _ in pairs(welt.privatAnker or {}) do n = n + 1 end
    return n
end

local S, u, welt, Feuern, Teil = Welt()
local Z, I = S.module.zustand, S.rahmen.indikator
local k1, k2 = S.rahmen.gruppe.knoepfe[1], S.rahmen.gruppe.knoepfe[2]
local T1, T2 = k1 and k1.zustand.charakter, k2 and k2.zustand.charakter
wahr("0 keine zwei Gruppenknöpfe -- der Lauf prüfte nichts", type(T1) == "string" and type(T2) == "string")

-- 1. Angemeldet.
do
    for _, q in ipairs({"privat", "privat2"}) do
        local inListe, inOrdnung = false, false
        for _, x in ipairs(I.QUELLEN) do if x == q then inListe = true end end
        for _, x in ipairs(Z.ORDNUNG) do if x == q then inOrdnung = true end end
        wahr("1 die Quelle " .. q .. " ist nicht angemeldet", inListe)
        wahr("1 die Quelle " .. q .. " steht nicht in der Reihenfolge des Designers", inOrdnung)
        wahr("1 kein Füller für " .. q, type(Z.FUELLEN[q]) == "function")
    end
    local f = assert(io.open(WURZEL .. "/Module/Zustand.lua", "rb"))
    local t = f:read("*a") f:close()
    wahr("1 privat trägt nicht NUR die Art Symbol", t:find('["privat"]     = {symbol = true},', 1, true) ~= nil)
    wahr("1 privat2 trägt nicht NUR die Art Symbol", t:find('["privat2"]    = {symbol = true},', 1, true) ~= nil)
    f = assert(io.open(WURZEL .. "/Oberflaeche/Designer.lua", "rb"))
    t = f:read("*a") f:close()
    wahr("1 der Name Private Aura 1 fehlt", t:find('["privat"] = "Private Aura 1"', 1, true) ~= nil)
    wahr("1 der Name Private Aura 2 fehlt", t:find('["privat2"] = "Private Aura 2"', 1, true) ~= nil)
    wahr("1 die Vorgabe Private Aura 1 fehlt", t:find('{name = "Private Aura 1"', 1, true) ~= nil)
    wahr("1 die Vorgabe Private Aura 2 fehlt", t:find('{name = "Private Aura 2"', 1, true) ~= nil)
    wahr("1 der Texturpfad wird angeboten (D.OHNE_PFAD)",
        t:find("privat = true, privat2 = true,", 1, true) ~= nil)
end

local a1, e1 = Teil(1, "privat")
local b1 = Teil(1, "privat2")
local a2 = Teil(2, "privat")
wahr("0 die Indikatoren sind nicht gebaut", a1 and b1 and a2)

if a1 and b1 and a2 then
    -- 2. Je Knopf ein Anker.
    local n, a = Anker(welt, T1, 1)
    pruefe("2 Anker für die erste private Aura am ersten Knopf", n, 1)
    pruefe("2 Anker für die zweite private Aura am ersten Knopf", (Anker(welt, T1, 2)), 1)
    pruefe("2 Anker am zweiten Knopf", (Anker(welt, T2, 1)), 1)
    if a then
        pruefe("2 die Breite des Symbols", a.iconInfo and a.iconInfo.iconWidth, 24)
        pruefe("2 die Höhe des Symbols", a.iconInfo and a.iconInfo.iconHeight, 20)
        wahr("2 parent ist die Textur und kein eigener Frame", a.parent ~= a1.region)
        pruefe("2 das Symbol hängt nicht am parent", a.iconInfo.iconAnchor.relativeTo, a.parent)
        wahr("2 der Frame liegt nicht auf dem Indikator", a.parent == a1.sanaPrivatHalter)
        pruefe("2 die Abklingspirale", a.showCooldownFrame, true)
    end
    pruefe("2 die Region zeigt selbst ein Bild", a1.region._alpha, 0)

    -- 3. Dieselbe Einheit noch einmal.
    local vorher, gefragt = Zahl(welt), welt.privatGefragt
    Feuern("GROUP_ROSTER_UPDATE")
    S.kern.kampf.Nachholen()
    Z.FUELLEN["privat"](a1, e1, T1)
    pruefe("3 nach dem Auffrischen eine andere Zahl von Ankern", Zahl(welt), vorher)
    pruefe("3 dieselbe Einheit, und es wurde neu angelegt", welt.privatGefragt, gefragt)

    -- 4. Die Einheit wechselt.
    Z.FUELLEN["privat"](a1, e1, "raid17")
    pruefe("4 der Anker der alten Einheit steht noch", (Anker(welt, T1, 1)), 0)
    pruefe("4 kein Anker für die neue Einheit", (Anker(welt, "raid17", 1)), 1)
    pruefe("4 die Zahl der Anker hat sich geändert", Zahl(welt), vorher)
    Z.FUELLEN["privat"](a1, e1, T1)
    pruefe("4 zurück: der Anker fehlt", (Anker(welt, T1, 1)), 1)

    -- 5. Die Größe ändert sich.
    gefragt = welt.privatGefragt
    e1.breite, e1.hoehe = 32, 32
    Z.FUELLEN["privat"](a1, e1, T1)
    local _, neu = Anker(welt, T1, 1)
    pruefe("5 die neue Größe kam nicht an", neu and neu.iconInfo.iconWidth, 32)
    pruefe("5 nach der Größenänderung stehen zwei Anker", (Anker(welt, T1, 1)), 1)
    pruefe("5 es wurde nicht neu angelegt", welt.privatGefragt, gefragt + 1)

    -- 8. Der Client lehnt ab: beim nächsten Auffrischen noch einmal.
    welt.privatAblehnen = true
    Z.FUELLEN["privat"](a1, e1, "raid18")
    pruefe("8 abgelehnt und doch ein Anker", (Anker(welt, "raid18", 1)), 0)
    pruefe("8 abgelehnt, und der alte Anker steht noch", (Anker(welt, T1, 1)), 0)
    welt.privatAblehnen = nil
    Z.FUELLEN["privat"](a1, e1, "raid18")
    pruefe("8 nach der Ablehnung wurde nicht noch einmal gefragt", (Anker(welt, "raid18", 1)), 1)
    Z.FUELLEN["privat"](a1, e1, T1)

    -- 9. Die Vorschau des Designers.
    local ok, wie = pcall(Z.FUELLEN["privat"], a1, e1, nil)
    wahr("9 die Vorschau wirft: " .. tostring(wie), ok)
    pruefe("9 die Vorschau hält einen Anker", (Anker(welt, T1, 1)), 0)
    pruefe("9 die Vorschau ist unsichtbar", a1.region._alpha, 1)
    local bild = a1.region._textur or a1.region._pfad or a1.region._tex
    wahr("9 die Vorschau zeigt kein Bild", type(bild) == "string" and bild ~= "")
    Z.FUELLEN["privat"](a1, e1, T1)
    pruefe("9 nach der Vorschau zeigt die Region ein Bild", a1.region._alpha, 0)

    -- 6. Der Indikator wird entfernt.
    vorher = Zahl(welt)
    S.kern.vorlage.Entfernen("gruppe", "pprivat")
    S.kern.kampf.Nachholen()
    pruefe("6 entfernt, und am ersten Knopf steht der Anker noch", (Anker(welt, T1, 1)), 0)
    pruefe("6 entfernt, und am zweiten Knopf steht der Anker noch", (Anker(welt, T2, 1)), 0)
    pruefe("6 der Nachbar privat2 verlor seinen Anker", (Anker(welt, T1, 2)), 1)
    wahr("6 es ging kein Anker", Zahl(welt) < vorher)
    pruefe("6 es wurde geworfen", S.kern.kampf.geworfen or 0, 0)
end

-- 7. Ein Client ohne die Schnittstelle.
do
    local S7, u7, w7, Feuern7, Teil7 = Welt({ohnePrivat = true})
    local t = Teil7(1, "privat")
    wahr("7 kein Symbol gebaut", t ~= nil)
    pruefe("7 ohne die Schnittstelle wurde geworfen", S7.kern.kampf.geworfen or 0, 0)
    pruefe("7 ohne die Schnittstelle gibt es Anker", Zahl(w7), 0)
    if t then pruefe("7 die Region zeigt ein Bild", t.region._alpha, 0) end
    if t then wahr("7 ohne die Schnittstelle wurde ein Frame für den Anker gebaut", t.sanaPrivatHalter == nil) end
end

print("---- privat_dry: " .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
