--[==[
Trockenlauf 0.116.0: die eigenen Zauber eines Buff-Indikators (Feld
"unterBuffs") -- je Zauber eine eigene Aurengruppe mit eigener
Darstellung und Farbe.

  1. Der Text: lesen, schreiben, Unsinn verwerfen, höchstens acht.
  2. Am ECHTEN Behälter: je Zauber eine Gruppe mit GENAU seinen
     Kennungen (alle Ränge), ein Knopf, vor der Hauptgruppe; die
     Hauptgruppe schließt sie aus; jeder Knopf wird in SEINER Form
     und Farbe ausgestattet.
  3. "Übrige Buffs zeigen" aus: die Hauptgruppe lässt nichts zu.
  4. Ein neu gelernter Rang kommt am STEHENDEN Behälter dazu; eine
     geänderte Liste baut neu.
  5. Abbild: je Zauber ein Kästchen in seiner Darstellung.
  6. Designer: hinzufügen, einstellen, entfernen.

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

local VJ1, VJ2, NW, ERN, MAL = 774, 1058, 8936, 139, 1126
local welt = {print = function() end, gruppe = 0, leben = 70, lebenMax = 100,
    name = "Alda", klasse = "DRUID", kraftTyp = 0, kraftToken = "MANA",
    zeiger = {0, 0}, keineVorlagen = KARG, verbunden = true, rolle = "HEALER",
    zauberName = {[VJ1] = "Verjüngung", [VJ2] = "Verjüngung",
                  [NW] = "Nachwachsen", [ERN] = "Erneuerung",
                  [MAL] = "Mal der Wildnis"},
    buffs = {player = {
        {spellId = VJ1, duration = 12, name = "Verjüngung"},
        {spellId = NW, duration = 21, name = "Nachwachsen"},
        {spellId = MAL, duration = 1800, name = "Mal der Wildnis"},
    }}}
local S, u = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)
local function Feuern(ereignis, ...)
    for _, f in ipairs(welt.rahmen or {}) do
        if f._ereignisse and f._ereignisse[ereignis] and f._skripte
            and f._skripte.OnEvent then
            pcall(f._skripte.OnEvent, f, ereignis, ...)
        end
    end
end
Feuern("ADDON_LOADED", "Sana")
Feuern("PLAYER_LOGIN")
Feuern("PLAYER_ENTERING_WORLD", true, false)

local AU, V, G, I = S.module.auren, S.kern.vorlage, S.rahmen.gruppe, S.rahmen.indikator
local A = S.kern.aussehen

-------------------------------------------------
-- 1. Der Text
-------------------------------------------------
do
    local e = {quelle = "aurenBuffs",
        unterBuffs = "Verjüngung=quadrat=33e666; Nachwachsen = kreis = 3399FF ;"
            .. "Unsinn;Ohne=herz=ffffff;Kurz=kreis=fff;Verjüngung=stern=000000"}
    local l = I.AurenUnter(e)
    pruefe("1 Zahl", #l, 2)
    pruefe("1 Name 1", l[1] and l[1].name, "Verjüngung")
    pruefe("1 Darstellung 1", l[1] and l[1].darstellung, "quadrat")
    pruefe("1 Name 2 ohne Rand", l[2] and l[2].name, "Nachwachsen")
    pruefe("1 Blau 2", l[2] and l[2].farbe[3], 1)
    pruefe("1 hin und zurück", I.AurenUnterText(l),
        "Verjüngung=quadrat=33e666;Nachwachsen=kreis=3399ff")
    pruefe("1 Debuffs haben keine", #I.AurenUnter({quelle = "aurenDebuffs",
        unterBuffs = e.unterBuffs}), 0)
    local viele = {}
    for i = 1, 12 do viele[i] = "Z" .. i .. "=kreis=ffffff" end
    pruefe("1 höchstens acht", #I.AurenUnter({quelle = "aurenBuffs",
        unterBuffs = table.concat(viele, ";")}), 8)
    local ue = I.AurenUnterEintrag(setmetatable(e, nil), 2)
    pruefe("1 Überlagerung: Darstellung", ue and ue.darstellung, "kreis")
    pruefe("1 Überlagerung erbt die Quelle", ue and ue.quelle, "aurenBuffs")
    pruefe("1 Nummer 3 gibt es nicht", I.AurenUnterEintrag(e, 3), nil)
end

