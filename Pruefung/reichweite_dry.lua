--[[
Trockenlauf 0.26.0: die Reichweitenmessung (Module/Reichweite.lua).

0.25.0 WAR GRUEN UND HAT IM SPIEL NICHT GEMESSEN. Dieser Lauf ist auf
die drei Gründe hin gebaut, und jeder bekommt einen eigenen
Abschnitt:

  1 (Abschnitt 2) DIE BEKANNTHEITSFRAGE. 0.25.0 fragte nur
    C_SpellBook.IsSpellKnown. Ein Zauber, den ein Heldentalent
    ERSETZT, steht im Buch (IsSpellInSpellBook mit includeOverrides)
    und ist nicht "bekannt" -- er fiel also durch, und es blendete
    nichts ab. Hier wird genau diese Welt hergestellt: ein Zauber, der
    NUR im Buch steht.

  2 (Abschnitt 3) GEMESSEN WIRD DER NAME. Die Attrappe schreibt jeden
    Bezeichner mit, mit dem IsSpellInRange gerufen wird -- der erste
    muss der NAME sein. Ohne diese Mitschrift wären Name und Kennung
    gleich grün, weil das Modul auf die Kennung zurueckfaellt.

  3 Der SpellHasRange-Riegel ist weg. Dafür gibt es keine Behauptung
    -- es gibt nichts mehr zu behaupten --, aber die Gegenprobe, die
    ihn wieder einbaut, muss anschlagen.

Dazu, was 0.25.0 ganz gefehlt hat und ohne das die Messung auch nach
der Reparatur falsch wäre:

  4. VIER ARTEN. Ein Toter (Wiederbelebung, nicht Heilzauber), der
     eigene Begleiter, ein feindliches Ziel samt Gegenstandsrueckfall,
     ein neutrales Ziel (Interaktionsweite).
  5. Der Spieler SELBST ist immer in Reichweite.
  6. Offline und andere Phase sind ausser Reichweite.
  7. Nachweislich unsichtbar ist ausser Reichweite, unlesbar nicht.
  8. Der Name, der noch nicht geladen ist, wird vom TAKT nachgeholt --
     und zwar begrenzt.
  9. Die eigene Zauberwahl je Art, ohne stillen Rückfall.

Umgebungsvariablen: TOC, KARG, LAUT.
]]
local WURZEL = os.getenv("SANA") or ".."
local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")

local TOC = os.getenv("TOC") or "Sana.toc"
local KARG = os.getenv("KARG") == "1"
local LAUT = os.getenv("LAUT") == "1"

local fehler = 0
local function melde(t) print("FEHLER: " .. t) fehler = fehler + 1 end
local function pruefe(t, ist, soll)
    if ist ~= soll then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
    end
end
local function wahr(t, ist) if not ist then melde(t) end end
local function nahe(t, ist, soll)
    if type(ist) ~= "number" or math.abs(ist - soll) > 1e-9 then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
    end
