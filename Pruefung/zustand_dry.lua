--[[
Trockenlauf 0.18.0: die neun Zustandsquellen aus Module/Zustand.lua.

Geprüft wird der Weg, den das Spiel nimmt -- vom Ereignis bis zur
Region auf dem Knopf:

  1. Jede der neun ist angemeldet: in I.QUELLEN, im Register, mit
     Beispielwert, und in V.FELDER (sonst weist V.Setzen sie ab).
  2. Jede Quelle meldet ihre Ereignisse an, und zwar nur, solange sie
     benutzt wird.
  3. Jedes Ereignis kommt an einem Knopf an.
  4. ZWEI QUELLEN AUF EINEM EREIGNIS: UNIT_FLAGS tragen "status" UND
     "kampf", GROUP_ROSTER_UPDATE drei Quellen. Beide müssen ankommen.
  5. Ein Ereignis OHNE Charaktertoken frischt JEDEN Knopf auf.
  6. Die beiden Quellen, die geheim sein können (rolle, anführer),
     laufen über einen Weg, der KEINEN Vergleich auf dem Wert macht.
  7. Der Markerindex wird DURCHGEREICHT und nie angesehen.
  8. zielzahl rechnet EINMAL je Ereignis, nicht je Knopf.
  9. Die Arten: eine unsinnige Kombination ist nicht waehlbar.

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
local function laeuft(t, fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then melde(t .. " wirft: " .. tostring(err)) end
    return ok
end

-- Die Datei steht noch in keiner TOC -- Stube.Ladeliste hängt sie an
-- ihrem Platz ein und lädt sie nicht doppelt, wenn der Eintrag von
-- Hand dazugekommen ist.
local NEU = "Module/Zustand.lua"
local DAVOR = "Module/Ressourcenbalken.lua"
local DATEIEN, WOHER = Stube.Ladeliste(WURZEL, TOC, NEU, DAVOR)
if LAUT then print("   | " .. NEU .. ": " .. WOHER) end

local welt = {
    print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
    name = "Nolaf", klasse = "PRIEST", kraftTyp = 0, kraftToken = "MANA",
    zeiger = {0, 0}, keineVorlagen = KARG,
    -- Die Lage, die die neun Quellen lesen.
    verbunden = true, tot = false, geist = false,
    rolle = "HEALER", anfuehrer = true, bereit = "ready",
    stufe = 80, einstufung = "elite",
    marker = {["player"] = 3},
    guid = {["playertarget"] = "G-OPFER", ["party1target"] = "G-OPFER",
            ["party2target"] = "G-ANDERER"},
}

local S, u = Stube.Laden(WURZEL, DATEIEN, welt)

local function Feuern(ereignis, ...)
    local n = 0
    for _, f in ipairs(welt.rahmen or {}) do
        if f._ereignisse and f._ereignisse[ereignis] and f._skripte
            and f._skripte.OnEvent then
            local ok, err = pcall(f._skripte.OnEvent, f, ereignis, ...)
            if not ok then melde(ereignis .. " wirft: " .. tostring(err)) end
            n = n + 1
        end
    end
    return n
end

Feuern("PLAYER_LOGIN")
Feuern("PLAYER_ENTERING_WORLD")

local I = S.rahmen.indikator
local V = S.kern.vorlage
local K = S.rahmen.knopf
local Z = S.module.zustand
local MI = S.module.indikatoren

wahr("0 Module/Zustand.lua nicht geladen", type(Z) == "table")
if type(Z) ~= "table" then
    print("---- zustand_dry: " .. fehler .. " Fehler")
    os.exit(1)
end

-- DER NAME IST GESCHICHTE: seit 0.75.0 sind es zehn ("erholt"). Die
-- Liste heißt weiter NEUN, weil dreissig Stellen sie so nennen und
-- ein Umbenennen nichts prüfte.
local NEUN = {"status", "rolle", "anfuehrer", "kampf", "bereit",
              "marker", "stufe", "einstufung", "zielzahl", "erholt"}

-------------------------------------------------
-- 1. Angemeldet, und zwar in ALLEN Tabellen
--
-- "Angemeldet wird in DREI Tabellen zugleich" (Rahmen/Indikator.lua):
-- I.QUELLEN, die Pruefmenge und das Register. Dazu V.FELDER -- fehlt
-- die Quelle dort, weist V.Setzen sie ab und der Designer kann sie
-- nicht speichern. Genau dieser Fehler ist beim Zusammenführen von
-- 0.6.0 passiert.
-------------------------------------------------
local inListe = {}
for _, q in ipairs(I.QUELLEN) do inListe[q] = true end

local feldwerte = nil
for _, f in ipairs(V.FELDER) do if f.name == "quelle" then feldwerte = f.werte end end
local inFeldern = {}
for _, w in ipairs(feldwerte or {}) do inFeldern[w] = true end

for _, name in ipairs(NEUN) do
    wahr("1 " .. name .. " nicht in I.QUELLEN", inListe[name] == true)
    wahr("1 " .. name .. " nicht im Register", I.quellen[name] ~= nil)
    pruefe("1 " .. name .. ": Beispielwert fehlt",
        type(I.Beispiel(name)), "string")
    wahr("1 " .. name .. " nicht in V.FELDER -- V.Setzen wuerde sie abweisen",
        inFeldern[name] == true)
    -- Und die Quelle muss WIRKLICH speicherbar sein, nicht nur in der
    -- Liste stehen.
    local probe = V.Hinzufuegen("gruppe", {kennung = "probe" .. name,
        art = "text"})
    if probe then
        pruefe("1 " .. name .. " lässt sich nicht setzen",
            V.Setzen("gruppe", probe.kennung, "quelle", name), true)
        V.Entfernen("gruppe", probe.kennung)
    end
end

-- Die Beispielwerte müssen VERSCHIEDEN sein: ein Designer, in dem
-- neun Quellen dasselbe Wort zeigen, sagt nichts über die Breite.
do
    local gesehen = {}
    for _, name in ipairs(NEUN) do
        local b = I.Beispiel(name)
        wahr("1 Beispielwert \"" .. tostring(b) .. "\" kommt zweimal vor",
            gesehen[b] == nil)
        gesehen[b] = name
    end
end

-------------------------------------------------
-- 2. Die Arten: was nicht passt, ist nicht waehlbar
--
-- "status" und "stufe" sind Text, "marker" ist ein Symbol. Eine
-- Kombination, die still nichts tut, ist die schlimmste Art Fehler --
-- sie sieht wie ein kaputter Indikator aus.
-------------------------------------------------
local SOLL_ARTEN = {
    ["status"]     = {text = true, symbol = true, kasten = true, rahmen = true},
    ["rolle"]      = {text = true, symbol = true},
    ["anfuehrer"]  = {symbol = true, kasten = true, rahmen = true},
    ["kampf"]      = {text = true, symbol = true, kasten = true, rahmen = true},
    ["bereit"]     = {text = true, symbol = true},
    ["marker"]     = {symbol = true},
    ["stufe"]      = {text = true},
    ["einstufung"] = {text = true},
    ["zielzahl"]   = {text = true},
    ["erholt"]     = {text = true, symbol = true, kasten = true, rahmen = true},
}
for _, name in ipairs(NEUN) do
    for _, art in ipairs(I.ARTEN) do
        pruefe("2 " .. name .. "/" .. art .. ": I.QuelleTraegt",
            I.QuelleTraegt(name, art), SOLL_ARTEN[name][art] == true)
    end
end
-- Eine Quelle OHNE Angabe trägt jede ALTE Art: die fünf eingebauten
-- melden sich gar nicht an, und "keine Angabe" darf nicht "keine Art"
-- heissen.
--
-- MIT EINER AUSNAHME SEIT 0.20.0: die Arten, die am Knopf ein Modul
-- baut. Dort entsteht ein AuraContainer oder ein Balken, und ein
-- fester Text hat darin nichts anzuzeigen. Ohne diese Zeile boete der
-- Designer für einen Aurenindikator die Quelle "Fester Text" an --
-- und der Indikator zeigte still nichts.
--
-- GEFRAGT WIRD I.NurVorschau UND NICHT EIN ARTNAME. Bis 0.42.0 stand
-- hier "auren" abgeschrieben, in der Prüfung wie im Code; mit der
-- sechsten Art wären es vier Stellen gewesen. Diese Zeile fragt
-- jetzt dasselbe, was Rahmen/Indikator fragt -- nicht, weil es
-- bequemer ist, sondern weil eine Prüfung, die eine zweite Liste
-- pflegt, beim Hinzufügen genauso vergessen wird wie der Code.
for _, art in ipairs(I.ARTEN) do
    pruefe("2 fest/" .. art, I.QuelleTraegt("fest", art),
        not I.NurVorschau(art))
end
-- UND DASS DIESE FRAGE UEBERHAUPT ETWAS AUSSCHLIESST. Ohne die Zeile
-- wäre die Schleife oben auch wahr, wenn I.NurVorschau für alles
-- falsch gäbe.
do
    local nurVorschau = 0
    for _, art in ipairs(I.ARTEN) do
        if I.NurVorschau(art) then nurVorschau = nurVorschau + 1 end
    end
    -- SECHS seit 0.54.0: auren, faehigkeiten, heilvorschau, die zwei
    -- Ressourcenarten (ressourcen, punkte) und der lebensbalken.
    pruefe("2 Zahl der Arten, die am Knopf ein Modul baut",
        nurVorschau, 6)
end
-- GEGENPROBE: die drei Aurenquellen tragen GENAU "auren" und keine
-- der vier alten. Ohne sie wäre die Zeile oben auch wahr, wenn
-- überhaupt niemand "auren" tragen würde.
for _, name in ipairs({"aurenBuffs", "aurenDebuffs", "aurenEntfernbar"}) do
    for _, art in ipairs(I.ARTEN) do
        pruefe("2 " .. name .. "/" .. art, I.QuelleTraegt(name, art),
            art == "auren")
    end
end
pruefe("2 I.QuellenArten für eine nicht angemeldete Quelle",
    I.QuellenArten("fest"), nil)

-------------------------------------------------
-- 3. Indikatoren legen und die Lauscher prüfen
--
-- Ein Lauscher, hinter dem kein Indikator steht, ist reine
-- Rechenzeit -- darum meldet Module/Indikatoren.lua nur an, was
-- gebraucht wird. Erst wird gemessen, dass NICHTS angemeldet ist,
-- dann wird gelegt.
-------------------------------------------------
local EREIGNISSE = {
    ["status"]     = {"UNIT_CONNECTION", "UNIT_FLAGS", "UNIT_HEALTH",
                      "INCOMING_RESURRECT_CHANGED",
                      "INCOMING_SUMMON_CHANGED",
                      "UNIT_OTHER_PARTY_CHANGED", "PLAYER_FLAGS_CHANGED",
                      "UNIT_AURA"},
    ["rolle"]      = {"PLAYER_ROLES_ASSIGNED", "GROUP_ROSTER_UPDATE"},
    ["anfuehrer"]  = {"PARTY_LEADER_CHANGED", "GROUP_ROSTER_UPDATE"},
    ["kampf"]      = {"UNIT_FLAGS", "PLAYER_REGEN_ENABLED",
                      "PLAYER_REGEN_DISABLED"},
    ["bereit"]     = {"READY_CHECK", "READY_CHECK_CONFIRM",
                      "READY_CHECK_FINISHED"},
    ["marker"]     = {"RAID_TARGET_UPDATE"},
    ["stufe"]      = {"UNIT_LEVEL"},
    ["einstufung"] = {"UNIT_CLASSIFICATION_CHANGED"},
    ["zielzahl"]   = {"UNIT_TARGET", "GROUP_ROSTER_UPDATE"},
    ["erholt"]     = {"PLAYER_UPDATE_RESTING"},
}

-- Die Ereignisse, die KEINE andere Quelle schon braucht. UNIT_HEALTH
-- steht fest in Module/Indikatoren.lua (Quelle "leben") und ist in der
-- Gruppenvorlage ohnehin nicht gelegt -- aber UNIT_FLAGS und
-- GROUP_ROSTER_UPDATE teilen sich mehrere Quellen, und ein "vorher
-- nicht angemeldet" liesse sich dafür nicht behaupten.
local function Angemeldet(ereignis)
    for _, f in ipairs(welt.rahmen or {}) do
        if f._ereignisse and f._ereignisse[ereignis] then return true end
    end
    return false
end

for _, name in ipairs(NEUN) do
    for _, ereignis in ipairs(EREIGNISSE[name]) do
        -- NUR die, die kein anderes Stück von Sana schon braucht:
        -- UNIT_TARGET hat Rahmen/Gruppenziel.lua (es sucht das Ziel
        -- eines Mitglieds), UNIT_HEALTH die Quelle "leben",
        -- GROUP_ROSTER_UPDATE die Gruppenliste. Für die liesse sich
        -- "vorher nicht angemeldet" nicht behaupten.
        -- UNIT_LEVEL steht seit 0.152.0 NICHT mehr hier: der
        -- Klickzauber hört darauf (der Rang richtet sich nach der Stufe
        -- des Mitglieds).
        if ereignis == "RAID_TARGET_UPDATE"
            or ereignis == "UNIT_CLASSIFICATION_CHANGED"
            or ereignis == "READY_CHECK" then
            pruefe("3 " .. ereignis .. " ist schon angemeldet, obwohl"
                .. " kein Indikator es braucht", Angemeldet(ereignis), false)
        end
    end
end

-- Je Quelle einen Indikator in die Gruppenvorlage. Die ART ist die
-- erste, die die Quelle trägt -- so ist jede Kombination eine, die
-- etwas zeigt.
local ART_VON = {
    ["status"] = "text", ["rolle"] = "symbol", ["anfuehrer"] = "symbol",
    ["kampf"] = "symbol", ["bereit"] = "symbol", ["marker"] = "symbol",
    ["stufe"] = "text", ["einstufung"] = "text", ["zielzahl"] = "text",
    ["erholt"] = "symbol",
}
local KENNUNG = {}
for _, name in ipairs(NEUN) do
    local neu = V.Hinzufuegen("gruppe", {
        kennung = "z_" .. name, art = ART_VON[name], quelle = name,
        anker = "CENTER", x = 0, y = 0,
        breite = (ART_VON[name] == "symbol") and 16 or 0,
        hoehe = (ART_VON[name] == "symbol") and 16 or 12,
        farbe = {1, 1, 1, 1}, an = true,
    })
    wahr("3 " .. name .. ": Indikator nicht angelegt", type(neu) == "table")
    if type(neu) == "table" then
        KENNUNG[name] = neu.kennung
        pruefe("3 " .. name .. ": Quelle auf fest zurueckgefallen",
            neu.quelle, name)
    end
end

-- Jetzt müssen die Lauscher stehen. V.Geaendert hat
-- Module/Indikatoren.LauscherStellen schon gerufen; der Aufruf hier
-- ist nur die Versicherung, dass es auch ohne Hörer geht.
laeuft("3 LauscherStellen", MI.LauscherStellen)
for _, name in ipairs(NEUN) do
    for _, ereignis in ipairs(EREIGNISSE[name]) do
        local gut = Angemeldet(ereignis)
        wahr("3 " .. name .. ": " .. ereignis .. " ist nicht angemeldet", gut)
    end
end

-- UND DIE RUECKRICHTUNG: ein Ereignis, das mehrere Quellen tragen,
-- muss ALLE nennen. Solange dort EIN Name stand, gewann der, der
-- zuletzt eingetragen wurde -- und pairs ist ungeordnet.
do
    local function Quellen(ereignis)
        local karte = {}
        for _, q in ipairs(MI.QUELLEN_VON[ereignis] or {}) do karte[q] = true end
        return karte
    end
    local flaggen = Quellen("UNIT_FLAGS")
    wahr("3 UNIT_FLAGS nennt status nicht", flaggen["status"] == true)
    wahr("3 UNIT_FLAGS nennt kampf nicht", flaggen["kampf"] == true)
    local roster = Quellen("GROUP_ROSTER_UPDATE")
    wahr("3 GROUP_ROSTER_UPDATE nennt rolle nicht", roster["rolle"] == true)
    wahr("3 GROUP_ROSTER_UPDATE nennt anführer nicht",
        roster["anfuehrer"] == true)
    wahr("3 GROUP_ROSTER_UPDATE nennt zielzahl nicht",
        roster["zielzahl"] == true)
end

-- UND EIN EREIGNIS, DAS ZWEI QUELLEN BRAUCHEN, BLEIBT ANGEMELDET,
-- solange EINE davon es braucht. Solange Module/Indikatoren.lua Paar
-- für Paar entschied, hat ein Paar mit unbenutzter Quelle das
-- Ereignis wieder abgemeldet -- und damit der anderen Quelle den
-- Lauscher weggezogen. Welche zuletzt kam, entschied pairs.
do
    pruefe("3 status abschalten", V.Setzen("gruppe", KENNUNG["status"],
        "an", false), true)
    laeuft("3 LauscherStellen ohne status", MI.LauscherStellen)
    wahr("3 UNIT_FLAGS ist weg, obwohl kampf es noch braucht",
        Angemeldet("UNIT_FLAGS"))
    wahr("3 UNIT_CONNECTION ist noch da, obwohl nur status es brauchte",
        not Angemeldet("UNIT_CONNECTION"))
    pruefe("3 status wieder an", V.Setzen("gruppe", KENNUNG["status"],
        "an", true), true)
    laeuft("3 LauscherStellen mit status", MI.LauscherStellen)
    wahr("3 UNIT_CONNECTION kommt nicht zurück",
        Angemeldet("UNIT_CONNECTION"))
end

-------------------------------------------------
-- 4. Die Indikatoren sitzen am Knopf
-------------------------------------------------
local knopf = S.rahmen.gruppe.knoepfe[1]
wahr("4 kein Knopf", knopf ~= nil)

local function TeilVon(k, kennung)
    for _, e in ipairs((k and k.teile.indikatoren) or {}) do
        if e.eintrag and e.eintrag.kennung == kennung then
            return e.teil, e.eintrag
        end
    end
    return nil
end

local TEIL = {}
for _, name in ipairs(NEUN) do
    local teil = TeilVon(knopf, KENNUNG[name])
    wahr("4 " .. name .. ": kein Teil am Knopf", teil ~= nil)
    TEIL[name] = teil
end

-------------------------------------------------
-- 5. Jedes Ereignis kommt an
--
-- Gemessen wird AN DER REGION und nach einem Feuern -- nicht nach
-- einem eigenen Aufruf der Füllfunktion. Sonst wäre geprüft, dass
-- Module/Zustand.lua rechnet, und nicht, dass das Ereignis dort
-- ankommt. Genau das ist der Teil, den kein Teillauf prüft.
-------------------------------------------------
local function Text(name)
    local teil = TEIL[name]
    return teil and teil.region and teil.region._text or nil
end

local function Atlas(name)
    local teil = TEIL[name]
    return teil and teil.region and teil.region._atlas or nil
end

-- status über UNIT_CONNECTION
if TEIL.status then
    welt.verbunden, welt.tot, welt.geist = true, false, false
    TEIL.status.region._text = nil
    pruefe("5 UNIT_CONNECTION erreicht niemanden",
        Feuern("UNIT_CONNECTION", "player") > 0, true)
    pruefe("5 status nach UNIT_CONNECTION", Text("status"), "")

    welt.verbunden = false
    Feuern("UNIT_CONNECTION", "player")
    pruefe("5 status offline", Text("status"), "Offline")

    welt.verbunden, welt.tot = true, true
    Feuern("UNIT_FLAGS", "player")
    pruefe("5 status tot", Text("status"), "Tot")

    welt.geist = true
    Feuern("UNIT_HEALTH", "player")
    pruefe("5 status Geist", Text("status"), "Geist")

    -- Offline SCHLAEGT tot: wer nicht verbunden ist, ist nicht zu
    -- heilen, und das ist die Aussage, die ein Heiler braucht.
    welt.verbunden = false
    Feuern("UNIT_FLAGS", "player")
    pruefe("5 offline schlägt tot nicht", Text("status"), "Offline")
    welt.verbunden, welt.tot, welt.geist = true, false, false
end

-- DIE VIER LEICHTEN ZUSTAENDE (0.74.0).
--
-- DIE API STEHT IM LAUF UND NICHT IN DER STUBE: nur dieser Lauf
-- braucht sie. Bis hierher gab es keine der vier Funktionen -- die
-- Behauptungen darüber ("status nach UNIT_CONNECTION" ist leer) sind
-- also zugleich die über einen Client, der sie nicht hat.
--
-- DIE ZAHLEN DER AUFZAEHLUNG SIND MIT ABSICHT NICHT DIE DER DOKU
-- (dort 0 bis 3): steht im Code eine hingeschriebene 1, 2 oder 3,
-- trifft sie hier nichts.
if TEIL.status then
    local lage = {}
    u.UnitHasIncomingResurrection = function() return lage.belebung end
    u.C_IncomingSummon = {IncomingSummonStatus = function()
        return lage.ruf
    end}
    u.Enum.SummonStatus = {None = 4, Pending = 7, Accepted = 8, Declined = 9}
    u.UnitInOtherParty = function() return lage.anderswo end
    u.UnitIsAFK = function() return lage.afk end
    lage.belebung, lage.ruf, lage.anderswo, lage.afk = false, 4, false, false

    -- a) JEDES DER VIER NEUEN EREIGNISSE KOMMT AN.
    for _, ereignis in ipairs({"INCOMING_RESURRECT_CHANGED",
        "INCOMING_SUMMON_CHANGED", "UNIT_OTHER_PARTY_CHANGED",
        "PLAYER_FLAGS_CHANGED"})
    do
        pruefe("5 " .. ereignis .. " erreicht niemanden",
            Feuern(ereignis, "player") > 0, true)
    end
    pruefe("5 leicht: ohne Anlass steht etwas da", Text("status"), "")

    -- b) BELEBUNG ERSETZT TOT UND GEIST, ABER NICHT OFFLINE -- und
    -- einem Lebenden hängt sie nichts an.
    lage.belebung = true
    Feuern("INCOMING_RESURRECT_CHANGED", "player")
    pruefe("5 Belebung auf einem Lebenden", Text("status"), "")
    welt.tot = true
    Feuern("INCOMING_RESURRECT_CHANGED", "player")
    pruefe("5 Belebung ersetzt Tot nicht", Text("status"), "Belebung")
    welt.verbunden = false
    Feuern("INCOMING_RESURRECT_CHANGED", "player")
    pruefe("5 Belebung schlägt Offline", Text("status"), "Offline")
    welt.verbunden, lage.belebung = true, false
    Feuern("INCOMING_RESURRECT_CHANGED", "player")
    pruefe("5 ohne Belebung wieder Tot", Text("status"), "Tot")

    -- c) EIN TOTER ZEIGT KEINEN LEICHTEN ZUSTAND.
    lage.ruf, lage.anderswo, lage.afk = 7, true, true
    Feuern("PLAYER_FLAGS_CHANGED", "player")
    pruefe("5 leicht schlägt Tot", Text("status"), "Tot")
    welt.tot = false

    -- d) DIE RANGFOLGE DER LEICHTEN: Beschwörung, andere Gruppe, AFK.
    Feuern("INCOMING_SUMMON_CHANGED", "player")
    pruefe("5 Beschwörung ausstehend", Text("status"), "Beschwörung")
    lage.ruf = 8
    Feuern("INCOMING_SUMMON_CHANGED", "player")
    pruefe("5 Beschwörung angenommen", Text("status"), "Angenommen")
    lage.ruf = 9
    Feuern("INCOMING_SUMMON_CHANGED", "player")
    pruefe("5 Beschwörung abgelehnt", Text("status"), "Abgelehnt")
    lage.ruf = 4
    Feuern("INCOMING_SUMMON_CHANGED", "player")
    pruefe("5 andere Gruppe vor AFK", Text("status"), "Andere Gruppe")
    lage.anderswo = false
    Feuern("UNIT_OTHER_PARTY_CHANGED", "player")
    pruefe("5 AFK", Text("status"), "AFK")

    -- e) AFK IST IN INSTANZEN GEHEIM (SecretInChatMessagingLockdown).
    -- Dann schweigt die Anzeige, statt zu werfen oder zu raten.
    lage.afk = "GEHEIM"
    Feuern("PLAYER_FLAGS_CHANGED", "player")
    pruefe("5 geheimes AFK zeigt etwas", Text("status"), "")

    -- f) EINE AUFZAEHLUNG, DIE FEHLT, GIBT KEIN WORT.
    lage.afk, lage.ruf = false, 7
    local merk = u.Enum.SummonStatus
    u.Enum.SummonStatus = nil
    Feuern("INCOMING_SUMMON_CHANGED", "player")
    pruefe("5 ohne Enum.SummonStatus steht etwas da", Text("status"), "")
    u.Enum.SummonStatus = merk

    -- g) SYMBOL, FLAECHE UND RAHMEN KENNEN NUR DIE SCHWEREN. Gemessen
    -- am Alpha einer Fläche, direkt an der Füllfunktion: ein leichter
    -- Zustand lässt sie unsichtbar, ein schwerer zeigt sie.
    do
        local Z = S.module.zustand
        local teil = {art = "kasten", region = u.CreateFrame("Frame")}
        lage.ruf, lage.afk = 7, true
        Z.FUELLEN.status(teil, {farbe = {1, 0, 0, 1}}, "player")
        pruefe("5 die Fläche zeigt einen leichten Zustand",
            teil.region._alpha, 0)
        welt.tot, lage.belebung = true, true
        Z.FUELLEN.status(teil, {farbe = {1, 0, 0, 1}}, "player")
        pruefe("5 die Fläche zeigt Belebung nicht", teil.region._alpha, 1)
        welt.tot, lage.belebung = false, false
    end

    lage.ruf, lage.anderswo, lage.afk = 4, false, false
    Feuern("PLAYER_FLAGS_CHANGED", "player")
    pruefe("5 leicht: aufgeräumt", Text("status"), "")

    -- h) TRINKEN (0.74.1): ein Buff, erkannt am NAMEN.
    --
    -- Die Namen kommen vom Client (welt.zauberName), die Aura aus
    -- einer Attrappe im Lauf. Sie gibt NICHTS für einen Namen, den sie
    -- nicht kennt -- wie das Spiel. Und sie merkt, WOMIT gefragt wurde.
    do
        local Z = S.module.zustand
        local auren, gefragt = {}, {}
        u.C_UnitAuras = u.C_UnitAuras or {}
        u.C_UnitAuras.GetAuraDataBySpellName = function(einheit, name, filter)
            gefragt[#gefragt + 1] = {einheit, name, filter}
            return auren[name]
        end
        -- EIN GEHEIMER WERT VOM TYP TABELLE (welt.geheimtabellen): eine
        -- geheime Zeichenkette fiele schon an type() == "table" durch,
        -- und W.Lesbar wäre so nie gefragt.
        local GEHEIME_AURA = {}
        welt.geheimtabellen = {[GEHEIME_AURA] = true}

        -- OHNE NAMEN KEIN TRINKEN: der Zaubersatz ist noch nicht da.
        welt.zauberName = welt.zauberName or {}
        auren["Trinken"] = {name = "Trinken"}
        Feuern("UNIT_AURA", "player")
        pruefe("5 Trinkt ohne Namen vom Client", Text("status"), "")
        pruefe("5 ohne Namen wurde trotzdem gefragt", #gefragt, 0)

        -- DER NAME KOMMT NACH, und dann gilt er.
        welt.zauberName[430] = "Trinken"
        pruefe("5 UNIT_AURA erreicht niemanden",
            Feuern("UNIT_AURA", "player") > 0, true)
        pruefe("5 Trinkt", Text("status"), "Trinkt")
        local letzte = gefragt[#gefragt] or {}
        pruefe("5 gefragt wurde eine andere Einheit", letzte[1], "player")
        pruefe("5 gefragt wurde ein anderer Name", letzte[2], "Trinken")
        pruefe("5 gefragt wurde ohne HELPFUL", letzte[3], "HELPFUL")

        -- DER ZWEITE NAME ZAEHLT AUCH.
        welt.zauberName[167152] = "Erfrischung"
        auren["Trinken"], auren["Erfrischung"] = nil, {name = "Erfrischung"}
        Feuern("UNIT_AURA", "player")
        pruefe("5 Erfrischung", Text("status"), "Trinkt")
        pruefe("5 der Bericht kennt nicht beide Namen", #Z.Trinknamen(), 2)

        -- TRINKT GEHT VOR AFK, seit 0.168.3 (bis dahin umgekehrt):
        -- das Trinken hebt den AFK-Status nicht auf.
        lage.afk = true
        Feuern("UNIT_AURA", "player")
        pruefe("5 AFK schlägt Trinkt", Text("status"), "Trinkt")
        -- Das Trinken endet, AFK gilt noch.
        local merk = auren["Erfrischung"]
        auren["Erfrischung"] = nil
        Feuern("UNIT_AURA", "player")
        pruefe("5 nach dem Trinken wieder AFK", Text("status"), "AFK")
        auren["Erfrischung"] = merk
        lage.afk = false
        Feuern("UNIT_AURA", "player")

        -- EINE GEHEIME ANTWORT IST KEINE.
        auren["Erfrischung"] = GEHEIME_AURA
        Feuern("UNIT_AURA", "player")
        pruefe("5 geheime Aura zeigt Trinkt", Text("status"), "")

        -- UND OHNE BUFF IST ES WIEDER LEER.
        auren["Erfrischung"] = {name = "Erfrischung"}
        Feuern("UNIT_AURA", "player")
        pruefe("5 Trinkt kommt nicht wieder", Text("status"), "Trinkt")
        auren["Erfrischung"] = nil
        Feuern("UNIT_AURA", "player")
        pruefe("5 Trinkt bleibt stehen", Text("status"), "")

        welt.geheimtabellen = nil
    end
else
    melde("5 kein Statusteil -- die leichten Zustände sind ungeprüft")
end

-- stufe und einstufung
if TEIL.stufe then
    welt.stufe, welt.einstufung = 80, "elite"
    Feuern("UNIT_LEVEL", "player")
    pruefe("5 stufe mit Einstufung", Text("stufe"), "80 Elite")

    welt.einstufung = "normal"
    Feuern("UNIT_LEVEL", "player")
    pruefe("5 normal darf nicht dastehen", Text("stufe"), "80")

    welt.stufe = -1
    Feuern("UNIT_LEVEL", "player")
    pruefe("5 Stufe -1 ist nicht ??", Text("stufe"), "??")
    welt.stufe = 80

    welt.einstufung = "gibtsnicht"
    Feuern("UNIT_LEVEL", "player")
    pruefe("5 eine unbekannte Einstufung verschwindet",
        Text("stufe"), "80 gibtsnicht")
    welt.einstufung = "elite"
end

if TEIL.einstufung then
    welt.einstufung = "worldboss"
    pruefe("5 UNIT_CLASSIFICATION_CHANGED erreicht niemanden",
        Feuern("UNIT_CLASSIFICATION_CHANGED", "player") > 0, true)
    pruefe("5 einstufung Boss", Text("einstufung"), "Boss")
    welt.einstufung = "normal"
    Feuern("UNIT_CLASSIFICATION_CHANGED", "player")
    pruefe("5 einstufung normal ist nicht leer", Text("einstufung"), "")
    welt.einstufung = "elite"
end

-- kampf: PLAYER_REGEN_DISABLED hat KEINE Nutzlast
if TEIL.kampf then
    welt.kampf = nil
    Feuern("UNIT_FLAGS", "player")
    local vorher = TEIL.kampf.region._alphaBool
    wahr("5 kampf setzt kein Alpha aus Wahrheitswert", vorher ~= nil)

    -- OHNE TOKEN: das Ereignis trägt keinen, und bis 0.17.0 endete
    -- so eines in K.AlleZuEinheit(nil) -- einer leeren Liste.
    TEIL.kampf.region._alphaBool = nil
    welt.kampf = true
    pruefe("5 PLAYER_REGEN_DISABLED erreicht niemanden",
        Feuern("PLAYER_REGEN_DISABLED") > 0, true)
    wahr("5 ein Ereignis ohne Token kommt nicht an",
        TEIL.kampf.region._alphaBool ~= nil)
    if TEIL.kampf.region._alphaBool then
        pruefe("5 kampf: der Wahrheitswert ist nicht der des Spiels",
            TEIL.kampf.region._alphaBool[1], true)
    end
    pruefe("5 kampf: Atlas", Atlas("kampf"), "UI-HUD-UnitFrame-Player-CombatIcon")
    wahr("5 kampf: der Atlas ist dem Client unbekannt",
        TEIL.kampf.region._atlasUnbekannt == nil)
    welt.kampf = nil
    Feuern("PLAYER_REGEN_ENABLED")
    if TEIL.kampf.region._alphaBool then
        pruefe("5 kampf: nach dem Kampf steht noch true",
            TEIL.kampf.region._alphaBool[1], false)
    end
end

-- bereit: drei Ereignisse, drei Atlanten
if TEIL.bereit then
    local SOLL = {["ready"] = "UI-LFG-ReadyMark-Raid",
                  ["notready"] = "UI-LFG-DeclineMark-Raid",
                  ["waiting"] = "UI-LFG-PendingMark-Raid"}
    for stand, atlas in pairs(SOLL) do
        welt.bereit = stand
        pruefe("5 READY_CHECK erreicht niemanden",
            Feuern("READY_CHECK") > 0, true)
        pruefe("5 bereit \"" .. stand .. "\"", Atlas("bereit"), atlas)
        wahr("5 bereit: Atlas unbekannt",
            TEIL.bereit.region._atlasUnbekannt == nil)
    end
    -- Nichts gewählt: unsichtbar, nicht ein alter Atlas.
    welt.bereit = nil
    Feuern("READY_CHECK_FINISHED")
    pruefe("5 bereit ohne Stand nicht unsichtbar",
        TEIL.bereit.region._alpha, 0)
    welt.bereit = "ready"
    Feuern("READY_CHECK_CONFIRM")
    pruefe("5 READY_CHECK_CONFIRM wirkt nicht",
        TEIL.bereit.region._alpha, 1)
end

-- zielzahl
if TEIL.zielzahl then
    -- "player" zielt auf G-OPFER, "party1" auch, "party2" auf einen
    -- anderen. Der Knopf 1 der Gruppe trägt "player", und player hat
    -- die Kennung G-SPIELER -- auf den zielt niemand.
    welt.guid = {["playertarget"] = "G-OPFER",
                 ["party1target"] = "G-OPFER",
                 ["party2target"] = "G-ANDERER",
                 ["player"] = "G-OPFER"}
    pruefe("5 UNIT_TARGET erreicht niemanden",
        Feuern("UNIT_TARGET", "party3") > 0, true)
    pruefe("5 zielzahl: zwei zielen auf den Spieler", Text("zielzahl"), "2")

    welt.guid["party1target"] = "G-ANDERER"
    Feuern("UNIT_TARGET", "party3")
    pruefe("5 zielzahl: einer zielt auf den Spieler", Text("zielzahl"), "1")

    welt.guid["playertarget"] = nil
    welt.guid["party1target"] = nil
    Feuern("UNIT_TARGET", "party3")
    pruefe("5 zielzahl: niemand zielt, und 0 muss dastehen",
        Text("zielzahl"), "0")
    welt.guid["playertarget"] = "G-OPFER"
end

-- erholt (0.75.0): nur der EIGENE Charakter, und als Symbol
-- Blizzards animiertes Zzz.
--
-- IsResting steht im Lauf und nicht in der Stube: nur dieser Lauf
-- braucht es. Bis hierher gab es die Funktion nicht -- dass das Teil
-- bis jetzt kein Bild hat, ist also zugleich die Behauptung über
-- einen Client ohne sie.
if TEIL.erholt then
    local Z = S.module.zustand
    local teil = TEIL.erholt
    local ruht = false
    wahr("5 erholt: ein Bild, obwohl es IsResting nicht gibt",
        teil.sanaErholtBild == nil)
    u.IsResting = function() return ruht end

    -- a) NICHT ERHOLT: nichts zu sehen, und nichts gebaut.
    pruefe("5 PLAYER_UPDATE_RESTING erreicht niemanden",
        Feuern("PLAYER_UPDATE_RESTING") > 0, true)
    wahr("5 erholt: nicht erholt, und trotzdem ein Bild gebaut",
        teil.sanaErholtBild == nil)
    pruefe("5 erholt: die Region ist ohne Zzz sichtbar",
        teil.region._alpha, 0)

    -- b) ERHOLT: das Zzz steht, mit Blizzards Zahlen. Sie stehen hier
    -- EINZELN und nicht aus dem Modul gelesen -- die Quelle ist
    -- PlayerFrame.xml:395-413.
    ruht = true
    Feuern("PLAYER_UPDATE_RESTING")
    local bild, gruppe = teil.sanaErholtBild, teil.sanaErholtAnim
    wahr("5 erholt: kein Bild", type(bild) == "table")
    wahr("5 erholt: keine Animationsgruppe", type(gruppe) == "table")
    if type(bild) == "table" and type(gruppe) == "table" then
        pruefe("5 erholt: das Bild ist nicht gezeigt", bild._gezeigt, true)
        pruefe("5 erholt: Atlas", bild._atlas,
            "UI-HUD-UnitFrame-Player-Rest-Flipbook")
        wahr("5 erholt: das Bild liegt nicht auf der Region",
            bild._alle == teil.region)
        wahr("5 erholt: das Bild IST die Region -- die Vorratsfalle",
            bild ~= teil.region)
        local f = gruppe._anims[1] or {}
        pruefe("5 erholt: Art der Animation", f._art, "FlipBook")
        pruefe("5 erholt: Zeilen", f._zeilen, 7)
        pruefe("5 erholt: Spalten", f._spalten, 6)
        pruefe("5 erholt: Bilder", f._bilder, 42)
        pruefe("5 erholt: Bildbreite", f._bildBreite, 0)
        pruefe("5 erholt: Bildhöhe", f._bildHoehe, 0)
        pruefe("5 erholt: Dauer", f._dauer, 1.5)
        pruefe("5 erholt: Glättung", f._glatt, "NONE")
        pruefe("5 erholt: Schleife", gruppe._schleife, "REPEAT")
        pruefe("5 erholt: gespielt", gruppe._gespielt, 1)
        pruefe("5 erholt: die Region trägt neben dem Zzz ein Bild",
            teil.region._alpha, 0)

        -- c) EIN ZWEITES AUFFRISCHEN STARTET NICHT NEU und baut nicht
        -- neu -- sonst spränge das Zzz auf sein erstes Bild.
        Feuern("PLAYER_UPDATE_RESTING")
        pruefe("5 erholt: beim Auffrischen neu gestartet",
            gruppe._gespielt, 1)
        wahr("5 erholt: beim Auffrischen neu gebaut",
            teil.sanaErholtBild == bild)

        -- d) NICHT MEHR ERHOLT: weg und angehalten.
        ruht = false
        Feuern("PLAYER_UPDATE_RESTING")
        pruefe("5 erholt: das Bild bleibt stehen", bild._gezeigt, false)
        pruefe("5 erholt: die Animation läuft weiter", gruppe._laeuft, false)

        -- e) LOESEN RAEUMT, WAS ANGESCHALTET WURDE, und gibt die
        -- Region sichtbar in den Vorrat zurück.
        ruht = true
        Feuern("PLAYER_UPDATE_RESTING")
        pruefe("5 erholt: kommt nicht wieder", bild._gezeigt, true)
        -- UND ES IST DAS LOESEN, DAS DIE QUELLE ANGEMELDET HAT. Ohne
        -- diese Zeile wäre nur geprüft, dass die Funktion räumt --
        -- nicht, dass der Vorrat sie je ruft (stumme Gegenprobe).
        local q = I.quellen and I.quellen["erholt"] or {}
        wahr("5 erholt: das eigene Lösen ist nicht angemeldet",
            q.loesen == Z.ErholtLoesen)
        laeuft("5 ErholtLoesen", q.loesen or Z.ErholtLoesen, teil)
        pruefe("5 erholt: nach dem Lösen steht das Bild noch",
            bild._gezeigt, false)
        pruefe("5 erholt: nach dem Lösen läuft die Animation noch",
            gruppe._laeuft, false)
        pruefe("5 erholt: die Region geht unsichtbar in den Vorrat",
            teil.region._alpha, 1)
        Feuern("PLAYER_UPDATE_RESTING")
    end

    -- f) NUR DER EIGENE CHARAKTER. Gefragt an der Füllfunktion, mit
    -- einem Textteil: "party1" bleibt leer, während ICH erholt bin.
    do
        local function Textteil()
            return {art = "text",
                region = u.CreateFrame("Frame"):CreateFontString()}
        end
        local t = Textteil()
        Z.FUELLEN.erholt(t, {farbe = {1, 1, 1, 1}}, "player")
        pruefe("5 erholt: Text am eigenen Knopf", t.region._text, "Erholt")
        Z.FUELLEN.erholt(t, {farbe = {1, 1, 1, 1}}, "party1")
        pruefe("5 erholt: ein Gruppenmitglied gilt als erholt",
            t.region._text, "")
        -- IST DIE IDENTITAET GEHEIM, SCHWEIGT ES.
        welt.identitaetGeheim = true
        Z.FUELLEN.erholt(t, {farbe = {1, 1, 1, 1}}, "player")
        pruefe("5 erholt: geheime Identität gilt als eigener Knopf",
            t.region._text, "")
        welt.identitaetGeheim = nil
        ruht = false
        Z.FUELLEN.erholt(t, {farbe = {1, 1, 1, 1}}, "player")
        pruefe("5 erholt: Text, obwohl nicht erholt", t.region._text, "")
        -- DIE VORSCHAU (kein Charakter) zeigt das Wort.
        Z.FUELLEN.erholt(t, {farbe = {1, 1, 1, 1}}, nil)
        pruefe("5 erholt: die Vorschau ist leer", t.region._text, "Erholt")
        ruht = true
    end

    -- g) KASTEN: Alpha, und KEIN Zzz.
    do
        local t = {art = "kasten", region = u.CreateFrame("Frame")}
        Z.FUELLEN.erholt(t, {farbe = {1, 1, 1, 1}}, "player")
        pruefe("5 erholt: der Kasten bleibt unsichtbar", t.region._alpha, 1)
        wahr("5 erholt: ein Kasten bekommt ein Zzz",
            t.sanaErholtBild == nil)
        ruht = false
        Z.FUELLEN.erholt(t, {farbe = {1, 1, 1, 1}}, "player")
        pruefe("5 erholt: der Kasten bleibt stehen", t.region._alpha, 0)
        ruht = true
    end

    -- h) EIN EIGENER PFAD GEHT VOR: dann zeigt die Region selbst.
    do
        local eltern = u.CreateFrame("Frame")
        local t = {art = "symbol", region = eltern:CreateTexture()}
        Z.FUELLEN.erholt(t, {farbe = {1, 1, 1, 1},
            wert = "Interface\\Icons\\INV_Misc_QuestionMark"}, "player")
        wahr("5 erholt: trotz eigenem Pfad ein Zzz",
            t.sanaErholtBild == nil)
        pruefe("5 erholt: der eigene Pfad ist unsichtbar",
            t.region._alpha, 1)
    end

    -- i) OHNE ANIMATION DAS STANDBILD (0.75.1) -- auch wenn "bewegt"
    -- gewünscht ist. Und es wird nicht je Auffrischen neu gebaut.
    do
        local eltern = u.CreateFrame("Frame")
        local t = {art = "symbol", region = eltern:CreateTexture()}
        local gebaut = 0
        local alt = eltern.CreateTexture
        eltern.CreateTexture = function(...)
            gebaut = gebaut + 1
            return alt(...)
        end
        welt.ohneAnimation = true
        Z.FUELLEN.erholt(t, {farbe = {1, 1, 1, 1}}, "player")
        Z.FUELLEN.erholt(t, {farbe = {1, 1, 1, 1}}, "player")
        welt.ohneAnimation = nil
        local bild = t.sanaErholtBild
        wahr("5 erholt: ohne Animation gar kein Bild", type(bild) == "table")
        pruefe("5 erholt: ohne Animation je Auffrischen ein Bild mehr",
            gebaut, 1)
        if type(bild) == "table" then
            pruefe("5 erholt: ohne Animation nicht gezeigt",
                bild._gezeigt, true)
            wahr("5 erholt: ohne Animation der ganze Bogen statt eines"
                .. " Feldes", type(bild._zelle) == "table")
        end
    end

    -- j) DAS STANDBILD AUF WUNSCH: ein Feld des Bogens, die Animation
    -- steht. Die Zahlen einzeln: 7 Zeilen und 6 Spalten sind
    -- Blizzards, 21 ist Sanas Wahl (Mitte von 42).
    do
        local eltern = u.CreateFrame("Frame")
        local t = {art = "symbol", region = eltern:CreateTexture()}
        local e = {farbe = {1, 1, 1, 1}, erholtBewegt = false}
        Z.FUELLEN.erholt(t, e, "player")
        local bild, gruppe = t.sanaErholtBild, t.sanaErholtAnim
        wahr("5 Standbild: kein Bild", type(bild) == "table")
        if type(bild) == "table" then
            pruefe("5 Standbild: nicht gezeigt", bild._gezeigt, true)
            local z = bild._zelle or {}
            pruefe("5 Standbild: Feld", z[1], 21)
            pruefe("5 Standbild: Zeilen", z[2], 7)
            pruefe("5 Standbild: Spalten", z[3], 6)
            pruefe("5 Standbild: die Animation läuft",
                gruppe and gruppe._gespielt, 0)

            -- UMSCHALTEN AUF BEWEGT, am selben Teil: sie läuft an.
            e.erholtBewegt = true
            Z.FUELLEN.erholt(t, e, "player")
            pruefe("5 Standbild -> bewegt: läuft nicht an",
                gruppe and gruppe._laeuft, true)

            -- UND ZURUECK: sie hält an, und das Feld wird NEU gesetzt
            -- (die Animation hat die Kanten verstellt).
            bild._zelle = nil
            e.erholtBewegt = false
            Z.FUELLEN.erholt(t, e, "player")
            pruefe("5 bewegt -> Standbild: läuft weiter",
                gruppe and gruppe._laeuft, false)
            wahr("5 bewegt -> Standbild: das Feld ist nicht neu gesetzt",
                type(bild._zelle) == "table")

            -- NICHT MEHR ERHOLT: auch das Standbild geht weg.
            ruht = false
            Z.FUELLEN.erholt(t, e, "player")
            pruefe("5 Standbild: bleibt stehen", bild._gezeigt, false)
            ruht = true
        end
    end

    -- j2) EIN EINTRAG OHNE DAS FELD IST BEWEGT -- die Vorgabe. Der
    -- Eintrag am Knopf trägt das Feld immer (V.NeuerEintrag füllt
    -- es); der Fall "fehlt" ist nur hier herzustellen, und ohne ihn
    -- blieb die Gegenprobe "fehlendes Feld heisst stehend" stumm.
    do
        local eltern = u.CreateFrame("Frame")
        local t = {art = "symbol", region = eltern:CreateTexture()}
        Z.FUELLEN.erholt(t, {farbe = {1, 1, 1, 1}}, "player")
        local gruppe = t.sanaErholtAnim
        pruefe("5 erholt: ohne das Feld steht das Zzz",
            gruppe and gruppe._gespielt, 1)
    end

    -- k) KANN DER CLIENT KEIN FELD SETZEN, BLEIBT DAS BILD WEG -- der
    -- ganze Bogen wäre schlimmer als nichts.
    do
        local eltern = u.CreateFrame("Frame")
        local t = {art = "symbol", region = eltern:CreateTexture()}
        local alt = eltern.CreateTexture
        eltern.CreateTexture = function(...)
            local tx = alt(...)
            -- false und nicht nil: die Attrappe erbt ihre Methoden,
            -- ein nil fiele auf die geerbte zurück.
            tx.SetSpriteSheetCell = false
            return tx
        end
        Z.FUELLEN.erholt(t, {farbe = {1, 1, 1, 1}, erholtBewegt = false},
            "player")
        local bild = t.sanaErholtBild
        pruefe("5 Standbild ohne SetSpriteSheetCell zeigt den Bogen",
            bild and bild._gezeigt, false)
    end

    -- l) EIN FEHLGESCHLAGENER BAU WIRD GEMERKT: gibt das Elternteil
    -- kein Bild her, wird nicht bei jedem Auffrischen neu versucht.
    do
        local eltern = u.CreateFrame("Frame")
        local t = {art = "symbol", region = eltern:CreateTexture()}
        local versucht = 0
        eltern.CreateTexture = function()
            versucht = versucht + 1
            return nil
        end
        Z.FUELLEN.erholt(t, {farbe = {1, 1, 1, 1}}, "player")
        Z.FUELLEN.erholt(t, {farbe = {1, 1, 1, 1}}, "player")
        pruefe("5 erholt: Fehlbau je Auffrischen neu versucht", versucht, 1)
    end

    ruht = false
    Feuern("PLAYER_UPDATE_RESTING")