-- OHNE BEHAELTER IST DER LAUF ROT (0.168.10, Revision 7.3). Der
-- Ausstieg darunter war für eine Welt ohne AuraContainer gedacht --
-- gemessen stellt dieser Lauf eine solche Welt nie her (weder KARG
-- noch KEINEAUREN nehmen ihm die Behälter). "Keine Behälter" heißt
-- hier also immer: die Auren sind kaputt, und das meldete er grün.
if not (type(S.module.auren) == "table" and S.module.auren.Kann
    and S.module.auren.Kann())
then
    print("FEHLER: 0 keine Aurenbehälter -- der Lauf prüfte nichts")
    os.exit(1)
end
if not (type(AU) == "table" and AU.Kann and AU.Kann()) then
    print("alles gut (keine Behälter)")
    os.exit(0)
end

-------------------------------------------------
-- 2. Der echte Behälter
-------------------------------------------------
Feuern("UNIT_AURA", "player")
local KB = "aurenbuffs"
local knopf = G.knoepfe[1]
V.Setzen("gruppe", KB, "dauerbuffs", false)
V.Setzen("gruppe", KB, "kennungen", "")
wahr("2 unterBuffs setzen", V.Setzen("gruppe", KB, "unterBuffs",
    "Verjüngung=quadrat=33e666;Nachwachsen=kreis=3399ff"))
AU.Anwenden()
local function B() return AU.behaelter[knopf] and AU.behaelter[knopf][KB] end
local function Gruppe(name)
    local b = B()
    return b and b.rahmen._gruppen and b.rahmen._gruppen[name] or nil
end
local function Zahl(t) local n = 0 for _ in pairs(t or {}) do n = n + 1 end return n end
do
    local g1, g2, haupt = Gruppe("buffsUnter1"), Gruppe("buffsUnter2"), Gruppe("buffs")
    wahr("2 Gruppe 1 fehlt", g1 ~= nil)
    wahr("2 Gruppe 2 fehlt", g2 ~= nil)
    pruefe("2 eine dritte Gruppe", Gruppe("buffsUnter3"), nil)
    if g1 and g2 and haupt then
        local f1 = g1.optionen.candidateFilters.includeSpellIDs
        pruefe("2 Verjüngung Rang 1", f1 and f1[VJ1], true)
        pruefe("2 Zahl in Gruppe 1", Zahl(f1), 1)
        local f2 = g2.optionen.candidateFilters.includeSpellIDs
        pruefe("2 Nachwachsen", f2 and f2[NW], true)
        pruefe("2 Verjüngung in Gruppe 2", f2 and f2[VJ1], nil)
        pruefe("2 ein Knopf je Zauber", g1.optionen.maxFrameCount, 1)
        pruefe("2 Gruppe 1 vorn", g1.optionen.layout.layoutIndex, 0)
        pruefe("2 Hauptgruppe dahinter", haupt.optionen.layout.layoutIndex, 1)
        pruefe("2 kein Gruppenabstand obendrauf", g1.optionen.layout.groupSpacing, nil)
        pruefe("2 derselbe Filtertext", g1.filter, haupt.filter)
        local aus = haupt.optionen.candidateFilters.excludeSpellIDs
        pruefe("2 Hauptgruppe schließt Verjüngung aus", aus and aus[VJ1], true)
        pruefe("2 Hauptgruppe schließt Nachwachsen aus", aus and aus[NW], true)
        pruefe("2 Hauptgruppe schließt das Mal aus", aus and aus[MAL], nil)

        local function Ausstatten(g)
            local ak = Stube.Attrappe("AuraButton")
            local ok, f = pcall(g.optionen.initializeFrame, ak)
            wahr("2 initializeFrame wirft: " .. tostring(f), ok)
            local form, symbol
            for _, t in ipairs(ak._regionen or {}) do
                if t._textur and tostring(t._textur):find("Formen", 1, true) then form = t end
            end
            for _, r in ipairs(ak._rufe or {}) do
                if r.name == "SetIcon" then symbol = r[1] end
            end
            return form, symbol
        end
        local t1, s1 = Ausstatten(g1)
        pruefe("2 Gruppe 1: Quadrat", t1 and t1._textur, A.FormPfad("quadrat"))
        pruefe("2 Gruppe 1: Grün", t1 and t1._vertex and
            math.floor(t1._vertex[2] * 255 + 0.5), 0xe6)
        pruefe("2 Gruppe 1: Zaubersymbol aus", s1 and s1._alpha, 0)
        local t2 = Ausstatten(g2)
        pruefe("2 Gruppe 2: Kreis", t2 and t2._textur, A.FormPfad("kreis"))
        pruefe("2 Gruppe 2: Blau", t2 and t2._vertex and t2._vertex[3], 1)
        local t0, s0 = Ausstatten(haupt)
        pruefe("2 Hauptgruppe hat eine Form", t0, nil)
        wahr("2 Hauptgruppe: Zaubersymbol aus",
            s0 and (s0._alpha == nil or s0._alpha == 1))
    end