end
local function laeuft(t, fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then melde(t .. " wirft: " .. tostring(err)) end
    return ok
end

local NEU = "Module/Reichweite.lua"
local DAVOR = "Oberflaeche/Fenster.lua"
local DATEIEN, WOHER = Stube.Ladeliste(WURZEL, TOC, NEU, DAVOR)
if LAUT then print("   | " .. NEU .. ": " .. WOHER) end
pruefe("0 Module/Reichweite.lua steht nicht in " .. TOC, WOHER, "in der TOC")

-- Blitzheilung und Massenauferstehung. Die Kennungen stehen in
-- Module/Reichweite.lua (dort: woher) -- eine Zauberkennung steht in
-- keinem Quellbaum.
local HEIL = 2061
local HEIL_NAME = "Blitzheilung"
-- Die Welt dieses Priesters KENNT seine Auferstehung nicht (nur HEIL
-- ist bekannt). Er hat also keinen tot-Zauber, und genau das ist
-- Abschnitt 4c; mit bekannter Auferstehung steht er in 4g.
local SCHADEN = 589
local SCHADEN_NAME = "Schattenwort: Schmerz"

local function NeueWelt(zusatz)
    local w = {
        print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
        name = "Nolaf", klasse = "PRIEST", kraftTyp = 0,
        kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
        verbunden = true, rolle = "HEALER",
        -- Der Heilzauber ist BEKANNT (der gewöhnliche Fall).
        zauberBekannt = {[HEIL] = true, [SCHADEN] = true},
        zauberImBuch = {},
        zauberName = {[HEIL] = HEIL_NAME, [SCHADEN] = SCHADEN_NAME},
        -- Je Einheit eine Tabelle NACH BEZEICHNER -- nur so ist zu
        -- sehen, ob der Name gemessen wird.
        inReichweite = {
            ["player"] = {[HEIL_NAME] = true},
            ["party1"] = {[HEIL_NAME] = true},
            ["party2"] = {[HEIL_NAME] = false},
            ["party3"] = {[HEIL_NAME] = false},
            -- party4 steht ABSICHTLICH nicht darin: der nil-Fall.
        },
        -- Das Zauberbuch gehört in die HAUPTWELT: ohne es bieten die
        -- vier Listen auf der Seite nur "Vorgabe" an, und ihre
        -- Bedienung wäre nicht zu messen (Abschnitt 13).
        zauberbuch = {
            {name = "Allgemein", eintraege = {
                {kennung = HEIL, name = HEIL_NAME, symbol = 7},
                {kennung = SCHADEN, name = SCHADEN_NAME, symbol = 9},
            }},
        },
    }
    for k, v in pairs(zusatz or {}) do w[k] = v end
    local SN, uN = Stube.Laden(WURZEL, DATEIEN, w)
    for _, ereignis in ipairs({"PLAYER_LOGIN", "PLAYER_ENTERING_WORLD"}) do
        for _, f in ipairs(w.rahmen or {}) do
            if f._ereignisse and f._ereignisse[ereignis] and f._skripte
                and f._skripte.OnEvent then
                pcall(f._skripte.OnEvent, f, ereignis)
            end
        end
    end
    return SN, w, uN
end

local S, welt, u = NeueWelt()

local R = S.module.reichweite
local K = S.rahmen.knopf
local Sp = S.kern.speicher

wahr("0 Module/Reichweite.lua nicht geladen", type(R) == "table")
if type(R) ~= "table" then
    print("---- reichweite_dry: " .. fehler .. " Fehler")
    os.exit(1)
end

local function KnopfZu(charakter)
    for knopf in pairs(K.alle or {}) do
        if knopf.zustand and knopf.zustand.charakter == charakter then
            return knopf
        end
    end
    return nil
end

local function Wunsch(knopf)
    if type(knopf) ~= "table" or type(knopf._deckkraft) ~= "table" then
        return nil
    end
    return knopf._deckkraft["reichweite"]
end

-------------------------------------------------
-- 0. Die Vorgaben stehen in Kern/Speicher
--
-- Regel 11: zwei Vorgaben für dieselbe Zahl machen die Prüfung
-- blind. Gemessen gegen Sp.Teil nach dem Laden einer LEEREN Datenbank.
-------------------------------------------------
do
    local t = Sp.Teil("reichweite")
    wahr("0 der Abschnitt reichweite fehlt in Kern/Speicher",
        type(t) == "table")
    if type(t) == "table" then
        pruefe("0 die Vorgabe \"an\"", t["an"], true)
        pruefe("0 die Vorgabe \"alpha\"", t["alpha"], 0.45)
        wahr("0 der Abschnitt \"zauber\" fehlt", type(t["zauber"]) == "table")
    end
    pruefe("0 M.An() liest die Vorgabe nicht", R.An(), true)
    pruefe("0 M.Alpha() liest die Vorgabe nicht", R.Alpha(), 0.45)

    -- VIER ARTEN, in Anzeigereihenfolge. Die feste Zahl steht mit
    -- Absicht hier: 0.25.0 hatte EINE, und das war der Hauptfehler.
    pruefe("0 Zahl der Arten", #R.ARTEN, 4)
    local soll = {"freund", "tot", "begleiter", "feind"}
    for i, a in ipairs(soll) do
        pruefe("0 Art " .. i, R.ARTEN[i], a)
        wahr("0 Art " .. a .. " hat keinen Namen",
            type(R.ARTNAME[a]) == "string")
        wahr("0 Art " .. a .. " ist keine Art", R.IstArt(a))
    end
    pruefe("0 eine erfundene Art gilt", R.IstArt("unsinn"), false)

    -- SpellHasRange darf NICHT mehr vorkommen: der Riegel war die
    -- eigene Erfindung von 0.25.0 und kann nur faelschlich abweisen.
    local quelle = io.open(WURZEL .. "/Module/Reichweite.lua")
    local text = quelle and quelle:read("*a") or ""
    if quelle then quelle:close() end
    -- Im Kopf wird erklärt, warum er weg ist -- gesucht wird darum
    -- nach dem AUFRUF, nicht nach dem Wort.
    wahr("0 SpellHasRange wird wieder gerufen",
        text:find("SpellHasRange,", 1, true) == nil
        and text:find("SpellHasRange(", 1, true) == nil)
    -- Und UnitInRange auch nicht: bedingungslos SecretReturns.
    wahr("0 UnitInRange wird gerufen",
        text:find("W.Ruf(UnitInRange", 1, true) == nil)
end

-------------------------------------------------
-- 1. Der gewöhnliche Fall: bekannt, Name da, Messung greift
-------------------------------------------------
pruefe("1 der Heilzauber wurde nicht gefunden", R.ZauberSuchen(), HEIL)
do
    local namen = R.Namen()
    pruefe("1 der gemessene Name", namen["freund"], HEIL_NAME)
    pruefe("1 der feindliche Name", namen["feind"], SCHADEN_NAME)
    -- Dieser Priester kennt weder seine Auferstehung noch einen
    -- Begleiterzauber -- bekannt sind ihm hier nur HEIL und SCHADEN.
    pruefe("1 der Priester bekommt einen tot-Zauber", namen["tot"], nil)
    pruefe("1 der Priester bekommt einen Begleiterzauber",
        namen["begleiter"], nil)
    wahr("1 der Grund nennt den Namen nicht",
        tostring(R.Grund("freund")):find(HEIL_NAME, 1, true) ~= nil)
    wahr("1 der Grund nennt die Kennung nicht",
        tostring(R.Grund("freund")):find(tostring(HEIL), 1, true) ~= nil)
    wahr("1 M.Etwas() ist falsch", R.Etwas())
end

-------------------------------------------------
-- 2. DIE BEKANNTHEITSFRAGE -- der Fehler von 0.25.0
--
-- Blizzards eigener Umweg
-- (Blizzard_DeprecatedSpellBook/Deprecated_SpellBook.lua:11-26, in
-- beiden Baeumen zeichengleich):
--     IsPlayerSpell            -> C_SpellBook.IsSpellKnown(id, Player)
--     IsSpellKnownOrOverrides  -> IsSpellInSpellBook(id, Player, true)
-- Gefragt werden BEIDE mit ODER. 0.25.0 fragte nur die erste.
-------------------------------------------------
do
    -- a) NUR im Buch (der ersetzte Zauber eines Heldentalents). Das
    -- ist die Welt, in der 0.25.0 nichts gefunden hat.
    local S2 = NeueWelt({
        zauberBekannt = {},
        zauberImBuch = {[HEIL] = true, [SCHADEN] = true},
    })
    local R2 = S2.module.reichweite
    pruefe("2a ein ersetzter Zauber (nur im Buch) wird nicht gefunden",
        R2.ZauberSuchen(), HEIL)
    pruefe("2a Bekannt() sagt nein zum ersetzten Zauber",
        R2.Bekannt(HEIL), true)

    -- b) NUR bekannt (eine zeitweilig verliehene Faehigkeit).
    local S3 = NeueWelt({
        zauberBekannt = {[HEIL] = true},
        zauberImBuch = {},
    })
    pruefe("2b ein bekannter Zauber wird nicht gefunden",
        S3.module.reichweite.ZauberSuchen(), HEIL)

    -- c) WEDER NOCH -> nicht gefunden. Ohne diese Gegenrichtung wäre
    -- 2a und 2b auch grün, wenn Bekannt() immer ja sagte.
    local S4 = NeueWelt({zauberBekannt = {}, zauberImBuch = {}})
    pruefe("2c ein unbekannter Zauber wird genommen",
        S4.module.reichweite.ZauberSuchen(), nil)
    pruefe("2c Bekannt() sagt ja zum unbekannten Zauber",
        S4.module.reichweite.Bekannt(HEIL), false)
    wahr("2c der Grund sagt nicht, dass nichts bekannt ist",
        tostring(S4.module.reichweite.Grund("freund")):find("bekannt", 1, true) ~= nil)

    -- d) DER VORRAT WIRD MITGEGEBEN. Die Attrappe weist alles ab, was
    -- nicht Enum.SpellBookSpellBank.Player (0) ist -- ein Aufruf ohne
    -- Vorrat käme hier mit nil an und fällt durch. Genau das war
    -- der zweite Teil des Fehlers von 0.25.0.
    pruefe("2d Bank() ist nicht der Spielervorrat", R.Bank(), 0)

    -- e) KEIN Client ohne IsSpellInSpellBook fällt um: dann trägt
    -- die andere Frage.
    local S5 = NeueWelt({ohneImBuch = true})
    pruefe("2e ohne IsSpellInSpellBook wird nichts gefunden",
        S5.module.reichweite.ZauberSuchen(), HEIL)
    local S6 = NeueWelt({ohneSpellKnown = true,
        zauberBekannt = {}, zauberImBuch = {[HEIL] = true}})
    pruefe("2f ohne IsSpellKnown wird nichts gefunden",
        S6.module.reichweite.ZauberSuchen(), HEIL)
    local S7 = NeueWelt({ohneSpellBook = true})
    pruefe("2g ohne C_SpellBook wird trotzdem etwas gefunden",
        S7.module.reichweite.ZauberSuchen(), nil)
end