else
    melde("5 kein Erholt-Teil -- die Quelle ist ungeprüft")
end

-------------------------------------------------
-- 6. Die beiden Quellen, die geheim sein können
--
-- rolle und anführer lesen Werte mit
-- SecretWhenUnitIdentityRestricted. Die Behauptung ist NICHT "es
-- wirft nicht" -- das wäre auch wahr, wenn gar nichts gesetzt wird --,
-- sondern: der Weg geht über SetAlphaFromBoolean, und der GEHEIME
-- Wert kommt dort unangesehen an.
-------------------------------------------------
if TEIL.anfuehrer then
    welt.identitaetGeheim = false
    welt.anfuehrer = true
    TEIL.anfuehrer.region._alphaBool = nil
    Feuern("PARTY_LEADER_CHANGED")
    wahr("6 anführer: kein SetAlphaFromBoolean",
        TEIL.anfuehrer.region._alphaBool ~= nil)
    if TEIL.anfuehrer.region._alphaBool then
        pruefe("6 anführer: Wahrheitswert",
            TEIL.anfuehrer.region._alphaBool[1], true)
        pruefe("6 anführer: Alpha für wahr",
            TEIL.anfuehrer.region._alphaBool[2], 1)
        pruefe("6 anführer: Alpha für falsch",
            TEIL.anfuehrer.region._alphaBool[3], 0)
    end
    pruefe("6 anführer: Grafik", TEIL.anfuehrer.region._textur,
        "Interface\\GroupFrame\\UI-Group-LeaderIcon")

    -- UND JETZT GEHEIM. Der Geheimwert muss BIS IN DIE MASCHINE
    -- kommen: steht dort ein true oder false, hat irgendwer ihn
    -- angesehen.
    welt.identitaetGeheim = true
    TEIL.anfuehrer.region._alphaBool = nil
    laeuft("6 anführer geheim", Feuern, "PARTY_LEADER_CHANGED")
    wahr("6 anführer geheim: kein SetAlphaFromBoolean",
        TEIL.anfuehrer.region._alphaBool ~= nil)
    if TEIL.anfuehrer.region._alphaBool then
        pruefe("6 anführer geheim: der Wert wurde angesehen",
            TEIL.anfuehrer.region._alphaBool[1], "GEHEIM")
    end
    welt.identitaetGeheim = false
