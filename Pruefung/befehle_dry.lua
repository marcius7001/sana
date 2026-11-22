--[[
befehle_dry: die englischen Befehle.

Verlangt (0.85.0): "für die ganzen deutschen Befehle ein englisches
Äquivalent".

  1. VOLLSTAENDIG: jeder Befehl und jedes Zusatzwort, das Sana.lua
     kennt, hat ein englisches Wort -- oder steht hier als
     gleichlautend. Gelesen wird der Quelltext, nicht eine Abschrift.
  2. Jedes englische Wort zeigt auf einen Befehl, den es gibt.
  3. GLEICHE WIRKUNG: der englische Befehl sagt Zeile für Zeile
     dasselbe wie der deutsche.
  4. Zusatzwörter, Unitframes, Seiten.
  5. Ein Klickprofil wird beim Namen gerufen -- der Name wird nicht
     übersetzt.
  6. Die Hilfe: "help" englisch, "hilfe" deutsch, ohne Wort in der
     Sprache, die Sana spricht.
]]
local WURZEL = os.getenv("SANA") or ".."
local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")
local KARG = os.getenv("KARG") == "1"
local DATEIEN = Stube.AusToc(WURZEL, "Sana.toc")

local fehler = 0
local function melde(t) fehler = fehler + 1 print("FEHLER: " .. t) end
local function pruefe(t, ist, soll)
    if ist ~= soll then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
    end
end
local function wahr(t, ist) if not ist then melde(t) end end