-------------------------------------------------
-- 3. GEMESSEN WIRD DER NAME
--
-- Die Attrappe schreibt jeden Bezeichner mit. Der ERSTE Aufruf muss
-- den Namen tragen -- das Modul fällt danach auf die Kennung
-- zurück, und ohne diese Mitschrift wären beide Wege gleich grün.
-------------------------------------------------
R.Anwenden()
do
    welt.reichweiteGefragt = {}
    pruefe("3 party2 ist nicht ausser Reichweite",
        R.InReichweite("party2"), false)
    local g = welt.reichweiteGefragt
    wahr("3 IsSpellInRange wurde nicht gefragt", #g >= 1)
    if #g >= 1 then
        pruefe("3 nicht der NAME wurde gemessen", g[1][1], HEIL_NAME)
        pruefe("3 nicht die richtige Einheit", g[1][2], "party2")
    end
    pruefe("3 es wurde mehr als einmal gefragt", #g, 1)

    -- UND DER RUECKFALL AUF DIE KENNUNG: eine Welt, die nur die
    -- Kennung kennt, wird im zweiten Aufruf getroffen.
    welt.inReichweite["party2"] = {[HEIL] = false}
    welt.reichweiteGefragt = {}
    pruefe("3 der Rückfall auf die Kennung trägt nicht",
        R.InReichweite("party2"), false)
    pruefe("3 der Rückfall fragt nicht zweimal",
        #welt.reichweiteGefragt, 2)
    if #welt.reichweiteGefragt >= 2 then
        pruefe("3 der zweite Aufruf trägt nicht die Kennung",
            welt.reichweiteGefragt[2][1], HEIL)
    end
    welt.inReichweite["party2"] = {[HEIL_NAME] = false}

    pruefe("3 player ist nicht in Reichweite", R.InReichweite("player"), true)
    pruefe("3 party1 ist nicht in Reichweite", R.InReichweite("party1"), true)
    -- party4 steht in keiner Tabelle: das Spiel antwortet dann nicht.
    pruefe("3 eine unbekannte Einheit gibt nicht nil",
        R.InReichweite("party4"), nil)
    pruefe("3 eine leere Einheit gibt nicht nil", R.InReichweite(""), nil)
    pruefe("3 keine Einheit gibt nicht nil", R.InReichweite(nil), nil)
end

-------------------------------------------------
-- 4. DIE VIER ARTEN
-------------------------------------------------
do
    -- a) TOT und ein Wiederbelebungszauber da (die Welt des Evokers).
    local EVO, EVO_NAME = 361227, "Wiederbelebung"
    local S2, w2 = NeueWelt({
        klasse = "EVOKER",
        zauberBekannt = {[355913] = true, [EVO] = true, [362969] = true},
        zauberName = {[355913] = "Smaragdbluete", [EVO] = EVO_NAME,
                      [362969] = "Azurschlag"},
        tot = {["party2"] = true},
        inReichweite = {
            ["party1"] = {["Smaragdbluete"] = false},
            -- Auf dem TOTEN misst der Heilzauber NICHT (so ist es im
            -- Spiel), die Wiederbelebung schon. Nur wenn das Modul die
            -- richtige Art nimmt, kommt hier true heraus.
            ["party2"] = {[EVO_NAME] = true, ["Smaragdbluete"] = false},
        },
    })
    local R2 = S2.module.reichweite
    R2.Anwenden()
    pruefe("4a der tot-Zauber wurde nicht gefunden",
        R2.Namen()["tot"], EVO_NAME)
    w2.reichweiteGefragt = {}
    pruefe("4a auf einem Toten wird nicht mit der Wiederbelebung gemessen",
        R2.InReichweite("party2"), true)
    if #w2.reichweiteGefragt >= 1 then
        pruefe("4a gemessen wurde der falsche Zauber",
            w2.reichweiteGefragt[1][1], EVO_NAME)
    end
    pruefe("4a der Lebende wird nicht mit dem Heilzauber gemessen",
        R2.InReichweite("party1"), false)

    -- b) TOT und KEIN Wiederbelebungszauber (der Priester) -> keine
    -- Aussage. NICHT false: sonst wäre jeder Tote in der Gruppe grau,
    -- und das wäre eine Anzeige, die luegt.
    local S3, w3 = NeueWelt({tot = {["party2"] = true}})
    local R3 = S3.module.reichweite
    R3.Anwenden()
    w3.reichweiteGefragt = {}
    pruefe("4b ein Toter ohne Wiederbelebungszauber wird abgeblendet",
        R3.InReichweite("party2"), nil)
    pruefe("4b der Heilzauber wurde auf dem Toten doch gemessen",
        #(w3.reichweiteGefragt or {}), 0)

    -- c) DER EIGENE BEGLEITER, wenn kein Heilzauber da ist (Jaeger).
    local S4, w4 = NeueWelt({
        klasse = "HUNTER",
        zauberBekannt = {[136] = true, [75] = true},
        zauberName = {[136] = "Tier heilen", [75] = "Automatisches Schiessen"},
        identitaet = {["party2"] = "pet"},
        -- party1 bekommt ABSICHTLICH einen Eintrag unter dem
        -- Begleiterzauber: nur so ist zu sehen, dass es ihn NICHT
        -- bekommt. Ohne den Eintrag wäre "party1 gibt nil" auch wahr,
        -- wenn jede Einheit als Begleiter zaehlte (Gegenprobe V14).
        inReichweite = {
            ["party2"] = {["Tier heilen"] = false},
            ["party1"] = {["Tier heilen"] = true},
        },
    })
    local R4 = S4.module.reichweite
    R4.Anwenden()
    pruefe("4c der Begleiterzauber wurde nicht gefunden",
        R4.Namen()["begleiter"], "Tier heilen")
    pruefe("4c der Jaeger bekommt einen Heilzauber", R4.Namen()["freund"], nil)
    pruefe("4c der Begleiter wird nicht gemessen",
        R4.InReichweite("party2"), false)
    -- UND DIE GEGENRICHTUNG: eine Einheit, die NICHT der Begleiter
    -- ist, bekommt den Begleiterzauber nicht.
    pruefe("4c eine fremde Einheit wird mit dem Begleiterzauber gemessen",
        R4.InReichweite("party1"), nil)

    -- d) FEINDLICH.
    local S5, w5 = NeueWelt({
        nichtBeistand = {["target"] = true},
        angreifbar = {["target"] = true},
        inReichweite = {["target"] = {[SCHADEN_NAME] = false}},
    })
    local R5 = S5.module.reichweite
    R5.Anwenden()
    pruefe("4d ein feindliches Ziel wird nicht gemessen",
        R5.InReichweite("target"), false)
    if #(w5.reichweiteGefragt or {}) >= 1 then
        pruefe("4d gemessen wurde nicht der Schadenszauber",
            w5.reichweiteGefragt[1][1], SCHADEN_NAME)
    end

    -- e) FEINDLICH OHNE Schadenszauber -> der Gegenstand.
    local S6, w6 = NeueWelt({
        zauberBekannt = {[HEIL] = true},
        nichtBeistand = {["target"] = true},
        angreifbar = {["target"] = true},
        gegenstand = {["target"] = false},
    })
    local R6 = S6.module.reichweite
    R6.Anwenden()
    pruefe("4e der Gegenstandsrueckfall trägt nicht",
        R6.InReichweite("target"), false)
    local gg = w6.gegenstandGefragt or {}
    wahr("4e der Gegenstand wurde nicht gefragt", #gg >= 1)
    if #gg >= 1 then
        pruefe("4e die falsche Gegenstandskennung", gg[1][1],
            R6.Gegenstaende("PRIEST")[1])
    end
    -- Ohne C_Item keine Aussage, aber auch kein Wurf.
    local S7 = NeueWelt({
        zauberBekannt = {[HEIL] = true}, ohneItem = true,
        nichtBeistand = {["target"] = true}, angreifbar = {["target"] = true},
    })
    S7.module.reichweite.Anwenden()
    pruefe("4e ohne C_Item gibt es doch eine Aussage",
        S7.module.reichweite.InReichweite("target"), nil)

    -- g) (0.91.3) JEDE KLASSE MIT WIEDERBELEBUNG HAT EINEN tot-ZAUBER,
    -- nicht nur der Rufer: ein Priester, der seine Auferstehung kennt.
    do
        local AUF, AUF_NAME = 2006, "Auferstehung"
        local Sg, wg = NeueWelt({
            zauberBekannt = {[HEIL] = true, [AUF] = true},
            zauberName = {[HEIL] = HEIL_NAME, [AUF] = AUF_NAME},
            tot = {["party2"] = true},
            inReichweite = {["party2"] = {[AUF_NAME] = false, [HEIL_NAME] = true}},
        })
        local Rg = Sg.module.reichweite
        Rg.Anwenden()
        pruefe("4g der Priester findet seine Auferstehung nicht",
            Rg.Namen()["tot"], AUF_NAME)
        pruefe("4g der Tote wird nicht mit der Auferstehung gemessen",
            Rg.InReichweite("party2"), false)
    end

    -- h) (0.91.3) DER GEGENSTAND NACH DER WEITE DER KLASSE, und je
    -- Weite mehrere: schweigt der erste, antwortet der nächste.
    do
        local Rh = S6.module.reichweite
        local v, r = Rh.Gegenstaende("PRIEST"), Rh.Gegenstaende("EVOKER")
        wahr("4h der Rufer misst mit derselben Weite wie alle", v ~= r)
        wahr("4h je Weite nur ein Gegenstand", #v >= 2 and #r >= 2)
        w6.gegenstandGefragt = {}
        w6.gegenstand = {["target"] = function(id)
            if id == v[1] then return nil end
            return true
        end}
        pruefe("4h der zweite Gegenstand antwortet nicht",
            Rh.InReichweite("target"), true)
        pruefe("4h gefragt wurden nicht genau zwei",
            #(w6.gegenstandGefragt or {}), 2)
    end

    -- f) FEINDLICH UND TOT -> die Interaktionsweite, nicht der Zauber.
    local S8, w8 = NeueWelt({
        nichtBeistand = {["target"] = true},
        angreifbar = {["target"] = true},
        tot = {["target"] = true},
        interakt = {["target"] = false},
    })
    local R8 = S8.module.reichweite
    R8.Anwenden()
    pruefe("4f ein toter Feind wird nicht über die Interaktionsweite gemessen",
        R8.InReichweite("target"), false)
    local ig = w8.interaktGefragt or {}
    wahr("4f die Interaktionsweite wurde nicht gefragt", #ig >= 1)
    if #ig >= 1 then
        pruefe("4f der falsche Abstandsindex", ig[1][2], 4)
    end

    -- g) NEUTRAL (weder unterstuetzbar noch angreifbar) -> die
    -- Interaktionsweite, aber nur außerhalb des Kampfes.
    local S9, w9 = NeueWelt({
        nichtBeistand = {["target"] = true},
        interakt = {["target"] = false},
    })
    local R9 = S9.module.reichweite
    R9.Anwenden()
    pruefe("4g ein neutrales Ziel wird nicht gemessen",
        R9.InReichweite("target"), false)
    w9.kampf = true
    pruefe("4g im Kampf wird die Interaktionsweite doch gefragt",
        R9.InReichweite("target"), nil)
    w9.kampf = false
end

-------------------------------------------------
-- 5. Der Spieler SELBST ist immer in Reichweite
--
-- Ohne diese Zeile hängt der eigene Knopf an der Frage, ob man sich
-- selbst beheilen kann -- bei einem Zauber, der nur auf andere wirkt,
-- wäre der eigene Rahmen dauernd grau.
-------------------------------------------------
do
    local S2, w2 = NeueWelt({
        inReichweite = {["player"] = {[HEIL_NAME] = false}},
    })
    local R2 = S2.module.reichweite
    R2.Anwenden()
    w2.reichweiteGefragt = {}
    pruefe("5 der Spieler selbst wird abgeblendet",
        R2.InReichweite("player"), true)
    pruefe("5 für den Spieler selbst wurde gemessen",
        #(w2.reichweiteGefragt or {}), 0)
    -- UND DIE GEGENRICHTUNG: ein Token, das auf den Spieler zeigt,
    -- zählt auch als er selbst.
    w2.identitaet = {["party1"] = "player"}
    pruefe("5 ein Zweitname des Spielers wird nicht erkannt",
        R2.InReichweite("party1"), true)
end

-------------------------------------------------
-- 6. Offline, andere Phase, unsichtbar
-------------------------------------------------
do
    local S2, w2 = NeueWelt()
    local R2 = S2.module.reichweite
    R2.Anwenden()

    -- Offline: AUSSER Reichweite, und zwar ohne den Zauber zu fragen.
    w2.identitaetGeheim = nil
    w2.unverbunden = {["party1"] = true}
    -- Die Attrappe führt verbunden global; hier wird sie je Einheit
    -- gebraucht, also direkt umgestellt.
    local altVerbunden = u and nil
    pruefe("6 offline ist nicht ausser Reichweite",
        (function()
            w2.verbunden = false
            local r = R2.InReichweite("party1")
            w2.verbunden = true
            return r
        end)(), false)

    -- Andere Phase: AUSSER Reichweite.
    w2.phase = {["party1"] = 2}
    pruefe("6 eine andere Phase ist nicht ausser Reichweite",
        R2.InReichweite("party1"), false)
    w2.phase = nil
    pruefe("6 nach der Phase kommt die Messung nicht zurück",
        R2.InReichweite("party1"), true)

    -- Nachweislich unsichtbar: AUSSER Reichweite.
    w2.unsichtbar = {["party1"] = true}
    pruefe("6 unsichtbar ist nicht ausser Reichweite",
        R2.InReichweite("party1"), false)
    w2.unsichtbar = nil

    -- UND DER UNLESBARE FALL. Ein Geheimwert ist in der Attrappe die
    -- Zeichenkette "GEHEIM", und "not GEHEIM" ist in Lua falsch -- an
    -- einem geheimen Wert ist der Unterschied zwischen
    -- "sichtbar == false" und "not sichtbar" also NICHT zu sehen (die
    -- Gegenprobe V21 blieb stumm). Sichtbar wird er erst an einem
    -- Aufruf, der WIRFT: W.Ruf gibt dann nil, und "not nil" blendete
    -- ab, wo nichts nachgewiesen ist.
    do
        local S5, w5 = NeueWelt({sichtbarWirft = true})
        local R5 = S5.module.reichweite
        R5.Anwenden()
        pruefe("6 ein werfendes UnitIsVisible blendet ab",
            R5.InReichweite("party2"), false)
        pruefe("6 ein werfendes UnitIsVisible stoppt die Messung",
            R5.InReichweite("party1"), true)
    end

    -- Ein Client ohne UnitPhaseReason fällt auf UnitInPhase zurück.
    local S3, w3 = NeueWelt({ohnePhasenGrund = true, mitInPhase = true,
        phase = {["party1"] = 2}})
    S3.module.reichweite.Anwenden()
    pruefe("6 ohne UnitPhaseReason greift UnitInPhase nicht",
        S3.module.reichweite.InReichweite("party1"), false)
    -- Und ein Client OHNE BEIDE blendet nicht ab.
    local S4 = NeueWelt({ohnePhasenGrund = true, phase = {["party1"] = 2}})
    S4.module.reichweite.Anwenden()
    pruefe("6 ohne jede Phasenauskunft wird abgeblendet",
        S4.module.reichweite.InReichweite("party1"), true)
end

-------------------------------------------------
-- 7. Geheimwerte
--
-- Der Riegel steht, obwohl KEINE der Funktionen in der Doku eine
-- Marke trägt (ausser UnitPhaseReason) -- der Vorgänger hat gemessen, dass
-- UnitIsUnit auf Midnight geheim wurde, ohne dass es irgendwo stand.
-- Ohne diese Welten wären die Riegel toter Code.
-------------------------------------------------
do
    welt.inReichweite["party2"] = {[HEIL_NAME] = false}
    R.Anwenden()
    pruefe("7 Vorbedingung: party2 ist ausser Reichweite",
        R.InReichweite("party2"), false)

    -- a) Der Rückgabewert von IsSpellInRange ist geheim.
    welt.reichweiteGeheim = true
    welt.gefragt = {}
    local vorher = welt.geheimfragen or 0
    wahr("7a ein geheimer Rückgabewert wirft",
        laeuft("7a InReichweite", R.InReichweite, "party2"))
    pruefe("7a ein geheimer Wert blendet ab -- im Zweifel NICHT abblenden",
        R.InReichweite("party2"), nil)
    wahr("7a W.Lesbar wurde nicht gefragt",
        (welt.geheimfragen or 0) > vorher)
    wahr("7a nicht der Rückgabewert ging durch W.Lesbar",
        (welt.gefragt or {})["GEHEIM"] ~= nil)
    welt.reichweiteGeheim = nil
    pruefe("7a nach dem Geheimwert kommt die Messung nicht zurück",
        R.InReichweite("party2"), false)

    -- b) Die ganze Einheitenidentitaet ist geheim: jede Abfrage der
    -- Kaskade gibt "GEHEIM". Es darf nicht werfen, und es darf nicht
    -- abblenden.
    local S2, w2 = NeueWelt({identitaetGeheim = true})
    local R2 = S2.module.reichweite
    wahr("7b eine geheime Identität wirft beim Suchen",
        laeuft("7b Anwenden", R2.Anwenden))
    pruefe("7b aus einer geheimen Marke wird eine Klasse", R2.Klasse(), nil)
    wahr("7b der Grund sagt nicht, dass die Klasse unlesbar ist",
        tostring(R2.Grund("freund")):find("Klasse", 1, true) ~= nil)
    wahr("7b eine geheime Identität wirft beim Messen",
        laeuft("7b InReichweite", R2.InReichweite, "party1"))
    pruefe("7b eine geheime Identität blendet ab",
        R2.InReichweite("party1"), nil)
    -- UND DIE GEGENRICHTUNG: dieselbe Welt ohne Geheimhaltung findet
    -- den Zauber. Ohne sie wäre die Zeile oben auch grün, wenn die
    -- Welt aus einem anderen Grund nichts faende.
    w2.identitaetGeheim = nil
    pruefe("7b ohne Geheimhaltung wird der Zauber nicht gefunden",
        R2.ZauberSuchen(), HEIL)

    -- c) EINE GEHEIME EINHEIT WIRD TROTZDEM GEMESSEN (0.29.0).
    --
    -- Diese Behauptung stand hier vorher umgekehrt -- und hielt damit
    -- den Fehler fest, den der Nutzer gemeldet hat: der Zielrahmen
    -- eines Gruppenmitglieds (party1target) blendete NIE ab.
    -- Zusammengesetzte Token sind immer geheim, die Tore können die
    -- Beziehung also nicht einordnen -- aber IsSpellInRange darf einen
    -- geheimen Token bekommen (SecretArguments = "AllowedWhenTainted"),
    -- und sein Rückgabewert ist lesbar.
    local S3, w3 = NeueWelt({identitaetGeheim = {["party2"] = true}})
    local R3 = S3.module.reichweite
    R3.Anwenden()
    pruefe("7c eine geheime Einheit wird nicht gemessen",
        R3.InReichweite("party2"), false)
    pruefe("7c eine lesbare Einheit wird nicht mehr gemessen",
        R3.InReichweite("party3"), false)

    -- UND DER FEINDLICHE ZAUBER, wenn der freundliche nichts sagt. Das
    -- ist der häufige Fall am Zielrahmen eines Mitglieds: dort steht
    -- meist ein Gegner, auf dem kein Heilzauber misst.
    local S4, w4 = NeueWelt({
        identitaetGeheim = {["party2"] = true},
        inReichweite = {["party2"] = {[SCHADEN_NAME] = false}},
    })
    local R4 = S4.module.reichweite
    R4.Anwenden()
    pruefe("7c der feindliche Zauber trägt nicht",
        R4.InReichweite("party2"), false)

    -- UND SAGT KEINER ETWAS, bleibt es bei "keine Aussage". Ohne diese
    -- Zeile wäre der neue Zweig auch grün, wenn er irgendetwas
    -- erfaende.
    local S5 = NeueWelt({
        identitaetGeheim = {["party2"] = true},
        inReichweite = {["party1"] = {[HEIL_NAME] = true}},
    })
    S5.module.reichweite.Anwenden()
    pruefe("7c ohne Antwort wird trotzdem abgeblendet",
        S5.module.reichweite.InReichweite("party2"), nil)