end

if TEIL.rolle then
    welt.identitaetGeheim = false
    welt.rolle = "HEALER"
    TEIL.rolle.region._atlas = nil
    TEIL.rolle.region._alphaBool = nil
    Feuern("PLAYER_ROLES_ASSIGNED")
    pruefe("6 rolle: Atlas", TEIL.rolle.region._atlas,
        "UI-LFG-RoleIcon-Healer-Micro-GroupFinder")
    wahr("6 rolle: der Atlas ist dem Client unbekannt",
        TEIL.rolle.region._atlasUnbekannt == nil)
    if TEIL.rolle.region._alphaBool then
        pruefe("6 rolle: Wahrheitswert", TEIL.rolle.region._alphaBool[1], true)
    else
        melde("6 rolle: kein SetAlphaFromBoolean")
    end

    welt.rolle = "TANK"
    Feuern("GROUP_ROSTER_UPDATE")
    pruefe("6 rolle: Atlas nach dem Wechsel", TEIL.rolle.region._atlas,
        "UI-LFG-RoleIcon-Tank-Micro-GroupFinder")

    -- Keine Rolle: der Atlasname ist leer und showRoleIcon false. Der
    -- leere Name darf NICHT als unbekannter Atlas gelten -- gesetzt
    -- wird er trotzdem, weil wir ihn nicht ansehen dürfen.
    welt.rolle = "NONE"
    Feuern("GROUP_ROSTER_UPDATE")
    if TEIL.rolle.region._alphaBool then
        pruefe("6 rolle NONE: Symbol bleibt sichtbar",
            TEIL.rolle.region._alphaBool[1], false)
    end

    -- GEHEIM: beide Felder sind gewickelt, und beide müssen
    -- unangesehen durchgehen.
    welt.identitaetGeheim = true
    welt.rolle = "HEALER"
    TEIL.rolle.region._atlas = nil
    TEIL.rolle.region._alphaBool = nil
    laeuft("6 rolle geheim", Feuern, "PLAYER_ROLES_ASSIGNED")
    pruefe("6 rolle geheim: der Atlasname wurde angesehen",
        TEIL.rolle.region._atlas, "GEHEIM")
    if TEIL.rolle.region._alphaBool then
        pruefe("6 rolle geheim: der Wahrheitswert wurde angesehen",
            TEIL.rolle.region._alphaBool[1], "GEHEIM")
    else
        melde("6 rolle geheim: kein SetAlphaFromBoolean")
    end
    welt.identitaetGeheim = false
