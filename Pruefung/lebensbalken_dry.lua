--[[
Trockenlauf 0.54.0: der Lebensbalken als zehnte Indikatorart.

Bis 0.53.0 war der Lebensbalken eine EIGENSCHAFT DES RAHMENS -- für
jeden Knopf angelegt, mit SetAllPoints(knopf.flaeche) als ganzer
Geometrie, und acht Einstellungen im Rahmenabschnitt "aussehen".
Gewuenscht war, "den Lebensbalken auch als Indikator anzulegen".

Es ist derselbe Umbau, den 0.53.0 für den Ressourcenbalken gemacht
hat -- und darum ist Pruefung/ressourcen_dry.lua die Vorlage dieser
Datei. Geprüft wird aber, was bei DIESEM Umbau teuer war:

  1. Art UND Quelle sind angemeldet, und zwar in jeder der Listen.
     Die Quelle heißt "lebensbalken" und NICHT "leben": die Quelle
     "leben" gibt es schon, sie trägt den Lebenswert als TEXT
     ("70%"). Zwei Quellen desselben Namens wären zwei Wahrheiten
     über einen Schlüssel -- und die alte muss die neue Art
     ausdrücklich NICHT tragen.
  2. KEINE WERKSVORGABE, und zwar für mehrere Rahmen. Er steht nur
     im Katalog des Designers; ein Knopf ohne Eintrag hat keinen
     Lebensbalken, und die Knopffläche bleibt leer. Das ist die
     unbequeme Folge von "nur über den Katalog".
  3. Ein Eintrag gibt einen Balken, zwei Einträge zwei. Ohne Kennung
     gilt der erste in der REIHENFOLGE DER VORLAGE -- nicht der erste,
     den pairs hergibt. Eine Tabelle hat keine Reihenfolge, und "der
     erste" muss zweimal dasselbe heissen; die Heilvorschau hängt
     daran.
  4. DIE MASSE KOMMEN AUS I.FlaechenMasse, und dort heißt 0 bei
     BEIDEN Achsen "das Maß des Knopfes" -- anders als bei
     I.BalkenMasse, wo Höhe 0 die Vorgabehoehe 14 gibt. Beide
     Lesarten stehen hier nebeneinander, sonst ist die eine nur
     behauptet.
  5. DIE ACHT EINSTELLUNGEN SIND IN DEN EINTRAG GEWANDERT, und die
     alten Schlüssel in "aussehen" wirken NICHT mehr. Geprüft wird
     beides: dass jede aus dem Eintrag ankommt UND dass ein alter
     Schlüssel nichts tut.
  6. DIE BALKENTEXTUR hat weiter EINEN Besitzer (M.Textur), nimmt den
     Pfad aber aus dem Eintrag.
  7. DER MASKENRADIUS HAT EINEN NEUEN BESITZER: Module/Grund.lua. Ein
     Besitzer, den es nicht immer gibt, ist keiner -- und wer sich nur
     anhängt, darf den Radius nicht mitsetzen. Genau das war der
     Fehler von 0.9.2.
  8. Verschwindet der Eintrag, wird der Balken STILLGELEGT. Ein Rahmen
     lässt sich in WoW nicht löschen; wer ihn wegwirft, hat ihn beim
     nächsten Mal doppelt.
  9. GEHEIMWERTE gehen unverändert durch SetValue.

WAS DIESER LAUF NICHT KANN: echte Geheimwerte nachstellen, die
wirklich werfen. Die Stube macht issecretvalue(v) = (v == "GEHEIM"),
und ein Vergleich darauf wirft hier nicht. Geprüft wird darum NICHT,
dass die Zweige geheimfest sind, sondern nur, dass sie nicht
abbrechen und dass der Wert unverändert ankommt, statt unterwegs
gelesen oder gerechnet zu werden.
]]
local WURZEL = os.getenv("SANA") or ".."
local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")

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
local function nahe(t, ist, soll, luft)
    if type(ist) ~= "number" or type(soll) ~= "number" then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
        return
    end
    if math.abs(ist - soll) > (luft or 1) then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
    end
end

local TOC = os.getenv("TOC") or "Sana.toc"
local KARG = os.getenv("KARG") == "1"
local DATEIEN = Stube.AusToc(WURZEL, TOC)

local function NeueWelt(zusatz)
    local w = {print = function() end, gruppe = 5, leben = 70,
        lebenMax = 100, name = "Nolaf", klasse = "PRIEST",
        kraftTyp = 0, kraftToken = "MANA", zeiger = {0, 0},
        keineVorlagen = KARG}
    for k, v in pairs(zusatz or {}) do w[k] = v end
    local SN, uN = Stube.Laden(WURZEL, DATEIEN, w)
    for _, f in ipairs(w.rahmen or {}) do
        if f._ereignisse and f._skripte and f._skripte.OnEvent then
            for _, e in ipairs({"PLAYER_LOGIN", "PLAYER_ENTERING_WORLD"}) do
                if f._ereignisse[e] then
                    pcall(f._skripte.OnEvent, f, e)
                end
            end
        end
    end
    return SN, w, uN
end

local S, welt, u = NeueWelt()

local I = S.rahmen.indikator
local V = S.kern.vorlage
local K = S.rahmen.knopf
local Sp = S.kern.speicher
local A = S.kern.aussehen
-- DAS MODUL HAENGT UNTER S.module.leben und NICHT unter
-- S.module.lebensbalken: der Dateiname und der Name bei
-- K.ModulAnmelden sind "lebensbalken", der Platz im Namensraum ist
-- der alte. Das steht hier, weil es beim Schreiben dieser Datei
-- zweimal verwechselt wurde -- Module/Heilvorschau und
-- Module/Faehigkeitenbalken holen es genauso (S.module.leben).
local L = S.module.leben

-- Art und Quelle heissen GLEICH, und beide heissen NICHT "leben".
local ART = "lebensbalken"
local QUELLE = "lebensbalken"
local TEXTQUELLE = "leben"

-- Ein Pfad, der NICHT die Vorgabe ist (A.BALKEN_VORGABE ist
-- "Interface\Buttons\WHITE8x8"). Ohne diesen Unterschied wäre
-- "die Textur kommt aus dem Eintrag" auch dann wahr, wenn sie aus dem
-- Rückfall käme.
local PFAD = "Interface\\TargetingFrame\\UI-StatusBar"

local function Frisch()
    K.AlleAuffrischen("indikatoren")
    S.kern.kampf.Nachholen()
end

local function Satz(knopf)
    local s = knopf and knopf.teile and knopf.teile[ART]
    if type(s) ~= "table" then return nil end
    return s
end

local function Balken(knopf, kennung)
    local s = Satz(knopf)
    return s and s[kennung]
end

local knopf = S.rahmen.gruppe.knoepfe[1]
wahr("0 kein Gruppenknopf", knopf ~= nil)
wahr("0 das Modul fehlt unter S.module.leben", type(L) == "table")