end

-------------------------------------------------
-- 8. Der Name, der noch nicht geladen ist
--
-- Direkt nach dem Anmelden gibt C_Spell.GetSpellName WIRKLICH NICHTS
-- (MayReturnNothing, "Returns nil if spell is not found"). Der Vorgänger
-- umgeht das mit ContinueOnSpellLoad; Sana holt es im TAKT nach, und
-- zwar BEGRENZT -- eine Suche, die ewig je Takt läuft, wäre der
-- Fehler, gegen den der Takt gebaut ist.
-------------------------------------------------
do
    -- Zwei Abfragen gehen leer aus. Die erste Suche findet also
    -- nichts, der Takt holt nach.
    local S2, w2 = NeueWelt({namenSpaeter = 8})
    local R2 = S2.module.reichweite
    R2.Anwenden()
    pruefe("8 der Name ist schon da", R2.Namen()["freund"], nil)
    wahr("8 der Grund sagt nicht, dass der Name fehlt",
        tostring(R2.Grund("freund")):find("Name", 1, true) ~= nil)
    -- DER TAKT MUSS LAUFEN, obwohl noch NICHTS gefunden ist -- sonst
    -- holte niemand nach.
    local takt = R2.taktRahmen
    wahr("8 der Takt läuft nicht, obwohl ein Name fehlt",
        takt._skripte and takt._skripte.OnUpdate ~= nil)
    for _ = 1, 6 do
        if takt._skripte.OnUpdate then takt._skripte.OnUpdate(takt, 0.3) end
    end
    pruefe("8 der Takt hat den Namen nicht nachgeholt",
        R2.Namen()["freund"], HEIL_NAME)

    -- UND DIE GRENZE: ein Name, der nie kommt, hält den Takt nicht
    -- ewig. 25 Takte sind fünf Sekunden.
    local S3, w3 = NeueWelt({ohneSpellName = true})
    local R3 = S3.module.reichweite
    R3.Anwenden()
    local t3 = R3.taktRahmen
    wahr("8 der Takt läuft nicht an", t3._skripte.OnUpdate ~= nil)
    for _ = 1, 40 do
        if t3._skripte.OnUpdate then t3._skripte.OnUpdate(t3, 0.3) end
    end
    pruefe("8 der Takt läuft ewig weiter", t3._skripte.OnUpdate, nil)
    pruefe("8 ohne Namen gibt es doch eine Messung",
        R3.InReichweite("party2"), nil)