end

-- UND DER RUECKFALL OHNE DIE MASCHINE. Ohne diesen Lauf ist der Zweig
-- "der Client hat SetAlphaFromBoolean nicht" in keinem Durchlauf
-- betreten -- der Mitschreiber gibt für JEDEN Verbnamen eine
-- Funktion zurück, und damit ist die Frage immer "ja".
if TEIL.anfuehrer then
    welt.ohneMethode = {SetAlphaFromBoolean = true}
    welt.anfuehrer = false
    TEIL.anfuehrer.region._alpha = 1
    laeuft("6 anführer ohne Maschine", Feuern, "PARTY_LEADER_CHANGED")
    pruefe("6 anführer ohne Maschine: kein Rückfall auf SetAlpha",
        TEIL.anfuehrer.region._alpha, 0)
    welt.anfuehrer = true
    laeuft("6 anführer ohne Maschine, Anführer", Feuern,
        "PARTY_LEADER_CHANGED")
    pruefe("6 anführer ohne Maschine: nicht sichtbar",
        TEIL.anfuehrer.region._alpha, 1)

    -- Und ohne Maschine UND geheim: dann bleibt das Alpha STEHEN --
    -- die Hausregel aus Kern/Werte.lua. Lieber eine Anzeige, die kurz
    -- stehenbleibt, als eine, die im Kampf auf null fällt.
    welt.identitaetGeheim = true
    TEIL.anfuehrer.region._alpha = 0.5
    laeuft("6 anführer ohne Maschine, geheim", Feuern,
        "PARTY_LEADER_CHANGED")
    pruefe("6 anführer ohne Maschine und geheim: Alpha angetastet",
        TEIL.anfuehrer.region._alpha, 0.5)
    welt.identitaetGeheim = false
    welt.ohneMethode = nil
