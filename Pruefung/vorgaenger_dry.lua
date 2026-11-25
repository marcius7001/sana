--[==[
Trockenlauf 0.168.21: wechselt IM KAMPF die Person hinter einem Token,
zeigen Tanks, Begleiter und eigene Fenster sie sofort (zweite Revision,
Prüfer 1, 3.6; sein Beleg 16).

Diese drei Rahmenarten schieben ihr ganzes Aufbauen im Kampf auf. Bis
0.168.20 geschah bis zum Kampfende nichts: ein Hexenmeister ruft einen
anderen Dämon, der Begleiterknopf nennt den alten.

  1. Tanks und eigene Fenster: GROUP_ROSTER_UPDATE im Kampf, andere
     Person auf party1.
  2. Begleiter: UNIT_PET im Kampf, anderes Tier auf partypet2.
  3. Dieselbe Person: nichts wird aufgefrischt (keine Last im Kampf).
  4. Nichts davon fasst etwas Geschütztes an.
  5. K.Nachsehen an einem leeren Knopf tut nichts.
  6. Außerhalb des Kampfes (0.168.22): ein Gruppenereignis ohne
     Änderung meldet kein "groesse"; Personenwechsel, Vorlagenänderung,
     Ladebildschirm und Einstellungen wirken weiter.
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
-- Je Einheit eine eigene Person: die Attrappe gibt sonst allen dasselbe.
local leute = {player = {"Ich", "HEALER", "Player-1-A", "PRIEST"},
    party1 = {"Tank", "TANK", "Player-1-B", "WARRIOR"},
    party2 = {"Magier", "DAMAGER", "Player-1-C", "MAGE"},
    party3 = {"Heilerin", "HEALER", "Player-1-D", "DRUID"},
    party4 = {"Schurke", "DAMAGER", "Player-1-E", "ROGUE"},
    partypet2 = {"Wasserelementar", "NONE", "Pet-1", "MAGE"},
    pet = {"MeinTier", "NONE", "Pet-0", "WARRIOR"}}
u.UnitName = function(e) return leute[e] and leute[e][1] or nil end
u.UnitGroupRolesAssigned = function(e) return leute[e] and leute[e][2] or "NONE" end
u.UnitGUID = function(e) return leute[e] and leute[e][3] or nil end
u.UnitClass = function(e) if leute[e] then return leute[e][4], leute[e][4] end end
u.UnitExists = function(e) return leute[e] ~= nil end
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
local K, Kampf = S.rahmen.knopf, S.kern.kampf
local Tk, Bg = S.rahmen.gruppentanks, S.rahmen.gruppenbegleiter
for _, M in ipairs({Tk, Bg}) do
    M.Stellen("an", true) M.Stellen("inGruppe", true)
end
-- Ein eigenes Fenster, als Kopie der Gruppe.
local Eg = S.rahmen.eigen
local eigenOk = Eg.Neu("Probe", "gruppe")
Kampf.Nachholen()
Feuern("GROUP_ROSTER_UPDATE")
Feuern("UNIT_PET", "party2")
Kampf.Nachholen()

local function Knopf(art, token)
    for k in pairs(K.alle) do
        if k.rahmen == art and k.zustand.charakter == token then return k end
    end
end
local tank, tier = Knopf("gruppentanks", "party1"), Knopf("gruppenbegleiter", "partypet2")
local eigen = nil
for k in pairs(K.alle) do
    if type(k.rahmen) == "string" and k.rahmen:find("^eigen") and k.zustand.charakter == "party1" then eigen = k end
end
wahr("0 kein Knopf eines eigenen Fensters auf party1 -- der Lauf prüfte nichts (Neu: "
    .. tostring(eigenOk) .. ")", eigen ~= nil)
wahr("0 kein Tankknopf auf party1 -- der Lauf prüfte nichts", tank ~= nil)
wahr("0 kein Begleiterknopf auf partypet2 -- der Lauf prüfte nichts", tier ~= nil)

-- Volles Auffrischen je Knopf zählen (was == nil).
local voll, gross = {}, {}
K.ModulAnmelden("vorgaengerprobe", nil, function(knopf, charakter, was)
    if was == nil then voll[knopf] = (voll[knopf] or 0) + 1 end
    if was == "groesse" then gross[knopf] = (gross[knopf] or 0) + 1 end
end)
local function Voll(k) return voll[k] or 0 end
local function Gross(k) return gross[k] or 0 end

-------------------------------------------------
-- 6. AUSSERHALB DES KAMPFES (0.168.22, zweite Revision, Prüfer 1, 3.8):
-- ein Gruppenereignis ohne Änderung meldet kein "groesse" mehr -- der
-- teure Weg über Auren und Heilvorschau, bei jedem Knopf dieser drei
-- Rahmenarten. Und was dieses "groesse" bisher mit abdeckte, bleibt:
-- ein Personenwechsel, eine Vorlagenänderung, der Ladebildschirm.
-------------------------------------------------
if tank and tier then
    local alle = {tank, tier, eigen}
    -- a) Nichts hat sich geändert.
    voll, gross = {}, {}
    Feuern("GROUP_ROSTER_UPDATE")
    Feuern("UNIT_PET", "party2")
    Kampf.Nachholen()
    for _, k in ipairs(alle) do
        pruefe("6a " .. tostring(k.rahmen) .. ": \"groesse\" ohne Änderung", Gross(k), 0)
        pruefe("6a " .. tostring(k.rahmen) .. ": voll aufgefrischt ohne Änderung", Voll(k), 0)
    end
    -- b) Ein anderer hinter demselben Token: voll auffrischen.
    local alt1, alt2 = leute.party1, leute.partypet2
    leute.party1 = {"Zweittank", "TANK", "Player-1-ZWEI", "DRUID"}
    leute.partypet2 = {"Sukkubus", "NONE", "Pet-ZWEI", "WARLOCK"}
    voll, gross = {}, {}
    Feuern("GROUP_ROSTER_UPDATE")
    Feuern("UNIT_PET", "party2")
    Kampf.Nachholen()
    wahr("6b Tanks: ein anderer auf party1 und der Knopf zeigt den Vorgänger", Voll(tank) > 0)
    wahr("6b Begleiter: ein anderes Tier und der Knopf zeigt das alte", Voll(tier) > 0)
    if eigen then
        wahr("6b eigenes Fenster: ein anderer auf party1 und der Knopf zeigt den Vorgänger",
            Voll(eigen) > 0)
    end
    leute.party1, leute.partypet2 = alt1, alt2
    Feuern("GROUP_ROSTER_UPDATE")
    Feuern("UNIT_PET", "party2")
    Kampf.Nachholen()
    -- c) Die Vorlage ändert sich: "groesse" kommt, auch bei gleicher Größe.
    local Vl = S.kern.vorlage
    for _, k in ipairs(alle) do
        voll, gross = {}, {}
        Vl.Geaendert(k.rahmen)
        Kampf.Nachholen()
        wahr("6c " .. tostring(k.rahmen) .. ": nach einer Vorlagenänderung kein \"groesse\" -- "
            .. "Heilvorschau und Auren kennen sie nie", Gross(k) > 0)
    end
    -- d) Nach einem Ladebildschirm: voll.
    voll, gross = {}, {}
    Feuern("PLAYER_ENTERING_WORLD", false, false)
    Kampf.Nachholen()
    for _, k in ipairs(alle) do
        wahr("6d " .. tostring(k.rahmen) .. ": nach dem Ladebildschirm kein \"groesse\"", Gross(k) > 0)
    end
    -- e) Einstellung geändert (Abstand): die Größe bleibt, gemeldet wird trotzdem.
    voll, gross = {}, {}
    Tk.Stellen("abstandX", 7)
    Kampf.Nachholen()
    wahr("6e Tanks: nach einer Einstellung kein \"groesse\"", Gross(tank) > 0)
    Tk.Stellen("abstandX", 3)
    Kampf.Nachholen()
    voll, gross = {}, {}
