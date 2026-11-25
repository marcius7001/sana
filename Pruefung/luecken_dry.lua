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
    -- VERWORFEN WIRD ES NICHT (0.168.24): ist die Sekunde um, wird
    -- nachgelesen -- OHNE ein weiteres Ereignis. Gemeldet: ein fremder
    -- Ausdauerbuff, überschrieben, wurde nicht angezeigt; beim
    -- Überschreiben kommen zwei UNIT_AURA kurz nacheinander.
    local horcher = nil
    for _, f in ipairs(welt.rahmen or {}) do
        if f._skripte and f._skripte.OnUpdate == A.Nachlesen then horcher = f end
    end
    wahr("3b kein Wecker für das Nachlesen -- die zweite Lesung ist verloren", horcher ~= nil)
    welt.zeit = 200.9
    if horcher then horcher._skripte.OnUpdate(horcher, 0.4) end
    pruefe("3b vor Ablauf der Sekunde wurde nachgelesen", Bekannt("Zweiter"), false)
    welt.zeit = 201.1
    if horcher and horcher._skripte.OnUpdate then horcher._skripte.OnUpdate(horcher, 0.2) end
    pruefe("3b nach der Sekunde wurde nicht nachgelesen", Bekannt("Zweiter"), true)
    pruefe("3b der Wecker läuft weiter", horcher and horcher._skripte.OnUpdate, nil)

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

-------------------------------------------------
-- 6 bis 10 (0.168.22): Fehlerproben des dritten Prüfers der zweiten
-- Revision, die kein Lauf bemerkte (Bericht Abschnitt 4; die Nummern
-- stehen dabei). Die Geheimwert-Fälle wirken über den geänderten
-- Interpreter: ein angefasster Geheimwert WIRFT, hier im pcall
-- sichtbar und in der Mitschrift, die lauf.sh liest.
-------------------------------------------------
local G = "GEHEIM"

-- 6. Die Versionsmeldung (Proben 65, 68, 69, 70, 72)
do
    local U = S.module.update
    local rufe = 0
    u.C_ChatInfo = u.C_ChatInfo or {}
    local altSenden, altZu = u.C_ChatInfo.SendAddonMessage, u.C_ChatInfo.InChatMessagingLockdown
    u.C_ChatInfo.SendAddonMessage = function() rufe = rufe + 1 return true end
    -- a) Geheime Nutzlast in CHAT_MSG_ADDON: nichts wird angefasst.
    local vorher = U.gehoert
    local ok, r = pcall(U.Gehoert, G, "99.0.0", "GUILD")
    pruefe("6a ein geheimes Präfix wirft", ok, true)
    pruefe("6a ein geheimes Präfix gilt", r, false)
    ok, r = pcall(U.Gehoert, U.PRAEFIX, G, "GUILD")
    pruefe("6a ein geheimer Text wirft", ok, true)
    pruefe("6a ein geheimer Text gilt", r, false)
    pruefe("6a geheime Nutzlast wurde gezählt", U.gehoert, vorher)
    -- Der andere ist älter, der Kanal geheim: gehört, aber nicht geantwortet.
    rufe = 0
    ok, r = pcall(U.Gehoert, U.PRAEFIX, "0.0.1", G)
    pruefe("6a ein geheimer Kanal wirft", ok, true)
    pruefe("6a auf einem geheimen Kanal wurde geantwortet", rufe, 0)
    -- b) InChatMessagingLockdown unlesbar: lieber nicht senden.
    welt.zeit = welt.zeit + 1000
    u.C_ChatInfo.InChatMessagingLockdown = function() return G end
    rufe = 0
    ok, r = pcall(U.Senden, "PARTY")
    pruefe("6b eine unlesbare Sperre wirft", ok, true)
    pruefe("6b bei unlesbarer Sperre wurde gesendet", rufe, 0)
    u.C_ChatInfo.InChatMessagingLockdown = function() return false end
    -- c) Ein Gruppenereignis sagt der Gruppe die Version (Probe 72).
    welt.zeit = welt.zeit + 1000
    rufe = 0
    Feuern("GROUP_ROSTER_UPDATE")
    wahr("6c nach GROUP_ROSTER_UPDATE wurde der Gruppe nichts gesendet -- die Anmeldung fehlt",
        rufe > 0)
    u.C_ChatInfo.SendAddonMessage, u.C_ChatInfo.InChatMessagingLockdown = altSenden, altZu
end

-- 7. Kern/Kampf: wer frei läuft, löscht seine ältere Vormerkung (Probe 110)
do
    local a, b = 0, 0
    welt.kampf = true
    Kampf.Aufschieben("lueckenprobe:schluessel", function() a = a + 1 end)
    pruefe("7 im Kampf lief das Vorgemerkte", a, 0)
    welt.kampf = false
    -- Der Kampf ist aus, das Nachholen kam noch nicht -- und derselbe
    -- Schlüssel läuft jetzt frei.
    Kampf.Aufschieben("lueckenprobe:schluessel", function() b = b + 1 end)
    pruefe("7 frei lief es nicht sofort", b, 1)
    Kampf.Nachholen()
    pruefe("7 die ältere Vormerkung lief danach doch noch -- sie stellt den alten Stand her", a, 0)
