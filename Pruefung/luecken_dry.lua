--[==[
Trockenlauf 0.168.10: Fehlerproben, die niemand bemerkte (Revision von
0.168.1, Abschnitt 7.1). Jeder Abschnitt gehört zu einer Stelle, an der
der Prüfer einen Fehler einbaute und alle Läufe grün blieben.

  1. Die Versionsmeldung kommt über CHAT_MSG_ADDON an (Update.lua).
  2. UNIT_MAXPOWER frischt die Ressource auf (Ressourcenbalken.lua).
  3. Dauerbuffs: UNIT_AURA und Kampfende lernen; die Grenze liegt bei
     300 s; je Einheit höchstens einmal je Sekunde (Auren.lua).
  4. Die Grunddeckkraft geht nicht unter 0,20 (Deckkraft.lua).

(SPELLS_CHANGED steht in reichweite_dry 14, ROLE_CHANGED_INFORM in
gruppentanks_dry 3.)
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
local K = S.rahmen.knopf
local Kampf = S.kern.kampf
Kampf.Nachholen()

-------------------------------------------------
-- 1. Die Versionsmeldung
-------------------------------------------------
do
    local U = S.module.update
    wahr("1 kein Update-Modul", type(U) == "table")
    if type(U) == "table" then
        local vorher = U.gehoert
        Feuern("CHAT_MSG_ADDON", U.PRAEFIX, "99.0.0", "GUILD", "Jemand-Thrall")
        pruefe("1 die Meldung kam nicht an -- CHAT_MSG_ADDON ist nicht angemeldet",
            U.gehoert, vorher + 1)
        pruefe("1 die neuere Version ist nicht gemerkt", U.Bekannt(), "99.0.0")
        -- Ein fremdes Präfix zählt nicht.
        Feuern("CHAT_MSG_ADDON", "Fremd", "99.9.9", "GUILD", "Jemand-Thrall")
        pruefe("1 ein fremdes Präfix wurde gezählt", U.gehoert, vorher + 1)
    end
end

-------------------------------------------------
-- 2. UNIT_MAXPOWER
-------------------------------------------------
do
    local rufe = {}
    K.ModulAnmelden("lueckenprobe", nil, function(knopf, charakter, was)
        rufe[#rufe + 1] = {charakter = charakter, was = was}
    end)
    local function Zahl(charakter)
        local n = 0
        for _, r in ipairs(rufe) do
            if r.charakter == charakter and r.was == "ressource" then n = n + 1 end
        end
        return n
    end
    Feuern("UNIT_MAXPOWER", "party1")
    wahr("2 UNIT_MAXPOWER frischt die Ressource nicht auf", Zahl("party1") > 0)
    pruefe("2 UNIT_MAXPOWER frischt den Nachbarn auf", Zahl("party2"), 0)
end

-------------------------------------------------
-- 3. Dauerbuffs lernen
-------------------------------------------------
do
    local A, B = S.module.auren, S.module.bufftracker
    wahr("3 kein Aurenmodul", type(A) == "table" and type(A.Lernen) == "function")
    pruefe("3 die Grenze steht nicht bei 300 s", A.DAUER_AB, 300)
    local function Bekannt(name)
        for _, n in ipairs(B.Bekannt()) do if n == name then return true end end
        return false
    end
    welt.zauberName = {[101] = "Kurz", [102] = "Grenze", [103] = "Zweiter",
        [104] = "Dritter", [105] = "Eigener"}

    -- a) Die Grenze: 299 s ist kein Dauerbuff, 300 s ist einer.
    welt.buffs = {party1 = {{spellId = 101, duration = 299, name = "Kurz"},
                            {spellId = 102, duration = 300, name = "Grenze"}}}
    welt.zeit = 200
    Feuern("UNIT_AURA", "party1")
    Kampf.Nachholen()
    wahr("3a UNIT_AURA lernt nichts -- die Anmeldung fehlt oder der Fall prüft nichts",
        Bekannt("Grenze"))
    pruefe("3a ein Buff mit 299 s gilt als Dauerbuff", Bekannt("Kurz"), false)

    -- b) Höchstens einmal je Sekunde und Einheit.
    welt.buffs.party1[3] = {spellId = 103, duration = 1800, name = "Zweiter"}
    welt.zeit = 200.5
    Feuern("UNIT_AURA", "party1")
    pruefe("3b nach 0,5 s wurde schon wieder gelesen", Bekannt("Zweiter"), false)
    welt.zeit = 201.1
    Feuern("UNIT_AURA", "party1")
    pruefe("3b nach 1,1 s wurde nicht wieder gelesen", Bekannt("Zweiter"), true)

    -- c) Eine Einheit ohne Unitframe wird nicht gelesen.
    welt.buffs.nameplate4 = {{spellId = 104, duration = 1800, name = "Dritter"}}
    welt.zeit = 210
    Feuern("UNIT_AURA", "nameplate4")
    pruefe("3c eine Einheit ohne Unitframe wurde gelesen", Bekannt("Dritter"), false)

    -- d) Nach dem Kampf der Spieler.
    welt.buffs.player = {{spellId = 105, duration = 3600, name = "Eigener"}}
    welt.zeit = 220
    Feuern("PLAYER_REGEN_ENABLED")
    Kampf.Nachholen()
    pruefe("3d nach dem Kampf wurde der Spieler nicht gelesen", Bekannt("Eigener"), true)