end

-------------------------------------------------
-- 3. Nur die eigenen Zauber
-------------------------------------------------
do
    local vorher = B() and B().rahmen
    V.Setzen("gruppe", KB, "restBuffs", false)
    AU.Anwenden()
    local haupt = Gruppe("buffs")
    local cf = haupt and haupt.optionen.candidateFilters or {}
    wahr("3 keine leere Einschlussliste", type(cf.includeSpellIDs) == "table"
        and next(cf.includeSpellIDs) == nil)
    pruefe("3 Ausschlussliste bleibt", cf.excludeSpellIDs, nil)
    pruefe("3 Richtlinie", AU.BrauchtRichtlinie(V.Finden("gruppe", KB)), false)
    local g1 = Gruppe("buffsUnter1")
    pruefe("3 Gruppe 1 hat ihren Zauber verloren",
        g1 and g1.optionen.candidateFilters.includeSpellIDs[VJ1], true)
    V.Setzen("gruppe", KB, "restBuffs", true)
    AU.Anwenden()
    pruefe("3 zurück: Richtlinie", AU.BrauchtRichtlinie(V.Finden("gruppe", KB)), true)
end

-------------------------------------------------
-- 4. Lernen und Umbauen
-------------------------------------------------
do
    local rahmen = B() and B().rahmen
    AU.BuffKarte()[VJ2] = true
    AU.Anwenden()
    pruefe("4 Lernen baut den Behälter neu", B() and B().rahmen, rahmen)
    local g1 = Gruppe("buffsUnter1")
    local f1 = g1 and g1.optionen.candidateFilters.includeSpellIDs
    pruefe("4 Rang 2 fehlt in der Gruppe", f1 and f1[VJ2], true)
    local aus = Gruppe("buffs").optionen.candidateFilters.excludeSpellIDs
    pruefe("4 Rang 2 fehlt im Ausschluss", aus and aus[VJ2], true)

    local e = V.Finden("gruppe", KB)
    local a1 = AU.Abdruck(e)
    V.Setzen("gruppe", KB, "unterBuffs", "Verjüngung=stern=33e666")
    wahr("4 die Liste ist kein Baufeld", AU.Abdruck(V.Finden("gruppe", KB)) ~= a1)
    AU.Anwenden()
    wahr("4 geänderte Liste baut nicht neu", B() and B().rahmen ~= rahmen)
    pruefe("4 Gruppe 2 steht noch", Gruppe("buffsUnter2"), nil)
    wahr("4 Gruppe 1 fehlt nach dem Umbau", Gruppe("buffsUnter1") ~= nil)

    -- Abschalten schaltet auch die eigenen Zauber ab.
    V.Setzen("gruppe", KB, "an", false)
    AU.Anwenden()
    local alt = rahmen and rahmen._gruppen and rahmen._gruppen["buffsUnter1"]
    V.Setzen("gruppe", KB, "an", true)
    AU.Anwenden()
end

-------------------------------------------------
-- 5. Das Abbild
-------------------------------------------------
do
    local e = V.NeuerEintrag("abbild")
    e.art, e.quelle = "auren", "aurenBuffs"
    e.unterBuffs = "Verjüngung=raute=33e666;Nachwachsen=flaeche=3399ff"
    local teil = I.Anlegen(Stube.Attrappe("Frame"), e)
    wahr("5 kein Abbild", type(teil) == "table")
    if type(teil) == "table" then
        I.Stellen(teil, e, knopf)
        local k = teil.kaestchen or {}
        local sichtbar = 0
        for _, x in ipairs(k) do if x:IsShown() then sichtbar = sichtbar + 1 end end
        pruefe("5 zwei Zauber und der Rest", sichtbar, 3)
        pruefe("5 Kästchen 1: Raute", k[1] and k[1]._textur, A.FormPfad("raute"))
        pruefe("5 Kästchen 2: blaue Fläche", k[2] and k[2]._farbe and k[2]._farbe[3], 1)
        pruefe("5 Kästchen 3: keine Form", k[3] and k[3]._textur, nil)
        e.restBuffs = false
        I.Stellen(teil, e, knopf)
        sichtbar = 0
        for _, x in ipairs(k) do if x:IsShown() then sichtbar = sichtbar + 1 end end
        pruefe("5 ohne Rest", sichtbar, 2)
    end
end