end

if tank and tier then
    Feuern("PLAYER_REGEN_DISABLED")
    welt.kampf = true
    local vorher = #(Stube.verboten or {})

    -- 3. Dieselbe Person: nichts.
    voll = {}
    Feuern("GROUP_ROSTER_UPDATE")
    Feuern("UNIT_PET", "party2")
    pruefe("3 derselbe Tank wurde im Kampf aufgefrischt", Voll(tank), 0)
    pruefe("3 dasselbe Tier wurde im Kampf aufgefrischt", Voll(tier), 0)

    -- 1. Ein anderer Tank auf party1.
    leute.party1 = {"Ersatztank", "TANK", "Player-1-NEU", "PALADIN"}
    Feuern("GROUP_ROSTER_UPDATE")
    wahr("1 ein anderer Tank auf party1: der Knopf zeigt bis zum Kampfende den Vorgänger",
        Voll(tank) > 0)
    pruefe("1 der Knopf hat im Kampf den Token gewechselt", tank.zustand.charakter, "party1")
    pruefe("1 der Nachbar (Begleiter) wurde mit aufgefrischt", Voll(tier), 0)
    if eigen then
        wahr("1 eigenes Fenster: der Knopf zeigt bis zum Kampfende den Vorgänger", Voll(eigen) > 0)
    end
    -- Und danach wieder Ruhe.
    voll = {}
    Feuern("GROUP_ROSTER_UPDATE")
    pruefe("1 beim nächsten Ereignis wurde derselbe noch einmal aufgefrischt", Voll(tank), 0)

    -- 2. Ein anderes Tier auf partypet2.
    leute.partypet2 = {"Teufelswache", "NONE", "Pet-NEU", "WARLOCK"}
    Feuern("UNIT_PET", "party2")
    wahr("2 ein anderes Tier auf partypet2: der Knopf zeigt bis zum Kampfende das alte",
        Voll(tier) > 0)
    pruefe("2 der Tank wurde mit aufgefrischt", Voll(tank), 0)

    -- 4. Nichts Geschütztes.
    for i = vorher + 1, #(Stube.verboten or {}) do
        melde("4 gesperrte Handlung im Kampf: " .. tostring(Stube.verboten[i]))
    end
    welt.kampf = false
    Feuern("PLAYER_REGEN_ENABLED")
    Kampf.Nachholen()
    pruefe("4 nach dem Kampf steht der Tankknopf nicht mehr auf party1",
        tank.zustand.charakter, "party1")