end

-------------------------------------------------
-- 6b. rolle ALS TEXT, und der Riegel vor Atlas
--
-- Die Rolle trägt zwei Arten, geprüft war bis hier nur das Symbol.
-- Der Textweg geht an UnitGroupRolesAssigned und gibt die Antwort
-- UNANGESEHEN weiter -- "rolle or ''" wäre schon ein Wahrheitstest.
-- Ohne diese Behauptung bestand ein fest verdrahtetes "TANK" jeden
-- Lauf.
--
-- DAZU DER RIEGEL IN Atlas: er greift in keinem der heutigen Zweige
-- (die Arten-Karte lässt Atlas nur beim Symbol zu). Ein Riegel, den
-- kein Lauf trifft, gibt beim nächsten Zusatz still nach -- also
-- wird er hier von Hand gefragt.
-------------------------------------------------
do
    local neu = V.Hinzufuegen("gruppe", {
        kennung = "z_rolle_text", art = "text", quelle = "rolle",
        anker = "CENTER", x = 0, y = 0, breite = 0, hoehe = 12,
        farbe = {1, 1, 1, 1}, an = true,
    })
    wahr("6b Rollentext nicht angelegt", type(neu) == "table")
    local teil, eintrag = TeilVon(knopf, neu and neu.kennung)
    wahr("6b kein Rollenteil am Knopf", teil ~= nil)

    if teil then
        welt.identitaetGeheim = false
        welt.rolle = "HEALER"
        Feuern("PLAYER_ROLES_ASSIGNED")
        pruefe("6b Rollentext", teil.region._text, "HEALER")
        welt.rolle = "TANK"
        Feuern("GROUP_ROSTER_UPDATE")
        pruefe("6b Rollentext nach dem Wechsel", teil.region._text, "TANK")

        -- GEHEIM: der Wert geht unangesehen in SetFormattedText.
        welt.identitaetGeheim = true
        laeuft("6b Rollentext geheim", Feuern, "PLAYER_ROLES_ASSIGNED")
        pruefe("6b Rollentext geheim: der Wert wurde angesehen",
            teil.region._text, "GEHEIM")
        welt.identitaetGeheim = false
        welt.rolle = "HEALER"

        -- DER RIEGEL: auf einem Teil, das kein Symbol ist, setzt
        -- Atlas NICHTS -- und sagt das auch.
        teil.region._atlas = nil
        pruefe("6b Atlas setzt auf einem Text",
            Z.Atlas(teil, "UI-LFG-ReadyMark-Raid"), false)
        wahr("6b Atlas hat auf dem Text doch gesetzt",
            teil.region._atlas == nil)
    end

    -- Und wieder weg: die folgenden Abschnitte rechnen mit den neun.
    if neu then V.Entfernen("gruppe", neu.kennung) end