end

-- 8. UNIT_DISPLAYPOWER (Probe 109): die Kraftart wechselt (Druidenform).
do
    local n = 0
    K.ModulAnmelden("lueckenprobe8", nil, function(knopf, charakter, was)
        if charakter == "party1" and was == "ressource" then n = n + 1 end
    end)
    Feuern("UNIT_DISPLAYPOWER", "party1")
    wahr("8 UNIT_DISPLAYPOWER frischt die Ressource nicht auf", n > 0)
end

-- 9. Die Gruppenziele hören das Gruppenereignis (Probe 62).
do
    local Zl = S.rahmen.gruppenziel
    wahr("9 kein Lauscher der Gruppenziele", type(Zl) == "table" and type(Zl.lauscher) == "table")
    if type(Zl) == "table" and type(Zl.lauscher) == "table" then
        for _, e in ipairs({"GROUP_ROSTER_UPDATE", "UNIT_TARGET", "PLAYER_REGEN_ENABLED",
            "PLAYER_ENTERING_WORLD"}) do
            wahr("9 die Gruppenziele hören " .. e .. " nicht", Zl.lauscher._ereignisse[e] == true)
        end
    end
end

-- 10. Unlesbar heißt vorsichtig (Proben 93, 117)
do
    local Zs = S.module.zustand
    if type(Zs) == "table" and type(Zs.IdentitaetGeheim) == "function" then
        u.C_Secrets = u.C_Secrets or {}
        local alt = u.C_Secrets.ShouldUnitIdentityBeSecret
        u.C_Secrets.ShouldUnitIdentityBeSecret = function() return G end
        local ok, r = pcall(Zs.IdentitaetGeheim, "party1")
        pruefe("10 eine unlesbare Antwort wirft", ok, true)
        pruefe("10 unlesbar gilt als \"nicht geheim\" -- im Zweifel vorsichtig", r, true)
        u.C_Secrets.ShouldUnitIdentityBeSecret = alt
    else
        melde("10 Zs.IdentitaetGeheim fehlt")
    end
    -- W.Name: der ZWEITE Rückgabewert von UnitName kann geheim sein.
    local W = S.kern.werte
    local alt = u.UnitName
    u.UnitName = function() return "Vorname", G end
    local ok, r = pcall(W.Name, "party1")
    pruefe("10 W.Name wirft bei geheimem Realm", ok, true)
    pruefe("10 W.Name reicht den Namen nicht durch", r, "Vorname")
    u.UnitName = alt
end

-- 11. Fehlerschranke beim Anlegen und Abschalten (0.168.22, zweite
-- Revision, Prüfer 1, 3.9): wirft EIN Modul, laufen die anderen, und
-- der Knopf entsteht bzw. wird geleert.
do
    local wirft, danachAn, danachAb = false, 0, 0
    K.ModulAnmelden("lueckenprobe11a",
        function() if wirft then error("Probe: anlegen wirft") end end, nil,
        function() if wirft then error("Probe: abschalten wirft") end end)
    K.ModulAnmelden("lueckenprobe11b",
        function() danachAn = danachAn + 1 end, nil,
        function() danachAb = danachAb + 1 end)
    Stube.wurfErwartet = true
    wirft = true
    local geworfen = Kampf.geworfen
    -- a) Anlegen.
    local ok, neu = pcall(K.Anlegen, u.UIParent, "gruppe")
    pruefe("11a K.Anlegen wirft, weil ein Modul wirft", ok, true)
    wahr("11a kein Knopf, weil ein Modul beim Anlegen wirft", ok and type(neu) == "table")
    pruefe("11a das Modul dahinter hat den Knopf nicht bekommen", danachAn, 1)
    wahr("11a der Wurf wurde nicht gezählt", Kampf.geworfen > geworfen)
    -- b) Abschalten: die Gruppe schrumpft von 5 auf 2.
    local G11 = S.rahmen.gruppe
    welt.gruppe = 2
    Feuern("GROUP_ROSTER_UPDATE")
    Kampf.Nachholen()
    local besetzt = 0
    for _, k in ipairs(G11.knoepfe) do
        if k.zustand.charakter ~= nil then besetzt = besetzt + 1 end
    end
    pruefe("11b nach dem Schrumpfen sind Überzählige noch besetzt", besetzt, 2)
    wahr("11b das Modul dahinter wurde nicht abgeschaltet", danachAb >= 3)
    wirft = false
    Stube.wurfErwartet = nil
    welt.gruppe = 5
    Feuern("GROUP_ROSTER_UPDATE")
    Kampf.Nachholen()
end

print("---- luecken_dry: " .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