end

-------------------------------------------------
-- 7. DIE KLASSE KOMMT SPAETER (0.168.24). Gemeldet: ein Paladin, beim
-- Einladen außer Reichweite, stand mit falscher Farbe da, bis /reload.
-- Der Client kennt erst nur den Token; kommt die Klasse nach, meldet er
-- UNIT_NAME_UPDATE (CompactUnitFrame.lua:125-127).
-------------------------------------------------
do
    local knopf = Knopf("gruppe", "party3")
    wahr("7 kein Gruppenknopf auf party3 -- der Abschnitt prüfte nichts", knopf ~= nil)
    if knopf then
        local echt = leute.party3
        -- Eingeladen, außer Sichtweite: weder Name noch Klasse.
        leute.party3 = {nil, "NONE", "Player-1-NEUER", nil}
        Feuern("GROUP_ROSTER_UPDATE")
        Kampf.Nachholen()
        pruefe("7 ohne Klasse gilt der Knopf als bekannt", knopf.zustand.wer, nil)
        -- Die Daten kommen nach -- ohne Gruppenereignis.
        leute.party3 = {"Lichtbringer", "HEALER", "Player-1-NEUER", "PALADIN"}
        voll, gross = {}, {}
        Feuern("UNIT_NAME_UPDATE", "party3")
        wahr("7 nach UNIT_NAME_UPDATE wurde der Knopf nicht aufgefrischt -- er behält "
            .. "die Farbe ohne Klasse", Voll(knopf) > 0)
        pruefe("7 die Person ist danach nicht gemerkt", knopf.zustand.wer, "Player-1-NEUER")
        -- Noch einmal dasselbe Ereignis: nichts mehr zu tun.
        voll = {}
        Feuern("UNIT_NAME_UPDATE", "party3")
        pruefe("7 ein bekanntes Mitglied wird bei jedem UNIT_NAME_UPDATE aufgefrischt", Voll(knopf), 0)
        -- Eine Einheit ohne Unitframe geht niemanden an.
        voll = {}
        Feuern("UNIT_NAME_UPDATE", "nameplate5")
        local n = 0
        for _, v in pairs(voll) do n = n + v end
        pruefe("7 UNIT_NAME_UPDATE für eine fremde Einheit frischt auf", n, 0)
        leute.party3 = echt
        Feuern("GROUP_ROSTER_UPDATE")
        Kampf.Nachholen()
    end
end

-- 5. Ein leerer Knopf.
do
    wahr("5 K.Nachsehen fehlt", type(K.Nachsehen) == "function")
    local leer = {zustand = {}}
    pruefe("5 K.Nachsehen an einem leeren Knopf", K.Nachsehen(leer), false)
end

print("---- vorgaenger_dry: " .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
