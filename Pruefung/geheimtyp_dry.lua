--[==[
Trockenlauf 0.168.22: ein Kampf, in dem die Werte geheim sind UND DEN
RICHTIGEN TYP HABEN (zweite Revision, Prüfer 3, 2.1 und 2.4).

Bis dahin war ein Geheimwert hier immer die Zeichenkette "GEHEIM". Im
Client hat eine geheime Zahl den Typ "number" -- jedes
type(x) == "number" fing den Stellvertreter ab, und der Vergleich
dahinter lief nie mit einem Geheimwert. Der geänderte Interpreter
(geheimlua) kennt jetzt eine geheime Zahl und einen geheimen
Wahrheitswert: type() nennt sie "number"/"boolean", und in Addon-Code
werfen Vergleich, Rechnen und Wahrheitstest -- mitgeschrieben, auch
hinter einem pcall. lauf.sh wird von jeder Zeile der Mitschrift rot.

Geheim gestellt, was die Doku als geheim führt
(Blizzard_APIDocumentationGenerated/UnitDocumentation.lua):
    UnitHealth, UnitHealthMax, UnitHealthPercent        Zahl
    UnitPower, UnitPowerMax, UnitPowerPercent           Zahl
    UnitGetIncomingHeals, UnitGetTotalAbsorbs,
    UnitGetTotalHealAbsorbs                             Zahl
    UnitThreatSituation, UnitDetailedThreatSituation    Zahl, Wahrheitswert
    UnitInRange, UnitIsAFK                              Wahrheitswert
Auf dem Preset (alle Indikatoren eines echten Profils), in Gruppe und
Schlachtzug, mit jedem Einheitenereignis und einmal jedem OnUpdate --
und noch einmal für einen Client OHNE Kurven: dort lesen Manaampel und
Warnung den Prozentwert selbst.

  1. Kein Wurf an der Oberfläche.
  2. Kein Wurf hinter der Fehlerschranke (Kampf.geworfen).
  3. Nichts Geschütztes im Kampf.
  (Die Mitschrift des Interpreters liest lauf.sh.)
  4. Die Wachen in Kern/Werte lassen die geheime Zahl nicht durch.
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

local Z, B = Stube.GEHEIMZAHL, Stube.GEHEIMBOOL
if Z == nil then
    -- Mit dem gewöhnlichen lua5.1 gibt es die Stellvertreter nicht.
    -- lauf.sh ist ohne den Interpreter ohnehin rot (0.168.22).
    print("---- geheimtyp_dry: ausgelassen (geheimlua/lua5.1-geheim fehlt)")
    os.exit(0)
end

local function Sturm(raid, ohneKurven)
    local wo = (raid and "Schlachtzug" or "Gruppe") .. (ohneKurven and " ohne Kurven" or "")
    local welt = {print = function() end, gruppe = raid and 12 or 5, schlachtzug = raid,
        leben = 70, lebenMax = 100, kraft = 40, name = "Priester", reich = "Thrall",
        klasse = "PRIEST", klasseName = "Priester", kraftTyp = 0, kraftToken = "MANA",
        zeiger = {0, 0}, zeit = 100, keineVorlagen = KARG, verbunden = true,
        rolle = "HEALER", zauberBekannt = {}, zauberImBuch = {},
        -- Ein Client ohne Kurven: dann LESEN Manaampel und Warnung den
        -- Prozentwert selbst -- die Zweige mit den Wachen.
        keineFarbkurve = ohneKurven, keineZahlkurve = ohneKurven,
        guid = {player = "Player-1-A", party1 = "Player-1-B", party2 = "Player-1-C",
            party3 = "Player-1-D", party4 = "Player-1-E", target = "Creature-1",
            focus = "Creature-2", pet = "Pet-1"}}
    if raid then for i = 1, 12 do welt.guid["raid" .. i] = "Player-1-R" .. i end end
    local S, u = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)
    local wuerfe = 0
    local function Feuern(e, ...)
        local liste = {}
        for i, f in ipairs(welt.rahmen or {}) do liste[i] = f end
        for _, f in ipairs(liste) do
            if f._ereignisse and f._ereignisse[e] and f._skripte and f._skripte.OnEvent then
                local ok, wie = pcall(f._skripte.OnEvent, f, e, ...)
                if not ok then
                    wuerfe = wuerfe + 1
                    melde("1 " .. wo .. ": " .. e .. " wirft: " .. tostring(wie))
                end
            end
        end
    end
    Feuern("ADDON_LOADED", "Sana")
    Feuern("PLAYER_LOGIN")
    Feuern("PLAYER_ENTERING_WORLD", true, false)
    Feuern("GROUP_ROSTER_UPDATE")
    local K, Kampf = S.rahmen.knopf, S.kern.kampf
    Kampf.Nachholen()
    wahr("0 " .. wo .. ": das Preset lädt nicht", S.kern.profil.PresetLaden() ~= nil)
    Kampf.Nachholen()
    Feuern("GROUP_ROSTER_UPDATE")
    Kampf.Nachholen()
    S.rahmen.gruppenziel.Stellen("an", true)
    Kampf.Nachholen()
    local n = 0
    for _ in pairs(K.alle) do n = n + 1 end
    wahr("0 " .. wo .. ": keine Knöpfe -- der Lauf prüfte nichts", n > 5)

    -- In den Kampf, und die Zahlen werden geheim.
    Feuern("PLAYER_REGEN_DISABLED")
    welt.kampf = true
    local vorher = #(Stube.verboten or {})
    local geworfen = Kampf.geworfen or 0
    welt.leben, welt.lebenMax, welt.kraft = Z, Z, Z
    local function Zahl() return Z end
    u.UnitHealth, u.UnitHealthMax, u.UnitHealthPercent = Zahl, Zahl, Zahl
    u.UnitPower, u.UnitPowerMax, u.UnitPowerPercent = Zahl, Zahl, Zahl
    u.UnitGetIncomingHeals, u.UnitGetTotalAbsorbs, u.UnitGetTotalHealAbsorbs = Zahl, Zahl, Zahl
    u.UnitThreatSituation = Zahl
    u.UnitDetailedThreatSituation = function() return B, Z, Z, Z, Z end
    u.UnitInRange = function() return B, B end
    u.UnitIsAFK = function() return B end
    -- Nicht als geheim dokumentiert, aber im Addon hinter W.Lesbar:
    -- die Wachen müssen halten, wenn es der Client doch einmal tut.
    u.UnitIsDeadOrGhost = function() return B end
    if type(u.C_Spell) == "table" then u.C_Spell.IsSpellInRange = function() return B end end
    -- Der Heilvorschau-Rechner: Höchstgesundheit geheim.
    welt.vorschau = welt.vorschau or {}
    welt.vorschau.hoechstes = Z

    local EREIGNISSE = {"UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_POWER_UPDATE", "UNIT_POWER_FREQUENT",
        "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER", "UNIT_AURA", "UNIT_NAME_UPDATE", "UNIT_CONNECTION",
        "UNIT_FLAGS", "UNIT_THREAT_SITUATION_UPDATE", "UNIT_THREAT_LIST_UPDATE",
        "UNIT_HEAL_PREDICTION", "UNIT_ABSORB_AMOUNT_CHANGED", "UNIT_HEAL_ABSORB_AMOUNT_CHANGED",
        "UNIT_TARGET", "UNIT_PET", "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP",
        "UNIT_SPELLCAST_CHANNEL_START", "UNIT_LEVEL", "UNIT_FACTION", "UNIT_PHASE",
        "UNIT_IN_RANGE_UPDATE", "INCOMING_RESURRECT_CHANGED", "UNIT_PORTRAIT_UPDATE",
        "PLAYER_FLAGS_CHANGED"}
    local EINHEITEN = raid and {"raid1", "raid7", "target", "pet", "focus", "nameplate3"}
        or {"player", "party1", "party4", "target", "pet", "focus", "nameplate3"}
    for _, e in ipairs(EREIGNISSE) do
        for _, t in ipairs(EINHEITEN) do Feuern(e, t) end
    end
    for _, e in ipairs({"GROUP_ROSTER_UPDATE", "PLAYER_ROLES_ASSIGNED", "PARTY_LEADER_CHANGED",
        "READY_CHECK", "RAID_TARGET_UPDATE", "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED"}) do
        Feuern(e)
    end
    -- Jedes OnUpdate einmal (Zauberbalken, Takte, Reichweite, Warnung).
    local liste = {}
    for i, f in ipairs(welt.rahmen or {}) do liste[i] = f end
    for _, f in ipairs(liste) do
        local fn = f._skripte and f._skripte.OnUpdate
        if type(fn) == "function" then
            local ok, wie = pcall(fn, f, 1.1)
            if not ok then
                wuerfe = wuerfe + 1
                melde("1 " .. wo .. ": OnUpdate wirft: " .. tostring(wie))
            end
        end
    end
    -- Jeden Knopf voll auffrischen, und jeden Bericht einmal.
    for k in pairs(K.alle) do
        local ok, wie = pcall(K.Auffrischen, k)
        if not ok then
            wuerfe = wuerfe + 1
            melde("1 " .. wo .. ": K.Auffrischen wirft: " .. tostring(wie))
        end
    end
    for name, m in pairs(S.module) do
        if type(m) == "table" and type(m.Bericht) == "function" then
            local ok, wie = pcall(m.Bericht)
            if not ok then
                wuerfe = wuerfe + 1
                melde("1 " .. wo .. ": " .. tostring(name) .. ".Bericht wirft: " .. tostring(wie))
            end
        end
    end
    pruefe("2 " .. wo .. ": Würfe hinter der Fehlerschranke", (Kampf.geworfen or 0) - geworfen, 0)
    for i = vorher + 1, #(Stube.verboten or {}) do
        melde("3 " .. wo .. ": gesperrte Handlung im Kampf: " .. tostring(Stube.verboten[i]))
    end

    -- 4. Die Wachen selbst.
    local W = S.kern.werte
    pruefe("4 W.Lesbar hält die geheime Zahl für lesbar", W.Lesbar(Z), false)
    pruefe("4 W.Lesbar hält den geheimen Wahrheitswert für lesbar", W.Lesbar(B), false)
    pruefe("4 W.Zahl lässt die geheime Zahl durch", W.Zahl(Z), nil)
    return wuerfe
end

Sturm(false)
Sturm(true)
Sturm(false, true)
Sturm(true, true)

print("---- geheimtyp_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