end

-------------------------------------------------
-- 4. Die Grunddeckkraft
-------------------------------------------------
do
    local D, Sp = S.kern.deckkraft, S.kern.speicher
    wahr("4 kein Deckkraftmodul", type(D) == "table" and type(D.Grund) == "function")
    local t = Sp.Teil("deckkraft")
    wahr("4 kein Bereich deckkraft", type(t) == "table")
    if type(t) == "table" then
        local alt = t["grund"]
        pruefe("4 die Untergrenze ist nicht 0,20", D.GRUND_MIN, 0.2)
        t["grund"] = 0.2
        pruefe("4 genau 0,20 gilt nicht", D.Grund(), 0.2)
        t["grund"] = 0.15
        pruefe("4 0,15 gilt -- ein fast unsichtbares Unitframe nimmt weiter Klicks an",
            D.Grund(), 1)
        t["grund"] = 0
        pruefe("4 0 gilt", D.Grund(), 1)
        t["grund"] = 1.5
        pruefe("4 1,5 gilt", D.Grund(), 1)
        t["grund"] = alt
    end
end

-------------------------------------------------
-- 5. Die erste Frage nach den Behältern fällt in den Kampf
--
-- M.Kann probiert einen AuraContainer aus. Im Kampf ist das Anlegen
-- ein Lua-Fehler -- also antwortet es dort "noch nicht" und probiert
-- nach dem Kampf. Die Attrappe schreibt jeden im Kampf angelegten
-- Behälter in Stube.verboten.
-------------------------------------------------
do
    local w5 = {print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
        kraft = 40, name = "Priester", klasse = "PRIEST", kraftTyp = 0,
        kraftToken = "MANA", zeiger = {0, 0}, zeit = 100,
        keineVorlagen = KARG, verbunden = true, rolle = "HEALER",
        zauberBekannt = {}, zauberImBuch = {}}
    local S5 = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), w5)
    -- KEIN Anmelden: niemand hat bisher gefragt. Jetzt beginnt der Kampf.
    w5.kampf = true
    local vorher = #(Stube.verboten or {})
    local A5 = S5.module.auren
    pruefe("5 im Kampf antwortet die erste Frage nicht mit \"noch nicht\"",
        A5.Kann(), false)
    local behaelter = 0
    for i = vorher + 1, #(Stube.verboten or {}) do
        if tostring(Stube.verboten[i]):find("AuraContainer", 1, true) then
            behaelter = behaelter + 1
        end
    end
    pruefe("5 die Probe hat im Kampf einen Behälter angelegt", behaelter, 0)
    w5.kampf = false
    pruefe("5 nach dem Kampf wird nicht noch einmal probiert", A5.Kann(), true)
end

print("---- luecken_dry: " .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