-------------------------------------------------
-- 6. Der Designer
-------------------------------------------------
do
    local F, D = S.oberflaeche.fenster, S.oberflaeche.designer
    pruefe("6 Designer öffnen", F.Oeffnen("designer"), true)
    local neu = D.AusKatalog("Buffs")
    wahr("6 Katalog legt nichts an", type(neu) == "table")
    if type(neu) == "table" then
        D.Waehlen(neu.kennung)
        local art = D.Vorlagenart()
        local function E() return V.Finden(art, neu.kennung) end
        pruefe("6 Ziel am Anfang", D.Unter.Ziel(), 0)
        D.Unter.Dazu("Verjüngung")
        D.Unter.Dazu("Nachwachsen")
        D.Unter.Dazu("Verjüngung")
        D.Unter.Dazu("Mit=Gleich")
        pruefe("6 zwei angelegt", #I.AurenUnter(E()), 2)
        pruefe("6 das Ziel ist der neue", D.Unter.Ziel(), 2)
        wahr("6 zwei neue haben dieselbe Farbe",
            I.AurenUnterText({I.AurenUnter(E())[1]}):sub(-6)
            ~= I.AurenUnterText({I.AurenUnter(E())[2]}):sub(-6))

        -- Die zwei Felder schreiben jetzt in den ZAUBER, nicht in den
        -- Indikator.
        D.Unter.Schreiben("darstellung", "stern")
        D.Unter.Schreiben("farbe", {1, 0, 0, 1})
        pruefe("6 Zauber 2: Stern", I.AurenUnter(E())[2].darstellung, "stern")
        pruefe("6 Zauber 2: Rot", I.AurenUnterText(I.AurenUnter(E())):sub(-6), "ff0000")
        pruefe("6 der Indikator blieb beim Zaubersymbol", E().darstellung, "symbol")
        pruefe("6 gelesen wird der Zauber", D.Unter.Lesen("darstellung"), "stern")

        -- Ziel 0: jetzt der Indikator selbst.
        D.Unter.Waehlen(0)
        pruefe("6 gelesen wird der Indikator", D.Unter.Lesen("darstellung"), "symbol")
        D.Unter.Schreiben("darstellung", "flaeche")
        pruefe("6 der Indikator bekommt die Fläche", E().darstellung, "flaeche")
        pruefe("6 Zauber 2 blieb", I.AurenUnter(E())[2].darstellung, "stern")

        -- Die Listen.
        local frei = {}
        for _, x in ipairs(D.Unter.Frei()) do frei[x.wert] = true end
        pruefe("6 ein belegter wird noch angeboten", frei["Verjüngung"], nil)
        pruefe("6 ein freier fehlt", frei["Mal der Wildnis"], true)
        pruefe("6 Ziele: Rest und zwei Zauber", #D.Unter.Ziele(), 3)

        D.Unter.Waehlen(2)
        D.Unter.Weg("Verjüngung")
        pruefe("6 einer entfernt", #I.AurenUnter(E()), 1)
        pruefe("6 der andere blieb", I.AurenUnter(E())[1].name, "Nachwachsen")
        pruefe("6 das Ziel fällt zurück", D.Unter.Ziel(), 0)

        -------------------------------------------------
        -- 6b. DER ABLAUF (0.167.0): eine Liste statt zwei.
        --
        -- Gemeldet mit Bild: unter "Einstellen für" stand nur "Übrige
        -- Buffs", das Hinzufügen lag in einer zweiten Liste darunter.
        -------------------------------------------------
        D.Unter.Weg("Nachwachsen")
        pruefe("6b leer: keiner eingerichtet", #I.AurenUnter(E()), 0)
        local function Teile()
            local werte, koepfe = {}, {}
            for _, e in ipairs(D.Unter.Auswahl()) do
                if e.kopf ~= nil then koepfe[#koepfe + 1] = e.kopf
                else werte[#werte + 1] = e.wert end
            end
            return werte, koepfe
        end
        local werte, koepfe = Teile()
        pruefe("6b leer: der erste ist nicht 'Übrige Buffs'",
            D.Unter.Auswahl()[1].text, "Übrige Buffs")
        pruefe("6b leer: der erste Wert", werte[1], 0)
        pruefe("6b leer: schon 'Eingerichtet'", table.concat(koepfe, "|"), "Neu einrichten")
        wahr("6b leer: DIE FREIEN FEHLEN IN DER LISTE", #werte > 1)
        local hat = false
        for _, w in ipairs(werte) do if w == "Mal der Wildnis" then hat = true end end
        wahr("6b leer: Mal der Wildnis wird nicht angeboten", hat)
        pruefe("6b leer: Überschrift", D.Unter.FuerText(), "2  Aussehen für: Übrige Buffs")
        pruefe("6b leer: Stand", D.Unter.StandText(), "Noch kein Zauber eingerichtet.")
        pruefe("6b leer: schon einer gewählt", D.Unter.Gewaehlt(), nil)

        -- EIN FREIER WIRD BEIM WÄHLEN AUFGENOMMEN UND IST DAS ZIEL.
        D.Unter.Nehmen("Mal der Wildnis")
        pruefe("6b nehmen legt nicht an", #I.AurenUnter(E()), 1)
        pruefe("6b nehmen: der neue ist nicht das Ziel", D.Unter.Ziel(), 1)
        pruefe("6b nehmen: Überschrift", D.Unter.FuerText(),
            "2  Aussehen für: Mal der Wildnis")
        pruefe("6b nehmen: gewählt", D.Unter.Gewaehlt() and D.Unter.Gewaehlt().name,
            "Mal der Wildnis")
        werte, koepfe = Teile()
        pruefe("6b danach: die Überschriften", table.concat(koepfe, "|"),
            "Eingerichtet|Neu einrichten")
        pruefe("6b danach: der eingerichtete ist nicht Ziel 1", werte[2], 1)
        for _, w in ipairs(werte) do
            if w == "Mal der Wildnis" then melde("6b danach: steht noch bei den freien") end
        end
        -- Der Stand nennt ihn, mit seinem Farbfeld (0-255).
        D.Unter.Schreiben("farbe", {1, 0, 0.5, 1})
        local stand = D.Unter.StandText()
        wahr("6b Stand ohne Namen: " .. stand, stand:find("Mal der Wildnis", 1, true) ~= nil)
        wahr("6b Stand ohne 'Eingerichtet:'", stand:find("^Eingerichtet:") ~= nil)
        wahr("6b Stand ohne Farbfeld: " .. stand, stand:find(":255:0:128|t", 1, true) ~= nil)

        -- Eine Zahl wählt nur.
        D.Unter.Nehmen("Nachwachsen")
        pruefe("6b zweiter angelegt", #I.AurenUnter(E()), 2)
        D.Unter.Nehmen(1)
        pruefe("6b eine Zahl legt an", #I.AurenUnter(E()), 2)
        pruefe("6b eine Zahl wählt nicht", D.Unter.Ziel(), 1)
        D.Unter.Nehmen(0)
        pruefe("6b 0 wählt nicht die übrigen", D.Unter.Ziel(), 0)
        -- Entfernen nimmt den GEWÄHLTEN; bei den übrigen tut es nichts.
        D.Unter.ZielWeg()
        pruefe("6b ZielWeg bei den übrigen entfernt etwas", #I.AurenUnter(E()), 2)
        D.Unter.Nehmen(2)
        D.Unter.ZielWeg()
        pruefe("6b ZielWeg entfernt nicht", #I.AurenUnter(E()), 1)
        pruefe("6b ZielWeg nahm den falschen", I.AurenUnter(E())[1].name, "Mal der Wildnis")
        pruefe("6b nach dem Entfernen nicht bei den übrigen", D.Unter.Ziel(), 0)

        -- Die Reihen: der Knopf nur, wenn einer gewählt ist.
        local r = D.ReiheMit("aurenBildFuer")
        wahr("6b keine Reihe aurenBildFuer", type(r) == "table" and r.rechtsGilt ~= nil)
        if type(r) == "table" and r.rechtsGilt then
            pruefe("6b Knopf bei den übrigen sichtbar", r.rechtsGilt() and true or false, false)
            D.Unter.Nehmen(1)
            pruefe("6b Knopf bei einem Zauber fehlt", r.rechtsGilt() and true or false, true)
        end
        pruefe("6b die alte Reihe gibt es noch", D.ReiheMit("aurenUnterDazu"), nil)
        local z = D.ReiheMit("aurenUnterZiel")
        wahr("6b die Liste bietet nicht D.Unter.Auswahl an",
            type(z) == "table" and type(z.links) == "table")

        for i = 1, 12 do D.Unter.Dazu("Z" .. i) end
        pruefe("6 höchstens acht", #I.AurenUnter(E()), I.UNTER_MAX)
        -- VOLL: keine Einträge mehr, die nichts tun.
        werte, koepfe = Teile()
        pruefe("6b voll: es wird noch angeboten", table.concat(koepfe, "|"), "Eingerichtet")
        pruefe("6b voll: nicht Rest und acht", #werte, 1 + I.UNTER_MAX)
    end
end

if fehler == 0 then print("alles gut") else print(fehler .. " Fehler") os.exit(1) end