end

-------------------------------------------------
-- 9. Die eigene Zauberwahl
-------------------------------------------------
do
    local EIGEN, EIGEN_NAME = 2060, "Großes Heilen"
    local S2, w2 = NeueWelt({
        zauberBekannt = {[HEIL] = true, [SCHADEN] = true, [EIGEN] = true},
        zauberName = {[HEIL] = HEIL_NAME, [SCHADEN] = SCHADEN_NAME,
                      [EIGEN] = EIGEN_NAME},
        inReichweite = {
            ["party1"] = {[HEIL_NAME] = true, [EIGEN_NAME] = false},
        },
    })
    local R2 = S2.module.reichweite
    R2.Anwenden()
    pruefe("9 Vorbedingung: die Vorgabe gilt", R2.Namen()["freund"], HEIL_NAME)
    pruefe("9 Vorbedingung: in Reichweite", R2.InReichweite("party1"), true)
    pruefe("9 ohne Wahl gibt M.Wahl nicht nil", R2.Wahl("freund"), nil)

    -- SETZEN -- und die Messung wechselt den Zauber.
    pruefe("9 die Wahl wird nicht gespeichert",
        R2.WahlSetzen("freund", EIGEN), EIGEN)
    pruefe("9 die Wahl greift nicht", R2.Namen()["freund"], EIGEN_NAME)
    pruefe("9 der eigene Zauber wird nicht gemessen",
        R2.InReichweite("party1"), false)
    wahr("9 der Grund sagt nicht, dass selbst gewählt wurde",
        tostring(R2.Grund("freund")):find("gewählt", 1, true) ~= nil)

    -- JE KLASSE abgelegt: in der Datenbank steht die Klasse.
    local t = S2.kern.speicher.Teil("reichweite")
    wahr("9 der Abschnitt liegt nicht je Klasse",
        type(t["zauber"]) == "table" and type(t["zauber"]["PRIEST"]) == "table")
    pruefe("9 die Kennung steht nicht in der Datenbank",
        t["zauber"]["PRIEST"]["freund"], EIGEN)

    -- ZURUECK AUF VORGABE: 0 LOESCHT den Schlüssel, es bleibt keine
    -- zweite Schreibweise für dasselbe stehen.
    pruefe("9 die Null setzt nicht zurück", R2.WahlSetzen("freund", 0), nil)
    pruefe("9 die Null bleibt in der Datenbank stehen",
        t["zauber"]["PRIEST"]["freund"], nil)
    pruefe("9 nach dem Zurücksetzen gilt die Vorgabe nicht",
        R2.Namen()["freund"], HEIL_NAME)

    -- KEIN STILLER RUECKFALL: ein selbst gewaehlter Zauber, den der
    -- Charakter nicht kennt, lässt die Art LEER -- und wechselt nicht
    -- heimlich auf die Vorgabe. Eine Messung, die nicht die bestellte
    -- ist, wäre schlimmer als keine.
    R2.WahlSetzen("freund", 99999)
    pruefe("9 ein unbekannter eigener Zauber fällt auf die Vorgabe zurück",
        R2.Namen()["freund"], nil)
    wahr("9 der Grund nennt die unbekannte Kennung nicht",
        tostring(R2.Grund("freund")):find("99999", 1, true) ~= nil)
    R2.WahlSetzen("freund", nil)
    pruefe("9 nil setzt nicht zurück", R2.Namen()["freund"], HEIL_NAME)

    -- Eine erfundene Art wird abgewiesen.
    pruefe("9 eine erfundene Art lässt sich setzen",
        R2.WahlSetzen("unsinn", HEIL), nil)
