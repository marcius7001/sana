--[==[
Trockenlauf 0.168.9: Last im Schlachtzug (Revision von 0.168.1, Block 4).

  1. Ein Gruppenereignis, das nichts ändert, frischt keinen Knopf voll
     auf und meldet keine Größe (Fund 4.2).
  2. Ein anderer hinter demselben Token wird voll aufgefrischt.
  3. Ohne lesbare Kennung oder ohne Klasse bleibt es beim Alten.
  4. Ändert die Vorlage sich, meldet das Auslegen die Größe trotzdem.
  5. UNIT_HEALTH für eine Einheit ohne Knopf fragt nichts (Fund 4.11).
  6. Der Bufftracker hört bei fremden Einheiten und ausgeschaltet weg
     (Fund 4.10).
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
    klasseName = "Priester",
    kraftTyp = 0, kraftToken = "MANA", zeiger = {0, 0}, zeit = 100,
    keineVorlagen = KARG, verbunden = true, rolle = "HEALER",
    zauberBekannt = {}, zauberImBuch = {},
    guid = {player = "Player-1-A", party1 = "Player-1-B", party2 = "Player-1-C",
        party3 = "Player-1-D", party4 = "Player-1-E"}}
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
local K, V = S.rahmen.knopf, S.kern.vorlage
local Kampf = S.kern.kampf
Kampf.Nachholen()

local function Knopf(token)
    for k in pairs(K.alle) do
        if k.zustand.charakter == token and k.rahmen == "gruppe" then return k end
    end
end

-- EIN ZAEHLMODUL: sieht jedes Auffrischen, das Rahmen/Knopf verteilt.
local rufe = {}
K.ModulAnmelden("lastprobe", nil, function(knopf, charakter, was)
    rufe[#rufe + 1] = {knopf = knopf, was = was}
end)
-- Der Zähler muss zählen, sonst wäre jede Null unten wertlos.
for k in pairs(K.alle) do
    if k.zustand.charakter == "party1" and k.rahmen == "gruppe" then K.Auffrischen(k) end
end
if #rufe == 0 then print("FEHLER: 0 das Zählmodul sieht kein Auffrischen") os.exit(1) end
local function Zahl(knopf, was)
    local n = 0
    for _, r in ipairs(rufe) do
        if r.knopf == knopf and ((was == "voll" and r.was == nil) or r.was == was) then
            n = n + 1
        end
    end
    return n
end

local p1 = Knopf("party1")
wahr("0 kein Gruppenknopf für party1", p1 ~= nil)
if not p1 then print("---- last_dry: " .. (fehler + 1) .. " Fehler") os.exit(1) end

-------------------------------------------------
-- 1. Ein Gruppenereignis ohne Änderung
-------------------------------------------------
do
    pruefe("1 der Knopf hat sich nicht gemerkt, wer auf ihm steht",
        p1.zustand.wer, "Player-1-B")
    rufe = {}
    Feuern("GROUP_ROSTER_UPDATE")
    Feuern("PLAYER_ROLES_ASSIGNED")
    Kampf.Nachholen()
    -- VOLL AUFGEFRISCHT WIRD WIEDER IMMER (0.168.18): das Überspringen
    -- aus 0.168.9 ließ nach Ladebildschirm und Gruppenereignis alten
    -- Stand stehen. Gespart wird nur noch "groesse".
    wahr("1 ein Gruppenereignis frischt den Knopf nicht mehr voll auf",
        Zahl(p1, "voll") > 0)
    pruefe("1 ein Gruppenereignis ohne Änderung meldet die Größe neu",
        Zahl(p1, "groesse"), 0)
    -- Über alle fünf: nichts.
    local groesse = 0
    for _, r in ipairs(rufe) do
        if r.was == "groesse" then groesse = groesse + 1 end
    end
    pruefe("1 irgendein Knopf bekam \"groesse\"", groesse, 0)
end

-------------------------------------------------
-- 2. Ein anderer hinter demselben Token
-------------------------------------------------
do
    welt.guid.party1 = "Player-1-NEU"
    rufe = {}
    Feuern("GROUP_ROSTER_UPDATE")
    Kampf.Nachholen()
    wahr("2 ein neuer Charakter auf demselben Token wurde nicht aufgefrischt",
        Zahl(p1, "voll") > 0)
    pruefe("2 der Knopf kennt den Neuen nicht", p1.zustand.wer, "Player-1-NEU")
    local p2 = Knopf("party2")
    wahr("2 der Nachbar wurde nicht aufgefrischt", Zahl(p2, "voll") > 0)

    -- AUCH IM KAMPF: der Wechsel bei gleichem Token ist dort der
    -- Normalfall (0.168.8), und die Wache darf ihn nicht schlucken.
    welt.kampf = true
    welt.guid.party1 = "Player-1-KAMPF"
    rufe = {}
    Feuern("GROUP_ROSTER_UPDATE")
    wahr("2 im Kampf wurde der Neue auf demselben Token nicht aufgefrischt",
        Zahl(p1, "voll") > 0)
    rufe = {}
    Feuern("GROUP_ROSTER_UPDATE")
    pruefe("2 im Kampf frischt ein Ereignis ohne Änderung voll auf",
        Zahl(p1, "voll"), 0)
    welt.kampf = false
    Feuern("PLAYER_REGEN_ENABLED")
    Kampf.Nachholen()
end

-------------------------------------------------
-- 3. Unbekannt ist nie "derselbe"
-------------------------------------------------
do
    local alt = welt.guid
    welt.guid = nil
    Feuern("GROUP_ROSTER_UPDATE")
    Kampf.Nachholen()
    pruefe("3 ohne Kennung merkt sich der Knopf trotzdem jemanden",
        p1.zustand.wer, nil)
    rufe = {}
    Feuern("GROUP_ROSTER_UPDATE")
    Kampf.Nachholen()
    wahr("3 ohne lesbare Kennung wird nicht mehr aufgefrischt",
        Zahl(p1, "voll") > 0)
    welt.guid = alt

    -- Kennung da, Klasse noch nicht: Farbe und Klassensymbol kämen nie.
    welt.klassen = {party1 = false}
    local echt = u.UnitClass
    u.UnitClass = function(e) if e == "party1" then return nil, nil end return echt(e) end
    Feuern("GROUP_ROSTER_UPDATE")
    Kampf.Nachholen()
    rufe = {}
    Feuern("GROUP_ROSTER_UPDATE")
    Kampf.Nachholen()
    wahr("3 ohne Klasse gilt der Knopf als bekannt -- die Farbe käme nie nach",
        Zahl(p1, "voll") > 0)
    u.UnitClass = echt
    welt.klassen = nil
    Feuern("GROUP_ROSTER_UPDATE")
    Kampf.Nachholen()
end

-------------------------------------------------
-- 4. Die Vorlage ändert sich: das Auslegen meldet trotzdem
-------------------------------------------------
do
    rufe = {}
    V.Geaendert("gruppe")
    Kampf.Nachholen()
    wahr("4 nach einer Vorlagenänderung kommt kein \"groesse\" mehr"
        .. " -- Heilvorschau und Auren bauen darauf neu", Zahl(p1, "groesse") > 0)
end

-------------------------------------------------
-- 5. UNIT_HEALTH für eine Einheit ohne Knopf
-------------------------------------------------
do
    local gefragt = {}
    local echtTot, echtGeist = u.UnitIsDeadOrGhost, u.UnitIsDead
    local function Zaehler(echt)
        return function(e, ...)
            gefragt[e] = (gefragt[e] or 0) + 1
            if echt then return echt(e, ...) end
        end
    end
    u.UnitIsDeadOrGhost = Zaehler(echtTot)
    u.UnitIsDead = Zaehler(echtGeist)
    local leben = u.UnitHealth
    u.UnitHealth = Zaehler(leben)
    Feuern("UNIT_HEALTH", "nameplate7")
    Feuern("UNIT_MAXHEALTH", "nameplate7")
    pruefe("5 für eine Einheit ohne Knopf wird trotzdem gefragt",
        gefragt["nameplate7"], nil)
    Feuern("UNIT_HEALTH", "party1")
    wahr("5 für eine Einheit MIT Knopf wird nicht mehr gefragt -- der Fall prüft nichts",
        (gefragt["party1"] or 0) > 0)
    u.UnitIsDeadOrGhost, u.UnitIsDead, u.UnitHealth = echtTot, echtGeist, leben
end

-------------------------------------------------
-- 6. Der Bufftracker
-------------------------------------------------
do
    local B = S.module.bufftracker
    wahr("6 kein Bufftracker", type(B) == "table" and type(B.An) == "function")
    if type(B) == "table" and type(B.An) == "function" then
        -- Gemessen wird am Taktgeber: trägt er ein OnUpdate, ist ein
        -- Durchlauf vorgemerkt.
        local tg = B.taktgeber
        local function Laeuft() return tg._skripte.OnUpdate ~= nil end
        local function Leeren() tg:SetScript("OnUpdate", nil) end
        -- wartet steht im Modul; ein Takt räumt es ab.
        if Laeuft() then tg._skripte.OnUpdate(tg, 10) end
        local an = B.An()
        if an then
            Feuern("UNIT_AURA", "nameplate3")
            Feuern("UNIT_AURA", "target")
            pruefe("6 eine fremde Einheit stößt den Tracker an", Laeuft(), false)
            Feuern("UNIT_AURA", "party1")
            pruefe("6 ein Gruppenmitglied stößt den Tracker nicht mehr an",
                Laeuft(), true)
            if Laeuft() then tg._skripte.OnUpdate(tg, 10) end
            Feuern("UNIT_AURA", "raid17")
            pruefe("6 ein Schlachtzugsmitglied stößt den Tracker nicht an",
                Laeuft(), true)
            if Laeuft() then tg._skripte.OnUpdate(tg, 10) end
            B.Umschalten(false)
            if Laeuft() then tg._skripte.OnUpdate(tg, 10) end
        end
        pruefe("6 der Tracker ist nicht aus", B.An(), false)
        Feuern("UNIT_AURA", "party1")
        pruefe("6 ausgeschaltet stößt UNIT_AURA den Tracker an", Laeuft(), false)
        if an then B.Umschalten(true) end
        print("    Bufftracker im Lauf: " .. (an and "an" or "aus"))
    end
end

-------------------------------------------------
-- 7. Zweite Revision (0.168.18)
-------------------------------------------------
do
    -- a) NACH EINEM LADEBILDSCHIRM wird nichts gespart: auch "groesse".
    rufe = {}
    Feuern("PLAYER_ENTERING_WORLD", false, false)
    Kampf.Nachholen()
    wahr("7a nach dem Ladebildschirm kein volles Auffrischen", Zahl(p1, "voll") > 0)
    wahr("7a nach dem Ladebildschirm kein \"groesse\"", Zahl(p1, "groesse") > 0)

    -- b) DIE VERWAISTE VORMERKUNG. Im Kampf geht einer (der Knopf soll
    -- geleert werden -- vorgemerkt), im selben Kampf kommt Ersatz auf
    -- denselben Token. Nach dem Kampf darf der Knopf NICHT leer sein.
    local letzter
    for k in pairs(K.alle) do
        if k.rahmen == "gruppe" and k.zustand.charakter == "party4" then letzter = k end
    end
    wahr("7b kein Knopf für party4", letzter ~= nil)
    if letzter then
        welt.kampf = true
        welt.gruppe = 4
        Feuern("GROUP_ROSTER_UPDATE")
        welt.gruppe = 5
        welt.guid.party4 = "Player-1-ERSATZ"
        rufe = {}
        Feuern("GROUP_ROSTER_UPDATE")
        wahr("7b der Ersatz wurde im Kampf nicht aufgefrischt", Zahl(letzter, "voll") > 0)
        welt.kampf = false
        Feuern("PLAYER_REGEN_ENABLED")
        Kampf.Nachholen()
        pruefe("7b nach dem Kampf ist der besetzte Knopf leer",
            letzter.zustand.charakter, "party4")
        pruefe("7b nach dem Kampf ist der besetzte Knopf versteckt", letzter:IsShown(), true)
        pruefe("7b das Attribut unit ist weg", letzter:GetAttribute("unit"), "party4")
    end

    -- c) EIN ANDERER TOKEN VERLANGT, im Kampf: der Knopf behält seinen
    -- alten Token -- und zeigt, wer JETZT darauf steht.
    local k1 = Knopf("party1")
    if k1 then
        welt.kampf = true
        welt.guid.party1 = "Player-1-NACHRUECKER"
        rufe = {}
        K.Charakter(k1, "party2")       -- die Sortierung will ihn woanders
        wahr("7c der Nachrücker auf dem alten Token wurde nicht aufgefrischt",
            Zahl(k1, "voll") > 0)
        pruefe("7c der Knopf hat im Kampf den Token gewechselt",
            k1.zustand.charakter, "party1")
        pruefe("7c der Knopf kennt den Nachrücker nicht", k1.zustand.wer, "Player-1-NACHRUECKER")
        rufe = {}
        K.Charakter(k1, "party2")
        pruefe("7c ohne Wechsel wurde wieder aufgefrischt", Zahl(k1, "voll"), 0)
        -- zurück: die Vormerkung auf party2 wird verworfen
        K.Charakter(k1, "party1")
        welt.kampf = false
        Feuern("PLAYER_REGEN_ENABLED")
        Kampf.Nachholen()
        pruefe("7c nach dem Kampf steht der Knopf auf dem falschen Token",
            k1.zustand.charakter, "party1")
    end

    -- d) WIEDER BESETZT: ein Knopf, der leer war, bekommt "groesse".
    local frei
    for k in pairs(K.alle) do
        if k.rahmen == "gruppe" and k.zustand.charakter == "party4" then frei = k end
    end
    if frei then
        welt.gruppe = 4
        Feuern("GROUP_ROSTER_UPDATE"); Kampf.Nachholen()
        pruefe("7d der Knopf ist nicht leer", frei.zustand.charakter, nil)
        welt.gruppe = 5
        rufe = {}
        Feuern("GROUP_ROSTER_UPDATE"); Kampf.Nachholen()
        wahr("7d der wieder besetzte Knopf bekam kein \"groesse\"", Zahl(frei, "groesse") > 0)
    end
end

print("---- last_dry: " .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