-------------------------------------------------
-- 1. Angemeldet -- und zwar überall
--
-- VIER LISTEN müssen sich decken, und keine davon wird hier
-- abgeschrieben: I.ARTEN, V.FELDER.art.werte, die Quellenliste und
-- NUR_VORSCHAU. Eine Art, die nur in einer davon steht, fällt im
-- Spiel still durch -- der Designer zeigt sie und nichts entsteht,
-- oder sie entsteht und der Designer kennt sie nicht.
-------------------------------------------------
do
    local da = {}
    for _, a in ipairs(I.ARTEN) do da[a] = true end
    wahr("1 " .. ART .. " fehlt in I.ARTEN", da[ART])
    -- DIE ZEHNTE, und die Zahl steht hier EINZELN und wird nicht aus
    -- dem Pruefling geholt: eine Prüfung, die ihre Erwartung aus dem
    -- misst, was sie prüft, ist immer grün.
    pruefe("1 I.ARTEN zählt nicht zehn Arten", #I.ARTEN, 10)

    local feld
    for _, f in ipairs(V.FELDER) do
        if f.name == "art" then feld = f end
    end
    wahr("1 kein Feld art in V.FELDER", feld ~= nil)
    if feld then
        local dav = {}
        for _, a in ipairs(feld.werte) do dav[a] = true end
        wahr("1 " .. ART .. " fehlt in V.FELDER.art", dav[ART])
        -- BEIDE LISTEN GLEICH LANG UND ELEMENTWEISE GLEICH. Kern/Vorlage
        -- lädt VOR Rahmen/Indikator und kann die Liste nicht lesen --
        -- sie steht also zweimal da, und nur diese Zeilen halten sie
        -- zusammen. Ohne sie wäre eine Art, die in der einen fehlt und
        -- in der anderen doppelt steht, nicht zu sehen.
        pruefe("1 I.ARTEN und V.FELDER.art sind nicht gleich lang",
            #I.ARTEN, #feld.werte)
        for i = 1, math.min(#I.ARTEN, #feld.werte) do
            pruefe("1 Art " .. i .. " weicht ab", I.ARTEN[i], feld.werte[i])
        end
    end

    -- DIE QUELLE. Sie meldet sich über I.QuelleAnmelden an, und das
    -- schreibt in DREI Tabellen zugleich: I.QUELLEN (was der Designer
    -- anzeigt), IST_QUELLE (die Prüfung, sichtbar nur über
    -- V.Setzen) und quellen (das Verhalten). Fällt eine davon weg,
    -- bildet Quelle() den Namen still auf "fest" ab.
    wahr("1 Quelle " .. QUELLE .. " ist nicht angemeldet",
        type(I.quellen) == "table" and I.quellen[QUELLE] ~= nil)
    wahr("1 Quelle " .. QUELLE .. " hat kein Beispiel",
        type(I.Beispiel(QUELLE)) == "string")
    local inListe = false
    for _, q in ipairs(I.QUELLEN) do
        if q == QUELLE then inListe = true end
    end
    wahr("1 " .. QUELLE .. " fehlt in I.QUELLEN", inListe)

    -- Und die Quellenliste in V.FELDER wird nachgezogen: stuende die
    -- Quelle nur bei I und nicht hier, wiese V.Setzen sie ab und der
    -- Designer könnte sie nicht speichern.
    local qfeld
    for _, f in ipairs(V.FELDER) do
        if f.name == "quelle" then qfeld = f end
    end
    wahr("1 kein Feld quelle in V.FELDER", qfeld ~= nil)
    if qfeld then
        local davq = {}
        for _, q in ipairs(qfeld.werte) do davq[q] = true end
        wahr("1 " .. QUELLE .. " fehlt in V.FELDER.quelle", davq[QUELLE])
        wahr("1 " .. TEXTQUELLE .. " fehlt in V.FELDER.quelle",
            davq[TEXTQUELLE])
    end

    -- JEDE QUELLE TRAEGT GENAU IHRE ART.
    for _, art in ipairs(I.ARTEN) do
        pruefe("1 " .. QUELLE .. " trägt " .. art,
            I.QuelleTraegt(QUELLE, art), art == ART)
    end

    -- DIE FALLE: DIE ALTE TEXTQUELLE "leben" IST NOCH DA UND GILT
    -- DIESER ART NICHT.
    --
    -- Sie trägt den Lebenswert als TEXT ("70%") und ist seit 0.1.0
    -- eine der fünf eingebauten Quellen. Haette der Lebensbalken sie
    -- genommen, wären zwei Wahrheiten unter einem Schlüssel
    -- gestanden -- und der Designer boete sie für die neue Art an,
    -- woraufhin still nichts entstuende.
    pruefe("1 " .. TEXTQUELLE .. " trägt " .. ART,
        I.QuelleTraegt(TEXTQUELLE, ART), false)
    -- GEGENRICHTUNG: sie trägt weiter, was sie immer getragen hat.
    -- Ohne diese Zeile wäre die Zeile oben auch grün, wenn die alte
    -- Quelle gar nicht mehr da wäre.
    pruefe("1 " .. TEXTQUELLE .. " trägt text nicht mehr",
        I.QuelleTraegt(TEXTQUELLE, "text"), true)
    -- UND ES SIND WIRKLICH ZWEI: zwei Namen mit demselben Beispiel
    -- wären derselbe Eintrag unter zwei Schluesseln.
    wahr("1 " .. QUELLE .. " und " .. TEXTQUELLE
        .. " geben dasselbe Beispiel",
        I.Beispiel(QUELLE) ~= I.Beispiel(TEXTQUELLE))

    -- ER BAUT SEIN ECHTES IM MODUL, nicht in Rahmen/Indikator: dort
    -- entsteht nur das Abbild für die Vorschau.
    pruefe("1 " .. ART .. " ist nicht NurVorschau",
        I.NurVorschau(ART), true)
    -- SECHS ARTEN SIND ES. Die Zahl steht hier einzeln, damit eine
    -- siebte oder eine verlorene auffaellt.
    local nur = 0
    for _, a in ipairs(I.ARTEN) do
        if I.NurVorschau(a) then nur = nur + 1 end
    end
    pruefe("1 NurVorschau umfasst nicht sechs Arten", nur, 6)
    -- GEGENPROBE: eine Art, die Rahmen/Indikator selbst baut.
    pruefe("1 text ist NurVorschau", I.NurVorschau("text"), false)

    local modulDa = false
    for _, m in ipairs(K.module or {}) do
        if m.name == ART then modulDa = true end
    end
    wahr("1 das Modul ist bei Rahmen/Knopf nicht als \"" .. ART
        .. "\" angemeldet", modulDa)

    -- DIE VIER OEFFENTLICHEN. Balken und Textur holt sich
    -- Module/Heilvorschau, Einträge und Eintrag der Bericht und der
    -- Designer.
    for _, name in ipairs({"Balken", "Eintraege", "Eintrag", "Textur"}) do
        wahr("1 M." .. name .. " fehlt", type(L[name]) == "function")
    end

    -- UND DIE EINSTELLUNG JE RAHMEN IST WEG. Die Einstellung IST der
    -- Eintrag -- ein Modul, das daneben noch eine eigene hätte,
    -- wäre die zweite Wahrheit aus Regel 11.
    wahr("1 das Modul hat wieder ein M.Einstellung",
        type(L.Einstellung) ~= "function")
    -- Der Abschnitt "aussehen" bleibt (er gehört dem KNOPF), aber
    -- die acht Schlüssel des Lebensbalkens stehen nicht mehr in
    -- seinen Vorgaben. Eine frische Datenbank darf sie nicht
    -- mitbringen.
    local t = Sp.Rahmenteil("gruppe", "aussehen")
    wahr("1 kein Abschnitt aussehen", type(t) == "table")
    for _, k in ipairs({"textur", "klassenfarbe", "verlauf",
            "prozentSkala", "verlust", "eigen", "glanz", "glanzStaerke"}) do
        pruefe("1 aussehen." .. k .. " steht noch in den Vorgaben",
            t and t[k], nil)
    end
    -- GEGENPROBE: was dem Knopf gehört, steht weiter da. Ohne sie
    -- wäre die Schleife oben auch grün, wenn es den Abschnitt gar
    -- nicht mehr gäbe.
    -- NUR NOCH DER RADIUS (0.63.0). Bis dahin stand hier auch
    -- aussehen.schatten; mit dem Hintergrund ist er in den
    -- Indikatoreintrag gewandert, und von dem Abschnitt blieb genau
    -- ein Schluessel uebrig. Die Gegenprobe ist damit dieselbe Frage
    -- wie die Zeile darueber -- sie bleibt trotzdem stehen, denn sie
    -- fragt etwas anderes: dass der Abschnitt ueberhaupt noch da ist.
    pruefe("1 aussehen.radius ist mit weggefallen",
        t and type(t.radius), "number")
end

-------------------------------------------------
-- 2. KEINE WERKSVORGABE
--
-- HIER, weil die Vorlagen gleich bestueckt werden und die Frage
-- danach nicht mehr zu stellen wäre -- dieselbe Stelle, an der
-- ressourcen_dry seinen Abschnitt 7 hat.
--
-- UND FUER MEHRERE RAHMEN, nicht nur für "gruppe": die Vorgaben
-- einer frisch angelegten Vorlage hängen an Sp.IstEinzel, und ein
-- Einzelrahmen bekommt mehr mit als ein Gruppenknopf. Eine
-- Werksvorgabe, die nur dort einschliche, wäre mit einem Blick auf
-- "gruppe" nicht zu sehen.
-------------------------------------------------
do
    for _, rahmen in ipairs({"gruppe", "spieler", "ziel", "fokus",
            "gruppenziel"}) do
        pruefe("2 " .. ART .. " steht in der Werksvorgabe von " .. rahmen,
            #L.Eintraege(rahmen), 0)
        pruefe("2 " .. rahmen .. " hat doch einen ersten Balkeneintrag",
            L.Eintrag(rahmen), nil)
    end

    -- GEGENPROBE A: die Vorlagen sind nicht leer. Ohne sie wäre
    -- "keine Werksvorgabe" auch grün, wenn gar keine Vorlage
    -- angelegt würde -- und dann prüft die Schleife oben nichts.
    wahr("2 die Vorlage der Gruppe ist ganz leer",
        #V.Indikatoren("gruppe") > 0)
    wahr("2 die Vorlage des Spielers ist ganz leer",
        #V.Indikatoren("spieler") > 0)

    -- GEGENPROBE B: er steht IM KATALOG, und zwar mit der Vorgabe,
    -- die den Balken von 0.53.0 wieder ergibt -- Anker TOPLEFT,
    -- Ebene "flaeche", Breite und Höhe 0. Wer ihn anlegt, bekommt
    -- den Balken, den er kannte.
    local D = S.oberflaeche and S.oberflaeche.designer
    wahr("2 kein Designer geladen", type(D) == "table")
    if D and type(D.KATALOG) == "table" then
        local treffer = {}
        for _, e in ipairs(D.KATALOG) do
            if type(e.vorgabe) == "table" and e.vorgabe.art == ART then
                treffer[#treffer + 1] = e
            end
        end
        pruefe("2 der Katalog nennt " .. ART .. " nicht genau einmal",
            #treffer, 1)
        local e = treffer[1]
        if e then
            pruefe("2 der Katalogeintrag heißt anders", e.name,
                "Gesundheitsleiste")
            pruefe("2 die Katalogvorgabe hat eine andere Kennung",
                e.vorgabe.kennung, ART)
            pruefe("2 die Katalogvorgabe nimmt eine andere Quelle",
                e.vorgabe.quelle, QUELLE)
            pruefe("2 die Katalogvorgabe hängt nicht an TOPLEFT",
                e.vorgabe.anker, "TOPLEFT")
            pruefe("2 die Katalogvorgabe liegt nicht auf der Fläche",
                e.vorgabe.ebene, "flaeche")
            pruefe("2 die Katalogvorgabe hat einen Versatz x",
                e.vorgabe.x, 0)
            pruefe("2 die Katalogvorgabe hat einen Versatz y",
                e.vorgabe.y, 0)
            pruefe("2 die Katalogvorgabe gibt eine Breite vor",
                e.vorgabe.breite, 0)
            pruefe("2 die Katalogvorgabe gibt eine Höhe vor",
                e.vorgabe.hoehe, 0)
        end
    end

    -- UND DER SATZ AM KNOPF IST LEER, nicht nur klein. knopf.teile
    -- trägt seit 0.54.0 keinen Rahmen mehr, sondern einen Satz je
    -- Kennung -- und ohne Eintrag steht darin nichts.
    pruefe("2 der Knopf hat doch einen Lebensbalken",
        next(Satz(knopf) or {}), nil)
end

-------------------------------------------------
-- 7. DER MASKENRADIUS HAT EINEN NEUEN BESITZER
--
-- HIER UND NICHT WEITER UNTEN, weil der erste Teil dieser Behauptung
-- genau den Zustand braucht, der jetzt noch gilt: EIN KNOPF OHNE
-- LEBENSBALKEN. Danach wird die Vorlage bestueckt, und die Frage
-- wäre nicht mehr zu stellen.
--
-- Bis 0.53.0 rief Module/Lebensbalken A.Maske MIT dem Radius und war
-- damit sein Besitzer. Das ging, solange es den Balken auf JEDEM
-- Knopf gab. Als Indikator kann er fehlen -- und ein Besitzer, den es
-- nicht immer gibt, ist keiner: wer sich als erster anhaengte,
-- bekäme die Maske mit dem Rueckfallradius 4, und der Regler
-- "Eckradius" würde scheinbar nicht mehr wirken. GENAU DAS WAR DER
-- FEHLER VON 0.9.2 (Begründung in Kern/Aussehen.lua bei A.Maske).
--
-- GEMESSEN WIRD JE MODUL UND NICHT UEBER K.AlleAuffrischen, und das
-- ist beim Schreiben dieser Datei teuer gelernt worden:
--
-- "Besitzer" heißt "DIESES Modul setzt den Radius". Über ein
-- Auffrischen ALLER Module war das zunaechst nicht zu messen -- es
-- lief dabei auch Module/Ressourcenbalken.lua, und das gab A.Maske
-- einen Radius mit (mit dem Kommentar, das sei "nur noch ein
-- Anfangswert, falls diese Datei die Maske als erste anlegt"). Das
-- war nicht wahr: A.Maske stellt auch an einer SCHON VORHANDENEN
-- Maske nach, sobald ein Radius mitkommt (Kern/Aussehen.lua: "if
-- radius ~= nil then vorhanden:Radius(radius) end"). Es setzte also
-- mit, und weil es denselben Wert aus demselben Abschnitt las, FIEL
-- DAS NICHT AUF: nahm man Module/Grund den Radius weg, stellte der
-- Ressourcenbalken ihn still wieder her, und eine Behauptung über
-- den Besitz blieb grün, OHNE etwas zu prüfen. Genau so ist es hier
-- passiert (Gegenproben G12 und G13 waren stumm).
--
-- DER ZWEITE BESITZER IST IN DERSELBEN RUNDE WEG: Module/Ressourcen-
-- balken hängt sich nur noch an (A.Maske ohne Radius), und
-- Module/Grund stellt die Maske außerhalb der Kampfaufschiebung --
-- eine Maskentextur ist kein Rahmen und erbt keinen Schutz, der
-- Radius steht also, bevor sich der erste anhängt.
--
-- Die beiden Werkzeuge bleiben trotzdem stehen. Nicht, weil es sie
-- noch braucht, sondern weil eine Messung, die auf die Reihenfolge
-- der Modulhaken angewiesen ist, beim nächsten neuen Modul wieder
-- still wertlos würde. Was gemessen werden soll, ist EIN Modul.
--
-- Darum zwei Werkzeuge in diesem Abschnitt:
--
--   NurModul   ruft EINEN Modulhaken. Damit ist "Module/Grund setzt
--              den Radius" zu messen.
--   HakenWeg   nimmt einem Modul seinen Haken für die Dauer einer
--              Messung. Damit ist "der Lebensbalken setzt ihn NICHT"
--              zu messen -- der Ressourcenbalken gäbe sonst die
--              Antwort. Und es MUSS so herum sein: der Lebensbalken
--              kann den Radius nur beim ERSTEN Anhaengen ziehen
--              (danach steht balken.maskeDa und MaskeStellen kehrt
--              sofort um), dieser Augenblick liegt also im Anlegen
--              und lässt sich nicht nachstellen.
--
-- Die Fahrt über alle Module steht danach noch dazu -- sie ist die
-- schwaechere Behauptung ("irgendwer setzt ihn richtig"), und sie ist
-- trotzdem etwas wert.
-------------------------------------------------
local function Modul(name)
    for _, m in ipairs(K.module or {}) do
        if m.name == name then return m end
    end
    return nil
end

local function NurModul(name, was)
    local m = Modul(name)
    if not (m and m.auffrischen) then
        melde("7 das Modul " .. name .. " ist nicht angemeldet")
        return
    end
    m.auffrischen(knopf, knopf.zustand.charakter, was)
    S.kern.kampf.Nachholen()
end

-- Gibt die Funktion zurück, die den Haken wieder einhaengt.
local function HakenWeg(name)
    local m = Modul(name)
    if not (m and m.auffrischen) then
        melde("7 das Modul " .. name .. " ist nicht angemeldet")
        return function() end
    end
    local alt = m.auffrischen
    m.auffrischen = nil
    return function() m.auffrischen = alt end
end

do
    local RAD = 9
    -- 9 und nicht 4: der Rückfall von A.Maske IST 4, und ein Zug auf
    -- den Rückfall wäre mit 4 nicht zu sehen.
    pruefe("7 der Rueckfallradius ist nicht mehr 4", A.Radius(nil), 4)
    wahr("7 die Probe nimmt den Rueckfallradius", RAD ~= A.Radius(nil))

    -- OHNE LEBENSBALKEN HAT DER KNOPF TROTZDEM EINE MASKE. Module/Grund
    -- legt sie an, auch wenn sich niemand anhängt -- das kostet eine
    -- Maskentextur je Knopf und ist der Preis dafür, dass der Radius
    -- einen Besitzer hat.
    pruefe("7 der Knopf hat ohne Lebensbalken doch einen",
        next(Satz(knopf) or {}), nil)
    wahr("7 Module/Grund merkt die Maske nicht als grundMaske",
        knopf.teile.grundMaske ~= nil)
    local maske = knopf.flaeche and knopf.flaeche._sanaMaske
    wahr("7 OHNE LEBENSBALKEN GIBT ES KEINE MASKE AM KNOPF",
        maske ~= nil)
    -- UND ES IST DIESELBE: zwei Masken je Knopf hiessen auch zwei
    -- Radien, und A.Maske hält ausdrücklich nur eine.
    pruefe("7 grundMaske und die Maske der Fläche sind zwei",
        knopf.teile.grundMaske, maske)
    -- Ausgangslage: der Rueckfallradius. Von hier aus ist ein Zug
    -- auf 9 eine Änderung, die man sieht.
    pruefe("7 die Maske fängt nicht beim Rueckfallradius an",
        maske and maske.radius, A.Radius(nil))

    -- MODULE/GRUND SETZT DEN RADIUS -- GEMESSEN AN SEINEM HAKEN
    -- ALLEIN. Das ist die Besitzfrage, und sie ist nur so zu stellen
    -- (Begründung über diesem Abschnitt).
    pruefe("7 Sp.Setzen nimmt den Radius nicht an",
        Sp.Setzen("gruppe", "aussehen", "radius", RAD), true)
    NurModul("grund", "aussehen")
    pruefe("7 MODULE/GRUND SETZT DEN MASKENRADIUS NICHT -- die Maske"
        .. " hat keinen Besitzer", maske and maske.radius, RAD)

    -- JETZT KOMMT DER LEBENSBALKEN DAZU -- und er zieht den Radius
    -- NICHT auf seinen Rückfall zurück. Er ruft A.Maske OHNE
    -- Radius, und das heißt "ich hänge mich nur an".
    --
    -- OHNE DEN RESSOURCENBALKEN, und das ist keine Bequemlichkeit:
    -- er setzt den Radius mit (siehe oben) und läuft in der
    -- Modulreihenfolge NACH dem Lebensbalken -- er würde also genau
    -- den Zug wieder gutmachen, den diese Messung sehen will. Für
    -- die Dauer der Messung bekommt er darum keinen Haken.
    local zurueck = HakenWeg("ressourcenbalken")

    local e = V.Hinzufuegen("gruppe", {art = ART, kennung = "maskenprobe",
        quelle = QUELLE, anker = "TOPLEFT", x = 0, y = 0,
        breite = 0, hoehe = 0, ebene = "flaeche"})
    wahr("7 die Maskenprobe kam nicht in die Vorlage", type(e) == "table")
    Frisch()

    local b = Balken(knopf, "maskenprobe")
    wahr("7 kein Balken für die Maskenprobe", b ~= nil)
    pruefe("7 DER LEBENSBALKEN ZIEHT DEN RADIUS AUF SEINEN RUECKFALL"
        .. " ZURUECK", maske and maske.radius, RAD)
    -- ER HAENGT SICH AN DIESELBE MASKE und merkt sie als maskeDa.
    -- Ohne diese Zeile wäre "der Radius steht noch" auch grün,
    -- wenn der Balken gar keine Maske geholt hätte -- und dann
    -- wären seine Ecken im Spiel eckig.
    wahr("7 der Balken merkt die Maske nicht als maskeDa",
        b and b.maskeDa ~= nil)
    pruefe("7 der Balken hängt an einer ANDEREN Maske",
        b and b.maskeDa, maske)

    -- UND DIE GLANZKANTE AUCH NICHT: sie holt A.Maske ebenfalls ohne
    -- Radius. In 0.11.0 war das die zweite Stelle, die sich anhängt.
    pruefe("7 Glanz lässt sich nicht setzen",
        V.Setzen("gruppe", "maskenprobe", "glanz", true), true)
    Frisch()
    wahr("7 die Glanzlinie entsteht nicht", b and b.glanzLinie ~= nil)
    pruefe("7 die Glanzkante merkt die Maske nicht",
        b and b.glanzMaske, maske)
    pruefe("7 DIE GLANZKANTE ZIEHT DEN RADIUS ZURUECK",
        maske and maske.radius, RAD)

    zurueck()
    wahr("7 der Haken des Ressourcenbalkens ist nicht zurück",
        (Modul("ressourcenbalken") or {}).auffrischen ~= nil)

    -- UND DIE SCHWAECHERE BEHAUPTUNG DAZU: eine Fahrt über ALLE
    -- Module lässt den Radius auch stehen. Sie sagt nur "irgendwer
    -- setzt ihn richtig" -- aber ein Modul, das ihn auf etwas ANDERES
    -- zieht, wäre hier zu sehen.
    K.AlleAuffrischen("aussehen")
    S.kern.kampf.Nachholen()
    Frisch()
    pruefe("7 nach einer Fahrt über alle Module steht der Radius nicht",
        maske and maske.radius, RAD)

    -- UND EINE AENDERUNG AM REGLER KOMMT WEITER AN, mit Balken. Das
    -- ist die Zeile, die der Nutzer sieht: "Eckradius wirkt nicht
    -- mehr" war die Beschwerde von 0.9.2.
    Sp.Setzen("gruppe", "aussehen", "radius", 12)
    K.AlleAuffrischen("aussehen")
    S.kern.kampf.Nachholen()
    Frisch()
    pruefe("7 DER ECKRADIUS WIRKT MIT LEBENSBALKEN NICHT MEHR",
        maske and maske.radius, 12)

    -- Aufraeumen: der Rest dieses Laufs soll den Radius und die
    -- Maskenprobe nicht vorfinden.
    Sp.Setzen("gruppe", "aussehen", "radius", 4)
    K.AlleAuffrischen("aussehen")
    S.kern.kampf.Nachholen()
    V.Entfernen("gruppe", "maskenprobe")
    Frisch()
end

-------------------------------------------------
-- 3. Ein Eintrag gibt einen Balken
-------------------------------------------------
local ERSTER, ZWEITER = "lebenEins", "lebenZwei"
local eintrag = V.Hinzufuegen("gruppe", {art = ART, kennung = ERSTER,
    quelle = QUELLE, anker = "TOPLEFT", x = 0, y = 0,
    breite = 0, hoehe = 0, ebene = "flaeche"})
wahr("3 der erste Eintrag kam nicht in die Vorlage",
    type(eintrag) == "table")
pruefe("3 die Kennung wurde umbenannt", eintrag and eintrag.kennung,
    ERSTER)
Frisch()

local b1 = Balken(knopf, ERSTER)
wahr("3 kein Balken am Knopf", b1 ~= nil)
pruefe("3 der Balken ist kein StatusBar",
    b1 and b1:GetObjectType(), "StatusBar")
pruefe("3 das Modul meldet nicht genau einen Eintrag",
    #L.Eintraege("gruppe"), 1)
-- Die Verlustfläche hängt an IHREM Balken und nicht am Knopf: bei
-- mehreren Balken hätte der Knopf sonst mehrere übereinander, und
-- keine wuesste, zu wem sie gehört.
wahr("3 dem Balken fehlt die Verlustfläche", b1 and b1.verlust ~= nil)
pruefe("3 die Verlustfläche hängt nicht am Balken",
    b1 and b1.verlust and b1.verlust._eltern, b1)

-- EIN ZWEITER EINTRAG GIBT EINEN ZWEITEN BALKEN. Ohne diese Zeilen
-- wäre "ein Satz je Kennung" nur behauptet: eine Tabelle mit genau
-- einem Platz sieht aus wie ein einzelner Rahmen.
local b2
do
    V.Hinzufuegen("gruppe", {art = ART, kennung = ZWEITER,
        quelle = QUELLE, anker = "BOTTOMLEFT", x = 0, y = 0,
        breite = 0, hoehe = 7, ebene = "flaeche"})
    Frisch()
    b2 = Balken(knopf, ZWEITER)
    wahr("3 der zweite Eintrag gibt keinen zweiten Balken", b2 ~= nil)
    wahr("3 beide Einträge zeigen auf denselben Balken", b2 ~= b1)
    pruefe("3 das Modul meldet nicht zwei Einträge",
        #L.Eintraege("gruppe"), 2)
    nahe("3 der zweite Balken hat nicht seine eigene Höhe",
        b2 and b2:GetHeight() or 0, 7)
    -- UND DER ERSTE BEHAELT SEINE. Zwei Balken mit derselben Höhe
    -- wären auch gleich, wenn einer die des anderen bekäme.
    nahe("3 der erste Balken hat die Höhe des zweiten",
        b1 and b1:GetHeight() or 0, knopf:GetHeight())
    wahr("3 beide Balken sind gleich hoch",
        b1 and b2 and math.abs(b1:GetHeight() - b2:GetHeight()) > 1)
    -- Und jeder hat seine eigene Verlustfläche.
    wahr("3 die zwei Balken teilen eine Verlustfläche",
        b1 and b2 and b1.verlust ~= b2.verlust)
end

-- OHNE KENNUNG DER ERSTE IN DER REIHENFOLGE DER VORLAGE.
--
-- Das ist der Weg, den Module/Heilvorschau nimmt (L.Balken(knopf,
-- eintrag.balken), leer heißt "der erste"), und es ist eine Zusage
-- mit Grund: eine Tabelle hat keine Reihenfolge, und wer über pairs
-- lief, bekäme je Lauf einen anderen -- die Vorschau haengte dann
-- mal an diesem, mal an jenem Balken.
do
    local ohne = L.Balken(knopf)
    wahr("3 L.Balken ohne Kennung gibt nichts", ohne ~= nil)
    pruefe("3 L.Balken ohne Kennung nimmt nicht den ersten der Vorlage",
        ohne, b1)
    -- ZWEIMAL DASSELBE. Mit pairs wäre das nicht zugesagt.
    pruefe("3 L.Balken ohne Kennung gibt zweimal Verschiedenes",
        L.Balken(knopf), ohne)

    -- UND DIE REIHENFOLGE IST WIRKLICH DIE DER VORLAGE: umgestellt
    -- antwortet er anders. Ohne diese Zeile wäre "der erste" auch
    -- grün, wenn er schlicht den zuerst ANGELEGTEN zurueckgaebe --
    -- und dann hätte der Designer ein Band, das nichts bewegt.
    local vorher = {}
    for _, e in ipairs(L.Eintraege("gruppe")) do
        vorher[#vorher + 1] = e.kennung
    end
    pruefe("3 der erste Eintrag der Vorlage ist nicht " .. ERSTER,
        vorher[1], ERSTER)
    pruefe("3 V.Verschieben nimmt den Zug nicht an",
        V.Verschieben("gruppe", ERSTER, 1), true)
    Frisch()
    pruefe("3 nach dem Umstellen ist " .. ZWEITER .. " nicht der erste",
        (L.Eintraege("gruppe")[1] or {}).kennung, ZWEITER)
    pruefe("3 L.BALKEN FOLGT DER REIHENFOLGE DER VORLAGE NICHT",
        L.Balken(knopf), b2)
    -- Mit Kennung bleibt es, was es war -- die Kennung geht vor.
    pruefe("3 L.Balken mit Kennung folgt der Reihenfolge",
        L.Balken(knopf, ERSTER), b1)
    -- EINE KENNUNG, DIE ES NICHT GIBT, fällt auf den ersten zurück
    -- und lässt die Vorschau nicht verschwinden.
    pruefe("3 eine unbekannte Kennung gibt nicht den ersten",
        L.Balken(knopf, "gibtsnicht"), b2)
    pruefe("3 V.Verschieben nimmt den Rueckzug nicht an",
        V.Verschieben("gruppe", ERSTER, -1), true)
    Frisch()
    pruefe("3 der Rueckzug kam nicht an", L.Balken(knopf), b1)
end

-- UND DASSELBE EINE EBENE TIEFER: L.Eintrag.
do
    pruefe("4e L.Eintrag ohne Kennung nimmt nicht den ersten",
        L.Eintrag("gruppe"), L.Eintraege("gruppe")[1])
    pruefe("4e L.Eintrag mit Kennung findet den falschen",
        (L.Eintrag("gruppe", ZWEITER) or {}).kennung, ZWEITER)
    pruefe("4e eine unbekannte Kennung fällt nicht auf den ersten",
        L.Eintrag("gruppe", "gibtsnicht"), L.Eintraege("gruppe")[1])
end

-------------------------------------------------
-- 4. Die Maße kommen aus I.FlaechenMasse
--
-- UND NICHT AUS I.BalkenMasse. Der Unterschied ist genau eine Achse:
-- bei I.BalkenMasse heißt Höhe 0 die Vorgabehoehe I.BALKEN_HOEHE
-- (14), bei I.FlaechenMasse die Höhe des Knopfes. Beide Lesarten
-- stehen hier nebeneinander -- eine allein wäre nur behauptet.
--
-- Geprüft wird nicht, dass beide Rechnungen dieselbe Zahl TRAGEN --
-- das wäre auch wahr, wenn beide dieselbe falsche hätten --,
-- sondern dass der Balken am Knopf GENAU das misst, was
-- I.FlaechenMasse für DENSELBEN Eintrag sagt.
-------------------------------------------------
if b1 and eintrag then
    local sollB, sollH = I.FlaechenMasse(eintrag, knopf)
    nahe("4 die Breite des Balkens folgt nicht I.FlaechenMasse",
        b1:GetWidth(), sollB)
    nahe("4 die Höhe des Balkens folgt nicht I.FlaechenMasse",
        b1:GetHeight(), sollH)

    -- INSTRUMENTBELEG: 0 heißt in BEIDEN Achsen "so groß wie der
    -- Knopf". Ohne ihn sagt der Vergleich oben nichts -- zwei Nullen
    -- sind auch gleich.
    nahe("4 Breite 0 gibt nicht die Knopfbreite", sollB, knopf:GetWidth())
    nahe("4 HÖHE 0 GIBT NICHT DIE KNOPFHOEHE", sollH, knopf:GetHeight())
    -- Und der Knopf ist nicht quadratisch: wäre er es, wäre
    -- "beide Achsen" mit einer Zahl nicht zu unterscheiden.
    wahr("4 der Probeknopf ist quadratisch -- die zwei Achsen sind"
        .. " nicht zu unterscheiden",
        math.abs(knopf:GetWidth() - knopf:GetHeight()) > 1)

    -- DAS GEGENSTUECK: bei I.BalkenMasse ist Höhe 0 NICHT die
    -- Knopfhoehe, sondern die Vorgabehoehe eines Balkens. Genau
    -- dieser Unterschied ist die Aussage von I.FlaechenMasse -- wer
    -- die eine Funktion gegen die andere tauscht, bekommt auf einem
    -- 40 hohen Knopf einen 14 hohen Balken.
    local _, balkenH = I.BalkenMasse({breite = 0, hoehe = 0}, knopf)
    pruefe("4 I.BalkenMasse gibt bei Höhe 0 nicht die Vorgabehoehe",
        balkenH, I.BALKEN_HOEHE)
    pruefe("4 I.BALKEN_HOEHE ist nicht 14", I.BALKEN_HOEHE, 14)
    wahr("4 DIE ZWEI RECHNUNGEN SIND NICHT ZU UNTERSCHEIDEN -- der"
        .. " Beleg oben ist wertlos",
        math.abs(balkenH - sollH) > 1)
    -- Und in der Breite sind sie gleich -- dort gilt dieselbe Regel.
    local balkenB = I.BalkenMasse({breite = 0, hoehe = 0}, knopf)
    nahe("4 die zwei Rechnungen weichen in der Breite ab",
        balkenB, sollB)

    -- EINE ANGEGEBENE HÖHE WIRD UEBERNOMMEN. Ohne diese Zeile wäre
    -- "0 heißt Knopfhoehe" auch grün, wenn die Funktion die
    -- Knopfhoehe IMMER gäbe.
    local _, mitH = I.FlaechenMasse({breite = 0, hoehe = 7}, knopf)
    pruefe("4 eine angegebene Höhe wird nicht übernommen", mitH, 7)
    local mitB = I.FlaechenMasse({breite = 23, hoehe = 0}, knopf)
    pruefe("4 eine angegebene Breite wird nicht übernommen", mitB, 23)

    -- DER ANKER KOMMT AUS DEM EINTRAG, und der Bezug ist der KNOPF
    -- und nicht das Elternteil: die Ebene sagt, worauf der Balken
    -- liegt, nicht wogegen er gemessen wird.
    local punkt, bezug = b1:GetPoint(1)
    pruefe("4 der Balken hängt nicht am Anker des Eintrags",
        punkt, "TOPLEFT")
    pruefe("4 der Balken misst nicht gegen den Knopf", bezug, knopf)
    -- Der zweite hängt an SEINEM Anker. Ein Anker, der fest
    -- TOPLEFT wäre, wäre oben nicht zu sehen.
    if b2 then
        local punkt2 = b2:GetPoint(1)
        pruefe("4 der zweite Balken hängt nicht an seinem Anker",
            punkt2, "BOTTOMLEFT")
    end
    -- UND DIE EBENE AUS DEM EINTRAG: "flaeche" heißt knopf.flaeche,
    -- und dort hängt die Maske des Knopfes.
    pruefe("4 der Balken liegt nicht auf der Fläche",
        b1:GetParent(), knopf.flaeche)

    -- UND EINE GEAENDERTE HÖHE KOMMT AN. Dazwischen liegt
    -- Aufbauen/Geometrie, und ein vergessener Aufruf dort wäre oben
    -- nicht zu sehen.
    V.Setzen("gruppe", ERSTER, "hoehe", 11)
    Frisch()
    nahe("4 eine geaenderte Höhe kommt nicht am Balken an",
        b1:GetHeight(), 11)
    V.Setzen("gruppe", ERSTER, "hoehe", 0)
    Frisch()
    nahe("4 zurück auf 0 gibt nicht wieder die Knopfhoehe",
        b1:GetHeight(), knopf:GetHeight())

    -- DAS ABBILD IM DESIGNER MISST MIT DERSELBEN FUNKTION. Das ist
    -- der Grund, warum I.FlaechenMasse oeffentlich ist: zwei
    -- Rechnungen liessen den Griff des Designers neben dem liegen,
    -- was im Spiel steht.
    local halter = u.CreateFrame("Frame", nil, u.UIParent)
    S.kern.pixel.Groesse(halter, 60, 20)
    local e4 = {art = ART, kennung = "vorschau", quelle = QUELLE,
        anker = "TOPLEFT", x = 0, y = 0, breite = 0, hoehe = 0,
        ebene = "flaeche", an = true}
    local teil = I.Vorschau(halter, e4, halter, "gruppe")
    wahr("4 kein Abbild für " .. ART, teil ~= nil)
    if teil then
        local vB, vH = I.FlaechenMasse(e4, halter)
        nahe("4 das Abbild folgt nicht I.FlaechenMasse (Breite)",
            teil.region:GetWidth(), vB)
        nahe("4 das Abbild folgt nicht I.FlaechenMasse (Höhe)",
            teil.region:GetHeight(), vH)
        -- Instrumentbeleg auch hier: 60 x 20 ist der Halter.
        nahe("4 das Abbild nimmt nicht die Breite des Halters", vB, 60)
        nahe("4 das Abbild nimmt nicht die Höhe des Halters", vH, 20)
        wahr("4 dem Abbild fehlt der Grund", teil.grund ~= nil)
        wahr("4 dem Abbild fehlt die Füllung", teil.fuellung ~= nil)
        -- KEIN SYMBOLPLATZ: ein Lebensbalken hat kein Zaubersymbol.
        -- Das ist der Unterschied zum Faehigkeitenbalken.
        pruefe("4 das Abbild hat einen Symbolplatz", teil.symbol, nil)
        if teil.fuellung then
            wahr("4 die Füllung wird nicht gezeigt",
                teil.fuellung:IsShown())
            -- SEIT 0.64.0 VOLL, vorher "schmaler als der Balken".
            -- Verlangt: "das Template bitte immer mit vollem
            -- Lebensbalken". Die Behauptung ist umgedreht und nicht
            -- gestrichen: dass die Füllung GENAU die Breite des
            -- Balkens nimmt, ist die stärkere Aussage -- ein
            -- Zwischenwert fiele jetzt auf.
            nahe("4 die Füllung füllt den Balken nicht ganz",
                teil.fuellung:GetWidth(), vB)
        end
        I.Loesen(teil)
        if teil.fuellung then
            wahr("4 die Füllung bleibt nach dem Lösen stehen",
                not teil.fuellung:IsShown())
        end
    end

    -- 4b DIE FARBE DER VORSCHAU KOMMT AUS DEN EINSTELLUNGEN (0.64.0)
    --
    -- Gemeldet: "das Template bitte immer mit vollem Lebensbalken und
    -- den Einstellungen die dafür gesetzt wurden wie zum Beispiel
    -- Klassenfarbe usw." -- und ausdrücklich am echten Charakter: "es
    -- soll ja gerade der aktuelle Charakter gezeigt werden".
    --
    -- GEMESSEN WIRD GEGEN DIE WELT, NICHT GEGEN EINE ZWEITE LISTE:
    -- die Klassenfarbe des Priesters holt der Lauf aus derselben
    -- RAID_CLASS_COLORS, die das Addon liest. Eine eigene Zahlenreihe
    -- hier wäre eine zweite Wahrheit und würde beim nächsten
    -- Farbwechsel von Blizzard falsch rot.
    --
    -- ZWEI FAELLE, WEIL EIN FALL NICHTS BEWEIST: mit Haken muss die
    -- Klassenfarbe kommen, ohne Haken die EINGESTELLTE -- sonst wäre
    -- eine Vorschau, die immer klassenfarben ist, auch grün.
    local kf = u.RAID_CLASS_COLORS and u.RAID_CLASS_COLORS.PRIEST
    wahr("4b keine Klassenfarbe für PRIEST in der Welt", kf ~= nil)
    if kf then
        local function Farbe(haken)
            local e = {art = ART, kennung = "farbe", quelle = QUELLE,
                anker = "TOPLEFT", x = 0, y = 0, breite = 0, hoehe = 0,
                ebene = "flaeche", an = true,
                klassenfarbe = haken, farbe = {1, 0, 1, 1}}
            local t = I.Vorschau(halter, e, halter, "gruppe")
            if not t or not t.fuellung then return nil end
            return t.fuellung._farbe
        end

        local an = Farbe(true)
        wahr("4b keine Füllfarbe mit Haken", an ~= nil)
        if an then
            nahe("4b die Vorschau nimmt mit Haken nicht die Klassenfarbe (r)",
                an[1], kf.r, 0.01)
            nahe("4b die Vorschau nimmt mit Haken nicht die Klassenfarbe (g)",
                an[2], kf.g, 0.01)
            nahe("4b die Vorschau nimmt mit Haken nicht die Klassenfarbe (b)",
                an[3], kf.b, 0.01)
        end

        -- UND DAS ALPHA BLEIBT DAS DER EINGESTELLTEN FARBE, auch
        -- wenn die Klassenfarbe gewinnt. Das ist hier keine
        -- Vorsichtszeile: an der Weiche des ECHTEN Balkens stand
        -- genau an dieser Stelle einmal eine feste 1, und ein
        -- halbdurchsichtiger Lebensbalken wurde deckend, sobald man
        -- den Haken setzte (0.54.x, im Changelog). Die Vorschau darf
        -- die Antwort nicht zum dritten Mal anders geben -- eine
        -- Gegenprobe, die das Alpha festnagelte, lief ohne diese
        -- Zeilen STUMM.
        do
            local e = {art = ART, kennung = "alpha", quelle = QUELLE,
                anker = "TOPLEFT", x = 0, y = 0, breite = 0, hoehe = 0,
                ebene = "flaeche", an = true,
                klassenfarbe = true, farbe = {1, 0, 1, 0.4}}
            local t = I.Vorschau(halter, e, halter, "gruppe")
            wahr("4b kein Abbild für die Alphaprobe", t ~= nil)
            if t and t.fuellung then
                local f = t.fuellung._farbe or {}
                nahe("4b die Klassenfarbe macht die Füllung deckend",
                    f[4], 0.4, 0.01)
                I.Loesen(t)
            end
        end

        local aus = Farbe(false)
        wahr("4b keine Füllfarbe ohne Haken", aus ~= nil)
        if aus then
            nahe("4b die Vorschau nimmt ohne Haken nicht die eigene Farbe (r)",
                aus[1], 1, 0.01)
            nahe("4b die Vorschau nimmt ohne Haken nicht die eigene Farbe (g)",
                aus[2], 0, 0.01)
            nahe("4b die Vorschau nimmt ohne Haken nicht die eigene Farbe (b)",
                aus[3], 1, 0.01)
        end
    end
end

-------------------------------------------------
-- 5. DIE ACHT EINSTELLUNGEN WIRKEN AUS DEM EINTRAG
--
-- Bis 0.53.0 lagen sie im Rahmenabschnitt "aussehen":
--
--   textur -> wert, eigen -> farbe, klassenfarbe, verlauf,
--   prozentSkala, verlust -> farbeVerlust, glanz, glanzStaerke
--
-- Drei brauchten KEIN neues Feld, weil es sie schon gibt und sie
-- dasselbe bedeuten (Regel 11). Fünf sind neu.
--
-- GEPRUEFT WIRD BEIDES: dass jede AUS DEM EINTRAG ankommt, und dass
-- der alte Schlüssel in "aussehen" NICHTS mehr tut. Eine Wanderung,
-- die nur die Hälfte macht, lässt zwei Wahrheiten stehen -- und
-- beim nächsten Fehlerbericht ist die erste Frage, welche gilt.
-------------------------------------------------
do
    local KEN = ERSTER
    local function Tex()
        return b1 and b1:GetStatusBarTexture()
    end

    -- a) "wert" ist der Texturpfad.
    pruefe("5a wert lässt sich nicht setzen",
        V.Setzen("gruppe", KEN, "wert", PFAD), true)
    Frisch()
    pruefe("5a der Balken trägt nicht die Textur aus dem Eintrag",
        b1 and b1._balkenPfad, PFAD)
    -- UND DIE VERLUSTFLAECHE DIESELBE: sie liegt hinter dem Balken
    -- und ist nur dort sichtbar, wo er nicht füllt -- mit einer
    -- anderen Textur sähe man die Naht.
    pruefe("5a die Verlustfläche trägt eine andere Textur",
        b1 and b1.verlust and b1.verlust._textur, PFAD)

    -- a2) EINE EIGENE KACHELNDE TEXTUR (0.76.0): Fuellung UND
    -- Verlustspur kacheln, mit Wiederholungsmodus -- und der Wechsel
    -- zurück nimmt es wieder weg.
    do
        local kachel
        for _, e in ipairs(S.kern.aussehen.BALKEN_EIGENE or {}) do
            if e.kachelt and not kachel then kachel = e.wert end
        end
        wahr("5a2 keine kachelnde eigene Textur", type(kachel) == "string")
        V.Setzen("gruppe", KEN, "wert", kachel)
        Frisch()
        pruefe("5a2 die Füllung kachelt nicht", Tex() and Tex()._horizTile, true)
        pruefe("5a2 die Füllung hat keinen Wiederholungsmodus",
            Tex() and Tex()._wrapH, "REPEAT")
        local v = b1 and b1.verlust
        pruefe("5a2 die Verlustspur kachelt nicht", v and v._horizTile, true)
        pruefe("5a2 die Verlustspur hat keinen Wiederholungsmodus",
            v and v._wrapH, "REPEAT")
        V.Setzen("gruppe", KEN, "wert", PFAD)
        Frisch()
        pruefe("5a2 die Füllung kachelt weiter", Tex() and Tex()._horizTile, false)
        pruefe("5a2 die Verlustspur kachelt weiter",
            v and v._horizTile, false)
    end
    -- GEGENPROBE: der Pfad ist NICHT die Vorgabe. Ohne sie wäre die
    -- Zeile oben auch grün, wenn der Eintrag gar nicht gelesen
    -- würde.
    wahr("5a der Probepfad IST die Vorgabe -- die Zeile prueft nichts",
        PFAD ~= A.BALKEN_VORGABE)

    -- b) "farbe" ist die eigene Balkenfarbe -- sie gilt, wenn WEDER
    -- Klassenfarbe NOCH Verlauf an sind.
    V.Setzen("gruppe", KEN, "verlauf", false)
    V.Setzen("gruppe", KEN, "klassenfarbe", false)
    pruefe("5b farbe lässt sich nicht setzen",
        V.Setzen("gruppe", KEN, "farbe", {0.1, 0.2, 0.3, 1}), true)
    Frisch()
    local t = Tex()
    wahr("5b der Balken hat keine Fülltextur", t ~= nil)
    wahr("5b die eigene Farbe kommt nicht am Balken an",
        t and type(t._vertex) == "table")
    if t and t._vertex then
        nahe("5b Rot weicht ab", t._vertex[1], 0.1, 0.001)
        nahe("5b Grün weicht ab", t._vertex[2], 0.2, 0.001)
        nahe("5b Blau weicht ab", t._vertex[3], 0.3, 0.001)
    end
    -- Und SetVertexColor auf der TEXTUR, nicht SetStatusBarColor:
    -- dass letzteres Geheimwerte annimmt, ist im Feld bestritten.
    pruefe("5b die Farbe geht über SetStatusBarColor",
        b1 and b1._balkenFarbe, nil)

    -- c) "klassenfarbe" geht VOR der eigenen Farbe.
    --
    -- SHAMAN und nicht PRIEST: Priester sind reinweiss, und weiß
    -- ist die Farbe, die ein ungefaerbter Balken ohnehin hätte --
    -- eine Behauptung darüber wäre auch grün, wenn nichts
    -- gefärbt würde.
    local merkKlasse = welt.klasse
    welt.klasse = "SHAMAN"
    local kf = u.RAID_CLASS_COLORS and u.RAID_CLASS_COLORS["SHAMAN"]
    wahr("5c die Stube kennt die Klassenfarbe nicht", type(kf) == "table")
    pruefe("5c klassenfarbe lässt sich nicht setzen",
        V.Setzen("gruppe", KEN, "klassenfarbe", true), true)
    Frisch()
    t = Tex()
    if t and t._vertex and kf then
        nahe("5c die Klassenfarbe kommt nicht an (Rot)",
            t._vertex[1], kf.r, 0.001)
        nahe("5c die Klassenfarbe kommt nicht an (Grün)",
            t._vertex[2], kf.g, 0.001)
        nahe("5c die Klassenfarbe kommt nicht an (Blau)",
            t._vertex[3], kf.b, 0.001)
        -- GEGENPROBE: sie ist NICHT die eigene Farbe von oben, der
        -- Haken geht also wirklich vor.
        wahr("5c Klassenfarbe und eigene Farbe sind nicht zu"
            .. " unterscheiden",
            math.abs(kf.b - 0.3) > 0.01)
    end

    -- d) "verlauf" geht VOR der Klassenfarbe -- drei Zahlenkurven auf
    -- UnitHealthPercent, direkt in SetVertexColor. Kein Lesen.
    welt.prozent = 0.42
    pruefe("5d verlauf lässt sich nicht setzen",
        V.Setzen("gruppe", KEN, "verlauf", true), true)
    Frisch()
    t = Tex()
    if t and t._vertex then
        nahe("5d der Verlauf kommt nicht am Balken an (Rot)",
            t._vertex[1], 0.42, 0.001)
        nahe("5d der Verlauf kommt nicht am Balken an (Grün)",
            t._vertex[2], 0.42, 0.001)
        nahe("5d der Verlauf kommt nicht am Balken an (Blau)",
            t._vertex[3], 0.42, 0.001)
    end
    pruefe("5d der Kurvenweg trägt in der Stube nicht",
        L.VerlaufProbe(1), true)

    -- e) "prozentSkala" streckt die Stützpunkte der Kurven.
    --
    -- GEMESSEN AN DER KURVE, die UnitHealthPercent bekommt: die
    -- Stützpunkte stehen im Bereich 0 bis 1 und werden mit der
    -- Skala multipliziert. Ein Modul, das die Skala aus dem RAHMEN
    -- statt aus dem Eintrag holte, gäbe hier dieselbe Kurve.
    local function LetzteKurve()
        local k = welt.prozentKurven
        return k and k[#k]
    end
    local function MaxX(kurve)
        local m = nil
        for _, p in ipairs((kurve or {})._punkte or {}) do
            if m == nil or p[1] > m then m = p[1] end
        end
        return m
    end
    welt.prozentKurven = nil
    V.Setzen("gruppe", KEN, "prozentSkala", 1)
    Frisch()
    pruefe("5e die Kurve bei Skalierung 1 reicht nicht bis 1",
        MaxX(LetzteKurve()), 1)
    welt.prozentKurven = nil
    pruefe("5e prozentSkala lässt sich nicht auf 100 setzen",
        V.Setzen("gruppe", KEN, "prozentSkala", 100), true)
    Frisch()
    pruefe("5e DIE PROZENTSKALA AUS DEM EINTRAG WIRKT NICHT",
        MaxX(LetzteKurve()), 100)
    -- UND DAS FELD IST EINE ZAHL UND KEINE AUSWAHL: V.Pruefen lässt
    -- in einer Auswahl nur Zeichenketten und Wahrheitswerte zu, eine
    -- Auswahl {1, 100} fiele durch.
    local pf
    for _, f in ipairs(V.FELDER) do
        if f.name == "prozentSkala" then pf = f end
    end
    pruefe("5e prozentSkala ist keine Zahl", pf and pf.art, "zahl")
    pruefe("5e prozentSkala hat ein anderes Minimum", pf and pf.min, 1)
    pruefe("5e prozentSkala hat ein anderes Maximum", pf and pf.max, 100)
    -- Ein Zwischenwert aus einer von Hand bearbeiteten Datenbank
    -- richtet nichts an: M.Skala klemmt auf 1 oder 100.
    pruefe("5e M.Skala klemmt 50 nicht", L.Skala({prozentSkala = 50}), 1)
    pruefe("5e M.Skala verliert die 100", L.Skala({prozentSkala = 100}), 100)
    V.Setzen("gruppe", KEN, "prozentSkala", 1)
    V.Setzen("gruppe", KEN, "verlauf", false)
    V.Setzen("gruppe", KEN, "klassenfarbe", false)
    welt.klasse = merkKlasse
    welt.prozent = nil
    Frisch()

    -- f) "farbeVerlust" färbt die Verlustfläche.
    pruefe("5f farbeVerlust lässt sich nicht setzen",
        V.Setzen("gruppe", KEN, "farbeVerlust", {0.9, 0.05, 0.05, 1}), true)
    Frisch()
    local vt = b1 and b1.verlust
    wahr("5f keine Verlustfläche", vt ~= nil)
    if vt and type(vt._vertex) == "table" then
        nahe("5f die Verlustfarbe kommt nicht an (Rot)",
            vt._vertex[1], 0.9, 0.001)
        nahe("5f die Verlustfarbe kommt nicht an (Grün)",
            vt._vertex[2], 0.05, 0.001)
    else
        melde("5f die Verlustfläche bekommt keine Farbe")
    end
    -- GEGENPROBE: die Verlustfarbe ist NICHT die Balkenfarbe. Beide
    -- aus einem Topf wäre auch grün, wenn nur eine gelesen würde.
    t = Tex()
    if t and t._vertex then
        wahr("5f Balkenfarbe und Verlustfarbe sind dieselbe",
            math.abs(t._vertex[1] - 0.9) > 0.01)
    end

    -- g) "glanz" legt Linie und Schimmer an -- und zwar erst, wenn er
    -- an ist. Zwei Texturen je Balken sind bei 40 Knöpfen 80.
    V.Setzen("gruppe", KEN, "glanz", false)
    Frisch()
    -- Der erste Balken trug in Abschnitt 7 noch keine Glanzkante;
    -- der ZWEITE ist unberuehrt und taugt darum als Beleg dafür,
    -- dass aus nichts nichts entsteht.
    pruefe("5g ein Balken ohne Glanz hat doch eine Linie",
        b2 and b2.glanzLinie, nil)
    pruefe("5g glanz lässt sich nicht setzen",
        V.Setzen("gruppe", ZWEITER, "glanz", true), true)
    Frisch()
    wahr("5g die Glanzlinie entsteht nicht aus dem Eintrag",
        b2 and b2.glanzLinie ~= nil)
    wahr("5g der Schimmer entsteht nicht", b2 and b2.glanzSchimmer ~= nil)
    pruefe("5g die Glanzlinie ist nicht eingeblendet",
        b2 and b2.glanzLinie and b2.glanzLinie._alpha, 1)
    -- Und sie hängt am BALKEN, nicht am Knopf: bei mehreren Balken
    -- lagen sonst mehrere Linien übereinander.
    pruefe("5g die Glanzlinie hängt nicht am Balken",
        b2 and b2.glanzLinie and b2.glanzLinie._eltern, b2)

    -- h) "glanzStaerke" -- 10 bis 200, und 100 heißt "wie
    -- gezeichnet". Der Wert multipliziert zwei feste Alphawerte
    -- (0,7 für die Linie, 0,24 für den Schimmer).
    --
    -- DAS IST DIE EINZIGE ZEILE, DIE DEN REGLER WIRKLICH MISST. In
    -- 0.11.0 stand die Stärke in der Scheitelfarbe des Schimmers,
    -- und der spätere SetGradient hat sie weggewischt -- der Regler
    -- war wirkungslos, und sechzehn Gegenproben sind daran
    -- vorbeigelaufen.
    local gf
    for _, f in ipairs(V.FELDER) do
        if f.name == "glanzStaerke" then gf = f end
    end
    pruefe("5h glanzStaerke fängt nicht bei 10 an", gf and gf.min, 10)
    pruefe("5h glanzStaerke endet nicht bei 200", gf and gf.max, 200)
    pruefe("5h glanzStaerke lässt sich nicht auf 100 setzen",
        V.Setzen("gruppe", ZWEITER, "glanzStaerke", 100), true)
    Frisch()
    local linie = b2 and b2.glanzLinie
    local schimmer = b2 and b2.glanzSchimmer
    if linie and type(linie._vertex) == "table" then
        nahe("5h die Linie trägt bei 100 nicht 0,7",
            linie._vertex[4], 0.7, 0.001)
    else
        melde("5h die Glanzlinie bekommt keine Scheitelfarbe")
    end
    -- DER SCHIMMER TRAEGT SEINE IM VERLAUF und bekommt KEINE
    -- Scheitelfarbe: sie wäre eine Zeile, die aussieht, als
    -- bestimme sie etwas, und die der nächste Aufruf wegwischt.
    pruefe("5h der Schimmer trägt doch eine Scheitelfarbe",
        schimmer and schimmer._vertex, nil)
    local g = schimmer and schimmer._gradient
    wahr("5h der Schimmer hat keinen Verlauf", type(g) == "table")
    if g then
        pruefe("5h der Verlauf läuft nicht senkrecht", g[1], "VERTICAL")
        nahe("5h das untere Ende des Verlaufs ist nicht durchsichtig",
            g[2] and g[2].a, 0, 0.001)
        nahe("5h das obere Ende trägt bei 100 nicht 0,24",
            g[3] and g[3].a, 0.24, 0.001)
    end

    -- UND JETZT DER REGLER: 10 macht beide schwaecher.
    pruefe("5h glanzStaerke lässt sich nicht auf 10 setzen",
        V.Setzen("gruppe", ZWEITER, "glanzStaerke", 10), true)
    Frisch()
    linie = b2 and b2.glanzLinie
    schimmer = b2 and b2.glanzSchimmer
    if linie and type(linie._vertex) == "table" then
        nahe("5h DIE STAERKE WIRKT AN DER LINIE NICHT",
            linie._vertex[4], 0.07, 0.001)
    end
    g = schimmer and schimmer._gradient
    if g then
        nahe("5h DIE STAERKE WIRKT AM SCHIMMER NICHT",
            g[3] and g[3].a, 0.024, 0.001)
    end
    -- 200 verdoppelt, und die Linie läuft dabei auf 1 an: 0,7 * 2
    -- ist 1,4, und mehr als voll gibt es nicht.
    V.Setzen("gruppe", ZWEITER, "glanzStaerke", 200)
    Frisch()
    linie = b2 and b2.glanzLinie
    if linie and type(linie._vertex) == "table" then
        nahe("5h bei 200 ist die Linie nicht voll",
            linie._vertex[4], 1, 0.001)
    end
    g = b2 and b2.glanzSchimmer and b2.glanzSchimmer._gradient
    if g then
        nahe("5h bei 200 verdoppelt sich der Schimmer nicht",
            g[3] and g[3].a, 0.48, 0.001)
    end
    V.Setzen("gruppe", ZWEITER, "glanz", false)
    V.Setzen("gruppe", ZWEITER, "glanzStaerke", 100)
    Frisch()
    pruefe("5h ein abgeschalteter Glanz bleibt eingeblendet",
        b2 and b2.glanzLinie and b2.glanzLinie._alpha, 0)

    -------------------------------------------------
    -- UND DIE ALTEN SCHLUESSEL IN "aussehen" WIRKEN NICHT MEHR.
    --
    -- Geschrieben wird DIREKT in den Abschnitt und nicht über
    -- Sp.Setzen: genau so kommen sie an: aus einem Profil aus 0.53,
    -- das Kern/Profil in voller Tiefe kopiert. Erwartet wird, dass
    -- NICHTS geschieht.
    -------------------------------------------------
    local soll = {
        wert = PFAD, farbe = {0.1, 0.2, 0.3, 1},
        farbeVerlust = {0.9, 0.05, 0.05, 1},
    }
    V.Setzen("gruppe", KEN, "wert", soll.wert)
    V.Setzen("gruppe", KEN, "farbe", soll.farbe)
    V.Setzen("gruppe", KEN, "farbeVerlust", soll.farbeVerlust)
    V.Setzen("gruppe", KEN, "glanz", false)
    V.Setzen("gruppe", KEN, "klassenfarbe", false)
    V.Setzen("gruppe", KEN, "verlauf", false)
    Frisch()

    local alt = Sp.Rahmenteil("gruppe", "aussehen")
    wahr("5z kein Abschnitt aussehen", type(alt) == "table")
    if alt then
        alt["textur"] = "Interface\\Icons\\INV_Misc_QuestionMark"
        alt["eigen"] = {1, 0, 1, 1}
        alt["verlust"] = {0, 1, 0, 1}
        alt["klassenfarbe"] = true
        alt["verlauf"] = true
        alt["prozentSkala"] = 100
        alt["glanz"] = true
        alt["glanzStaerke"] = 200
        Frisch()

        pruefe("5z DIE ALTE aussehen.textur WIRKT WIEDER",
            b1 and b1._balkenPfad, PFAD)
        t = Tex()
        if t and t._vertex then
            nahe("5z DIE ALTE aussehen.eigen WIRKT WIEDER (Rot)",
                t._vertex[1], 0.1, 0.001)
            nahe("5z DIE ALTE aussehen.eigen ODER klassenfarbe WIRKT"
                .. " WIEDER (Blau)", t._vertex[3], 0.3, 0.001)
        end
        -- Und kein Verlauf: der alte Schalter darf ihn nicht
        -- anwerfen. Ein Verlauf räumt die Scheitelfarbe ab, die
        -- Zeilen oben faenden dann gar keine.
        wahr("5z DIE ALTE aussehen.verlauf WIRKT WIEDER",
            t and t._gradient == nil)
        local vt2 = b1 and b1.verlust
        if vt2 and type(vt2._vertex) == "table" then
            nahe("5z DIE ALTE aussehen.verlust WIRKT WIEDER",
                vt2._vertex[1], 0.9, 0.001)
        end
        -- UND DIE ALTE aussehen.glanz LEGT GAR NICHTS AN. Das ist
        -- hier die scharfere Antwort als "eingeblendet mit Alpha 0":
        -- dieser Balken hatte nie eine Glanzkante, und der alte
        -- Schalter darf ihm auch keine geben.
        pruefe("5z DIE ALTE aussehen.glanz WIRKT WIEDER",
            b1 and b1.glanzLinie, nil)
        pruefe("5z DIE ALTE aussehen.glanz legt einen Schimmer an",
            b1 and b1.glanzSchimmer, nil)

        -- Aufraeumen: die acht Schlüssel gehören nicht in die
        -- Datenbank, und der Rest dieses Laufs soll sie nicht
        -- vorfinden.
        for _, k in ipairs({"textur", "eigen", "verlust", "klassenfarbe",
                "verlauf", "prozentSkala", "glanz", "glanzStaerke"}) do
            alt[k] = nil
        end
        Frisch()
    end
end

-------------------------------------------------
-- 6. Die Balkentextur -- die EINE Stelle
--
-- M.Textur bringt den Eintrag und die Vorgabe aus Kern/Aussehen
-- zusammen. Es ist die einzige Stelle, die den Vorgabepfad kennt --
-- Pruefung/gerippe_dry 5b zählt die Dateien, in denen er vorkommt,
-- und hat bei jeder Abschrift sofort angeschlagen.
-------------------------------------------------
do
    local KEN = ERSTER
    V.Setzen("gruppe", KEN, "wert", PFAD)
    Frisch()
    pruefe("6 M.Textur liest den Pfad nicht aus dem Eintrag",
        L.Textur("gruppe", KEN), PFAD)
    -- UND DER BALKEN AM KNOPF TRAEGT GENAU DAS. Geprüft wird nicht,
    -- dass beide denselben Pfad TRAGEN, sondern dass der Balken das
    -- trägt, was M.Textur für denselben Rahmen und dieselbe
    -- Kennung sagt.
    pruefe("6 der Balken trägt nicht, was M.Textur sagt",
        b1 and b1._balkenPfad, L.Textur("gruppe", KEN))

    -- EIN LEERER PFAD FAELLT AUF DIE VORGABE ZURUECK.
    V.Setzen("gruppe", KEN, "wert", "")
    Frisch()
    pruefe("6 ein leerer Pfad fällt nicht auf die Vorgabe",
        L.Textur("gruppe", KEN), A.BALKEN_VORGABE)
    pruefe("6 der Balken folgt dem Rückfall nicht",
        b1 and b1._balkenPfad, A.BALKEN_VORGABE)

    -- OHNE EINTRAG AUCH. "ziel" hat keinen Lebensbalken (Abschnitt
    -- 2) -- genau wie vorher, wenn der Abschnitt fehlte.
    pruefe("6 ein Rahmen ohne Eintrag hat doch einen",
        #L.Eintraege("ziel"), 0)
    pruefe("6 ohne Eintrag kommt nicht die Vorgabe",
        L.Textur("ziel"), A.BALKEN_VORGABE)
    pruefe("6 ohne Rahmen kommt nicht die Vorgabe",
        L.Textur(nil), A.BALKEN_VORGABE)

    -- UND DIE KENNUNG WAEHLT WIRKLICH AUS: zwei Balken, zwei
    -- Texturen. Ohne diese Zeilen wäre "M.Textur nimmt die Kennung"
    -- auch grün, wenn sie immer den ersten Eintrag nahm -- und dann
    -- truege die Heilvorschau am zweiten Balken die Textur des
    -- ersten.
    V.Setzen("gruppe", ERSTER, "wert", PFAD)
    V.Setzen("gruppe", ZWEITER, "wert", A.WEISS)
    Frisch()
    pruefe("6 M.Textur unterscheidet die zwei Kennungen nicht",
        L.Textur("gruppe", ERSTER), PFAD)
    pruefe("6 M.Textur gibt für den zweiten den falschen Pfad",
        L.Textur("gruppe", ZWEITER), A.WEISS)
    wahr("6 die zwei Probepfade sind derselbe", PFAD ~= A.WEISS)
    pruefe("6 der zweite Balken trägt den Pfad des ersten",
        b2 and b2._balkenPfad, A.WEISS)
    -- EINE UNBEKANNTE KENNUNG nimmt den ERSTEN der Vorlage, nicht
    -- die Vorgabe: eine gelöschte Kennung soll die Vorschau nicht
    -- verschwinden lassen.
    pruefe("6 eine unbekannte Kennung fällt nicht auf den ersten",
        L.Textur("gruppe", "gibtsnicht"), PFAD)
end

-------------------------------------------------
-- 8. Verschwindet der Eintrag, wird der Balken stillgelegt
--
-- Ein Rahmen lässt sich in WoW nicht löschen. Wer ihn wegwirft,
-- hat ihn beim nächsten Mal doppelt -- und der alte liegt mit
-- seiner alten Geometrie weiter auf dem Knopf.
-------------------------------------------------
local function Anzahl(satz)
    local n = 0
    for _ in pairs(satz or {}) do n = n + 1 end
    return n
end

do
    wahr("8 kein zweiter Balken zum Stilllegen", b2 ~= nil)
    wahr("8 der zweite Balken steht vorher nicht",
        b2 ~= nil and b2:IsShown())
    -- Die Zahl der Rahmen im Satz VORHER. Sie ist nicht zwei: in
    -- Abschnitt 7 ist eine "maskenprobe" entstanden und ihr Eintrag
    -- wieder entfernt worden -- ihr Rahmen liegt noch da, stillgelegt.
    -- Genau das ist die Zusage dieses Abschnitts, und darum wird hier
    -- gezählt statt geraten.
    local vorher = Anzahl(Satz(knopf))
    wahr("8 der Satz ist vorher leer", vorher >= 2)
    V.Entfernen("gruppe", ZWEITER)
    Frisch()
    if b2 then
        wahr("8 DER BALKEN STEHT NOCH, OBWOHL DER EINTRAG WEG IST",
            not b2:IsShown())
    end
    -- UND DER ANDERE BLEIBT. Ohne diese Zeile wäre "alles
    -- stillgelegt" genauso grün.
    wahr("8 der erste Balken wurde mit stillgelegt",
        b1 ~= nil and b1:IsShown())
    -- UND ER IST NICHT WEGGEWORFEN: derselbe Rahmen liegt noch im
    -- Satz. Ein Modul, das ihn aus knopf.teile entfernte, legte beim
    -- nächsten Mal einen zweiten an.
    pruefe("8 der stillgelegte Balken ist aus dem Satz verschwunden",
        Balken(knopf, ZWEITER), b2)
    pruefe("8 DER SATZ IST GESCHRUMPFT -- der Rahmen wurde"
        .. " weggeworfen", Anzahl(Satz(knopf)), vorher)

    -- UND KOMMT DER EINTRAG ZURUECK, ist es DERSELBE Rahmen. Das ist
    -- die andere Hälfte derselben Zusage.
    V.Hinzufuegen("gruppe", {art = ART, kennung = ZWEITER,
        quelle = QUELLE, anker = "BOTTOMLEFT", x = 0, y = 0,
        breite = 0, hoehe = 7, ebene = "flaeche"})
    Frisch()
    pruefe("8 ein zurueckgekehrter Eintrag legt einen zweiten Rahmen an",
        Balken(knopf, ZWEITER), b2)
    wahr("8 der zurueckgekehrte Balken steht nicht wieder",
        b2 ~= nil and b2:IsShown())

    -- EIN ABGESCHALTETER EINTRAG zählt wie keiner.
    V.Setzen("gruppe", ZWEITER, "an", false)
    Frisch()
    pruefe("8 ein abgeschalteter Eintrag zählt noch",
        #L.Eintraege("gruppe"), 1)
    wahr("8 ein abgeschalteter Balken steht noch",
        b2 ~= nil and not b2:IsShown())
    V.Setzen("gruppe", ZWEITER, "an", true)
    Frisch()
    wahr("8 nach dem Wiedereinschalten steht der Balken nicht",
        b2 ~= nil and b2:IsShown())
end

-------------------------------------------------
-- 9. Geheimwerte
--
-- StatusBar:SetValue darf einen GEHEIMEN Wert bekommen: die Maschine
-- rechnet die Füllung aus, Lua sieht die Zahl nie. Darum steht in
-- Module/Lebensbalken kein issecretvalue um den Lebenswert -- er wird
-- gar nicht gelesen, nur durchgereicht.
--
-- WAS DIESER LAUF HIER NICHT KANN: echte Geheimwerte nachstellen.
-- Die Stube macht issecretvalue(v) = (v == "GEHEIM"), und ein
-- Vergleich darauf wirft nicht. Geprüft wird darum nur, dass die
-- Zweige nicht abbrechen und dass der Wert UNVERAENDERT ankommt --
-- ein Modul, das unterwegs rechnete oder verglich, hätte hier eine
-- Zahl oder einen Fehlschlag.
-------------------------------------------------
do
    -- GEGENPROBE ZUERST: ein gewoehnlicher Wert kommt an. Ohne sie
    -- wäre "der Geheimwert kommt unverändert an" auch grün, wenn
    -- SetValue gar nicht gerufen würde.
    welt.leben, welt.lebenMax = 70, 100
    laeuft("9 Auffrischen mit Zahlen", K.Auffrischen, knopf, "leben")
    pruefe("9 ein gewoehnlicher Wert kommt nicht am Balken an",
        b1 and b1._wert, 70)
    pruefe("9 die Obergrenze kommt nicht am Balken an",
        b1 and b1._max, 100)
    -- Und glatt: das zweite Argument von SetValue ist
    -- Enum.StatusBarInterpolation und KEINE Dauer.
    pruefe("9 der Balken läuft nicht glatt",
        b1 and b1._interpolation, L.GLATT)
    pruefe("9 GLATT ist nicht ExponentialEaseOut", L.GLATT, 1)

    -- UND JETZT GEHEIM.
    welt.leben, welt.lebenMax = "GEHEIM", "GEHEIM"
    laeuft("9 Auffrischen mit Geheimwerten", K.Auffrischen, knopf, "leben")
    pruefe("9 DER GEHEIMWERT KOMMT NICHT UNVERAENDERT AM BALKEN AN",
        b1 and b1._wert, "GEHEIM")
    pruefe("9 die geheime Obergrenze kommt nicht an",
        b1 and b1._max, "GEHEIM")
    -- Der WERT GEHT AN ALLE Balken desselben Knopfes -- einmal
    -- gefragt, an jeden gegeben.
    pruefe("9 der zweite Balken bekommt den Geheimwert nicht",
        b2 and b2._wert, "GEHEIM")

    -- UND DER GANZE WEG WIRFT NICHT, auch nicht der, der färbt:
    -- "indikatoren" läuft durch Aufbauen, Geometrie, AussehenStellen,
    -- MaskeStellen und GlanzStellen.
    laeuft("9 der ganze Weg mit Geheimwerten", K.Auffrischen,
        knopf, "indikatoren")
    laeuft("9 der Weg ohne Angabe mit Geheimwerten", K.Auffrischen, knopf)

    -- EINE GEHEIME KLASSE: UnitClassBase kann geheim sein, sobald die
    -- Identität des Charakters geheim ist -- und ein Geheimwert als
    -- Tabellenschlüssel WIRFT. Darum erst W.Lesbar, dann
    -- nachschlagen.
    local merk = welt.klasse
    welt.klasse = "GEHEIM"
    V.Setzen("gruppe", ERSTER, "klassenfarbe", true)
    V.Setzen("gruppe", ERSTER, "farbe", {0.1, 0.2, 0.3, 1})
    laeuft("9 geheime Klasse mit Klassenfarbe", K.Auffrischen,
        knopf, "indikatoren")
    pruefe("9 M.Klassenfarbe liest eine geheime Klasse",
        L.Klassenfarbe("player"), nil)
    -- UND DER BALKEN BLEIBT GEFAERBT: ohne Klassenfarbe gilt die
    -- eigene. Ein Balken, der dabei ungefaerbt blieb, wäre im Spiel
    -- weiß.
    local t = b1 and b1:GetStatusBarTexture()
    if t and type(t._vertex) == "table" then
        nahe("9 ohne lesbare Klasse fällt der Balken nicht auf die"
            .. " eigene Farbe", t._vertex[1], 0.1, 0.001)
    else
        melde("9 der Balken bleibt bei geheimer Klasse ungefaerbt")
    end
    welt.klasse = merk
    welt.leben, welt.lebenMax = 70, 100
    laeuft("9 zurück auf Zahlen", K.Auffrischen, knopf, "indikatoren")
end

-------------------------------------------------
-- 11. DIE FARBQUELLE (0.55.0): Klasse, Gesinnung, eigene Farbe
--
-- Bis 0.54.1 stand in Module/Lebensbalken.AussehenStellen eine HALBE
-- ABSCHRIFT von I.Fuellen: nur die Klassenfarbe, keine
-- Reaktionsfarbe. Gemeldet war "bei den Gruppenzielen funktioniert
-- die Klassenfarbe nicht" -- und das war keiner: ein Gruppenziel ist
-- meistens ein NPC, und ein NPC hat keine Klasse. Seitdem holt die
-- Datei die EINE Weiche I.BalkenFarbe.
--
-- WARUM DIESER ABSCHNITT UEBERHAUPT NOETIG IST: beide Haken sind ab
-- Werk aus, und kein Bestandslauf setzt sie beide. Abschnitt 5c
-- misst die Klassenfarbe -- aber nur auf dem Spielerknopf, und der
-- hat immer eine Klasse. "Ohne Klasse greift die Gesinnung" und
-- "Klasse geht vor Gesinnung" sind damit ungeprueft, und designer_dry
-- sagt nur, dass die Haken DA sind, nicht was sie TUN.
--
-- ZWEI KNOEPFE UND EIN EINTRAG, nicht zwei Welten hintereinander:
-- eine Reihenfolge, die man nicht herstellt, ist nicht geprüft. Die
-- Vorlage "gruppe" gilt beiden Knöpfen, der Eintrag ist derselbe,
-- und nur die EINHEIT unterscheidet sich -- der erste hat eine
-- Klasse, der zweite nicht. Zwei getrennte Durchgänge hätten die
-- Reihenfolge nicht gemessen, sondern zweimal je einen Zweig; genau
-- diese Falle wurde in 0.46.0 schon einmal gestellt (zwei Blöcke
-- statt einer Weiche, und die Gesinnung schrieb die Klassenfarbe
-- zu).
--
-- DIE DREI APIS STEHEN HIER UND NICHT IN DER STUBE: UnitIsFriend,
-- UnitSelectionColor und UnitDetailedThreatSituation kennt sie
-- nicht, und eine Änderung an der Attrappe, die keine Behauptung
-- fordert, wird zurückgenommen. So macht es auch reaktion_dry.
-- ZUSAETZLICH wird UnitClassBase enger gestellt: die Stube gibt
-- welt.klasse für JEDE Einheit heraus, und ohne diesen Riegel wäre
-- "ein NPC hat keine Klasse" in der Prüfstube nicht herstellbar.
-------------------------------------------------
do
    local knopf2 = S.rahmen.gruppe.knoepfe[2]
    wahr("11 kein zweiter Gruppenknopf", knopf2 ~= nil)
    local tok1 = knopf.zustand and knopf.zustand.charakter
    local tok2 = knopf2 and knopf2.zustand and knopf2.zustand.charakter
    wahr("11 die zwei Knöpfe zeigen dieselbe Einheit -- dann sagt"
        .. " dieser Abschnitt nichts",
        type(tok1) == "string" and type(tok2) == "string" and tok1 ~= tok2)

    local NPC = {}
    if tok2 then NPC[tok2] = true end

    local echteKlasse = u.UnitClassBase
    u.UnitClassBase = function(einheit)
        if NPC[einheit] then return nil end      -- ein NPC hat keine Klasse
        return echteKlasse(einheit)
    end

    -- UnitSelectionColor(unit) -- UnitDocumentation.lua:3034-3051:
    -- SecretArguments = "AllowedWhenUntainted", KEIN SecretReturns und
    -- KEIN SecretWhen...; vier gewöhnliche Zahlen. Darum gibt die
    -- Attrappe hier auch Zahlen und keine Geheimmarke.
    local rufe = 0
    u.UnitSelectionColor = function()
        rufe = rufe + 1
        local f = welt.auswahlfarbe or {0.9, 0.9, 0.1, 1}
        return f[1], f[2], f[3], f[4]
    end
    u.UnitIsFriend = function() return welt.freund and true or false end
    u.UnitDetailedThreatSituation = function()
        if welt.keineBedrohung then return end
        return welt.tankt, welt.status, 100, 100, 1000
    end

    local function Tex(k)
        local bal = Balken(k, ERSTER)
        return bal and bal:GetStatusBarTexture()
    end

    -- VOR JEDEM DURCHGANG GELEERT. Ohne das misst der nächste
    -- Vergleich die Farbe des VORIGEN Durchgangs, sobald ein Zweig
    -- gar nicht mehr färbt -- und ein Zweig, der nichts tut, wäre
    -- grün.
    local function Leeren()
        for _, k in ipairs({knopf, knopf2}) do
            local t = Tex(k)
            if t then t._vertex = nil end
        end
    end

    local function Ist(t, k, r, g, b)
        local v = Tex(k) and Tex(k)._vertex
        if type(v) ~= "table" then
            melde(t .. ": am Balken steht keine Farbe")
            return
        end
        if math.abs(v[1] - r) > 0.001 or math.abs(v[2] - g) > 0.001
            or math.abs(v[3] - b) > 0.001 then
            melde(string.format("%s -> %.3f/%.3f/%.3f,"
                .. " erwartet %.3f/%.3f/%.3f", t,
                v[1], v[2], v[3], r, g, b))
        end
    end

    -- Die drei Farben, alle drei unverwechselbar auseinander.
    local EIGEN = {0.05, 0.90, 0.35, 1}          -- eintrag.farbe
    local GRUEN = {0.10, 0.80, 0.20, 1}          -- Gesinnung: freundlich
    local merkKlasse = welt.klasse
    welt.klasse = "SHAMAN"
    local kf = u.RAID_CLASS_COLORS and u.RAID_CLASS_COLORS["SHAMAN"]
    wahr("11 die Stube kennt die Klassenfarbe des Schamanen nicht",
        type(kf) == "table")

    welt.freund = true
    welt.keineBedrohung = true
    welt.auswahlfarbe = GRUEN
    welt.prozent = nil

    -- INSTRUMENTBELEG: die drei Farben sind wirklich drei. Ohne ihn
    -- sagt kein Vergleich weiter unten etwas -- zwei gleiche Farben
    -- sind auch gleich, wenn die falsche Quelle gewinnt.
    if type(kf) == "table" then
        wahr("11 Klassenfarbe und Gesinnungsfarbe sind nicht zu"
            .. " unterscheiden",
            math.abs(kf.r - GRUEN[1]) > 0.05
            or math.abs(kf.b - GRUEN[3]) > 0.05)
        wahr("11 Klassenfarbe und eigene Farbe sind nicht zu"
            .. " unterscheiden",
            math.abs(kf.r - EIGEN[1]) > 0.05
            or math.abs(kf.b - EIGEN[3]) > 0.05)
        wahr("11 Gesinnungsfarbe und eigene Farbe sind nicht zu"
            .. " unterscheiden",
            math.abs(GRUEN[1] - EIGEN[1]) > 0.02
            or math.abs(GRUEN[3] - EIGEN[3]) > 0.02)
    end

    pruefe("11 farbe lässt sich nicht setzen",
        V.Setzen("gruppe", ERSTER, "farbe", EIGEN), true)
    pruefe("11 verlauf lässt sich nicht abschalten",
        V.Setzen("gruppe", ERSTER, "verlauf", false), true)
    pruefe("11 reaktionsfarbe lässt sich am Lebensbalken nicht setzen",
        V.Setzen("gruppe", ERSTER, "reaktionsfarbe", false), true)

    -- a) KEIN HAKEN: die eigene Farbe, auf BEIDEN Knöpfen -- und
    -- die API wird gar nicht gerufen. Ein Zähler statt einer
    -- Farbbehauptung: die Farbe wäre auch richtig, wenn die Weiche
    -- erst rechnete und das Ergebnis dann wegwuerfe.
    V.Setzen("gruppe", ERSTER, "klassenfarbe", false)
    V.Setzen("gruppe", ERSTER, "reaktionsfarbe", false)
    Leeren()
    rufe = 0
    Frisch()
    Ist("11a ohne Haken nicht die eigene Farbe (mit Klasse)",
        knopf, EIGEN[1], EIGEN[2], EIGEN[3])
    Ist("11a ohne Haken nicht die eigene Farbe (ohne Klasse)",
        knopf2, EIGEN[1], EIGEN[2], EIGEN[3])
    pruefe("11a UnitSelectionColor wird ohne Haken trotzdem gerufen",
        rufe, 0)

    -- b) NUR DER KLASSENHAKEN. Der Knopf MIT Klasse wird
    -- klassenfarben, der OHNE fällt auf die eigene Farbe zurück --
    -- die Reaktionsfarbe ist aus, also gibt es keinen Rückfall.
    --
    -- DAS IST DER GEMELDETE FEHLER, als Behauptung: bis 0.54.1 war
    -- das der EINZIGE Zustand, den der Lebensbalken kannte, und
    -- genau darum blieb das Gruppenziel grau.
    V.Setzen("gruppe", ERSTER, "klassenfarbe", true)
    Leeren()
    Frisch()
    if type(kf) == "table" then
        Ist("11b die Klassenfarbe kommt nicht an", knopf, kf.r, kf.g, kf.b)
    end
    Ist("11b ohne Klasse wird trotzdem klassenfarben gemalt",
        knopf2, EIGEN[1], EIGEN[2], EIGEN[3])

    -- c) NUR DER REAKTIONSHAKEN: die Gesinnung, und zwar auf dem
    -- Knopf OHNE Klasse. Das ist, was 0.55.0 hinzugefügt hat.
    V.Setzen("gruppe", ERSTER, "klassenfarbe", false)
    V.Setzen("gruppe", ERSTER, "reaktionsfarbe", true)
    Leeren()
    rufe = 0
    Frisch()
    Ist("11c OHNE KLASSE GREIFT DIE REAKTIONSFARBE NICHT",
        knopf2, GRUEN[1], GRUEN[2], GRUEN[3])
    wahr("11c UnitSelectionColor wird mit Haken nicht gerufen", rufe > 0)
    -- Und eine ANDERE Gesinnung gibt eine andere Farbe. Ohne diese
    -- Zeile wäre oben auch grün, wenn die Weiche eine feste Farbe
    -- setzte statt die der Gesinnung.
    welt.auswahlfarbe = {0.90, 0.90, 0.10, 1}        -- neutral: gelb
    Leeren()
    Frisch()
    Ist("11c die Gesinnungsfarbe ist festgenagelt",
        knopf2, 0.90, 0.90, 0.10)
    welt.auswahlfarbe = GRUEN

    -- d) DIE KERNBEHAUPTUNG: BEIDE HAKEN, EIN DURCHGANG, ZWEI
    -- EINHEITEN -- und die Klasse geht vor.
    --
    -- Zwei getrennte Blöcke statt einer Weiche hätten die Gesinnung
    -- über die Klassenfarbe geschrieben, weil der zweite gewinnt:
    -- ein Heiler sähe seine ganze Gruppe grün, sobald beide Haken
    -- sitzen. Gemessen in EINEM Frisch(), damit nicht zwei
    -- Zustaende verglichen werden, sondern eine Reihenfolge.
    V.Setzen("gruppe", ERSTER, "klassenfarbe", true)
    V.Setzen("gruppe", ERSTER, "reaktionsfarbe", true)
    Leeren()
    Frisch()
    if type(kf) == "table" then
        Ist("11d MIT BEIDEN HAKEN GEWINNT DIE GESINNUNG",
            knopf, kf.r, kf.g, kf.b)
    end
    Ist("11d mit beiden Haken bleibt der NPC ohne Gesinnungsfarbe",
        knopf2, GRUEN[1], GRUEN[2], GRUEN[3])

    -- UND DIE ZUSATZREGEL GILT HIER MIT: ein nicht freundlicher Mob
    -- auf einer Bedrohungsliste wird rot, auch ein neutraler. Sie
    -- steht in I.Reaktionsfarbe und nicht hier -- geprüft wird, dass
    -- der Balken sie erreicht und nicht an einer eigenen Abschrift
    -- vorbeilaeuft.
    welt.freund = false
    welt.keineBedrohung = false
    welt.status = 1
    Leeren()
    Frisch()
    Ist("11d die Bedrohungsregel erreicht den Balken nicht",
        knopf2, 1, 0, 0)
    welt.freund = true
    welt.keineBedrohung = true

    -- e) DER VERLAUF GEHT VOR BEIDEN. Er steht in AussehenStellen
    -- VOR der Weiche und kehrt um; ohne diese Zeilen wäre die
    -- Reihenfolge der zwei Zweige ungeprueft, und der Verlauf wäre
    -- mit einem Haken still weg.
    welt.prozent = 0.42
    pruefe("11e verlauf lässt sich nicht setzen",
        V.Setzen("gruppe", ERSTER, "verlauf", true), true)
    Leeren()
    Frisch()
    Ist("11e DER VERLAUF VERLIERT GEGEN DIE EINHEITENFARBE",
        knopf, 0.42, 0.42, 0.42)
    Ist("11e der Verlauf verliert auf dem NPC-Knopf",
        knopf2, 0.42, 0.42, 0.42)
    V.Setzen("gruppe", ERSTER, "verlauf", false)
    welt.prozent = nil

    -- f) UND ZURUECK: ohne Haken wieder die eigene Farbe. Ohne
    -- diese Zeile wäre "die Haken wirken" auch grün, wenn sie sich
    -- nicht mehr abschalten liessen.
    V.Setzen("gruppe", ERSTER, "klassenfarbe", false)
    V.Setzen("gruppe", ERSTER, "reaktionsfarbe", false)
    Leeren()
    Frisch()
    Ist("11f die Haken lassen sich nicht mehr abschalten",
        knopf, EIGEN[1], EIGEN[2], EIGEN[3])

    -- UND DER WEG GEHT UEBER I.BalkenFarbe UND NICHT UEBER EINE
    -- ZWEITE ABSCHRIFT. Gemessen an der IDENTITAET: die Weiche wird
    -- weggenommen, und dann darf keine Klassenfarbe mehr am Balken
    -- stehen. Ohne diesen Riegel wäre jede Zeile oben auch grün,
    -- wenn die Datei sich ihre halbe Abschrift wiederhoelte -- und
    -- genau die stand bis 0.54.1 dort.
    do
        local echt = I.BalkenFarbe
        I.BalkenFarbe = function() return nil end
        V.Setzen("gruppe", ERSTER, "klassenfarbe", true)
        Leeren()
        Frisch()
        Ist("11 DER BALKEN FAERBT AN I.BalkenFarbe VORBEI",
            knopf, EIGEN[1], EIGEN[2], EIGEN[3])
        I.BalkenFarbe = echt
        V.Setzen("gruppe", ERSTER, "klassenfarbe", false)
        Leeren()
        Frisch()
    end

    -- DAS ALPHA BLEIBT DAS DER EINGESTELLTEN FARBE, auch wenn die
    -- Klassenfarbe gewinnt.
    --
    -- Hier stand bis zur Auslieferung von 0.55.0 eine feste 1:
    -- SetVertexColor(r, g, b, 1). Ein halbdurchsichtiger Lebensbalken
    -- wäre damit deckend geworden, sobald man den Haken setzt.
    -- Module/Faehigkeitenbalken macht es an DERSELBEN Weiche richtig
    -- und begründet es dort -- zwei Module an einer Weiche dürfen
    -- nicht zwei Antworten auf dieselbe Frage geben.
    do
        V.Setzen("gruppe", ERSTER, "farbe", {EIGEN[1], EIGEN[2], EIGEN[3], 0.5})
        V.Setzen("gruppe", ERSTER, "klassenfarbe", false)
        Leeren()
        Frisch()
        local v = Tex(knopf) and Tex(knopf)._vertex
        wahr("11 ohne Haken kommt das Alpha der eigenen Farbe nicht an",
            type(v) == "table" and math.abs((v[4] or 1) - 0.5) < 0.001)

        V.Setzen("gruppe", ERSTER, "klassenfarbe", true)
        Leeren()
        Frisch()
        v = Tex(knopf) and Tex(knopf)._vertex
        wahr("11 die Klassenfarbe nagelt das Alpha auf 1 fest",
            type(v) == "table" and math.abs((v[4] or 1) - 0.5) < 0.001)
        -- Instrumentbeleg: die Klassenfarbe hat wirklich gewonnen --
        -- sonst sagte die Zeile darüber nur etwas über den
        -- Rückfall.
        wahr("11 die Klassenfarbe hat gar nicht gewonnen",
            type(v) == "table" and math.abs(v[1] - EIGEN[1]) > 0.001)

        V.Setzen("gruppe", ERSTER, "klassenfarbe", false)
        V.Setzen("gruppe", ERSTER, "farbe", {EIGEN[1], EIGEN[2], EIGEN[3], 1})
        Leeren()
        Frisch()
    end

    u.UnitClassBase = echteKlasse
    u.UnitSelectionColor = nil
    u.UnitIsFriend = nil
    u.UnitDetailedThreatSituation = nil
    welt.klasse = merkKlasse
    welt.auswahlfarbe = nil
    Frisch()
end

-------------------------------------------------
-- 10. Der Bericht
--
-- Er misst, was dieser CLIENT kann, und steht darum auch ohne
-- Eintrag da. Was vom Eintrag abhängt, zeigt dann die Vorgaben, und
-- die erste Zeile sagt, dass keiner da ist.
-------------------------------------------------
do
    local zeilen = L.Bericht("gruppe")
    wahr("10 der Bericht ist keine Liste", type(zeilen) == "table")
    wahr("10 der Bericht ist leer", #zeilen > 0)
    wahr("10 die erste Zeile nennt den Rahmen nicht",
        type(zeilen[1]) == "string" and zeilen[1]:find("gruppe") ~= nil)
    -- Die erste Zeile nennt die ZAHL der Einträge -- das ist das
    -- einzige, was das Modul über seine Einstellung sagen kann, seit
    -- sie in der Vorlage steht.
    wahr("10 die erste Zeile nennt die Zahl der Balken nicht",
        type(zeilen[1]) == "string"
        and zeilen[1]:find(tostring(#L.Eintraege("gruppe")), 1, true) ~= nil)
    -- OHNE EINTRAG STEHT ER TROTZDEM -- und sagt, wo man einen
    -- anlegt.
    local ohne = L.Bericht("ziel")
    wahr("10 der Bericht ohne Eintrag ist leer",
        type(ohne) == "table" and #ohne > 0)
    wahr("10 der Bericht ohne Eintrag sagt nicht, wo man einen anlegt",
        type(ohne[1]) == "string"
        and ohne[1]:find("Designer", 1, true) ~= nil)
    laeuft("10 Bericht ohne Rahmen", L.Bericht)
end

print(fehler == 0 and "lebensbalken_dry: alles gut"
    or ("lebensbalken_dry: " .. fehler .. " Fehler"))
os.exit(fehler == 0 and 0 or 1)