end

-------------------------------------------------
-- 7. Der Markerindex wird DURCHGEREICHT
--
-- GetRaidTargetIndex ist SecretReturns = true -- IMMER geheim. Die
-- Attrappe gibt darum nie etwas anderes als den Geheimwert, und genau
-- das ist die Behauptung: in SetSpriteSheetCell kommt der GEHEIMWERT
-- an, keine Zahl. Steht dort eine Zahl, hat irgendwer ihn angesehen
-- und umgerechnet.
-------------------------------------------------
if TEIL.marker then
    welt.marker = {["player"] = 3}
    TEIL.marker.region._zelle = nil
    pruefe("7 RAID_TARGET_UPDATE erreicht niemanden",
        Feuern("RAID_TARGET_UPDATE") > 0, true)
    wahr("7 SetSpriteSheetCell wurde nicht gerufen",
        TEIL.marker.region._zelle ~= nil)
    if TEIL.marker.region._zelle then
        pruefe("7 der Markerindex wurde angesehen",
            TEIL.marker.region._zelle[1], "GEHEIM")
        pruefe("7 Zeilen der Streifengrafik", TEIL.marker.region._zelle[2], 4)
        pruefe("7 Spalten der Streifengrafik", TEIL.marker.region._zelle[3], 4)
    end
    pruefe("7 Streifengrafik nicht gesetzt", TEIL.marker.region._textur,
        "Interface\\TargetingFrame\\UI-RaidTargetingIcons")
    pruefe("7 Marker nicht sichtbar", TEIL.marker.region._alpha, 1)

    -- KEIN MARKER: result ist Nilable = true, es kommt NICHTS -- und
    -- was nichts liefert, ist nicht geheim. Dann darf mit nil
    -- verglichen werden, und die Zelle wird NICHT neu gesetzt.
    welt.marker = {}
    TEIL.marker.region._zelle = nil
    Feuern("RAID_TARGET_UPDATE")
    pruefe("7 ohne Marker nicht unsichtbar", TEIL.marker.region._alpha, 0)
    pruefe("7 ohne Marker wurde doch eine Zelle gesetzt",
        TEIL.marker.region._zelle, nil)

    -- UND DAS ALPHA MUSS BEIM LOESEN ZURUECK AUF 1. Ein Teil, das hier
    -- auf 0 gesetzt wurde, liegt sonst mit Alpha 0 im Vorrat und ist
    -- bei der nächsten Verwendung unsichtbar -- ein Fehler, der wie
    -- "Indikator fehlt" aussieht und sich nur im Vorrat erklären
    -- lässt. Genau dafür trägt die Quelle den Haken "loesen".
    do
        local region = TEIL.marker.region
        pruefe("7 vor dem Lösen ist das Alpha nicht 0", region._alpha, 0)
        laeuft("7 Marker lösen", I.Loesen, TEIL.marker)
        pruefe("7 nach dem Lösen bleibt das Alpha auf 0",
            region._alpha, 1)
        -- Und wieder herrichten, damit die folgenden Abschnitte den
        -- Knopf unverändert finden. ALLE Teile neu holen: ein
        -- Neuaufbau nimmt sie aus dem Vorrat, und das sind andere
        -- Objekte als vorher.
        welt.marker = {["player"] = 3}
        laeuft("7 Knopf neu aufbauen", K.Auffrischen, knopf, "indikatoren")
        for _, name in ipairs(NEUN) do
            TEIL[name] = TeilVon(knopf, KENNUNG[name])
            wahr("7 nach dem Neuaufbau fehlt " .. name, TEIL[name] ~= nil)
        end
    end
    welt.marker = {["player"] = 3}
end

