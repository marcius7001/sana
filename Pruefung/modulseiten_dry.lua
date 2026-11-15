-- Trockenlauf für Oberflaeche/Modulseiten.lua
--
-- Der wichtigste Test hier ist die GEMESSENE HÖHE je Seite (Teil 2).
-- Eine Seite rollt nicht; was über 440 Einheiten hinausgeht, hängt
-- unter dem Rand und ist nicht zu bedienen. Gerechnet hat die Datei
-- selbst, gemessen wird hier -- und genau diese Messung hat die erste
-- Fassung der Auren-Seite mit 444 erwischt.
--
-- Umgebungsvariablen: SANA, TOC, KARG=1, KEINEAUREN=1
local WURZEL = os.getenv("SANA") or ".."
local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")

local fehler = 0
local function melde(t) print("FEHLER: " .. t) fehler = fehler + 1 end
local function pruefe(t, ist, soll)
    if ist ~= soll then melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll)) end
end
local function wahr(t, ist) if not ist then melde(t) end end

local function AusToc(name)
    local f = assert(io.open(WURZEL .. "/" .. name), name .. " fehlt")
    local t = f:read("*a"); f:close()
    local liste = {}
    for zeile in t:gmatch("[^\r\n]+") do
        if not zeile:match("^##") and zeile:match("%.lua%s*$") then
            liste[#liste + 1] = (zeile:gsub("\\", "/"):gsub("%s+$", ""))
        end
    end
    return liste
end

local KARG = os.getenv("KARG") == "1"
local TOC = os.getenv("TOC") or "Sana.toc"
local welt = {print = function() end, gruppe = 5, leben = "GEHEIM",
              lebenMax = "GEHEIM", name = "GEHEIM", klasse = "PRIEST",
              kraftTyp = 0, kraftToken = "MANA", zeiger = {0, 0},
              keineVorlagen = KARG, keineAuren = os.getenv("KEINEAUREN") == "1"}
local S, u = Stube.Laden(WURZEL, AusToc(TOC), welt)

local function Feuern(ereignis, ...)
    for _, f in ipairs(welt.rahmen or {}) do
        if f._ereignisse and f._ereignisse[ereignis] and f._skripte and f._skripte.OnEvent then
            local ok, err = pcall(f._skripte.OnEvent, f, ereignis, ...)
            if not ok then melde(ereignis .. " wirft: " .. tostring(err)) end
        end
    end
end

local F = S.oberflaeche.fenster
local MS = S.oberflaeche.modulseiten
wahr("Modulseiten nicht angemeldet", MS ~= nil)

-------------------------------------------------
-- DIESE DATEI MELDET SEIT 0.53.0 KEINE LASCHE MEHR AN
--
-- "ressourcen" war bis 0.33.0 eine Seite, von 0.34.0 bis 0.52.1 eine
-- Lasche von "Aussehen" -- und ist jetzt ganz weg: Balken und
-- Punkteleiste sind zwei INDIKATORARTEN, und die legt der Nutzer im
-- Designer. Oberflaeche/Modulseiten.lua hat darum ein leeres
-- MS.LASCHEN; die Liste selbst bleibt dort stehen, damit eine
-- spätere Lasche nur eingetragen und nicht erst die Mechanik
-- zurückgebaut werden muss.
--
-- DASS SIE LEER IST, WIRD GEMESSEN und nicht weggelassen. Hier stand
-- bis 0.52.1 die umgekehrte Behauptung; eine Zahl, die niemand mehr
-- nachzaehlt, ist genau die Stelle, an der eine halb zurückgebaute
-- Lasche stumm wieder auftaucht -- angemeldet, aber ohne Fach, also
-- in keiner Auffrischung und in keinem Bericht.
--
-- WO EINE LASCHE HAENGT, sagt weiterhin die Datei selbst
-- (MS.LASCHEN). Hier abgeschrieben wäre es eine zweite Wahrheit
-- (Regel 11), und das Gerüst darunter bleibt darum stehen: es trägt
-- jetzt die Probelasche (siehe gleich) und nimmt eine neue
-- Modullasche ohne eine Zeile Umbau wieder auf.
-------------------------------------------------
local LASCHE = {}
for _, l in ipairs((MS and MS.LASCHEN) or {}) do
    LASCHE[l.schluessel] = l.seite
end
-- ZWEI SEIT 0.119.0: "reichweite" und "bufftracker" sind Laschen der
-- Seite "Allgemein".
pruefe("Zahl der Modullaschen", #((MS and MS.LASCHEN) or {}), 2)
pruefe("reichweite gehört zu allgemein", LASCHE["reichweite"], "allgemein")
pruefe("bufftracker gehört zu allgemein", LASCHE["bufftracker"], "allgemein")

-------------------------------------------------
-- DIE PROBELASCHE: "Fläche und Rand" (Seite "Aussehen")
--
-- Teil 5 und die scharfe Zweirahmenprobe in Teil 5b standen bis
-- 0.52.1 auf der Ressourcen-Lasche. Den Gegenstand gibt es nicht
-- mehr, die FRAGE aber unverändert: schreibt ein Bedienelement
-- wirklich nur in den Abschnitt des gerade gestellten Rahmens?
-- Gestellt wird sie jetzt an "Fläche und Rand" -- derselbe Weg, den
-- ein Klick nimmt (Seite öffnen, Lasche wählen, im FACH arbeiten),
-- derselbe Bereich je Rahmen ("aussehen") und dieselbe geteilte
-- Rahmenauswahl oben auf der Seite.
--
-- SIE KOMMT AUS Oberflaeche/Fenster.lua, nicht aus dieser Datei.
-- Darum zählt Teil 1 nach, dass sie dort wirklich angemeldet ist:
-- ein Laschenname, den nur diese Prüfung kennt, liesse jeden Teil,
-- der auf ihm steht, stumm leerlaufen.
-------------------------------------------------
--
-- SEIT 0.78.0 IST DIE PROBELASCHE "Einstellungen" AUF DER SEITE
-- "Profile". Die Seite "Aussehen" gibt es nicht mehr -- ihr letzter
-- Regler, der Eckradius, steht im Designer. Was hier an einer Lasche
-- gemessen wird (angemeldet, traege gebaut, in einem Rollfach), ist
-- an jeder Lasche dieselbe Frage; "Profile" ist die Seite, die noch
-- welche hat.
--
-- TEIL 5 UND 5b SIND MIT DEM REGLER UMGEZOGEN: "schreibt er in den
-- Abschnitt des gestellten Rahmens, und nur in den" steht jetzt in
-- Pruefung/designer_dry.lua, Abschnitt 17 -- dort ist die
-- Vorlagenauswahl die Rahmenauswahl.
local PROBE_SEITE, PROBE_LASCHE = "profile", "einstellungen"
LASCHE[PROBE_LASCHE] = PROBE_SEITE

local function Oeffnen(k)
    local seite = LASCHE[k]
    if not seite then return F.Oeffnen(k) end
    if not F.Oeffnen(seite) then return false end
    return F.LascheWaehlen(seite, k)
end

-- Der Inhaltsrahmen -- bei einer Seite ihr Inhalt, bei einer Lasche
-- ihr Fach. nil, solange nichts gebaut ist.
local function Inhalt(k)
    local seite = LASCHE[k]
    if seite then return F.LascheInhalt(seite, k) end
    local s = F.seiten[k]
    return (s and s.gebaut) and s.inhalt or nil
end

-- Was offen ist, wenn k offen ist.
local function Offen(k)
    local seite = LASCHE[k]
    if not seite then return F.Jetzt() end
    if F.Jetzt() ~= seite then return F.Jetzt() end
    return F.LascheJetzt(seite)
end

-- 1. Träge: angemeldet, aber nichts gebaut
-- "reichweite" SEIT 0.80.0: die Seite "aggro" gibt es nicht mehr
-- (ihre Farbe steht am Aggroindikator im Designer), und "reichweite"
-- ist die Modulseite, die bleibt. Die Fragen dieses Laufs -- traege
-- gebaut, oeffnet, frischt auf, traegt einen Berichtsblock -- sind an
-- jeder Modulseite dieselben.
wahr("1 Seite reichweite fehlt", F.Teil("reichweite") ~= nil)
if F.Teil("reichweite") then
    pruefe("1 Seite reichweite schon gebaut", F.Teil("reichweite").gebaut, false)
end
-- Die Probelasche ist angemeldet und ihr Fach steht noch nicht:
-- gebaut wird es erst, wenn "Aussehen" einmal offen war.
local function LascheAngemeldet(seite, schluessel)
    for _, e in ipairs(F.Laschenliste(seite)) do
        if e.schluessel == schluessel then return true end
    end
    return false
end
wahr("1 Lasche " .. PROBE_LASCHE .. " fehlt an der Seite " .. PROBE_SEITE,
    LascheAngemeldet(PROBE_SEITE, PROBE_LASCHE))
pruefe("1 Lasche " .. PROBE_LASCHE .. " schon gebaut",
    Inhalt(PROBE_LASCHE), nil)
pruefe("1 Fenster schon gebaut", F.rahmen, nil)

Feuern("PLAYER_LOGIN")
Feuern("PLAYER_ENTERING_WORLD")

-- 2. Jede Seite öffnet und baut
--
-- Die Probelasche steht mit in dieser Schleife, obwohl sie keine
-- Modulseite ist: der Laschenzweig unten misst, DASS das Fach einer
-- Lasche in einem Rollfach hängt und dieses Fach nicht höher ist als
-- die Seite nutzbar hat. Diese Messung gibt es nur hier
-- (Pruefung/voll_dry.lua, Abschnitt 7c2, zählt nur nach, dass das
-- Fach mitwaechst), und mit der Ressourcen-Lasche wäre sie 0.53.0
-- ersatzlos verschwunden. Nebenbei ist die Lasche danach gebaut --
-- darauf stehen Teil 5 und 5b.
local NUTZBAR = 440
local MS_RAHMEN = MS and MS.Rahmen and MS.Rahmen() or "spieler"
for _, k in ipairs({PROBE_LASCHE, "reichweite"}) do
    pruefe("2 Öffnen " .. k, Oeffnen(k), true)
    pruefe("2 offen " .. k, Offen(k), k)
    local inhalt = Inhalt(k)
    wahr("2 " .. k .. " nicht gebaut", inhalt ~= nil)
    if inhalt then
        local liste = inhalt._sanaBausteine
        wahr("2 " .. k .. " ohne Bausteine",
            type(liste) == "table" and #liste > 0)
        local hoch = -(inhalt._sanaY or 0)
        if not LASCHE[k] then
            -- EINE SEITE ROLLT NICHT: was über NUTZBAR hinausgeht,
            -- hängt unter dem Rand und ist nicht zu bedienen.
            print(string.format("   %-11s Bausteine %2d, Höhe %d von %d",
                k, type(liste) == "table" and #liste or 0, hoch, NUTZBAR))
            if hoch > NUTZBAR then
                melde("2 " .. k .. " ist zu hoch: " .. hoch)
            end
        else
            -- EINE LASCHE DARF HOEHER SEIN ALS IHR FACH -- dafür
            -- steht sie in einem Rollfach. Die Höhe allein ist hier
            -- also keine Behauptung; die Behauptung ist, DASS das Fach
            -- rollt, wenn der Client rollen kann. Taete es das nicht,
            -- schnitte der Halter ab (Pruefung/rollfach_dry.lua hält
            -- fest, dass er das tut) und die unteren 45 Einheiten der
            -- Lasche wären stumm verloren.
            local halter = inhalt:GetParent()
            -- Der Halter ist der Elternteil des Inhalts (Rückfall)
            -- oder dessen Elternteil (über die Rollbox).
            while halter and halter.rollt == nil and halter.GetParent do
                halter = halter:GetParent()
            end
            -- NICHT gegen K.rollfach gemessen: das fragt nach den
            -- GLOBALEN und bleibt unter KARG=1 wahr, während die
            -- VORLAGEN fehlen und halter.rollt falsch wird. Wer die
            -- beiden gleichsetzte, machte aus einer richtigen
            -- Unterscheidung einen Fehlschlag (Prüfung/
            -- rollfach_dry.lua, Teil 0 und Teil 2, hält beides
            -- getrennt fest).
            wahr("2 " .. k .. ": kein Rollfach um die Lasche",
                halter ~= nil and halter.rollt ~= nil)
            if halter and halter.rollt ~= nil then
                -- Das Fach darf nicht höher sein als die Seite
                -- nutzbar hat -- sonst hängt das Fach selbst unten
                -- heraus, und dann rollt zwar der Inhalt, aber die
                -- Rollleiste ist nicht zu fassen.
                if halter:GetHeight() > NUTZBAR then
                    melde("2 " .. k .. ": das Fach ist zu hoch: "
                        .. halter:GetHeight())
                end
                print(string.format(
                    "   %-11s Bausteine %2d, Höhe %d im Fach %d, rollt %s",
                    k, type(liste) == "table" and #liste or 0, hoch,
                    halter:GetHeight(), tostring(halter.rollt)))
            end
        end
    end
end

-- 3. F.Alles frischt alles auf, auch den Berichtsblock
--
-- NUR DIE MODULSEITEN: MS.Auffrischen läuft über MS.SCHLUESSEL und
-- MS.LASCHEN, und die Probelasche steht in keiner von beiden -- sie
-- gehört Oberflaeche/Fenster.lua. Sie hier mitzuzaehlen hiesse, von
-- Modulseiten.lua etwas zu verlangen, was es nicht angemeldet hat.
for _, k in ipairs({"reichweite"}) do
    local n = MS.Auffrischen(k)
    wahr("3 Auffrischen(" .. k .. ") frischt nichts auf", n > 0)
end
wahr("3 Auffrischen() ohne Argument", MS.Auffrischen() > 0)

-- 4. Berichtsblöcke tragen Text
local function Bloecke(inhalt, treffer)
    for _, b in ipairs((inhalt and inhalt._sanaBausteine) or {}) do
        if b.texte then treffer[#treffer + 1] = b end
        for _, fach in ipairs(b._sanaFaecher or {}) do Bloecke(fach, treffer) end
    end
    return treffer
end
-- Auch hier nur die Modulseiten: einen Berichtsblock hat, wer ein
-- Modul bedient. "Fläche und Rand" berichtet nichts.
-- SEIT 0.89.1 KEINER MEHR: der Block auf "reichweite" ist weg
-- (gemeldet mit Bild: "ich glaub das kann raus"). Die Schleife bleibt
-- stehen und prueft, was sie prueft, sobald wieder einer da ist.
do
    local bl = Bloecke(Inhalt("reichweite"), {})
    pruefe("4 reichweite traegt wieder einen Berichtsblock", #bl, 0)
    wahr("4 die Ueberschrift des Berichts steht noch da",
        #Stube.Bausteine(Inhalt("reichweite"), "text", "Bericht von diesem Client") == 0)
    wahr("4 der Knopf \"Neu messen\" steht noch da",
        #Stube.Bausteine(Inhalt("reichweite"), "knopf", "Neu messen") == 0)
    -- DER BERICHT SELBST BLEIBT, ueber den Befehl.
    local R = S.module.reichweite
    local okB, z = pcall(R.Bericht)
    wahr("4 R.Bericht wirft", okB)
    wahr("4 R.Bericht ist leer", okB and type(z) == "table" and #z > 3)
    wahr("4 /sana reichweite wirft", pcall(u.SlashCmdList["SANA"], "reichweite"))
end
for _, k in ipairs({}) do
    local bl = Bloecke(Inhalt(k), {})
    pruefe("4 " .. k .. " Zahl der Berichtsblöcke", #bl, 1)
    if bl[1] then
        local gefuellt = 0
        for _, t in ipairs(bl[1].texte) do
            if type(t._text) == "string" and t._text ~= "" then gefuellt = gefuellt + 1 end
        end
        wahr("4 " .. k .. " Berichtsblock leer", gefuellt > 0)
        -- Jede Zeile MUSS SetWordWrap(false) bekommen haben. Der Block
        -- hat feste Höhe; eine umbrechende Zeile schreibt in die
        -- nächste hinein und zwei Berichtszeilen liegen übereinander.
        for i, t in ipairs(bl[1].texte) do
            local ohneUmbruch = false
            for _, r in ipairs(t._rufe) do
                if r.name == "SetWordWrap" and r[1] == false then
                    ohneUmbruch = true
                end
            end
            wahr("4 " .. k .. " Zeile " .. i .. " darf umbrechen", ohneUmbruch)
        end
        print(string.format("   %-11s Berichtszeilen gefuellt: %d von %d | erste: %s",
            k, gefuellt, #bl[1].texte,
            tostring(bl[1].texte[1]._text):sub(1, 60)))
    end
end
-- DIE BEIDEN AURENSEITEN GIBT ES SEIT 0.20.0 NICHT MEHR, und das ist
-- die Behauptung dazu: sie sind nicht leer, sie sind WEG. Eine Seite,
-- die stehenbliebe und nichts stellte, wäre der schlimmere Zustand --
-- der Nutzer suchte dort weiter.
pruefe("4 die Seite auren ist wieder da", F.seiten["auren"], nil)
pruefe("4 die Seite aurenarten ist wieder da", F.seiten["aurenarten"], nil)
-- ZWEI SEITEN UND KEINE LASCHE seit 0.53.0. Die Zahl steht hier, weil
-- die Leiste genau darum gestrafft wurde: wäre "ressourcen" wieder
-- eine Seite, zaehlte SCHLUESSEL drei -- und die Leiste hätte wieder
-- elf Zeilen.
-- EINE SEIT 0.80.0: "aggro" ist in den Designer gezogen.
-- ZWEI SEIT 0.96.0: der Bufftracker, global wie die Reichweite.
-- NULL SEIT 0.119.0: beide sind Laschen von "Allgemein".
pruefe("4 Zahl der Modulseiten", #MS.SCHLUESSEL, 0)
-- Die Zahl der Modullaschen (0) steht im Kopfblock dieser Datei, wo
-- bis 0.52.1 die Behauptung "ressourcen ist eine Lasche" stand.
-- Zweimal dieselbe Zahl wären zwei Stellen, die auseinanderlaufen
-- können (Regel 11).
pruefe("4 ressourcen ist wieder eine Seite", F.seiten["ressourcen"], nil)
-- UND AUCH KEINE LASCHE MEHR. Die Behauptung von 0.52.1 kehrt sich
-- um: dort musste ihr Fach da sein, hier darf es die Lasche nicht
-- mehr geben. Gefragt wird die Laschenliste der Seite und nicht
-- Inhalt("ressourcen") -- das gäbe über den Rückfall auf F.seiten
-- schon wegen der Zeile darüber nil und wäre eine zweite Prüfung
-- derselben Sache.
wahr("4 die Lasche ressourcen ist wieder angemeldet",
    not LascheAngemeldet(PROBE_SEITE, "ressourcen"))
-- GEGENPROBE: die anderen sind da -- sonst wären die Zeilen oben
-- auch grün, wenn die ganze Datei nichts mehr anmeldet, und die Zeile
-- darüber wäre grün, wenn es die Seite "Aussehen" gar nicht gäbe.
wahr("4 die Lasche " .. PROBE_LASCHE .. " fehlt",
    LascheAngemeldet(PROBE_SEITE, PROBE_LASCHE)
    and Inhalt(PROBE_LASCHE) ~= nil)
wahr("4 die Seite reichweite fehlt", F.Teil("reichweite") ~= nil)
-- UND "aggro" IST WEG (0.80.0) -- nicht leer, WEG.
pruefe("4 die Seite aggro ist wieder da", F.seiten["aggro"], nil)

-- 5. und 5b. stehen seit 0.78.0 in Pruefung/designer_dry.lua
-- (Abschnitt 17): der Eckradius ist dorthin gezogen, und mit ihm die
-- Frage, ob ein Regler nur in den Abschnitt des gestellten Rahmens
-- schreibt. Die Seite "Aussehen" darf es nicht mehr geben -- eine
-- leere Seite, die stehenbliebe, waere der schlimmere Zustand.
local Sp = S.kern.speicher
pruefe("5 die Seite aussehen ist wieder da", F.seiten["aussehen"], nil)
pruefe("5 an aussehen ist wieder eine Lasche angemeldet",
    #F.Laschenliste("aussehen"), 0)

-- 6. Regler schreibt
local function Regler(inhalt, treffer)
    for _, b in ipairs((inhalt and inhalt._sanaBausteine) or {}) do
        if b.regler or b.plus then treffer[#treffer + 1] = b end
        for _, fach in ipairs(b._sanaFaecher or {}) do Regler(fach, treffer) end
    end
    return treffer
end
-- 6. DIE AGGROFARBE STAND HIER BIS 0.79.1 -- gemessen an der Seite
-- "Aggro" und am Rahmenabschnitt. Beides gibt es fuer sie nicht mehr:
-- sie ist das Feld "farbe" des Aggroindikators. Dass sie dort wirkt
-- und je Eintrag gilt, misst Pruefung/aggro_dry.lua (3b, 3c); dass
-- die alte Farbe hinueberwandert, Pruefung/kern_dry.lua (W3); dass
-- der Designer das Feld am Aggroindikator zeigt, designer_dry.

local z = MS.Bericht()
wahr("7 Bericht leer", type(z) == "table" and #z > 0)
if os.getenv("LAUT") == "1" then
    for _, zeile in ipairs(z) do print("   | " .. zeile) end
end

-------------------------------------------------
-- 8. Jede Seite bekommt ihre Einstellung vom MODUL
--
-- Abschnitt() nimmt M.Einstellung(), wenn das Modul eines hat, und
-- sonst den Abschnitt aus SanaDB. Der zweite Weg ist der schlechtere:
-- fallen die Vorgaben in Kern/Speicher.lua weg, ist die Seite tot,
-- während das Modul auf seinen eigenen Vorgaben weiterläuft -- zwei
-- Wahrheiten, und die eine sieht man nicht. Seit 0.7.0 haben alle drei
-- Module eines; diese Prüfung hält das fest.
--
-- M.Anwenden() ist die zweite Hälfte derselben Regel: das Modul weiß,
-- wie seine Einstellung wirksam wird, nicht die Oberfläche.
-------------------------------------------------
-- "auren" steht hier seit 0.20.0 nicht mehr: das Modul hat kein
-- M.Einstellung(rahmen) mehr, weil es keinen Abschnitt je Rahmen mehr
-- gibt -- seine Einstellung IST die Indikatorenliste. M.Anwenden() hat
-- es weiter, und dass es die Einträge liest, prüft voll_dry.
-- "ressourcen" steht seit 0.53.0 nicht mehr in dieser Schleife, und
-- zwar aus demselben Grund wie "auren": das Modul hat kein
-- M.Einstellung(rahmen) mehr. Es gibt keinen Abschnitt je Rahmen
-- mehr, in dem etwas stünde -- die Einstellung IST der
-- Indikatoreintrag in der VORLAGE, und dort stellt der Nutzer Lage
-- und Maße mit der Maus. Was das Modul statt dessen haben MUSS,
-- steht gleich unter der Schleife.
for _, name in ipairs({"aggro"}) do
    local modul = S.module[name]
    wahr("8 " .. name .. ": Modul fehlt", type(modul) == "table")
    if type(modul) == "table" then
        wahr("8 " .. name .. ": kein M.Einstellung()",
            type(modul.Einstellung) == "function")
        wahr("8 " .. name .. ": kein M.Anwenden()",
            type(modul.Anwenden) == "function")
        -- Und Abschnitt() muss wirklich DAS nehmen, nicht Sp.Teil:
        -- beide liefern hier eine Tabelle, aber nur eine füllt aus den
        -- Vorgaben des Moduls auf.
        local e = modul.Einstellung(MS.Rahmen())
        wahr("8 " .. name .. ": Einstellung gibt keine Tabelle",
            type(e) == "table")
        -- Und sie muss JE RAHMEN eine andere Tabelle sein, sonst ist
        -- der Rahmenschlüssel nur Zierde.
        local e2 = modul.Einstellung("begleiter")
        pruefe("8 " .. name .. ": Einstellung ist rahmenblind",
            e2 == e and MS.Rahmen() ~= "begleiter", false)
    end
end

-------------------------------------------------
-- 8b. UND DAS RESSOURCENMODUL HAT AUSDRÜCKLICH KEINE EINSTELLUNG
--
-- Es ist weiter geladen und weiter zu messen -- /sana ressourcen
-- bleibt der einzige Weg, auf diesem Client zu sehen, welche
-- Ressourcentypen Blizzard geheim hält. Was es NICHT mehr hat, ist
-- ein M.Einstellung(rahmen): seine Einstellung steht in der VORLAGE
-- als Indikatoreintrag, und ein zweiter Weg daneben wären zwei
-- Wahrheiten (Regel 11) -- genau der Zustand, den der Umbau
-- beseitigt hat.
--
-- DARUM STEHT DAS HIER ALS BEHAUPTUNG und nicht als Lücke in der
-- Schleife darüber: käme M.Einstellung zurück, kämen mit ihm ein
-- Abschnitt je Rahmen und eine zweite Stelle, an der ein Balken an
-- und aus geht. Das soll auffallen.
-------------------------------------------------
do
    local R = S.module["ressourcen"]
    wahr("8b Modul ressourcen fehlt", type(R) == "table")
    if type(R) == "table" then
        wahr("8b ressourcen: kein M.Bericht()", type(R.Bericht) == "function")
        wahr("8b ressourcen: kein M.Anwenden()", type(R.Anwenden) == "function")
        -- Die beiden Wege an die Einträge -- das, was die Einstellung
        -- ERSETZT hat. Ohne sie wäre die Zeile darunter auch grün,
        -- wenn das Modul nur noch eine leere Tabelle wäre.
        wahr("8b ressourcen: kein M.Eintraege()",
            type(R.Eintraege) == "function")
        wahr("8b ressourcen: kein M.Aufbauen()",
            type(R.Aufbauen) == "function")
        pruefe("8b ressourcen hat wieder ein M.Einstellung()",
            type(R.Einstellung), "nil")
    end
end

print(string.format("---- %s%s: %d Fehlschlaege", TOC, KARG and " KARG" or "", fehler))
os.exit(fehler > 0 and 1 or 0)