end

-------------------------------------------------
-- 10. Das Zauberbuch für die Bedienliste
-------------------------------------------------
do
    local S2, w2 = NeueWelt({
        zauberName = {[HEIL] = HEIL_NAME, [SCHADEN] = SCHADEN_NAME,
                      [111] = "Passiv", [222] = "Fremd", [333] = HEIL_NAME},
        -- DIE BUCHREIHENFOLGE IST UMGEKEHRT ZUR ALPHABETISCHEN:
        -- "Schattenwort" steht vor "Blitzheilung". Sonst wäre die
        -- Liste auch ohne table.sort schon richtig sortiert, und die
        -- Gegenprobe darauf blieb stumm (V38).
        zauberbuch = {
            {name = "Schatten", eintraege = {
                {kennung = SCHADEN, name = SCHADEN_NAME, symbol = 9},
            }},
            {name = "Allgemein", eintraege = {
                {kennung = HEIL, name = HEIL_NAME, symbol = 7},
                {kennung = 111, name = "Passiv", passiv = true},
                -- DERSELBE NAME nochmal (ein zweiter Rang): darf nur
                -- EINMAL in der Liste stehen.
                {kennung = 333, name = HEIL_NAME},
            }},
            {name = "Fremd", offSpecID = 262, eintraege = {
                {kennung = 222, name = "Fremd"},
            }},
        },
    })
    local R2 = S2.module.reichweite
    local liste = R2.Zauberliste()
    local nachName = {}
    for _, e in ipairs(liste) do nachName[e.text] = e end

    pruefe("10 der Heilzauber fehlt in der Liste",
        nachName[HEIL_NAME] and nachName[HEIL_NAME].wert, HEIL)
    pruefe("10 das Symbol fehlt",
        nachName[HEIL_NAME] and nachName[HEIL_NAME].symbol, 7)
    wahr("10 der Schadenszauber fehlt", nachName[SCHADEN_NAME] ~= nil)
    pruefe("10 ein PASSIVER Zauber steht in der Liste",
        nachName["Passiv"], nil)
    pruefe("10 ein Zauber einer FREMDEN Spezialisierung steht in der Liste",
        nachName["Fremd"], nil)
    pruefe("10 die Liste ist nicht je Name eindeutig", #liste, 2)
    -- SORTIERT: sonst steht die Liste im Spiel in Buchreihenfolge und
    -- ist bei achtzig Zaubern nicht zu bedienen.
    -- Gemessen am ERGEBNIS und nicht an der Zugehoerigkeit: das Buch
    -- oben liefert sie in umgekehrter Folge.
    pruefe("10 die Liste ist nicht sortiert", liste[1].text, HEIL_NAME)
    wahr("10 die Liste ist nicht sortiert", liste[1].text < liste[2].text)

    -- Ohne Zauberbuch eine LEERE Liste, kein Wurf.
    local S3 = NeueWelt({ohneSpellBook = true})
    local l3 = nil
    wahr("10 ohne C_SpellBook wirft die Liste",
        laeuft("10 Zauberliste", function()
            l3 = S3.module.reichweite.Zauberliste()
        end))
    pruefe("10 ohne C_SpellBook ist die Liste nicht leer", #(l3 or {1}), 0)
end

-------------------------------------------------
-- 11. Deckkraft, Takt und Regler
-------------------------------------------------
welt.inReichweite["party2"] = {[HEIL_NAME] = false}
welt.inReichweite["party3"] = {[HEIL_NAME] = false}
R.Anwenden()
do
    local drin = KnopfZu("party1")
    local draussen = KnopfZu("party2")
    wahr("11 kein Knopf für party1", drin ~= nil)
    wahr("11 kein Knopf für party2", draussen ~= nil)

    if drin and draussen then
        pruefe("11 ein Knopf IN Reichweite ist abgeblendet", Wunsch(drin), nil)
        -- DER WUNSCH IST DIE ZAHL. Kern/Deckkraft nimmt das Minimum
        -- aller ZAHLwuensche -- ein true wäre ein Eintrag, den
        -- Stellen() ueberspringt, und der Knopf bliebe auf 1.
        pruefe("11 der Wunsch außerhalb ist nicht der Alphawert",
            Wunsch(draussen), 0.45)
        -- WAS DIESER LAUF BEHAUPTET, IST DER WUNSCH; wie daraus
        -- Sichtbarkeit wird, misst deckkraft_dry. Eine
        -- Ende-zu-Ende-Zeile bleibt trotzdem, sonst wäre "es wird
        -- wirklich durchscheinend" von keinem Lauf gedeckt.
        --
        -- 0.29.0 stand hier eine Verzweigung auf die Abblendart: bei
        -- "schleier" blieb der Knopf auf 1 und eine schwarze Fläche
        -- darüber trug 1 - ziel. Mit 0.30.0 gibt es nur noch einen
        -- Weg -- und eine Verzweigung, deren einer Zweig nie betreten
        -- wird, ist stummer Riegel (Regel 13).
        pruefe("11 der Knopf außerhalb steht nicht auf dem Alphawert",
            draussen._alpha, 0.45)
        pruefe("11 der Knopf innerhalb steht nicht auf 1", drin._alpha, 1)
        pruefe("11 der Knopf außerhalb hat noch einen Schleier",
            draussen.schleier, nil)
    end

    -- Rueckname, wenn die Einheit naeher kommt.
    welt.inReichweite["party2"] = {[HEIL_NAME] = true}
    R.Alle()
    pruefe("11 der Wunsch geht nicht zurück", Wunsch(draussen), nil)
    -- UND NIL NIMMT IHN AUCH ZURUECK -- die Zeile, die "not drin"
    -- statt "drin == false" findet.
    welt.inReichweite["party2"] = {[HEIL_NAME] = false}
    R.Alle()
    pruefe("11 nochmal ausser Reichweite", Wunsch(draussen), 0.45)
    welt.inReichweite["party2"] = nil
    R.Alle()
    pruefe("11 ein unpruefbarer Knopf bleibt abgeblendet -- nil ist kein false",
        Wunsch(draussen), nil)
    welt.inReichweite["party2"] = {[HEIL_NAME] = false}
    R.Alle()

    -- Der Regler.
    pruefe("11 der Wunsch folgt dem Regler nicht", R.AlphaStellen(0.7), 0.7)
    pruefe("11 der Knopf folgt dem Regler nicht", Wunsch(draussen), 0.7)
    pruefe("11 der Regler rastet nicht", R.AlphaStellen(0.42), 0.4)
    pruefe("11 unter MIN wird nicht geklemmt", R.AlphaStellen(-5), R.MIN)
    pruefe("11 über MAX wird nicht geklemmt", R.AlphaStellen(99), R.MAX)
    pruefe("11 MAX ist nicht 1", R.MAX, 1)
    wahr("11 MIN ist 0 -- ein unsichtbarer Knopf wird nicht angeklickt",
        R.MIN > 0)
    pruefe("11 eine Zeichenkette stellt den Regler",
        R.AlphaStellen("viel"), R.MAX)

    -- Eine verdorbene Datenbank: der Riegel in M.Alpha.
    do
        local t = Sp.Teil("reichweite")
        for _, schlecht in ipairs({5, -1, "viel", "GEHEIM"}) do
            t["alpha"] = schlecht
            pruefe("11 ein Alphawert \"" .. tostring(schlecht)
                .. "\" aus der Datenbank wird genommen", R.Alpha(), 0.45)
        end
        t["alpha"] = 0
        pruefe("11 die 0 aus der Datenbank wird nicht genommen", R.Alpha(), 0)
        t["alpha"] = 0.45
    end
    R.Alle()

    -- Der Takt: abnehmen, nicht ueberspringen.
    local takt = R.taktRahmen
    wahr("11 der Takt läuft nicht", takt._skripte.OnUpdate ~= nil)
    welt.inReichweite["party2"] = {[HEIL_NAME] = true}
    takt._skripte.OnUpdate(takt, 0.05)
    pruefe("11 der Takt arbeitet bei jedem Bild", Wunsch(KnopfZu("party2")), 0.45)
    takt._skripte.OnUpdate(takt, 0.3)
    pruefe("11 der Takt arbeitet gar nicht", Wunsch(KnopfZu("party2")), nil)
    welt.inReichweite["party2"] = {[HEIL_NAME] = false}
    takt._skripte.OnUpdate(takt, 0.3)
    pruefe("11 der Takt frischt nicht nach", Wunsch(KnopfZu("party2")), 0.45)

    pruefe("11 Umschalten(false) gibt nicht aus", R.Umschalten(false), false)
    pruefe("11 das Taktskript bleibt hängen", takt._skripte.OnUpdate, nil)
    pruefe("11 der Wunsch bleibt nach dem Abschalten stehen",
        Wunsch(KnopfZu("party2")), nil)
    R.Alle()
    pruefe("11 abgeschaltet wird trotzdem abgeblendet",
        Wunsch(KnopfZu("party2")), nil)
    pruefe("11 Umschalten(true) gibt nicht an", R.Umschalten(true), true)
    pruefe("11 nach dem Anschalten wird nicht wieder abgeblendet",
        Wunsch(KnopfZu("party2")), 0.45)
    pruefe("11 Umschalten() kippt nicht", R.Umschalten(), false)
    pruefe("11 Umschalten() kippt nicht zurück", R.Umschalten(), true)

    -- Der dritte Modulhaken: ein Knopf, dem der Charakter GENOMMEN
    -- wird, behält sonst den Wunsch des vorigen.
    local k3 = KnopfZu("party3")
    if k3 then
        pruefe("11 Vorbedingung: party3 ist abgeblendet", Wunsch(k3), 0.45)
        laeuft("11 Charakter nehmen", K.Charakter, k3, nil)
        pruefe("11 der Wunsch bleibt stehen, wenn der Charakter geht",
            Wunsch(k3), nil)
        laeuft("11 Charakter zurückgeben", K.Charakter, k3, "party3")
        pruefe("11 nach der Rückgabe wird nicht wieder abgeblendet",
            Wunsch(k3), 0.45)
    end
end

-------------------------------------------------
-- 12. Der Bericht
--
-- DIE EINZIGE STELLE, AN DER IM SPIEL ZU SEHEN IST, WARUM NICHTS
-- PASSIERT. 0.25.0 hat genau daran gelitten: er nannte einen Grund,
-- aber nicht, WELCHER Name je Art gemessen wird.
-------------------------------------------------
do
    R.Anwenden()
    local ok, zeilen = pcall(R.Bericht)
    wahr("12 der Bericht wirft", ok)
    if ok then
        local text = table.concat(zeilen, "\n")
        wahr("12 der Bericht nennt die Anzeige nicht",
            text:find("Anzeige", 1, true) ~= nil)
        wahr("12 der Bericht nennt die Klasse nicht",
            text:find("PRIEST", 1, true) ~= nil)
        -- JEDE DER VIER ARTEN muss mit ihrem Namen dastehen, auch die
        -- leeren -- "Tot: nichts hinterlegt" ist die Antwort auf
        -- "warum blendet bei einem Toten nichts ab".
        for _, art in ipairs(R.ARTEN) do
            wahr("12 der Bericht nennt die Art " .. art .. " nicht",
                text:find(R.ARTNAME[art], 1, true) ~= nil)
        end
        wahr("12 der Bericht nennt den GEMESSENEN Namen nicht",
            text:find(HEIL_NAME, 1, true) ~= nil)
        wahr("12 der Bericht nennt den Takt nicht",
            text:find("Takt", 1, true) ~= nil)
        wahr("12 der Bericht nennt die Zahl der waehlbaren Zauber nicht",
            text:find("Zauberbuch", 1, true) ~= nil)
        local n = tonumber(text:match("davon abgeblendet (%d+)"))
        wahr("12 der Bericht nennt die Zahl der abgeblendeten Knöpfe nicht",
            n ~= nil)
        wahr("12 der Bericht zählt keinen abgeblendeten Knopf", (n or 0) >= 2)
        if LAUT then for _, z in ipairs(zeilen) do print("   | " .. z) end end
    end

    R.Umschalten(false)
    local ok2, zeilen2 = pcall(R.Bericht)
    wahr("12 der Bericht wirft im abgeschalteten Zustand", ok2)
    if ok2 then
        local text2 = table.concat(zeilen2, "\n")
        wahr("12 der Bericht sagt nicht \"aus\"",
            text2:find("Anzeige: aus", 1, true) ~= nil)
        pruefe("12 der Bericht zählt abgeblendete Knöpfe, obwohl aus",
            tonumber(text2:match("davon abgeblendet (%d+)")), 0)
        wahr("12 der Bericht sagt nicht, dass der Takt steht",
            text2:find("steht", 1, true) ~= nil)
    end
    R.Umschalten(true)
end

-------------------------------------------------
-- 13. Die Seite
-------------------------------------------------
do
    local F = S.oberflaeche and S.oberflaeche.fenster
    local MS = S.oberflaeche and S.oberflaeche.modulseiten
    wahr("13 Oberfläche nicht geladen", F ~= nil and MS ~= nil)
    if F and MS then
        local drin = false
        -- Seit 0.119.0 eine Lasche der Seite "Allgemein".
        for _, l in ipairs(MS.LASCHEN or {}) do
            if l.schluessel == "reichweite" and l.seite == "allgemein" then drin = true end
        end
        wahr("13 die Lasche steht nicht in MS.LASCHEN", drin)
        wahr("13 die Seite ist nicht angemeldet",
            F.seiten and F.Teil("reichweite") ~= nil)
        laeuft("13 die Seite öffnen", F.Oeffnen, "reichweite")
        pruefe("13 die Seite ist nicht offen", F.IstOffen("reichweite"), true)
        laeuft("13 die Seite neu stellen", MS.Auffrischen, "reichweite")

        local inhalt = F.Teil("reichweite").inhalt

        local function Sammeln(fach, treffer)
            for _, b in ipairs(fach._sanaBausteine or {}) do
                treffer[#treffer + 1] = b
                for _, f in ipairs(b._sanaFaecher or {}) do
                    Sammeln(f, treffer)
                end
            end
            return treffer
        end
        local alle = Sammeln(inhalt, {})

        local function Suchen(text)
            for _, b in ipairs(alle) do
                local h = b.haken or b.knopf
                local function passt(x)
                    return type(x) == "string" and x:find(text, 1, true) ~= nil
                end
                if h and (passt(h._text)
                    or (h.sanaText and passt(h.sanaText._text))
                    or (h.Text and passt(h.Text._text))
                    or (h.text and passt(h.text._text))) then
                    return b
                end
            end
            return nil
        end

        local function Zeigt(b)
            if b.haken then return b.haken._gehakt and true or false end
            local k = b.knopf
            local t = k and k._text
            if type(t) ~= "string" and k and k.sanaText then t = k.sanaText._text end
            if type(t) ~= "string" then return nil end
            return t:find("[x]", 1, true) ~= nil
        end

        local function Klicken(b, wert)
            if b.haken then
                b.haken._gehakt = wert and true or false
                b.haken._skripte.OnClick(b.haken)
                return true
            end
            local k = b.knopf
            if not (k and k._skripte and k._skripte.OnClick) then return false end
            if Zeigt(b) ~= (wert and true or false) then k._skripte.OnClick(k) end
            return true
        end

        local hk = Suchen("abblenden")
        wahr("13 der Haken ist auf der Seite nicht zu finden", hk ~= nil)
        if hk then
            R.Umschalten(true)
            MS.Auffrischen("reichweite")
            pruefe("13 der Haken zeigt \"an\" nicht", Zeigt(hk), true)
            R.Umschalten(false)
            MS.Auffrischen("reichweite")
            pruefe("13 der Haken zeigt \"aus\" nicht", Zeigt(hk), false)
            wahr("13 der Haken ist nicht zu klicken", Klicken(hk, true))
            pruefe("13 ein Klick schaltet nicht an", R.An(), true)
            wahr("13 der Haken ist nicht zu klicken", Klicken(hk, false))
            pruefe("13 ein Klick schaltet nicht aus", R.An(), false)
            R.Umschalten(true)
        end

        -- VIER LISTEN, eine je Art. Die feste Zahl steht mit Absicht
        -- hier: es waren null, und das war der Hauptfehler von 0.25.0.
        local listen = {}
        for _, b in ipairs(Sammeln(inhalt, {})) do
            if b.liste or b.auswahl or b.menu then listen[#listen + 1] = b end
        end
        pruefe("13 Zahl der Zauberlisten auf der Seite", #listen, 4)

        -- UND EINE WIRD BEDIENT. Unter KARG=1 ist eine Liste ein Knopf,
        -- der weiterschaltet -- dort gibt es kein Klicken(wert), und
        -- die Messung entfaellt (so macht es designer_dry auch).
        local freundliste = nil
        for _, b in ipairs(listen) do
            local l = b.liste
            if l and type(l.Angebot) == "function" then
                for _, e in ipairs(l:Angebot()) do
                    if e.wert == HEIL then freundliste = freundliste or l end
                end
            end
        end
        if KARG then
            print("   | karg: die Zauberlisten sind Knoepfe, kein Klicken(wert)")
        elseif not freundliste then
            melde("13 keine Zauberliste mit dem Heilzauber -- Wahl ungeprueft")
        else
            -- Die Liste MUSS "Vorgabe" (0) anbieten und den Heilzauber.
            local angeboten = {}
            for _, e in ipairs(freundliste:Angebot()) do
                angeboten[e.wert] = e.text
            end
            wahr("13 die Liste bietet keine Vorgabe an", angeboten[0] ~= nil)
            wahr("13 die Liste bietet den Heilzauber nicht an",
                angeboten[HEIL] ~= nil)

            -- EIN KLICK SCHREIBT -- bis in die Einstellung.
            R.WahlSetzen("freund", nil)
            MS.Auffrischen("reichweite")
            laeuft("13 die Liste anklicken", freundliste.Klicken,
                freundliste, HEIL)
            pruefe("13 ein Klick schreibt die Wahl nicht",
                R.Wahl("freund"), HEIL)

            -- UND SIE ZEIGT, WAS GILT. Ohne diese Richtung wäre die
            -- Seite auch grün, wenn sie immer die Vorgabe anzeigte.
            --
            -- Gelesen wird _text und nicht ein Jetzt(): der Knopf
            -- bekommt seinen Text über SetDefaultText und Update
            -- (Fenster.lua, Zeigen) -- SetDefaultText ist NICHT der
            -- Anzeigetext, erst Update macht ihn dazu.
            MS.Auffrischen("reichweite")
            local zeigt = freundliste._text
            wahr("13 die Liste zeigt die eigene Wahl nicht -> "
                .. tostring(zeigt),
                type(zeigt) == "string"
                and zeigt:find(HEIL_NAME, 1, true) ~= nil)

            laeuft("13 zurück auf Vorgabe", freundliste.Klicken,
                freundliste, 0)
            pruefe("13 die Null setzt nicht zurück", R.Wahl("freund"), nil)
            MS.Auffrischen("reichweite")
            local zeigt2 = freundliste._text
            wahr("13 die Liste zeigt die Vorgabe nicht -> " .. tostring(zeigt2),
                type(zeigt2) == "string"
                and zeigt2:find("Vorgabe", 1, true) ~= nil)
        end

        -- Der Regler.
        local rg = nil
        for _, b in ipairs(Sammeln(inhalt, {})) do
            if b.regler then rg = rg or b end
        end
        wahr("13 der Regler ist nicht zu finden", rg ~= nil)
        if rg and rg.regler and type(rg.regler.SetValue) == "function" then
            -- SetValue und nicht ein OnValueChanged-SKRIPT: Blizzards
            -- Regler ist ein CallbackRegistry-Rahmen und trägt keine
            -- Skripte. Genau daran lief der Test von 0.25.0 stumm
            -- vorbei, und zwei Gegenproben blieben deshalb stumm.
            rg.regler:SetValue(0.6)
            pruefe("13 der Regler schreibt den Alphawert nicht", R.Alpha(), 0.6)
            R.AlphaStellen(0.3)
            MS.Auffrischen("reichweite")
            local zeigt = rg.regler._wert or rg.regler:GetValue()
            wahr("13 der Regler zeigt den Alphawert nicht -> " .. tostring(zeigt),
                type(zeigt) == "number" and math.abs(zeigt - 0.3) < 1e-6)
            R.AlphaStellen(0.45)
        else
            melde("13 der Regler ist nicht zu stellen -- SetValue fehlt")
        end
    end
end

-------------------------------------------------
-- 14. SPELLS_CHANGED sucht neu (0.168.10, Revision 7.1)
--
-- Die Anmeldung ließ sich streichen, ohne dass ein Lauf es merkte:
-- wer seinen Heilzauber erst nach dem Anmelden lernt, hätte bis zum
-- nächsten Ladebildschirm keine Reichweitenanzeige.
-------------------------------------------------
do
    local S14, w14 = NeueWelt({zauberBekannt = {}, zauberImBuch = {}})
    local R14 = S14.module.reichweite
    local function Kennt()
        return tostring(R14.Grund("freund")):find("bekannt", 1, true) == nil
    end
    pruefe("14 ohne Zauber ist schon einer gewählt", Kennt(), false)
    w14.zauberBekannt[HEIL] = true
    pruefe("14 der Grund rechnet selbst neu -- der Fall prüft nichts", Kennt(), false)
    for _, f in ipairs(w14.rahmen or {}) do
        if f._ereignisse and f._ereignisse["SPELLS_CHANGED"] and f._skripte
            and f._skripte.OnEvent then
            pcall(f._skripte.OnEvent, f, "SPELLS_CHANGED")
        end
    end
    S14.kern.kampf.Nachholen()
    pruefe("14 nach SPELLS_CHANGED ist der gelernte Zauber nicht gewählt",
        Kennt(), true)
end

print("---- reichweite_dry: " .. (fehler == 0 and "alles gut"
    or (fehler .. " Fehler")))
os.exit(fehler > 0 and 1 or 0)