-------------------------------------------------
-- 8. zielzahl rechnet EINMAL je Ereignis
--
-- Die naheliegende Rechnung ist je Knopf eine Schleife über die
-- Gruppe: O(n*n) je Ereignis, im 40er-Schlachtzug 1600 Aufrufe. Die
-- Behauptung ist, dass es EINE Rechnung je Ereignis ist -- gezählt
-- werden die Aufrufe von UnitGUID.
--
-- Die Zahl: n Token der Gruppe (ihre Ziele) PLUS einer je Knopf (die
-- Kennung des Knopfcharakters). Ohne den Haken "vorher" wären es
-- n * Knöpfe.
-------------------------------------------------
if TEIL.zielzahl then
    local echt = u.UnitGUID
    local rufe = 0
    u.UnitGUID = function(...) rufe = rufe + 1 return echt(...) end

    local knoepfe = 0
    for _ in pairs(K.alle) do knoepfe = knoepfe + 1 end

    rufe = 0
    Feuern("UNIT_TARGET", "party3")
    local n = welt.gruppe
    local hoechstens = n + knoepfe
    if LAUT then
        print(string.format("   | zielzahl: %d UnitGUID-Aufrufe,"
            .. " %d Knöpfe, Gruppe %d (höchstens %d)",
            rufe, knoepfe, n, hoechstens))
    end
    wahr("8 zielzahl rechnet je Knopf neu (" .. rufe .. " Aufrufe,"
        .. " höchstens " .. hoechstens .. ")", rufe <= hoechstens)
    wahr("8 zielzahl rechnet gar nicht", rufe > 0)

    -- Und die Karte MUSS zwischen zwei Ereignissen neu gebaut werden:
    -- ohne den Haken "vorher" bliebe sie stehen und die Zahl veraltet.
    welt.guid["party2target"] = "G-OPFER"
    Feuern("UNIT_TARGET", "party3")
    pruefe("8 die Zielkarte wird nicht neu gebaut", Text("zielzahl"), "2")

    u.UnitGUID = echt
end

-- UND DER WEG, DEN ES NICHT GEBEN DARF: ist die Identität geheim,
-- wird NICHT gezählt und die Anzeige bleibt STEHEN.
if TEIL.zielzahl then
    welt.guid["playertarget"] = "G-OPFER"
    welt.guid["party1target"] = "G-OPFER"
    welt.guid["party2target"] = "G-ANDERER"
    Feuern("UNIT_TARGET", "party3")
    local vorher = Text("zielzahl")
    welt.identitaetGeheim = true
    laeuft("8 zielzahl geheim", Feuern, "UNIT_TARGET", "party3")
    pruefe("8 zielzahl geheim: die Anzeige bleibt nicht stehen",
        Text("zielzahl"), vorher)
    pruefe("8 die Zielkarte ist geheim gefüllt worden",
        Z.KarteBauen(), false)
    welt.identitaetGeheim = false
end

-- UND ALLEIN. GetNumGroupMembers gibt außerhalb jeder Gruppe 0, und
-- die Quelle fängt das ab: "SICH SELBST ZAEHLT MIT" steht als
-- Entscheidung im Code -- wer auf sein Ziel heilt, will sehen, dass er
-- es anvisiert hat. Ohne diese Behauptung bestand ein "return 0"
-- jeden Lauf, und allein in der Welt stand der Zähler auf 0, obwohl
-- man selbst zielte.
if TEIL.zielzahl then
    local vorherGruppe = welt.gruppe
    welt.gruppe = 0
    welt.guid = {["playertarget"] = "G-OPFER", ["player"] = "G-OPFER"}
    Z.KarteVeralten()
    laeuft("8 zielzahl allein", Feuern, "UNIT_TARGET", "player")
    pruefe("8 allein: der Spieler zählt sich selbst nicht",
        Text("zielzahl"), "1")

    -- Und wer allein ist und auf NIEMANDEN zielt, sieht 0 -- nicht
    -- die Zahl von vorhin.
    welt.guid = {["player"] = "G-OPFER"}
    Z.KarteVeralten()
    laeuft("8 zielzahl allein ohne Ziel", Feuern, "UNIT_TARGET", "player")
    pruefe("8 allein ohne Ziel: die Zahl von vorhin bleibt stehen",
        Text("zielzahl"), "0")
    welt.gruppe = vorherGruppe
end

-------------------------------------------------
-- 8b. JEDER MOEGLICHE GEHEIMWERT GEHT DURCH W.Lesbar
--
-- WARUM DAS EINE EIGENE BEHAUPTUNG BRAUCHT, und das ist die Grenze
-- dieses Pruefgeruests: ein Geheimwert ist hier die ZEICHENKETTE
-- "GEHEIM" (Kern/Werte.issecretvalue fragt genau darauf). In Lua 5.1
-- lässt sich nicht erreichen, dass "not wert" oder "wert == nil" auf
-- einer Zeichenkette WIRFT -- im Spiel tut es das, in der Attrappe
-- niemals. Ein nackter Wahrheitstest auf dem Markerindex wäre damit
-- NICHT an seinem Ergebnis zu erkennen: die Attrappe liefert beide
-- Male dasselbe Bild.
--
-- Darum wird hier nicht das Ergebnis gemessen, sondern DER WEG: wie
-- oft issecretvalue gefragt wurde. W.Lesbar ist die einzige Stelle in
-- Sana, die sie ruft. Wer den Riegel wegnimmt, fragt nicht mehr --
-- und genau das schlägt hier an.
-------------------------------------------------
do
    -- Gezaehlt wird IN DER ATTRAPPE (welt.geheimfragen) und nicht
    -- über ein Ersetzen von u.issecretvalue: Kern/Werte.lua merkt
    -- sich die Funktion beim LADEN in einem lokalen Namen, ein
    -- späteres Ersetzen in der Umgebung erreicht sie also nie. Genau
    -- daran ist die erste Fassung dieser Prüfung aufgelaufen -- sie
    -- zaehlte 0 und hätte jede Mutation bestanden.
    if TEIL.marker then
        local eintrag = V.Finden("gruppe", KENNUNG["marker"])
        welt.marker = {["player"] = 3}
        welt.geheimfragen = 0
        laeuft("8b Marker füllen", I.Fuellen, TEIL.marker, eintrag,
            "player", "gruppe")
        wahr("8b der Markerindex geht an W.Lesbar vorbei"
            .. " (" .. tostring(welt.geheimfragen)
            .. " Fragen an issecretvalue)", (welt.geheimfragen or 0) > 0)
    end

    if TEIL.zielzahl then
        local eintrag = V.Finden("gruppe", KENNUNG["zielzahl"])
        welt.guid = {["playertarget"] = "G-OPFER", ["player"] = "G-OPFER"}
        Z.KarteVeralten()
        welt.geheimfragen = 0
        laeuft("8b zielzahl füllen", I.Fuellen, TEIL.zielzahl, eintrag,
            "player", "gruppe")
        -- NACH DEM WERT GEFRAGT, nicht nach der Zahl der Fragen:
        -- "irgendetwas ging durch W.Lesbar" ist auch wahr, wenn die
        -- KENNUNG daran vorbeigeht -- es wird ja auch das Prädikat
        -- gefragt. Gemeint ist: GENAU DIESE Kennung, denn sie wird
        -- gleich ein Tabellenschlüssel, und ein Geheimwert als
        -- Schlüssel wirft.
        local gefragt = (welt.gefragt or {})["G-OPFER"] or 0
        wahr("8b die Zielkennung geht an W.Lesbar vorbei ("
            .. gefragt .. " Fragen nach G-OPFER)", gefragt > 0)
    end
end

-------------------------------------------------
-- 8b2. Ein Client OHNE das Prädikat, aber MIT Geheimwerten
--
-- Dann sagt C_Secrets.ShouldUnitIdentityBeSecret nichts (es gibt sie
-- nicht), und UnitGUID liefert trotzdem einen Geheimwert. Der einzige
-- Riegel, der dann noch greift, ist W.Lesbar vor dem
-- Tabellenschlüssel -- und ohne ihn wirft es im Spiel.
--
-- Das ist keine erfundene Lage: Sana fragt den Client und schließt
-- nicht aus der Version. Und es wird nach einem ZUSAMMENGESETZTEN
-- Token gefragt ("party1target"); dass das Prädikat dafür dieselbe
-- Antwort gibt wie UnitGUID, ist nicht belegt.
-------------------------------------------------
do
    local welt5 = {}
    for k, v in pairs(welt) do welt5[k] = v end
    welt5.rahmen = nil
    welt5.ohnePraedikat = true
    welt5.identitaetGeheim = true
    welt5.guid = {["playertarget"] = "G-OPFER", ["player"] = "G-OPFER"}
    local ok, S5, u5 = pcall(Stube.Laden, WURZEL, DATEIEN, welt5)
    if not ok then
        melde("8b2 Laden ohne das Prädikat wirft: " .. tostring(S5))
    else
        local I5 = S5.rahmen.indikator
        local Z5 = S5.module.zustand
        local eltern = u5.CreateFrame("Frame")
        local e = {kennung = "z", art = "text", quelle = "zielzahl",
            anker = "CENTER", x = 0, y = 0, breite = 0, hoehe = 12,
            farbe = {1, 1, 1, 1}, an = true}
        local t = I5.Anlegen(eltern, e)
        if t then
            I5.Stellen(t, e, eltern)
            t.region._text = "vorher"
            Z5.KarteVeralten()
            laeuft("8b2 zielzahl ohne Prädikat, geheime Kennung",
                I5.Fuellen, t, e, "player", "gruppe")
            pruefe("8b2 ohne Prädikat wurde doch gezählt",
                t.region._text, "vorher")
            Z5.KarteVeralten()
            pruefe("8b2 die Zielkarte gilt, obwohl alles geheim ist",
                Z5.KarteBauen(), false)
        end
    end
end

-------------------------------------------------
-- 8c. Ein moeglicher Geheimwert bei der Bereitschaftspruefung
--
-- GetReadyCheckStatus ist NICHT dokumentiert. Ob die Rückgabe geheim
-- sein kann, ist damit offen -- behandelt wird sie wie ein moeglicher
-- Geheimwert. Für das SYMBOL muss gewählt werden, und wählen heißt
-- vergleichen: also erst W.Lesbar, und ist der Stand geheim, bleibt
-- die Anzeige STEHEN. Ohne den Riegel wäre der Atlas nil und das
-- Symbol verschwunden.
-------------------------------------------------
if TEIL.bereit then
    welt.bereitGeheim = false
    welt.bereit = "notready"
    Feuern("READY_CHECK")
    pruefe("8c bereit vor dem Geheimwert", Atlas("bereit"),
        "UI-LFG-DeclineMark-Raid")

    welt.bereitGeheim = true
    laeuft("8c bereit geheim", Feuern, "READY_CHECK")
    pruefe("8c bereit geheim: der Atlas hat sich geändert",
        Atlas("bereit"), "UI-LFG-DeclineMark-Raid")
    pruefe("8c bereit geheim: das Symbol ist verschwunden",
        TEIL.bereit.region._alpha, 1)

    -- Als TEXT geht derselbe Wert UNANGESEHEN durch -- dort ist nichts
    -- zu wählen.
    local eintrag = V.Finden("gruppe", KENNUNG["bereit"])
    local eltern = u.CreateFrame("Frame")
    local text = {kennung = "bt", art = "text", quelle = "bereit",
        anker = "CENTER", x = 0, y = 0, breite = 0, hoehe = 12,
        farbe = {1, 1, 1, 1}, an = true}
    local teil = I.Anlegen(eltern, text)
    if teil then
        I.Stellen(teil, text, eltern)
        laeuft("8c bereit als Text, geheim", I.Fuellen, teil, text,
            "player", "gruppe")
        pruefe("8c bereit als Text: der Geheimwert kommt nicht an",
            teil.region._text, "GEHEIM")
        I.Loesen(teil)
    end
    welt.bereitGeheim = false
    if eintrag then end