local gesagt = {}
local function Welt(locale)
    local w = {print = function(...)
            local t = {}
            for i = 1, select("#", ...) do t[#t + 1] = tostring((select(i, ...))) end
            gesagt[#gesagt + 1] = table.concat(t, " ")
        end, gruppe = 5, leben = 70, lebenMax = 100,
        name = "Nolaf", reich = "Thrall", klasse = "PRIEST", kraftTyp = 0,
        kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
        verbunden = true, rolle = "HEALER", zauberBekannt = {}, zauberImBuch = {},
        globale = {}}
    if locale then w.globale.GetLocale = function() return locale end end
    local S, u = Stube.Laden(WURZEL, DATEIEN, w)
    for _, f in ipairs(w.rahmen or {}) do
        if f._ereignisse and f._skripte and f._skripte.OnEvent then
            for _, e in ipairs({"PLAYER_LOGIN", "PLAYER_ENTERING_WORLD"}) do
                if f._ereignisse[e] then pcall(f._skripte.OnEvent, f, e) end
            end
        end
    end
    return S, u
end
-- Was ein Befehl sagt. Tabellenadressen sind von Lauf zu Lauf
-- verschieden und sagen nichts -- sie werden gleichgemacht.
local function Sagt(u, eingabe)
    gesagt = {}
    local ok, err = pcall(u.SlashCmdList["SANA"], eingabe)
    if not ok then melde("/sana " .. eingabe .. " wirft: " .. tostring(err)) end
    return (table.concat(gesagt, "\n"):gsub("0x%x+", "0x"))
end

local S, u = Welt("deDE")
local BEFEHL_EN, WORT_EN = S.BEFEHL_EN, S.WORT_EN
wahr("0 die Tabellen fehlen", type(BEFEHL_EN) == "table" and type(WORT_EN) == "table")

local f = assert(io.open(WURZEL .. "/Sana.lua"))
local quelle = f:read("*a")
f:close()

-------------------------------------------------
-- 1. Vollständig
-------------------------------------------------
-- Was in beiden Sprachen gleich heißt.
local GLEICH = {update = true, mana = true, blizz = true, designer = true, aggro = true, minimap = true,
    portrait = true, preset = true, dispel = true, profile = true,
    -- deutsche Nebenformen desselben Befehls
    profil = true, klickprofile = true, dispels = true}
-- "page" steht im Quelltext, weil ein Klickprofil seinen Rest selbst
-- umsetzt (Abschnitt 5).
local GLEICH_WORT = {page = true}
local deutsch = {}      -- [deutscher Befehl] = true, aus dem Quelltext
do
    local zahl = 0
    for wort in quelle:gmatch('befehl == "(%a+)"') do
        deutsch[wort] = true
        zahl = zahl + 1
    end
    wahr("1 keine Befehle im Quelltext gefunden -- nichts geprueft", zahl > 30)
    local hat = {}
    for _, de in pairs(BEFEHL_EN) do hat[de] = true end
    for wort in pairs(deutsch) do
        if not hat[wort] and not GLEICH[wort] then
            melde("1 kein englisches Wort fuer den Befehl: " .. wort)
        end
    end
    -- Die Zusatzwörter.
    local hatWort = {}
    for _, de in pairs(WORT_EN) do hatWort[de] = true end
    local zw = 0
    for wort in quelle:gmatch('rest == "(%a+)"') do
        zw = zw + 1
        if not hatWort[wort] and not GLEICH_WORT[wort] then
            melde("1 kein englisches Wort fuer das Zusatzwort: " .. wort)
        end
    end
    wahr("1 keine Zusatzwoerter gefunden -- nichts geprueft", zw > 20)
    -- Die sieben Unitframes und die Seiten.
    for _, r in ipairs(S.kern.speicher.RAHMEN) do
        wahr("1 kein englisches Wort fuer das Unitframe " .. r, hatWort[r])
    end
    for _, seite in ipairs(S.oberflaeche.fenster.Seiten()) do
        wahr("1 kein englisches Wort fuer die Seite " .. seite,
            hatWort[seite] or seite == "designer")
    end
end

-------------------------------------------------
-- 2. Jedes englische Wort zeigt auf etwas, das es gibt
-------------------------------------------------
for en, de in pairs(BEFEHL_EN) do
    wahr("2 " .. en .. " zeigt auf einen Befehl, den es nicht gibt: " .. de, deutsch[de])
    wahr("2 " .. en .. " ist selbst ein deutscher Befehl", not deutsch[en])
end

-------------------------------------------------
-- 3. Gleiche Wirkung. Die Berichte -- sie ändern nichts, also lassen
--    sie sich zweimal rufen und vergleichen.
-------------------------------------------------
do
    local AENDERT = {frei = true, zurueck = true, seite = true, hilfe = true,
        hervorheben = true}
    local verglichen = 0
    for en, de in pairs(BEFEHL_EN) do
        if not AENDERT[de] then
            local a, b = Sagt(u, de), Sagt(u, en)
            pruefe("3 /sana " .. en .. " sagt etwas anderes als /sana " .. de, b, a)
            wahr("3 /sana " .. de .. " sagt gar nichts", a ~= "")
            verglichen = verglichen + 1
        end
    end
    wahr("3 nichts verglichen", verglichen > 25)
    -- Ein englisches Wort darf NICHT in der Hilfe landen (dem Rückfall
    -- für Unbekanntes).
    local hilfe = Sagt(u, "gibtesnicht")
    for en in pairs(BEFEHL_EN) do
        if en ~= "help" then
            wahr("3 /sana " .. en .. " landet in der Hilfe", Sagt(u, en) ~= hilfe)
        end
    end
end

-------------------------------------------------
-- 4. Zusatzwörter, Unitframes, Seiten
-------------------------------------------------
do
    local PAARE = {
        {"preset", "preset"}, {"minimap on", "minimap an"},
        {"minimap off", "minimap aus"}, {"designer report", "designer bericht"},
        {"scale recommended", "skala empfohlen"},
        {"threat focus", "aggro fokus"}, {"health player", "leben spieler"},
        {"resources target", "ressourcen ziel"}, {"click pet", "klick begleiter"},
        {"auras group", "auren gruppe"}, {"round targettarget", "rund zielziel"},
        {"templates repair", "vorlagen richten"},
        {"characters new", "charaktere neu"}, {"grouptarget new", "gruppenziel neu"},
    }
    for _, p in ipairs(PAARE) do
        local a, b = Sagt(u, p[2]), Sagt(u, p[1])
        pruefe("4 /sana " .. p[1] .. " sagt etwas anderes als /sana " .. p[2], b, a)
    end
    -- Ein Unitframe wird wirklich GEWAEHLT: der Bericht für "focus"
    -- ist nicht der ohne Wort.
    wahr("4 aggro focus waehlt kein Unitframe",
        Sagt(u, "threat focus") ~= Sagt(u, "threat") or Sagt(u, "aggro fokus") == Sagt(u, "aggro"))
    -- Seiten: englisch gerufen, deutsch geöffnet.
    local F = S.oberflaeche.fenster
    for en, de in pairs({unitframes = "rahmen", clickcasting = "klick",
        inheritance = "vererbung", editmode = "anordnen", range = "reichweite",
        profiles = "profile", group = "gruppe", designer = "designer"}) do
        F.Oeffnen("gruppe")
        if de == "gruppe" then F.Oeffnen("profile") end
        Sagt(u, "page " .. en)
        -- Seit 0.119.0 sind "gruppe" und "reichweite" Laschen der Seite
        -- "Allgemein"; offen heißt dann: Seite offen UND Lasche gewählt.
        pruefe("4 /sana page " .. en, F.IstOffen(de), true)
    end
    -- preset write / discard
    Sagt(u, "preset write")
    wahr("4 preset write schreibt nicht", type(u._G.SanaProfile.preset) == "table")
    Sagt(u, "preset discard")
    pruefe("4 preset discard verwirft nicht", u._G.SanaProfile.preset, nil)
end

-------------------------------------------------
-- 5. Ein Klickprofil wird beim Namen gerufen
-------------------------------------------------
do
    local a = Sagt(u, "clickprofile new")
    wahr("5 der Name eines Klickprofils wird uebersetzt",
        a:find('"new"', 1, true) ~= nil and a:find('"neu"', 1, true) == nil)
    local F = S.oberflaeche.fenster
    F.Oeffnen("gruppe")
    Sagt(u, "clickprofile page")
    pruefe("5 clickprofile page", F.Jetzt(), "profile")
end

-------------------------------------------------
-- 6. Die Hilfe
-------------------------------------------------
do
    local de, en = Sagt(u, "hilfe"), Sagt(u, "help")
    wahr("6 hilfe ist nicht deutsch", de:find("Fenster auf und zu", 1, true) ~= nil)
    wahr("6 help ist nicht englisch", en:find("open and close the window", 1, true) ~= nil)
    wahr("6 help ist auch deutsch", en:find("Fenster auf und zu", 1, true) == nil)
    wahr("6 die deutsche Hilfe nennt die englische nicht", de:find("/sana help", 1, true) ~= nil)
    wahr("6 die englische Hilfe nennt die deutsche nicht", en:find("/sana hilfe", 1, true) ~= nil)
    pruefe("6 Unbekanntes auf deutschem Client", Sagt(u, "gibtesnicht"), de)
    -- JEDES englische Wort steht in der englischen Hilfe.
    for wort in pairs(BEFEHL_EN) do
        -- "zurück" ist kein englisches Wort, sondern die Schreibweise
        -- mit Umlaut (0.168.3) -- sie steht in keiner Hilfe.
        if wort ~= "help" and wort ~= "clickprofiles" and wort ~= "zurück" then
            wahr("6 die englische Hilfe nennt nicht: " .. wort,
                en:find("[^%a]" .. wort .. "[^%a]") ~= nil)
        end
    end
    -- Auch, was in beiden Sprachen gleich heisst.
    for _, wort in ipairs({"blizz", "designer", "minimap", "portrait", "preset", "dispel"}) do
        wahr("6 die englische Hilfe nennt nicht: " .. wort,
            en:find("[^%a]" .. wort .. "[^%a]") ~= nil)
    end
    -- JEDER BEHANDELTE BEFEHL STEHT IN BEIDEN HILFEN (0.168.3). Bis
    -- dahin prüfte dieser Lauf nur die englischen Wörter gegen die
    -- englische Hilfe -- "warnung" und "hervorheben" wurden behandelt
    -- und nirgends genannt (Revision, Fund 5.3 bis 5.5).
    local NEBENFORM = {profil = true, klickprofile = true, dispels = true, hilfe = true}
    local enVon = {}
    for e, d in pairs(BEFEHL_EN) do if e ~= "zurück" and e ~= "clickprofiles" then enVon[d] = e end end
    local geprueft = 0
    for wort in pairs(deutsch) do
        if not NEBENFORM[wort] then
            geprueft = geprueft + 1
            wahr("6 die deutsche Hilfe nennt nicht: " .. wort,
                de:find("[^%a]" .. wort .. "[^%a]") ~= nil)
            local e = enVon[wort] or wort
            wahr("6 die englische Hilfe nennt nicht: " .. e .. " (" .. wort .. ")",
                en:find("[^%a]" .. e .. "[^%a]") ~= nil)
        end
    end
    wahr("6 keine Befehle geprüft", geprueft > 40)
    -- Die vier Zusatzwörter, die fehlten.
    local function Zeile(text, anfang)
        for z in (text .. "\n"):gmatch("(.-)\n") do
            if z:find(anfang, 1, true) then return z end
        end
        return ""
    end
    wahr("6 boss: vorschau fehlt", Zeile(de, "/sana boss "):find("vorschau", 1, true))
    wahr("6 bosses: preview fehlt", Zeile(en, "bosses ("):find("preview", 1, true))
    wahr("6 dispel: seite fehlt", Zeile(de, "dispel probe"):find("seite", 1, true))
    wahr("6 dispel: page fehlt", Zeile(en, "/sana dispel "):find("page", 1, true))
    wahr("6 klickprofil: seite fehlt", Zeile(de, "klickprofil <Name>"):find("seite", 1, true))
    wahr("6 clickprofile: page fehlt", Zeile(en, "clickprofile <name>"):find("page", 1, true))
    wahr("6 warnung: probe fehlt", Zeile(de, "/sana warnung "):find("probe", 1, true))
    wahr("6 warning: test fehlt", Zeile(en, "/sana warning "):find("test", 1, true))
    -- Die Hilfe nennt das Wort, das der Befehl versteht -- und die
    -- Schreibweise mit Umlaut geht trotzdem.
    wahr("6 die Hilfe schreibt zurück mit Umlaut", de:find("zurück", 1, true) == nil)
    pruefe("6 charaktere zurück", Sagt(u, "charaktere zurück"), Sagt(u, "charaktere zurueck"))
    wahr("6 charaktere zurück setzt nicht zurück",
        Sagt(u, "charaktere zurück"):find("Anfangsanordnung", 1, true))
    pruefe("6 /sana zurück", Sagt(u, "zurück"), Sagt(u, "zurueck"))
    wahr("6 warning ist ein Bericht", Sagt(u, "warning") == Sagt(u, "warnung")
        and Sagt(u, "warning") ~= de)

    -- Ein englischer Client: ohne Wort die englische, "hilfe" bleibt deutsch.
    local S2, u2 = Welt("enUS")
    pruefe("6 Unbekanntes auf englischem Client", Sagt(u2, "gibtesnicht"), Sagt(u2, "help"))
    wahr("6 hilfe auf englischem Client ist nicht deutsch",
        Sagt(u2, "hilfe"):find("Fenster auf und zu", 1, true) ~= nil)
    wahr("6 deutsche Befehle gehen auf englischem Client nicht",
        Sagt(u2, "kann") == Sagt(u2, "can") and Sagt(u2, "kann") ~= Sagt(u2, "help"))
end

print("---- befehle_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
