--[==[
Trockenlauf 0.120.0.

  1. Dauer am Statustext: "Tot 0:00" beim ersten Sehen, die Uhr läuft
     mit GetTime, hängt an der GUID und nicht am Token, "Wird belebt"
     setzt sie nicht zurück, ohne den Haken steht das blanke Wort, und
     der Takt läuft nur, solange ein Text eine Uhr zeigt.
  2. Der Versionsvergleich: nur drei Zahlen, Unsinn ist nie höher.
  3. Senden: je Kanal einmal in der Minute, nie im Kampf, nie in einer
     Nachrichtensperre. Gesendet wird nur die eigene Version.
  4. Hören: eine höhere Version wird gemerkt und EINMAL gemeldet, beim
     nächsten Anmelden wieder; eine ältere bekommt unsere als Antwort;
     fremde Präfixe und Unsinn zählen nicht; abgeschaltet schweigt der
     Hinweis, die Antwort nicht. Der Satz ist auch englisch.
  5. Die Seite "Erste Schritte": sechs Laschen ohne Fehler, unten in
     der Leiste, und jede Beschriftung in „Anführungszeichen“ gibt es
     im Addon wirklich.
  6. Die fünf Hinweiszeilen des Designers sind weg, "Dauer zeigen" ist
     da.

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

local gedruckt = {}
local welt = {print = function(...) gedruckt[#gedruckt + 1] = table.concat({...}, " ") end,
    gruppe = 5, leben = 70, lebenMax = 100,
    name = "Nolaf", reich = "Thrall", klasse = "PRIEST", kraftTyp = 0,
    kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
    verbunden = true, tot = false, geist = false, rolle = "HEALER",
    zeit = 1000, guid = {["player"] = "G-ICH", ["party1"] = "G-ICH"}}
local S, u = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)

-- Was die Stube nicht hat, kommt hier dazu -- VOR dem Anmelden.
local gesendet = {}
local sperre, takte = false, {}
-- Was SendAddonMessage zurückgibt (0.168.17). true: ein älterer Client;
-- sonst die Zahl aus SendAddonMessageResult; "wurf": es wirft.
local antwort = true
u.C_ChatInfo = {
    RegisterAddonMessagePrefix = function(p) welt.praefix = p return true end,
    SendAddonMessage = function(p, t, k)
        if antwort == "wurf" then error("SendAddonMessage wirft") end
        gesendet[#gesendet + 1] = {p, t, k}
        return antwort
    end,
    InChatMessagingLockdown = function() return sperre end,
}
u.IsInGuild = function() return welt.gilde and true or false end
u.UnitIsAFK = function() return welt.afk and true or false end
u.C_Timer = u.C_Timer or {}
u.C_Timer.NewTicker = function(_, fn)
    local t = {fn = fn, an = true}
    t.Cancel = function(self) self.an = false end
    takte[#takte + 1] = t
    return t
end
u.SanaProfile = u.SanaProfile or {}
welt.gruppe = 0

for _, e in ipairs({"PLAYER_LOGIN", "PLAYER_ENTERING_WORLD"}) do
    for _, f in ipairs(welt.rahmen or {}) do
        if f._ereignisse and f._ereignisse[e] and f._skripte and f._skripte.OnEvent then
            pcall(f._skripte.OnEvent, f, e)
        end
    end
end

-------------------------------------------------
-- 1. Dauer am Statustext
-------------------------------------------------
do
    local Z, I = S.module.zustand, S.rahmen.indikator
    local eltern = u.CreateFrame("Frame")
    local function Neu(dauer)
        local e = {kennung = "t" .. tostring(dauer), art = "text", quelle = "status",
            anker = "CENTER", x = 0, y = 0, breite = 60, hoehe = 12,
            farbe = {1, 1, 1, 1}, an = true, zustandDauer = dauer}
        local t = I.Anlegen(eltern, e)
        I.Stellen(t, e, eltern)
        return t, e
    end
    local mit, eMit = Neu(true)
    local ohne, eOhne = Neu(false)
    local function Fuellen(wer)
        I.Fuellen(mit, eMit, wer or "player", "gruppe")
        I.Fuellen(ohne, eOhne, wer or "player", "gruppe")
    end
    pruefe("1 Dauertext 7", Z.Dauertext(7), "0:07")
    pruefe("1 Dauertext 760", Z.Dauertext(760), "12:40")
    pruefe("1 Dauertext 3723", Z.Dauertext(3723), "1:02:03")
    pruefe("1 Dauertext Unsinn", Z.Dauertext("x"), "0:00")

    Fuellen()
    pruefe("1 lebend, mit Haken", mit.region._text, "")
    pruefe("1 lebend: kein Takt", select(1, Z.ZeitTeile()), 0)

    -- DIE ZEIT VERGEHT IM SEKUNDENTAKT, wie im Spiel (0.168.8): eine
    -- Uhr, auf die länger als Z.DAUER_LUECKE niemand sieht, verfällt.
    -- Ein Sprung von 83 Sekunden ohne Takt wäre "niemand sah hin".
    function Bis(t)
        while welt.zeit < t do
            welt.zeit = math.min(t, welt.zeit + 1)
            Z.Ticken()
        end
    end
    welt.tot = true
    Fuellen()
    pruefe("1 tot beim ersten Sehen", mit.region._text, "Tot 0:00")
    pruefe("1 tot ohne Haken", ohne.region._text, "Tot")
    local n, laeuft = Z.ZeitTeile()
    pruefe("1 ein Text im Takt", n, 1)
    pruefe("1 der Takt läuft", laeuft, true)

    Bis(1083)
    Z.Ticken()
    pruefe("1 nach 83 Sekunden", mit.region._text, "Tot 1:23")
    pruefe("1 der Takt fasst den Text ohne Haken nicht an", ohne.region._text, "Tot")

    -- Der Token wandert, die GUID bleibt: die Uhr geht mit.
    I.Fuellen(mit, eMit, "party1", "gruppe")
    pruefe("1 anderer Token, dieselbe GUID", mit.region._text, "Tot 1:23")

    -- Belebung: keine Uhr am Text, aber sie läuft darunter weiter.
    u.UnitHasIncomingResurrection = function() return welt.belebung and true or false end
    welt.belebung = true
    Bis(1100)
    Fuellen()
    wahr("1 Belebung zeigt eine Uhr: " .. tostring(mit.region._text),
        not tostring(mit.region._text):find("%d:%d%d"))
    wahr("1 Belebung zeigt nichts", (mit.region._text or "") ~= "")
    welt.belebung = false
    Bis(1120)
    Z.Ticken()
    pruefe("1 Belebung abgelehnt: die Uhr lief weiter", mit.region._text, "Tot 2:00")

    -- Zustandswechsel beginnt neu.
    welt.tot, welt.verbunden = false, false
    Fuellen()
    pruefe("1 offline beginnt bei null", mit.region._text, "Offline 0:00")
    welt.verbunden, welt.afk = true, true
    welt.zeit = 1130
    Fuellen()
    pruefe("1 AFK beginnt bei null", mit.region._text, "AFK 0:00")

    -- Vorbei: blankes Wort, kein Takt mehr.
    welt.afk = false
    Z.Ticken()
    pruefe("1 wieder da", mit.region._text, "")
    n, laeuft = Z.ZeitTeile()
    pruefe("1 kein Text mehr im Takt", n, 0)
    pruefe("1 der Takt steht", laeuft, false)
    wahr("1 der Ticker wurde nicht abgesagt", takte[#takte] and takte[#takte].an == false)

    -- Wieder tot: neue Uhr, nicht die alte.
    welt.tot = true
    welt.zeit = 2000
    Fuellen()
    pruefe("1 zweiter Tod beginnt bei null", mit.region._text, "Tot 0:00")

    -- ZURUECK IN DEN VORRAT RAEUMT DIE UHR (0.168.3). Das Teil wird
    -- danach als Namenstext gebraucht -- der Takt darf es nicht mehr
    -- kennen (Revision, Fund 3.1).
    pruefe("1 vor dem Lösen im Takt", (Z.ZeitTeile()), 1)
    I.Loesen(mit)
    local nL, laeuftL = Z.ZeitTeile()
    pruefe("1 nach dem Lösen noch im Takt", nL, 0)
    pruefe("1 nach dem Lösen läuft der Takt", laeuftL, false)
    local eName = {kennung = "tName", art = "text", quelle = "name",
        anker = "CENTER", x = 0, y = 0, breite = 60, hoehe = 12,
        farbe = {1, 1, 1, 1}, an = true}
    local alsName = I.Anlegen(eltern, eName)
    I.Stellen(alsName, eName, eltern)
    pruefe("1 INSTRUMENT: der Vorrat gibt dasselbe Teil", alsName == mit, true)
    I.Fuellen(alsName, eName, "player", "gruppe")
    local name = alsName.region._text
    wahr("1 INSTRUMENT: kein Name", name ~= nil and name ~= "")
    welt.zeit = 2005
    Z.Ticken()
    pruefe("1 der Takt schreibt in den Namenstext", alsName.region._text, name)
    I.Loesen(alsName)
    welt.tot = false
    Fuellen()

    -- Das Abbild zeigt, was der Haken tut.
    I.Fuellen(mit, eMit, nil, "gruppe")
    I.Fuellen(ohne, eOhne, nil, "gruppe")
    wahr("1 Abbild mit Haken ohne Uhr: " .. tostring(mit.region._text),
        tostring(mit.region._text):find("1:23", 1, true) ~= nil)
    wahr("1 Abbild ohne Haken mit Uhr", not tostring(ohne.region._text):find("%d:%d%d"))
end

-------------------------------------------------
-- 2. Versionsvergleich
-------------------------------------------------
local U = S.module.update
wahr("2 kein Modul", type(U) == "table")
do
    local FAELLE = {
        {"0.120.1", "0.120.0", true}, {"0.121.0", "0.120.9", true},
        {"1.0.0", "0.999.999", true}, {"0.120.0", "0.120.0", false},
        {"0.119.9", "0.120.0", false}, {"0.9.0", "0.10.0", false},
        {"9.9", "0.1.0", false}, {"99999.0.0", "0.1.0", false},
        {"1.0.0x", "0.1.0", false}, {" 1.0.0", "0.1.0", false},
        {nil, "0.1.0", false}, {"1.0.0", nil, false}, {12, "0.1.0", false},
        {"1.0.0\n", "0.1.0", false},
    }
    for _, f in ipairs(FAELLE) do
        pruefe("2 Neuer(" .. tostring(f[1]) .. ", " .. tostring(f[2]) .. ")",
            U.Neuer(f[1], f[2]), f[3])
    end
    wahr("2 die eigene Version ist nicht lesbar: " .. U.Eigene(), U.Zahlen(U.Eigene()) ~= nil)
    wahr("2 Präfix zu lang", #U.PRAEFIX <= 16 and #U.PRAEFIX > 3)
    pruefe("2 Präfix angemeldet", welt.praefix, U.PRAEFIX)
end

-------------------------------------------------
-- 3. Senden
-------------------------------------------------
local eigene = U.Eigene()
local a, b, c = U.Zahlen(eigene)
local HOEHER = a .. "." .. b .. "." .. (c + 1)
local NOCH_HOEHER = a .. "." .. (b + 1) .. ".0"
local AELTER = (b > 0) and (a .. "." .. (b - 1) .. ".0") or "0.0.0"
do
    pruefe("3 allein und ohne Gilde wird gesendet", #gesendet, 0)
    welt.gilde = true
    welt.zeit = 5000
    pruefe("3 Ansagen an die Gilde", U.Ansagen(), 1)
    pruefe("3 eine Sendung", #gesendet, 1)
    local s = gesendet[1] or {}
    pruefe("3 Präfix", s[1], U.PRAEFIX)
    pruefe("3 Inhalt ist die Version und sonst nichts", s[2], eigene)
    pruefe("3 Kanal", s[3], "GUILD")
    pruefe("3 gleich noch einmal", U.Senden("GUILD"), false)
    Bis(5059)
    pruefe("3 nach 59 Sekunden", U.Senden("GUILD"), false)
    Bis(5061)
    pruefe("3 nach 61 Sekunden", U.Senden("GUILD"), true)
    -- Je Kanal eine eigene Pause.
    welt.gruppe = 5
    pruefe("3 Gruppe ist ein anderer Kanal", U.Senden("PARTY"), true)
    pruefe("3 Gruppenkanal in der Gruppe", U.Gruppenkanal(), "PARTY")
    welt.schlachtzug = true
    pruefe("3 Gruppenkanal im Schlachtzug", U.Gruppenkanal(), "RAID")
    welt.schlachtzug = false
    welt.gruppe = 0
    pruefe("3 Gruppenkanal allein", U.Gruppenkanal(), nil)

    local vorher = #gesendet
    welt.zeit = 6000
    welt.kampf = true
    pruefe("3 im Kampf", U.Senden("GUILD"), false)
    welt.kampf = false
    sperre = true
    pruefe("3 in der Nachrichtensperre", U.Senden("GUILD"), false)
    sperre = false
    pruefe("3 nichts ging hinaus", #gesendet, vorher)
    pruefe("3 danach geht es wieder", U.Senden("GUILD"), true)
    pruefe("3 kein Kanal", U.Senden(nil), false)
end

-------------------------------------------------
-- 3b. Das Ergebnis des Sendens (0.168.17)
--
-- Gemessen im Spiel: SendAddonMessage(..., "GUILD") ohne Gilde gibt 10
-- zurück (NotInGuild) und wirft nicht. Bis dahin galt das als gesendet.
-------------------------------------------------
do
    welt.gilde = true
    -- Zwischen 6000 (Abschnitt 3) und 9000 (Abschnitt 4): der
    -- letzte Zeitpunkt hier ist 7225, lange vor dessen Pause.
    welt.zeit = 6500
    -- 0 ist Erfolg.
    antwort = 0
    local g, ab = U.gesendet, U.abgelehnt
    pruefe("3b Ergebnis 0 gilt nicht als gesendet", U.Senden("GUILD"), true)
    pruefe("3b Ergebnis 0 wurde nicht gezählt", U.gesendet, g + 1)
    -- 10: abgelehnt -- nicht gezählt, und KEINE Minutensperre.
    welt.zeit = 6600
    antwort = 10
    pruefe("3b Ergebnis 10 gilt als gesendet", U.Senden("GUILD"), false)
    pruefe("3b Ergebnis 10 wurde als gesendet gezählt", U.gesendet, g + 1)
    pruefe("3b Ergebnis 10 wurde nicht als abgelehnt gezählt", U.abgelehnt, ab + 1)
    pruefe("3b das letzte Ergebnis ist nicht gemerkt", U.letztes, 10)
    antwort = 0
    -- Eine KURZE Sperre (0.168.22): zehn Sekunden, damit ein Kanal,
    -- der dauerhaft absagt, nicht bei jedem Gruppenereignis gefragt
    -- wird.
    local rufeVor = #gesendet
    welt.zeit = 6601
    pruefe("3b eine Sekunde nach der Absage wird schon wieder gefragt",
        U.Senden("GUILD"), false)
    pruefe("3b in der kurzen Sperre wurde SendAddonMessage gerufen", #gesendet, rufeVor)
    welt.zeit = 6600 + U.ABSAGE_PAUSE - 0.5
    pruefe("3b kurz vor Ablauf der kurzen Sperre", U.Senden("GUILD"), false)
    welt.zeit = 6600 + U.ABSAGE_PAUSE
    pruefe("3b nach einer Absage ist der Kanal eine Minute gesperrt",
        U.Senden("GUILD"), true)
    -- 3 und 8: gedrosselt -- DAS sperrt.
    for _, wert in ipairs({3, 8}) do
        welt.zeit = welt.zeit + 100
        antwort = wert
        pruefe("3b Ergebnis " .. wert .. " gilt als gesendet", U.Senden("GUILD"), false)
        antwort = 0
        welt.zeit = welt.zeit + 1
        pruefe("3b nach der Drosselung (" .. wert .. ") wurde gleich wieder gesendet",
            U.Senden("GUILD"), false)
        welt.zeit = welt.zeit + 61
        pruefe("3b eine Minute nach der Drosselung (" .. wert .. ") geht nichts",
            U.Senden("GUILD"), true)
    end
    -- Ein Wurf: nicht gesendet, und der Lauf bleibt stehen.
    welt.zeit = welt.zeit + 100
    antwort = "wurf"
    g = U.gesendet
    local ok, wie = pcall(U.Senden, "GUILD")
    wahr("3b ein Wurf reißt durch: " .. tostring(wie), ok)
    pruefe("3b ein Wurf gilt als gesendet", wie, false)
    pruefe("3b ein Wurf wurde gezählt", U.gesendet, g)
    -- Der Bericht nennt es.
    antwort = 10
    welt.zeit = welt.zeit + 100
    U.Senden("GUILD")
    local text = table.concat(U.Bericht(), "\n")
    wahr("3b der Bericht nennt die Absagen nicht", text:find("abgelehnt: ", 1, true) ~= nil)
    wahr("3b der Bericht nennt das letzte Ergebnis nicht",
        text:find("letztes Ergebnis: 10", 1, true) ~= nil)
    antwort = true
    welt.zeit = welt.zeit + 100
end

-------------------------------------------------
-- 4. Hören
-------------------------------------------------
do
    local L = S.kern.sprache
    local function Zeilen() local n = #gedruckt gedruckt = {} return n end
    Zeilen()
    local gehoert = U.gehoert
    pruefe("4 fremdes Präfix", U.Gehoert("Anderes", HOEHER, "GUILD"), false)
    pruefe("4 Unsinn", U.Gehoert(U.PRAEFIX, "kauf gold", "GUILD"), false)
    pruefe("4 nichts gezählt", U.gehoert, gehoert)
    pruefe("4 nichts gemeldet", Zeilen(), 0)
    pruefe("4 nichts gemerkt", u.SanaProfile.updateGesehen, nil)

    pruefe("4 gleiche Version", U.Gehoert(U.PRAEFIX, eigene, "GUILD"), true)
    pruefe("4 gleiche Version meldet nichts", Zeilen(), 0)

    pruefe("4 höhere Version", U.Gehoert(U.PRAEFIX, HOEHER, "GUILD"), true)
    pruefe("4 gemerkt", u.SanaProfile.updateGesehen, HOEHER)
    pruefe("4 Bekannt", U.Bekannt(), HOEHER)
    local z = gedruckt[1] or ""
    pruefe("4 eine Zeile", Zeilen(), 1)
    wahr("4 die Zeile nennt die neue Version nicht: " .. z, z:find(HOEHER, 1, true) ~= nil)
    wahr("4 die Zeile nennt die eigene nicht", z:find(eigene, 1, true) ~= nil)
    wahr("4 die Zeile nennt CurseForge nicht", z:find("CurseForge", 1, true) ~= nil)
    U.Gehoert(U.PRAEFIX, HOEHER, "GUILD")
    pruefe("4 dieselbe Version meldet nicht noch einmal", Zeilen(), 0)

    U.Gehoert(U.PRAEFIX, NOCH_HOEHER, "PARTY")
    pruefe("4 eine noch höhere meldet wieder", Zeilen(), 1)
    pruefe("4 die höchste bleibt gemerkt", u.SanaProfile.updateGesehen, NOCH_HOEHER)
    U.Gehoert(U.PRAEFIX, HOEHER, "GUILD")
    pruefe("4 eine niedrigere überschreibt die höchste nicht",
        u.SanaProfile.updateGesehen, NOCH_HOEHER)

    -- Der andere ist älter: er bekommt unsere, gedrosselt, und nur auf
    -- Gilde oder Gruppe.
    welt.zeit = 9000
    local vorher = #gesendet
    U.Gehoert(U.PRAEFIX, AELTER, "RAID")
    pruefe("4 Antwort an den Älteren", #gesendet, vorher + 1)
    pruefe("4 Antwort auf seinem Kanal", gesendet[#gesendet][3], "RAID")
    U.Gehoert(U.PRAEFIX, AELTER, "RAID")
    pruefe("4 die Antwort ist gedrosselt", #gesendet, vorher + 1)
    U.Gehoert(U.PRAEFIX, AELTER, "WHISPER")
    pruefe("4 keine Antwort im Flüstern", #gesendet, vorher + 1)
    pruefe("4 ein Älterer meldet nichts", Zeilen(), 0)

    -- Beim nächsten Anmelden: wieder melden. Die Sitzungsmerker sitzen
    -- im Modul; ein frischer Lauf wäre eine neue Welt -- hier genügt
    -- der englische Satz und der abgeschaltete Hinweis über eine
    -- dritte Version.
    local DRITTE = a .. "." .. (b + 2) .. ".0"
    pruefe("4 abschalten", U.Setzen(false), true)
    pruefe("4 aus", U.An(), false)
    U.Gehoert(U.PRAEFIX, DRITTE, "GUILD")
    pruefe("4 abgeschaltet: keine Zeile", Zeilen(), 0)
    pruefe("4 abgeschaltet: trotzdem gemerkt", u.SanaProfile.updateGesehen, DRITTE)
    Bis(9100)
    vorher = #gesendet
    U.Gehoert(U.PRAEFIX, AELTER, "GUILD")
    pruefe("4 abgeschaltet: die Antwort geht trotzdem", #gesendet, vorher + 1)
    U.Setzen(true)
    pruefe("4 wieder an", U.An(), true)
    pruefe("4 An wird nicht gespeichert", u.SanaProfile.updateAus, nil)

    -- Start: der Vermerk meldet sich; englisch.
    L.Setzen("en") L.Festlegen()
    U.Start()
    z = gedruckt[1] or ""
    pruefe("4 Start meldet die gemerkte Version", Zeilen(), 1)
    wahr("4 englisch bleibt deutsch: " .. z, not z:find("verfügbar", 1, true)
        and z:find("available", 1, true) ~= nil and z:find(DRITTE, 1, true) ~= nil)
    L.Setzen("de") L.Festlegen()

    -- Nach dem Update fällt der Vermerk weg.
    u.SanaProfile.updateGesehen = eigene
    U.Start()
    pruefe("4 Vermerk nach dem Update", u.SanaProfile.updateGesehen, nil)
    pruefe("4 Start ohne Vermerk meldet nichts", Zeilen(), 0)
    u.SanaProfile.updateGesehen = "unsinn"
    U.Start()
    pruefe("4 ein kaputter Vermerk wird geräumt", u.SanaProfile.updateGesehen, nil)

    -- Der Befehl.
    local ok, err = pcall(u.SlashCmdList["SANA"], "update")
    wahr("4 /sana update wirft: " .. tostring(err), ok)
    wahr("4 /sana update druckt nichts", Zeilen() >= 3)
    pcall(u.SlashCmdList["SANA"], "update aus")
    pruefe("4 /sana update aus", U.An(), false)
    pcall(u.SlashCmdList["SANA"], "update an")
    pruefe("4 /sana update an", U.An(), true)
end

-------------------------------------------------
-- 5. Erste Schritte
-------------------------------------------------
do
    local F = S.oberflaeche.fenster
    wahr("5 die Seite fehlt", F.seiten["start"] ~= nil)
    pruefe("5 unten in der Leiste", F.UNTEN["start"], true)
    pruefe("5 öffnet", F.Oeffnen("start"), true)
    local liste = F.Laschenliste("start")
    pruefe("5 Zahl der Laschen", #liste, 6)
    local aufgaben = 0
    for _, l in ipairs(liste) do
        pruefe("5 Lasche " .. l.schluessel .. " öffnet", F.LascheWaehlen
            and F.LascheWaehlen("start", l.schluessel) ~= false, true)
        local fach = F.LascheInhalt("start", l.schluessel)
        local n = type(fach) == "table" and #(fach._sanaBausteine or {}) or 0
        -- EINE ZEILE JE AUFGABE seit 0.133.0 (vorher zwei Bausteine).
        wahr("5 " .. l.schluessel .. " ist leer", n >= 2)
        local zeilen, vorher = 0, nil
        for _, b in ipairs(type(fach) == "table" and fach._sanaBausteine or {}) do
            wahr("5 " .. l.schluessel .. ": ein Baustein ist keine Tabellenzeile",
                b.tabellenzeile == true)
            if b.tabellenzeile then
                zeilen = zeilen + 1
                -- Titel, Text und Knopf sind da und nicht leer.
                wahr("5 Zeile ohne Titel", type(b.kopf:GetText()) == "string"
                    and #b.kopf:GetText() > 3)
                wahr("5 Zeile ohne Text", type(b.text:GetText()) == "string"
                    and #b.text:GetText() > 20)
                wahr("5 Zeile ohne Knopf", type(b.knopf) == "table")
                -- ABWECHSELND hinterlegt, die erste hell.
                pruefe("5 " .. l.schluessel .. " Zeile " .. zeilen
                    .. ": Hinterlegung", b.hell, zeilen % 2 == 1)
                -- Der Text steht RECHTS vom Titel, nicht darunter.
                local pk, pt = {b.kopf:GetPoint(1)}, {b.text:GetPoint(1)}
                wahr("5 der Text beginnt nicht rechts vom Titel",
                    pt[4] > pk[4] + 100 and pt[5] == pk[5])
                -- Der Knopf sitzt rechts oben, in jeder Zeile gleich.
                local pn = {b.knopf:GetPoint(1)}
                pruefe("5 Knopf nicht rechts oben", pn[1], "TOPRIGHT")
                if vorher then
                    pruefe("5 die Knöpfe stehen nicht untereinander", pn[4], vorher)
                end
                vorher = pn[4]
                -- Die Zeile ist so hoch wie ihr höchster Text plus Rand.
                local h = math.max(b.kopf:GetStringHeight(),
                    b.text:GetStringHeight(), 18) + 2 * F.TABELLE.RAND
                wahr("5 die Zeile ist niedriger als ihr Text ("
                    .. tostring(b:GetHeight()) .. " < " .. tostring(h) .. ")",
                    b:GetHeight() + 0.6 >= h)
            end
        end
        aufgaben = aufgaben + zeilen
    end
    pruefe("5 Zahl der Aufgaben", aufgaben, 24)  -- 24 seit 0.137.1
    local kaputt = {}
    for k, v in pairs(F.laschenFehler or {}) do kaputt[#kaputt + 1] = k .. ": " .. v end
    pruefe("5 Laschen mit Fehler: " .. table.concat(kaputt, " | "), #kaputt, 0)

    -- Jede genannte Beschriftung gibt es.
    local function Lies(p)
        local f = assert(io.open(WURZEL .. "/" .. p, "rb"))
        local s = f:read("*a"):gsub("\r\n", "\n")
        f:close()
        return s
    end
    local seiten = Lies("Oberflaeche/Modulseiten.lua")
    local ab = assert(seiten:find('F.UNTEN["start"]', 1, true))
    local block = seiten:sub(ab)
    local rest = {seiten:sub(1, ab - 1)}
    for _, d in ipairs(Stube.AusToc(WURZEL, TOC)) do
        if not d:find("Modulseiten", 1, true) and not d:find("Englisch", 1, true) then
            rest[#rest + 1] = Lies((d:gsub("\\", "/")))
        end
    end
    local alles = table.concat(rest, "\n")
    local gesehen, zahl = {}, 0
    for wort in block:gmatch("„(.-)“") do
        if not gesehen[wort] then
            gesehen[wort] = true
            zahl = zahl + 1
            -- Wörtlich als Zeichenkette, oder als Teil einer längeren
            -- Beschriftung ("Probegruppe beleben (Leben, ...)").
            wahr("5 „" .. wort .. "“ gibt es im Addon nicht",
                alles:find('"' .. wort, 1, true) ~= nil
                or alles:find(wort .. '"', 1, true) ~= nil)
        end
    end
    wahr("5 verdächtig wenige Beschriftungen: " .. zahl, zahl >= 40)

    -- DER KNOPF "Dorthin" (0.126.0): jede Aufgabe nennt eine Seite oder
    -- Lasche, und die lässt sich wirklich öffnen.
    local ziele, n = {}, 0
    for titel, ziel in block:gmatch('Aufgabe%(inhalt, "([^"]*)", "([%w]+)"') do
        n = n + 1
        ziele[ziel] = true
        pruefe("5 „" .. titel .. "“: das Ziel " .. ziel .. " öffnet nicht", F.Oeffnen(ziel), true)
    end
    pruefe("5 Aufgaben mit Knopf", n, 24)
    wahr("5 alle Aufgaben führen auf dieselbe Seite", next(ziele, next(ziele)) ~= nil)
    wahr("5 der Helfer baut keine Tabellenzeile mit Knopf",
        block:find('F.Tabellenzeile(inhalt, titel, text, "Dorthin",', 1, true) ~= nil
        and block:find('function() F.Oeffnen(ziel) end', 1, true) ~= nil)
    -- Der Helfer selbst: Überschrift und Knopf in einer Zeile, Text darunter.
    local M = S.oberflaeche.modulseiten
    local probe = u.CreateFrame("Frame")
    probe:SetSize(500, 400)
    local vorher = #(probe._sanaBausteine or {})
    local ok, err = pcall(M.Aufgabe, probe, "Probe", "profile", "Text")
    wahr("5 der Helfer wirft: " .. tostring(err), ok)
    -- Der Knopf der Zeile öffnet das Ziel.
    if ok and type(err) == "table" and err.knopf then
        F.Oeffnen("optionen")
        err.knopf._skripte.OnClick(err.knopf)
        pruefe("5 der Knopf öffnet sein Ziel nicht", F.Jetzt(), "profile")
        -- Der Durchschuss ist gesetzt -- am Text selbst, nicht nur als Zahl.
        wahr("5 kein Durchschuss", (F.TABELLE.DURCHSCHUSS or 0) >= 2)
        local gesetzt = nil
        for _, ruf in ipairs(err.text._rufe or {}) do
            if ruf.name == "SetSpacing" then gesetzt = ruf[1] end
        end
        pruefe("5 SetSpacing am Text", gesetzt, F.TABELLE.DURCHSCHUSS)
    else
        melde("5 der Helfer gibt keine Zeile mit Knopf zurück")
    end
    F.Oeffnen("start")
end

-------------------------------------------------
-- 6. Designer
-------------------------------------------------
do
    local f = assert(io.open(WURZEL .. "/Oberflaeche/Designer.lua", "rb"))
    local d = f:read("*a")
    f:close()
    for _, weg in ipairs({"reaktionHinweis", "lebenHinweis", "heilHinweis",
        "aurenBildHinweis", "aurenKennungenHinweis"}) do
        wahr("6 " .. weg .. " ist noch da", not d:find('Reihe("' .. weg .. '"', 1, true))
    end
    wahr("6 Dauer zeigen fehlt", d:find('"Dauer zeigen", "zustandDauer"', 1, true) ~= nil)
    local H = S.oberflaeche.hilfe
    wahr("6 kein Hilfetext zu Dauer zeigen",
        type(H["designer"]) == "table" and type(H["designer"]["Dauer zeigen"]) == "string")
    wahr("6 kein Hilfetext zum Versionshinweis",
        type(H["optionen"]) == "table"
        and type(H["optionen"]["Auf neuere Version hinweisen"]) == "string")
    local V = S.kern.vorlage
    local neu = V.Hinzufuegen("gruppe", {kennung = "v120_status", art = "text",
        quelle = "status", anker = "CENTER", x = 0, y = 0, breite = 0, hoehe = 12,
        farbe = {1, 1, 1, 1}, an = true})
    wahr("6 kein Statusindikator anzulegen", type(neu) == "table")
    local k = neu and neu.kennung
    pruefe("6 Vorgabe von zustandDauer", neu and neu.zustandDauer, false)
    pruefe("6 zustandDauer an", (V.Setzen("gruppe", k, "zustandDauer", true)), true)
    pruefe("6 zustandDauer gelesen", (V.Finden("gruppe", k) or {}).zustandDauer, true)
    pruefe("6 Unsinn wird abgelehnt", (V.Setzen("gruppe", k, "zustandDauer", "ja")), false)
end

print("---- v120_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