end

-------------------------------------------------
-- 8d. Zwei Clients, denen etwas FEHLT
--
-- Zwei Lagen, die nicht dasselbe sind und darum zwei Riegel brauchen:
--
--   * Kein UnitIsGroupLeader. Dann gibt W.Ruf nil, und nil in
--     SetAlphaFromBoolean wirft (Nilable = false) -- der Rückfall
--     auf SetAlpha muss greifen.
--   * Kein UnitGUID. Dann lässt sich die ZIELKARTE gar nicht bauen,
--     während die Identität des Charakters durchaus lesbar ist. Ohne
--     eigenen Riegel stuende dort eine 0, und "niemand zielt auf dich"
--     ist etwas anderes als "ich weiß es nicht".
-------------------------------------------------
do
    local welt4 = {}
    for k, v in pairs(welt) do welt4[k] = v end
    welt4.rahmen = nil
    welt4.ohneAnfuehrer = true
    welt4.ohneGuid = true
    local ok, S4, u4 = pcall(Stube.Laden, WURZEL, DATEIEN, welt4)
    if not ok then
        melde("8d Laden ohne UnitIsGroupLeader wirft: " .. tostring(S4))
    else
        local I4 = S4.rahmen.indikator
        local eltern = u4.CreateFrame("Frame")

        local e1 = {kennung = "a", art = "symbol", quelle = "anfuehrer",
            anker = "CENTER", x = 0, y = 0, breite = 16, hoehe = 16,
            farbe = {1, 1, 1, 1}, an = true}
        local t1 = I4.Anlegen(eltern, e1)
        if t1 then
            I4.Stellen(t1, e1, eltern)
            t1.region._alpha = 0.5
            t1.region._alphaBool = nil
            laeuft("8d anführer ohne die Funktion", I4.Fuellen, t1, e1,
                "player", "gruppe")
            pruefe("8d ohne UnitIsGroupLeader kam ein nil in die Maschine",
                t1.region._alphaBool, nil)
            pruefe("8d ohne UnitIsGroupLeader kein Rückfall auf SetAlpha",
                t1.region._alpha, 0)
        end

        local e2 = {kennung = "z", art = "text", quelle = "zielzahl",
            anker = "CENTER", x = 0, y = 0, breite = 0, hoehe = 12,
            farbe = {1, 1, 1, 1}, an = true}
        local t2 = I4.Anlegen(eltern, e2)
        if t2 then
            I4.Stellen(t2, e2, eltern)
            t2.region._text = "vorher"
            laeuft("8d zielzahl ohne UnitGUID", I4.Fuellen, t2, e2,
                "player", "gruppe")
            pruefe("8d ohne UnitGUID steht eine erfundene Zahl da",
                t2.region._text, "vorher")
        end
    end
end

-------------------------------------------------
-- 8e. EIN Mitglied der Gruppe ist nicht zu lesen -- ich aber schon
--
-- Das ist die Lage, in der die beiden Riegel in ZielzahlFuellen
-- auseinandergehen: die Zielkarte lässt sich NICHT bauen (ein Token
-- liefert einen Geheimwert), die Kennung des Knopfcharakters ist aber
-- lesbar. Ohne den Riegel "KarteBauen" stuende dort eine 0 -- und
-- "niemand zielt auf dich" ist etwas anderes als "ich weiß es
-- nicht". Die Geheimhaltung gilt je Charakter
-- (ShouldUnitIdentityBeSecret nimmt einen Token), die Lage ist also
-- die des Spiels und keine erfundene.
-------------------------------------------------
if TEIL.zielzahl then
    local eintrag = V.Finden("gruppe", KENNUNG["zielzahl"])
    welt.identitaetGeheim = nil
    welt.guid = {["playertarget"] = "G-OPFER", ["player"] = "G-OPFER",
                 ["party2target"] = "G-OPFER"}
    Z.KarteVeralten()
    laeuft("8e zielzahl lesbar füllen", I.Fuellen, TEIL.zielzahl, eintrag,
        "player", "gruppe")
    pruefe("8e zielzahl vor dem Geheimnis", Text("zielzahl"), "2")

    -- NUR dieser eine Token ist geheim. "player" bleibt lesbar.
    welt.identitaetGeheim = {["party2target"] = true}
    Z.KarteVeralten()
    laeuft("8e zielzahl mit einem geheimen Token", I.Fuellen, TEIL.zielzahl,
        eintrag, "player", "gruppe")
    pruefe("8e ein geheimer Token ergibt eine zu kleine Zahl",
        Text("zielzahl"), "2")
    Z.KarteVeralten()
    pruefe("8e die Zielkarte gilt trotz eines geheimen Tokens",
        Z.KarteBauen(), false)
    welt.identitaetGeheim = nil
end

-------------------------------------------------
-- 9. Die Vorschau fasst keine Charakter an
--
-- Ohne Charakter kommen ausschliesslich die festen Beispielwerte: ein
-- SetText mit einem Geheimwert auf einer Vorschau macht deren Anker
-- geheim, und danach kann der Designer keine Position mehr auslesen.
-------------------------------------------------
do
    local eltern = u.CreateFrame("Frame")
    for _, name in ipairs(NEUN) do
        local eintrag = V.Finden("gruppe", KENNUNG[name])
        if eintrag then
            local teil = I.Vorschau(eltern, eintrag, eltern, "gruppe")
            wahr("9 " .. name .. ": keine Vorschau", teil ~= nil)
            if teil and eintrag.art == "text" then
                pruefe("9 " .. name .. ": Vorschau ohne Text",
                    teil.region._text, I.Beispiel(name))
            end
            if teil then I.Loesen(teil) end
        end
    end
end

-------------------------------------------------
-- 10. Ein Client, der ein Ereignis nicht kennt
--
-- Fragen, nicht aus der Version schließen. Kern/Faehigkeiten
-- .EreignisGilt beantwortet es, und ein Ereignis, das es nicht gibt,
-- darf nicht angemeldet werden -- RegisterEvent wirft darauf.
-------------------------------------------------
do
    local welt2 = {}
    for k, v in pairs(welt) do welt2[k] = v end
    welt2.rahmen = nil
    welt2.ungueltig = {["PLAYER_ROLES_ASSIGNED"] = true,
                       ["UNIT_CLASSIFICATION_CHANGED"] = true}
    local ok, S2 = pcall(Stube.Laden, WURZEL, DATEIEN, welt2)
    if not ok then
        melde("10 Laden ohne PLAYER_ROLES_ASSIGNED wirft: " .. tostring(S2))
    else
        local Z2 = S2.module.zustand
        local e = Z2.GueltigeEreignisse("rolle")
        local karte = {}
        for _, x in ipairs(e) do karte[x] = true end
        pruefe("10 PLAYER_ROLES_ASSIGNED gilt doch",
            karte["PLAYER_ROLES_ASSIGNED"], nil)
        pruefe("10 GROUP_ROSTER_UPDATE ist mitgefallen",
            karte["GROUP_ROSTER_UPDATE"], true)
        pruefe("10 einstufung hat noch ein Ereignis",
            #Z2.GueltigeEreignisse("einstufung"), 0)
        -- Und der Rest muss stehen: ein fehlendes Ereignis nimmt nur
        -- SICH mit.
        pruefe("10 marker hat sein Ereignis verloren",
            #Z2.GueltigeEreignisse("marker"), 1)
    end
end

-------------------------------------------------
-- 11. Ein Client ohne die Rollen-API und ohne GetReadyCheckStatus
--
-- UnitFrameUtil.GetUnitRoleIconDisplayInfo ist Blizzards eigene
-- Schnittstelle -- aber dass es sie auf BEIDEN Clients gibt, ist
-- nicht belegt (sie steht in keiner Dokumentationsdatei, nur im
-- Quellcode). Also muss es ohne sie gehen.
-------------------------------------------------
do
    local welt3 = {}
    for k, v in pairs(welt) do welt3[k] = v end
    welt3.rahmen = nil
    welt3.ohneRollenAPI = true
    welt3.ohneBereit = true
    local ok, S3, u3 = pcall(Stube.Laden, WURZEL, DATEIEN, welt3)
    if not ok then
        melde("11 Laden ohne Rollen-API wirft: " .. tostring(S3))
    else
        local I3 = S3.rahmen.indikator
        local eltern = u3.CreateFrame("Frame")
        for _, name in ipairs({"rolle", "bereit"}) do
            local eintrag = {kennung = name, art = "symbol", quelle = name,
                anker = "CENTER", x = 0, y = 0, breite = 16, hoehe = 16,
                farbe = {1, 1, 1, 1}, an = true}
            local teil = I3.Anlegen(eltern, eintrag)
            wahr("11 " .. name .. ": kein Teil", teil ~= nil)
            if teil then
                I3.Stellen(teil, eintrag, eltern)
                laeuft("11 " .. name .. " ohne API füllen",
                    I3.Fuellen, teil, eintrag, "player", "gruppe")
            end
        end
    end
end

-------------------------------------------------
-- 12. Der Bericht läuft und sagt etwas
-------------------------------------------------
do
    local ok, zeilen = pcall(Z.Bericht)
    if not ok then
        melde("12 /sana zustand wirft: " .. tostring(zeilen))
    else
        wahr("12 der Bericht ist leer", type(zeilen) == "table" and #zeilen > 5)
        if LAUT and type(zeilen) == "table" then
            for _, z in ipairs(zeilen) do print("   | " .. z) end
        end
    end
    laeuft("12 /sana zustand", u.SlashCmdList["SANA"], "zustand")
end

print("---- zustand_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
