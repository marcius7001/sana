--[[
Der Einstieg. Hält nur zusammen, was die Module anmelden.

Die Unterbefehle sind nicht Zierde: für jede Stelle, an der Blizzard
seit 12.0 etwas geheim gemacht oder weggenommen hat, gibt es hier einen
Bericht. Dann muss niemand raten, was auf DIESEM Client gilt -- man
fragt das Addon.
]]
local _, S = ...

-- rahmen ist der Wert, den der Bericht bekommt, und darf nil sein --
-- die Module nehmen dann ihren eigenen Rückfall und sagen in der
-- ersten Zeile, welcher Rahmen gemeint ist.
local function Zeilen(name, hol, rahmen)
    print("|cff66ccff" .. S.NAME .. "|r -- " .. name .. ":")
    if type(hol) ~= "function" then
        print("  nicht geladen")
        return
    end
    local ok, liste = pcall(hol, rahmen)
    if not ok or type(liste) ~= "table" then
        print("  Bericht fehlgeschlagen")
        return
    end
    for _, zeile in ipairs(liste) do print("  " .. zeile) end
end

-- DIE SPRACHE HAT GEWECHSELT (0.140.0): was AUSSERHALB des Fensters
-- Text zeigt, zeigt ihn neu. Das Fenster hat seinen eigenen Hoerer
-- (F.SpracheGewechselt). Jeder Schritt einzeln abgefangen -- fehlt ein
-- Modul, laufen die anderen.
if S.kern.sprache and S.kern.sprache.BeiWechsel then
    S.kern.sprache.BeiWechsel(function()
        local function Ruf(tabelle, name, ...)
            if type(tabelle) == "table" and type(tabelle[name]) == "function" then
                pcall(tabelle[name], ...)
            end
        end
        -- Statustexte ("Tot", "Offline") und alles, was ein Modul beim
        -- Auffrischen schreibt.
        Ruf(S.rahmen.knopf, "AlleAuffrischen")
        -- Die Griffe des Bearbeitungsmodus.
        Ruf(S.kern.verschieben, "GriffeBeschriften")
        -- Gruppentitel und die Reiter der Fenster.
        Ruf(S.rahmen.gruppe, "Aufbauen")
        Ruf(S.rahmen.gruppenbegleiter, "Aufbauen")
        Ruf(S.rahmen.gruppentanks, "Aufbauen")
        Ruf(S.rahmen.eigen, "Aufbauen")
        Ruf(S.rahmen.boss, "Aufbauen")
        Ruf(S.module.bufftracker, "Auffrischen")
        Ruf(S.oberflaeche and S.oberflaeche.designer, "Auffrischen")
    end)
end

-- DAS PROFIL HAT GEWECHSELT (0.147.0): alles, was aus der Datenbank
-- GEBAUT ist, neu aufbauen -- in der Reihenfolge des Anmeldens. Nur
-- ausserhalb des Kampfes gerufen (Kern/Profil schiebt auf). Jeder
-- Schritt einzeln abgefangen -- fehlt ein Modul, laufen die anderen.
S.ProfilSchritte = {}
if S.kern.profil and S.kern.profil.BeiWechsel then
    S.kern.profil.BeiWechsel(function()
        local gelaufen = {}
        S.ProfilSchritte = gelaufen
        local function Ruf(marke, tabelle, name, ...)
            if type(tabelle) == "table" and type(tabelle[name]) == "function" then
                local ok, fehler = pcall(tabelle[name], ...)
                gelaufen[#gelaufen + 1] = marke .. (ok and "" or (" FEHLER: "
                    .. tostring(fehler)))
            else
                gelaufen[#gelaufen + 1] = marke .. " fehlt"
            end
        end
        local Vl = S.kern.vorlage
        -- 1. Die Vorlagen: Quellen der Module, Marken leeren, richten.
        Ruf("vorlage.quellen", Vl, "QuellenNachziehen")
        Ruf("vorlage.laden", Vl, "Laden")
        -- Die Schriften stehen im Profil; die Indikatoren, die sie
        -- tragen, zeichnen in Schritt 4 neu.
        Ruf("schriften", S.oberflaeche and S.oberflaeche.schriftwahl, "Anmelden")
        -- 2. Lage und Skala der Halter.
        Ruf("lagen", S.kern.verschieben, "AlleStellen")
        Ruf("skala", S.kern.skala, "Alle")
        -- 3. Die Rahmen: an/aus, Blizzards Rahmen, Raster, Stufe.
        Ruf("charakter", S.rahmen.charakter, "Aufbauen")
        Ruf("gruppe", S.rahmen.gruppe, "Aufbauen")
        Ruf("gruppenziel", S.rahmen.gruppenziel, "Anwenden")
        Ruf("begleiter", S.rahmen.gruppenbegleiter, "Aufbauen")
        Ruf("tanks", S.rahmen.gruppentanks, "Aufbauen")
        Ruf("eigen", S.rahmen.eigen, "Aufbauen")
        Ruf("boss", S.rahmen.boss, "Aufbauen")
        -- 4. Je Rahmenart: Masse und Indikatoren. Das ist der Weg, den
        -- der Designer bei jeder Aenderung geht.
        if type(Vl) == "table" and type(Vl.ARTEN) == "table" then
            for _, art in ipairs(Vl.ARTEN) do Ruf("art " .. art, Vl, "Geaendert", art) end
        end
        -- 5. Module mit eigenem Anwenden.
        Ruf("leben", S.module.leben, "Anwenden")
        Ruf("ressourcen", S.module.ressourcen, "Anwenden")
        -- DER VORGABE-INDIKATOR, seit 0.168.2: bis dahin legte ihn
        -- nur das Anmelden. Wer in ein neues, leeres Profil
        -- wechselte, hatte dort keinen Aggrorahmen. Der Merker
        -- "gelegt" liegt im Profil -- wer ihn dort gelöscht hat,
        -- bekommt ihn nicht zurück.
        Ruf("aggro.vorgabe", S.module.aggro, "VorgabeLegen")
        Ruf("aggro", S.module.aggro, "Anwenden")
        -- DIE VORGABE-AUREN, seit 0.168.7 (Revision Fund 4.7): wie der
        -- Aggrorahmen legte sie nur das Anmelden. Ein neues, leeres
        -- Profil hatte keine Buffs, keine Debuffs und keinen Platz
        -- "Entfernbar". Der Merker "aurenGelegt" liegt in der Vorlage
        -- des Profils.
        Ruf("auren.vorgabe", S.module.auren, "VorgabeLegen")
        Ruf("auren", S.module.auren, "Anwenden")
        Ruf("reichweite", S.module.reichweite, "Anwenden")
        Ruf("dispelprobe", S.module.dispelprobe, "Nachziehen")
        Ruf("deckkraft", S.kern.deckkraft, "AlleStellen", true)
        Ruf("bufftracker", S.module.bufftracker, "Auffrischen")
        Ruf("aktionen", S.module.aktionen, "Anwenden")
        Ruf("minimap", S.oberflaeche and S.oberflaeche.minimapknopf, "Anwenden")
        -- 6. Klickbelegung und alles, was ein Modul beim Auffrischen malt.
        Ruf("klick", S.klick, "AlleAnwenden")
        Ruf("knoepfe", S.rahmen.knopf, "AlleAuffrischen")
        Ruf("griffe", S.kern.verschieben, "GriffeBeschriften")
        -- 7. Das Einstellungsfenster zeigt Werte des alten Profils.
        Ruf("fenster", S.oberflaeche and S.oberflaeche.fenster, "ProfilGewechselt")
        Ruf("designer", S.oberflaeche and S.oberflaeche.designer, "ProfilGewechselt")
        -- 8. Ist der Bearbeitungsmodus des Spiels offen: Feld, Rahmen und
        -- Dialog auf das neue Profil (0.168.19).
        Ruf("bearbeitungsmodus", S.oberflaeche and S.oberflaeche.bearbeitungsmodus,
            "ProfilGewechselt")
    end)
end

local start = CreateFrame("Frame")
start:RegisterEvent("PLAYER_LOGIN")
start:SetScript("OnEvent", function()
    -- VOR Sp.Laden, und das ist der ganze Kniff: Kern/Profil tauscht
    -- SanaDB gegen das Profil, das dieser Charakter will -- danach
    -- liest der Speicher die richtige Tabelle. Umgekehrt hätte Sp.db
    -- schon eine Referenz auf die alte.
    if S.kern.profil and S.kern.profil.Laden then
        S.kern.profil.Laden()
    end
    -- DIE SPRACHE, sobald SanaProfile dasteht (0.83.0): dort liegt
    -- die Wahl. Ab hier gilt sie bis zum naechsten /reload.
    if S.kern.sprache and S.kern.sprache.Festlegen then
        S.kern.sprache.Festlegen()
    end
    -- ZWISCHEN BEIDEN, und das ist die ganze Reihenfolge der
    -- Klickprofile: nach dem Einstellungsprofil, weil erst dann die
    -- richtige SanaDB dasteht -- und vor dem Speicher, weil der die
    -- Vorgaben in die Tabellen zieht, die Kl.Laden einhaengt. Die
    -- Begründung ganz steht in Kern/Klickprofil.lua.
    if S.kern.klickprofil and S.kern.klickprofil.Laden then
        S.kern.klickprofil.Laden()
    end
    S.kern.speicher.Laden()

    -- Erst hier, nicht in Kern/Faehigkeiten.lua: das lädt vor
    -- Kern/Aussehen.lua. So erscheint es trotzdem in /sana kann.
    -- Module melden ihre Indikatorquellen beim Laden an; die Vorlage
    -- muss sie danach kennen, sonst weist V.Setzen sie ab und der
    -- Designer könnte sie nicht speichern.
    if S.kern.vorlage and S.kern.vorlage.QuellenNachziehen then
        S.kern.vorlage.QuellenNachziehen()
    end
    -- WAS ANDERE BEI PLAYER_LOGIN EINRICHTEN, NOCH EINMAL (0.147.0).
    -- Vier Module richten sich bei PLAYER_LOGIN aus der Datenbank ein
    -- -- und ihre Hoerer laufen VOR diesem hier, also bevor Kern/Profil
    -- das Profil dieses Charakters eingehaengt hat. Wer sich mit einem
    -- anderen Profil anmeldet als der Charakter davor, bekam darum die
    -- Ereignisse, die Schriften und den Minimapknopf des FREMDEN
    -- Profils, und seine Vorlagen blieben ungerichtet. Gefunden vom
    -- Vergleich "Wechsel gegen /reload" (Pruefung/profilwechsel_dry.lua).
    -- Jeder der vier Aufrufe ist mehrfach rufbar.
    do
        local function Noch(tabelle, name)
            if type(tabelle) == "table" and type(tabelle[name]) == "function" then
                pcall(tabelle[name])
            end
        end
        Noch(S.kern.vorlage, "Laden")
        -- NACH der Vorlage (0.168.2): der Vorgabe-Indikator geht in
        -- die Gruppenvorlage DIESES Profils. Der eigene Hörer von
        -- Module/Aggro lief davor -- mit dem Profil des Charakters
        -- davor.
        Noch(S.module.aggro, "VorgabeLegen")
        -- EBENSO DIE AUREN UND DIE AKTIONSLISTE (0.168.7, Revision Fund
        -- 4.6): beide richteten sich in ihrem eigenen Hörer ein -- vor
        -- Kern/Profil. Die Vorgabe-Auren gingen in das Profil des
        -- Charakters davor, und die Aktionsliste nahm dessen an/aus
        -- und dessen Lage.
        Noch(S.module.auren, "VorgabeLegen")
        Noch(S.module.aktionen, "Anwenden")
        Noch(S.module.indikatoren, "LauscherStellen")
        Noch(S.oberflaeche and S.oberflaeche.schriftwahl, "Anmelden")
        Noch(S.oberflaeche and S.oberflaeche.minimapknopf, "Anwenden")
    end

    if S.kern.aussehen and S.kern.aussehen.KannRunden then
        S.kern.kann.rundeEcken = S.kern.aussehen.KannRunden()
    end

    -- Die Akzentfarbe ist die Klassenfarbe, und DIE steht beim Laden
    -- der Dateien noch nicht fest. Oberflaeche/Stil.lua liest sie beim
    -- ersten Zugriff und merkt sie; hier wird das Gemerkte einmal
    -- weggeworfen, damit der erste Zugriff nach dem Anmelden auch der
    -- erste mit einer Antwort ist. Ohne diese Zeile faerbte die
    -- Oberfläche in der Vorgabe grau -- und zwar still, bis zum
    -- nächsten /reload.
    if S.oberflaeche and S.oberflaeche.stil
        and S.oberflaeche.stil.AkzentNeu then
        S.oberflaeche.stil.AkzentNeu()
    end

    -- Nach einem Zurücksetzen stehen alle Griffe in der Bildmitte.
    -- Die Einzelrahmen brauchen danach ihre eigene Anordnung, sonst
    -- liegen fünf Rahmen übereinander.
    if S.kern.verschieben.Nachtragen then
        S.kern.verschieben.Nachtragen(function()
            if S.rahmen.charakter and S.rahmen.charakter.Zuruecksetzen then
                S.rahmen.charakter.Zuruecksetzen()
            end
        end)
    end

    -- Aufbauen übernehmen die Lauscher in Rahmen/Gruppe.lua und
    -- Rahmen/Charakter.lua, die auf PLAYER_ENTERING_WORLD hören.
    -- Hier nur, was sonst niemand anstößt.
    S.klick.AlleAnwenden()
    print("|cff66ccff" .. S.NAME .. "|r " .. S.VERSION .. " -- /" .. S.BEFEHL)
end)

-- Die Hilfe auf Englisch: gezeigt, wenn Sana englisch spricht oder
-- wenn "/sana help" getippt wurde. Sie nennt die englischen Wörter;
-- die Berichte selbst bleiben deutsch (Werkzeuge für die Fehlersuche).
local function HilfeEnglisch()
    local b = "  /" .. S.BEFEHL .. " "
    print("|cff66ccff" .. S.NAME .. "|r " .. S.VERSION)
    print("  /" .. S.BEFEHL .. "                -- open and close the window")
    print(b .. "unlock         -- move the unit frames")
    print(b .. "reset          -- unit frames back to the starting layout")
    print(b .. "scale          -- size of all unit frames; also: recommended, new")
    print(b .. "page <name>    -- open that page; " .. "/" .. S.BEFEHL .. " pages lists them")
    print(b .. "designer       -- templates; also: report")
    print(b .. "profiles       -- settings profiles, import and export; also: page")
    print(b .. "preset         -- the starter profile; also: write, discard")
    print(b .. "clickprofile   -- click bindings per character;"
        .. " |cff66ccff/" .. S.BEFEHL .. " clickprofile <name>|r switches at once; also: page")
    print(b .. "minimap        -- minimap button; also: on, off")
    print(b .. "range          -- which spell measures range; also: on, off, page")
    print(b .. "buffs          -- buff tracker: who is missing a long buff; also: on, off, page")
    print(b .. "simulate       -- living group preview: health, buffs, curse, poison, death; also: on, off, a number")
    print(b .. "opacity        -- fading; also a number in seconds (0 = hard)")
    print(b .. "dispel         -- dispel types; also: style, test, page")
    print(b .. "warning        -- low health warning: what it watches; also: test")
    print("  Reports (in German): can, blizz, fonts, texts, textures,")
    print("    modulepages, highlight, threat, inheritance, templates (also: repair),")
    print("    indicators, state, roleslots, portrait, click, round, roles,")
    print("    health, resources, auras, healprediction, abilities,")
    print("    characters (also: page, new, reset), grouptarget (also: new)")
    print("    grouppets (also: on, off, new)")
    print("    grouptanks (also: on, off, new)")
    print("    mana  -- healer mana light: which path is in use")
    print("    bosses (also: on, off, new, preview)")
    print("    place (also: page, new)  -- profile by place, hidden windows")
    print("    rank (also: on, off)  -- which spell rank each group member gets")
    print("    locks  -- access marks on the unit buttons and recorded forbidden actions")
    print("    actions (also: on, off, clear, page)  -- running log of your own spells")
    print("    whatsnew, welcome  -- the two notice windows (whatsnew report)")
    print("    windows (also: page, new)")
    print("    update (also: on, off)")
    print("  After threat, health, resources, auras, click, round: \"page\" or a")
    print("    unit frame -- player, target, targettarget, focus, pet, group,")
    print("    grouptarget.")
    print("  The German words work as well: /" .. S.BEFEHL .. " hilfe")
end

local function Hilfe(sprache)
    -- Ohne Angabe: die Sprache, die Sana gerade spricht.
    if not sprache then
        local L = S.kern.sprache
        sprache = (L and L.Jetzt and L.Jetzt()) or "de"
    end
    -- Die Hilfe gibt es deutsch und englisch; jede andere Sprache
    -- bekommt die englische (die Befehlswoerter sind es auch).
    if sprache ~= "de" then return HilfeEnglisch() end
    print("|cff66ccff" .. S.NAME .. "|r " .. S.VERSION)
    print("  /" .. S.BEFEHL .. "              -- Fenster auf und zu")
    print("  /" .. S.BEFEHL .. " frei         -- Unitframes verschieben")
    print("  /" .. S.BEFEHL .. " zurueck      -- Unitframes in die Anfangsanordnung")
    print("  /" .. S.BEFEHL .. " skala        -- Groesse aller Unitframes;"
        .. " dazu: empfohlen, neu")
    print("  /" .. S.BEFEHL .. " blizz        -- Blizzards Einstellungen")
    print("  /" .. S.BEFEHL .. " kann         -- was dieser Client kann")
    print("  /" .. S.BEFEHL .. " designer     -- Templates legen; dazu: bericht")
    print("  /" .. S.BEFEHL .. " seiten       -- welche Seiten es gibt")
    print("  /" .. S.BEFEHL .. " seite <name> -- diese Seite aufmachen")
    print("  /" .. S.BEFEHL .. " schriften    -- welche Schriften dieser Client hat")
    print("  /" .. S.BEFEHL .. " texte        -- welche Beschriftungen aus dem Client kommen")
    print("  /" .. S.BEFEHL .. " texturen     -- welche Leistentexturen dieser Client traegt")
    print("  /" .. S.BEFEHL .. " minimap      -- Knopf an der Minimap; dazu: an, aus")
    print("  /" .. S.BEFEHL .. " modulseiten  -- Zustand der Modulseiten")
    print("  /" .. S.BEFEHL .. " hervorheben  -- Hervorhebung von Ziel und Maus")
    print("  /" .. S.BEFEHL .. " warnung      -- Gesundheitswarnung: worauf sie achtet;"
        .. " dazu: probe")
    print("  /" .. S.BEFEHL .. " aggro        -- Bedrohungsanzeige: Weg, Stufe, Indikator")
    print("                        (ressourcen, auren, aggro, leben, rund:")
    print("                         dazu \"seite\" oder ein Unitframe, z.B.")
    print("                         /" .. S.BEFEHL .. " aggro fokus;")
    print("                         aggro seite oeffnet den Designer --")
    print("                         Farbe und Stufe stehen am Indikator)")
    print("  /" .. S.BEFEHL .. " vererbung    -- was welches Unitframe von wem erbt;"
        .. " dazu \"seite\"")
    print("  /" .. S.BEFEHL .. " vorlagen     -- Templates und Indikatoren; dazu: richten")
    print("  /" .. S.BEFEHL .. " indikatoren  -- Indikatoren je Template und Lauscher")
    print("  /" .. S.BEFEHL .. " zustand      -- die neun Zustandsquellen"
        .. " (Rolle, Zielmarkierung, Zielzahl ...)")
    print("  /" .. S.BEFEHL .. " rollfach     -- Rollfaecher: Rollsystem oder Rueckfall")
    print("  /" .. S.BEFEHL .. " portrait     -- Portrait: Einheitenbild"
        .. " und Klassensymbol")
    print("  /" .. S.BEFEHL .. " bufftracker  -- wem ein Dauerbuff fehlt;"
        .. " auch: an, aus, seite")
    print("  /" .. S.BEFEHL .. " riegel       -- Zugriffsmarken der Knoepfe und"
        .. " festgehaltene verbotene Handlungen")
    print("  /" .. S.BEFEHL .. " aktionen     -- mitlaufende Liste der eigenen"
        .. " Zauber; auch: an, aus, leeren, seite")
    print("  /" .. S.BEFEHL .. " gruppenprobe -- lebendige Gruppenvorschau:"
        .. " Leben, Buffs, Fluch, Gift, Tod; auch: an, aus, eine Zahl")
    print("  /" .. S.BEFEHL .. " reichweite   -- welcher Zauber je Art"
        .. " gemessen wird; dazu: an, aus, seite")
    print("  /" .. S.BEFEHL .. " deckkraft    -- wie abgeblendet wird;"
        .. " dazu eine Zahl in Sekunden (0 = hart)")
    print("  /" .. S.BEFEHL .. " klick        -- Klickbelegung je Unitframe;"
        .. " dazu \"seite\" oder ein Unitframe")
    print("  /" .. S.BEFEHL .. " rund         -- runde Ecken")
    print("  /" .. S.BEFEHL .. " rollen       -- der Rollenstreifen auf"
        .. " der Seite \"Gruppe\": nimmt er die Maus an?")
    print("  /" .. S.BEFEHL .. " leben        -- Gesundheitsleiste und Farbe")
    print("                        (leben seite oeffnet den Designer --")
    print("                         die Leiste ist ein Indikator)")
    print("  /" .. S.BEFEHL .. " ressourcen   -- Ressourcentypen und Geheimhaltung")
    print("                        (ressourcen seite oeffnet den Designer --")
    print("                         Leiste und Punkte sind Indikatoren)")
    print("  /" .. S.BEFEHL .. " auren        -- Zustand der Aurenanzeige")
    print("                        (auren seite oeffnet den Designer --")
    print("                         dort liegen die Aurenindikatoren)")
    print("  /" .. S.BEFEHL .. " heilvorschau -- eingehende Heilung,"
        .. " Schilde, Heilabsorption")
    print("  /" .. S.BEFEHL .. " faehigkeiten -- Faehigkeitenbalken:"
        .. " was das Template verlangt und was steht")
    print("  /" .. S.BEFEHL .. " dispel stil  -- zwischen Bildkarte und"
        .. " eingefaerbter Flaeche umschalten (nur zur Laufzeit)")
    print("  /" .. S.BEFEHL .. " dispel       -- Entfernarten: was gilt,"
        .. " welche Farbe; |cff66ccff/" .. S.BEFEHL
        .. " dispel probe|r zeigt sie auf dem Unitframe; dazu: seite")
    print("  /" .. S.BEFEHL .. " klickprofil  -- Klickbelegung je"
        .. " Charakter; |cff66ccff/" .. S.BEFEHL
        .. " klickprofil <Name>|r wechselt sofort; dazu: seite")
    print("  /" .. S.BEFEHL .. " profile      -- Einstellungssätze,"
        .. " Import und Export; dazu: seite")
    print("  /" .. S.BEFEHL .. " preset       -- das Anfangsprofil;"
        .. " dazu: schreiben, verwerfen")
    print("  /" .. S.BEFEHL .. " charaktere    -- Einzelrahmen;"
        .. " dazu: seite, neu, zurueck")
    print("  /" .. S.BEFEHL .. " gruppenziel  -- Ziel des Mitglieds je"
        .. " Gruppenknopf; dazu: neu")
    print("  /" .. S.BEFEHL .. " gruppenbegleiter  -- Begleiter der Gruppe"
        .. " im eigenen Fenster; dazu: an, aus, neu")
    print("  /" .. S.BEFEHL .. " gruppentanks  -- Tanks der Gruppe"
        .. " im eigenen Fenster; dazu: an, aus, neu")
    print("  /" .. S.BEFEHL .. " neuigkeiten  -- das Fenster \"Was ist neu\";"
        .. " dazu: bericht")
    print("  /" .. S.BEFEHL .. " willkommen  -- das Begrüßungsfenster")
    print("  /" .. S.BEFEHL .. " mana  -- Manaampel der Heiler: welcher Weg gilt")
    print("  /" .. S.BEFEHL .. " ort  -- Profil nach Ort und ausgeblendete Fenster (auch: seite, neu)")
    print("  /" .. S.BEFEHL .. " rang  -- welchen Zauberrang jedes Gruppenmitglied bekommt (auch: an, aus)")
    print("  /" .. S.BEFEHL .. " boss  -- Bossrahmen;"
        .. " dazu: an, aus, neu, vorschau")
    print("  /" .. S.BEFEHL .. " eigen  -- eigene Fenster;"
        .. " dazu: seite, neu")
    print("  /" .. S.BEFEHL .. " update  -- Hinweis auf eine neuere"
        .. " Version; dazu: an, aus")
    print("  English: /" .. S.BEFEHL .. " help")
end

-------------------------------------------------
-- ENGLISCHE BEFEHLE (0.85.0)
--
-- Verlangt: "für die ganzen deutschen Befehle ein englisches
-- Äquivalent". Die englischen Wörter sind ZWEITNAMEN: sie werden ganz
-- oben im Befehl auf das deutsche Wort umgesetzt, danach läuft alles
-- wie immer. Es gibt also keinen zweiten Zweig, der altern könnte, und
-- beide Sprachen gehen immer -- gleich, wie Sana eingestellt ist.
--
-- Was in beiden Sprachen gleich heißt (blizz, designer, aggro,
-- minimap, portrait, preset, dispel), steht nicht hier.
-- Pruefung/befehle_dry.lua hält nach, dass JEDER Befehl und jedes
-- Zusatzwort entweder hier steht oder dort als gleichlautend geführt
-- ist.
-------------------------------------------------
local BEFEHL_EN = {
    help = "hilfe", can = "kann", unlock = "frei", reset = "zurueck",
    scale = "skala", templates = "vorlagen", inheritance = "vererbung",
    indicators = "indikatoren", state = "zustand", roleslots = "rollfach",
    opacity = "deckkraft", range = "reichweite", threat = "aggro",
    highlight = "hervorheben", page = "seite", pages = "seiten",
    fonts = "schriften", modulepages = "modulseiten", texts = "texte",
    textures = "texturen", click = "klick", roles = "rollen",
    round = "rund", health = "leben", resources = "ressourcen",
    auras = "auren", abilities = "faehigkeiten",
    healprediction = "heilvorschau", grouptarget = "gruppenziel",
    grouppets = "gruppenbegleiter", grouptanks = "gruppentanks",
    windows = "eigen", bosses = "boss", place = "ort", rank = "rang",
    locks = "riegel", warning = "warnung",
    -- MIT UMLAUT GETIPPT (0.168.3): die Hilfe schrieb jahrelang
    -- "zurück", verglichen wird mit "zurueck". Beides geht.
    ["zurück"] = "zurueck",
    whatsnew = "neuigkeiten", welcome = "willkommen",
    profiles = "profile", clickprofile = "klickprofil",
    clickprofiles = "klickprofil", characters = "charaktere",
    buffs = "bufftracker", simulate = "gruppenprobe",
    actions = "aktionen",
}
local WORT_EN = {
    -- Zusatzwörter
    on = "an", off = "aus", report = "bericht", recommended = "empfohlen",
    new = "neu", test = "probe", repair = "richten", write = "schreiben",
    page = "seite", style = "stil", discard = "verwerfen", reset = "zurueck",
    clear = "leeren", preview = "vorschau", ["zurück"] = "zurueck",
    -- die sieben Unitframes
    player = "spieler", target = "ziel", targettarget = "zielziel",
    focus = "fokus", pet = "begleiter", group = "gruppe",
    grouptarget = "gruppenziel", grouppets = "gruppenbegleiter",
    grouptanks = "gruppentanks", bosses = "boss",
    -- die Seiten (für "/sana page <name>")
    unitframes = "rahmen", clickcasting = "klick", inheritance = "vererbung",
    editmode = "anordnen", range = "reichweite", profiles = "profile",
    bufftracker = "bufftracker", raid = "schlachtzug",
    actions = "aktionen",
    settings = "optionen", general = "allgemein", tanks = "gruppentanks",
    firststeps = "start",
    pets = "gruppenbegleiter",
}
S.BEFEHL_EN, S.WORT_EN = BEFEHL_EN, WORT_EN

local function Rahmenrest(rest)
    -- "seite" öffnet die Seite, ein Rahmenschluessel wählt den
    -- Rahmen, alles andere ist der Bericht des gewählten Rahmens.
    -- Geprüft wird gegen Sp.RAHMEN, nicht gegen eine Abschrift: ein
    -- erfundener Schlüssel bekäme von Sp.Rahmenteil sonst einen
    -- eigenen Abschnitt, den niemand mehr sieht.
    if rest == "" or rest == "seite" then return nil end
    local Sp = S.kern.speicher
    local liste = (type(Sp) == "table" and type(Sp.RAHMEN) == "table")
        and Sp.RAHMEN or nil
    if not liste then return nil end
    for i = 1, #liste do
        if liste[i] == rest then return rest end
    end
    return nil
end

SLASH_SANA1 = "/" .. S.BEFEHL
SlashCmdList["SANA"] = function(eingabe)
    local ganz = strlower(strtrim(eingabe or ""))
    local befehl, rest = strsplit(" ", ganz, 2)
    rest = rest and strtrim(rest) or ""
    local getippt = befehl
    befehl = BEFEHL_EN[befehl] or befehl
    -- EIN KLICKPROFIL WIRD BEIM NAMEN GERUFEN: dort ist der Rest ein
    -- Name des Anwenders und kein Wort von Sana -- nur "page" wird
    -- umgesetzt, sonst hiesse ein Profil "new" ploetzlich "neu".
    if befehl == "klickprofil" then
        if rest == "page" then rest = "seite" end
    else
        rest = WORT_EN[rest] or rest
    end

    if befehl == "" then
        if S.oberflaeche and S.oberflaeche.fenster then
            S.oberflaeche.fenster.Umschalten()
        else
            Hilfe()
        end

    elseif befehl == "hilfe" then
        -- WER FRAGT, BEKOMMT SEINE SPRACHE: "help" englisch, "hilfe"
        -- deutsch -- gleich, wie Sana eingestellt ist.
        Hilfe(getippt == "help" and "en" or "de")

    elseif befehl == "kann" then
        Zeilen("was dieser Client kann", S.kern.kann.Bericht)

    elseif befehl == "frei" then
        local an = S.kern.verschieben.Umschalten()
        print("|cff66ccff" .. S.NAME .. "|r Verschieben "
            .. (an and "an -- blaue Flächen ziehen" or "aus"))

    elseif befehl == "zurueck" then
        local sofort = S.kern.verschieben.Zuruecksetzen()
        print("|cff66ccff" .. S.NAME .. "|r alle Unitframes in die Anfangsanordnung"
            .. (sofort == false and " -- nach dem Kampf" or ""))

    elseif befehl == "skala" then
        -- Der Bericht ist hier mehr als Zierde: ob der gerechnete
        -- Vorschlag auf dem Schirm DIESES Nutzers richtig aussieht,
        -- ist nur im Spiel zu beantworten -- und ohne die drei
        -- Zwischenwerte (768/vRes, Aufschlag, Skala von UIParent) ist
        -- nicht zu sagen, welche davon daneben liegt.
        local Sk = S.kern.skala
        if not Sk then
            print("|cff66ccff" .. S.NAME .. "|r Skalierung nicht geladen")
        elseif rest == "empfohlen" then
            local w = Sk.Empfohlen()
            print("|cff66ccff" .. S.NAME .. "|r Skalierung "
                .. string.format("%.2f", w))
        elseif rest == "neu" then
            local n = Sk.Alle()
            print("|cff66ccff" .. S.NAME .. "|r Skalierung auf " .. n
                .. " Unitframes neu gesetzt")
        else
            Zeilen("Skalierung", Sk.Bericht)
        end

    elseif befehl == "blizz" then
        if S.oberflaeche and S.oberflaeche.einstellungen then
            S.oberflaeche.einstellungen.PanelOeffnen()
        else
            print("|cff66ccff" .. S.NAME .. "|r Blizzards Einstellungen nicht erreichbar")
        end

    elseif befehl == "vorlagen" then
        local V = S.kern.vorlage
        if not V then
            print("|cff66ccff" .. S.NAME .. "|r Templates nicht geladen")
        elseif rest == "richten" then
            V.Laden()
            print("|cff66ccff" .. S.NAME .. "|r Templates neu gerichtet")
        else
            Zeilen("Templates", V.Bericht)
        end

    elseif befehl == "vererbung" then
        -- Je Rahmen, was geerbt ist und woher -- und ausdrücklich,
        -- wenn eine Kette abgebrochen wurde (Kreis oder unbekannte
        -- Quelle). STILL zurueckfallen wäre falsch: der Nutzer sucht
        -- sonst eine Einstellung, die scheinbar nicht wirkt.
        if rest == "seite" then
            local f = S.oberflaeche and S.oberflaeche.fenster
            if f then f.Oeffnen("vererbung") end
        else
            Zeilen("Vererbung", S.kern.speicher.Bericht)
        end

    elseif befehl == "indikatoren" then
        Zeilen("Indikatoren", S.module.indikatoren and S.module.indikatoren.Bericht)

    elseif befehl == "zustand" then
        Zeilen("Zustandsquellen", S.module.zustand and S.module.zustand.Bericht)

    elseif befehl == "rollfach" then

        -- Welcher Weg auf diesem Client lief: das Rollsystem

        -- oder der Rückfall mit SetClipsChildren. Im Spiel

        -- ist das der Unterschied zwischen "ich kann rollen"

        -- und "unten ist abgeschnitten".

        local f = S.oberflaeche and S.oberflaeche.fenster

        Zeilen("Rollfach", f and f.RollfachBericht)


    elseif befehl == "portrait" then
        Zeilen("Portrait", S.module.portrait and S.module.portrait.Bericht)
        if S.module.portrait3d then
            for _, z in ipairs(S.module.portrait3d.Bericht()) do print("  " .. z) end
        end

    elseif befehl == "deckkraft" then
        -- EINE ZAHL ALS UNTERBEFEHL, kein Regler im Chat: die Dauer
        -- stellt man einmal. Der Bericht ist hier mehr als Zierde --
        -- er sagt, WELCHE Quelle gerade einen Wunsch hat, und das
        -- weiß nur diese eine Stelle.
        local Dk = S.kern.deckkraft
        if not Dk then
            print("|cff66ccff" .. S.NAME .. "|r Deckkraft nicht geladen")
        elseif rest ~= "" and tonumber(rest) then
            local d = Dk.DauerStellen(tonumber(rest))
            -- Die stehenden Knöpfe müssen die neue Dauer nicht
            -- erfahren: DauerFuer liest sie bei JEDEM Wechsel frisch.
            print("|cff66ccff" .. S.NAME .. "|r Übergang "
                .. string.format("%.2f", d) .. " s"
                .. (d <= 0 and " (hart)" or ""))
        else
            Zeilen("Deckkraft", Dk.Bericht)
        end

    elseif befehl == "bufftracker" then
        -- Wie bei der Reichweite: an/aus für den schnellen Griff, die
        -- Auswahl der Buffs steht auf der Seite.
        local B = S.module.bufftracker
        if type(B) ~= "table" then
            print("|cff66ccff" .. S.NAME .. "|r Bufftracker nicht geladen")
        elseif rest == "an" or rest == "aus" then
            local an = B.Umschalten(rest == "an")
            print("|cff66ccff" .. S.NAME .. "|r Bufftracker "
                .. (an and "an" or "aus"))
        elseif rest == "seite" then
            local f = S.oberflaeche and S.oberflaeche.fenster
            if f then f.Oeffnen("bufftracker") end
        else
            Zeilen("Bufftracker", B.Bericht)
        end

    elseif befehl == "riegel" then
        local Kn = S.rahmen and S.rahmen.knopf
        if type(Kn) == "table" and type(Kn.RiegelBericht) == "function" then
            Zeilen("Riegel", Kn.RiegelBericht)
        end

    elseif befehl == "aktionen" then
        local A = S.module.aktionen
        if type(A) ~= "table" then
            print("|cff66ccff" .. S.NAME .. "|r Aktionsliste nicht geladen")
        elseif rest == "an" or rest == "aus" then
            local an = A.Umschalten(rest == "an")
            print("|cff66ccff" .. S.NAME .. "|r Aktionsliste "
                .. (an and "an" or "aus"))
        elseif rest == "leeren" then
            A.Leeren()
            print("|cff66ccff" .. S.NAME .. "|r Aktionsliste geleert")
        elseif rest == "seite" then
            local f = S.oberflaeche and S.oberflaeche.fenster
            if f then f.Oeffnen("aktionen") end
        else
            Zeilen("Aktionsliste", A.Bericht)
        end

    elseif befehl == "gruppenprobe" then
        -- an, aus, oder eine Zahl: so groß wird die Vorschau, und die
        -- Probe läuft. Ohne Zusatz der Bericht.
        local Gp = S.module.gruppenprobe
        local G = S.rahmen and S.rahmen.gruppe
        local zahl = tonumber(rest)
        if type(Gp) ~= "table" then
            print("|cff66ccff" .. S.NAME .. "|r Gruppenprobe nicht geladen")
        elseif rest == "an" or rest == "aus" or zahl then
            if zahl and G and type(G.VorschauStellen) == "function" then
                G.VorschauStellen(zahl)
            end
            local an, grund = Gp.Schalten(rest ~= "aus")
            print("|cff66ccff" .. S.NAME .. "|r Gruppenprobe "
                .. (an and "an" or "aus")
                .. (grund == "kampf" and " -- im Kampf nicht möglich" or ""))
        else
            Zeilen("Gruppenprobe", Gp.Bericht)
        end

    elseif befehl == "reichweite" then
        -- DREI UNTERBEFEHLE UND KEIN REGLER IM CHAT: an/aus ist das,
        -- was man im Kampf schnell braucht ("warum ist alles grau"),
        -- die Deckkraft stellt man einmal auf der Seite. Ein
        -- /sana reichweite 0.45 wäre ein zweiter Schreibweg auf
        -- dieselbe Zahl.
        local R = S.module.reichweite
        if type(R) ~= "table" then
            print("|cff66ccff" .. S.NAME .. "|r Reichweite nicht geladen")
        elseif rest == "an" or rest == "aus" then
            local an = R.Umschalten(rest == "an")
            print("|cff66ccff" .. S.NAME .. "|r Reichweitenanzeige "
                .. (an and "an" or "aus"))
        elseif rest == "seite" then
            local f = S.oberflaeche and S.oberflaeche.fenster
            if f then f.Oeffnen("reichweite") end
        else
            Zeilen("Reichweite", R.Bericht)
        end

    elseif befehl == "designer" then
        local De = S.oberflaeche and S.oberflaeche.designer
        if not De then
            print("|cff66ccff" .. S.NAME .. "|r Designer nicht geladen")
        elseif rest == "bericht" then
            Zeilen("Designer", De.Bericht)
        else
            -- D.Oeffnen gibt es nicht mehr: Seiten macht jetzt das
            -- Fenster, nicht die Seite selbst.
            S.oberflaeche.fenster.Oeffnen("designer")
        end

    elseif befehl == "aggro" then
        if rest == "seite" then
            local f = S.oberflaeche and S.oberflaeche.fenster
            -- SEIT 0.80.0 DER DESIGNER, wie bei Auren und Ressourcen:
            -- die Seite "Aggro" gibt es nicht mehr, Farbe, Stufe und
            -- Animation stehen am Aggroindikator.
            if f then f.Oeffnen("designer") end
        else
            Zeilen("Bedrohung", S.module.aggro and S.module.aggro.Bericht, Rahmenrest(rest))
        end

    elseif befehl == "hervorheben" then
        Zeilen("Hervorheben",
            S.module.hervorheben and S.module.hervorheben.Bericht)

    elseif befehl == "seite" then
        -- Eine Zeile für alle Seiten, statt je Seite ein Sonderfall.
        local f = S.oberflaeche and S.oberflaeche.fenster
        if not f or type(f.Oeffnen) ~= "function" then
            print("|cff66ccff" .. S.NAME .. "|r Fenster nicht geladen")
        elseif rest == "" then
            print("|cff66ccff" .. S.NAME .. "|r welche Seite? /"
                .. S.BEFEHL .. " seiten sagt, welche es gibt.")
        elseif not f.Oeffnen(rest) then
            print("|cff66ccff" .. S.NAME .. "|r keine Seite \"" .. rest .. "\"")
        end

    elseif befehl == "schriften" then
        local Sw = S.oberflaeche and S.oberflaeche.schriftwahl
        Zeilen("Schriften", Sw and Sw.Bericht)

    elseif befehl == "modulseiten" then
        local MS = S.oberflaeche and S.oberflaeche.modulseiten
        Zeilen("Modulseiten", MS and MS.Bericht)

    elseif befehl == "minimap" then
        local Mk = S.oberflaeche and S.oberflaeche.minimapknopf
        if not Mk then
            print("|cff66ccff" .. S.NAME .. "|r Minimapknopf nicht geladen")
        elseif rest == "an" or rest == "aus" then
            local an = Mk.Umschalten(rest == "an")
            print("|cff66ccff" .. S.NAME .. "|r Minimapknopf "
                .. (an and "an" or "aus"))
        else
            Zeilen("Minimapknopf", Mk.Bericht)
        end

    elseif befehl == "texte" then
        -- WELCHE BESCHRIFTUNGEN AUS DEM CLIENT KOMMEN (0.82.0), und
        -- was dort steht. Auf einem anderen Client oder in einer
        -- anderen Sprache ist das die Stelle, an der man sieht, ob
        -- ein Schluessel fehlt oder etwas Unbrauchbares traegt.
        Zeilen("Texte aus dem Client", function()
            local z, gesehen = {}, {}
            for _, e in ipairs(S.kern.werte.clienttexte or {}) do
                local k = tostring(e.schluessel)
                if not gesehen[k] then
                    gesehen[k] = true
                    z[#z + 1] = k .. " = \"" .. tostring(e.text) .. "\""
                        .. (e.vomClient and " (Client)"
                            or " (ERSATZ -- der Client hat dafuer nichts"
                                .. " Brauchbares)")
                end
            end
            if #z == 0 then z[1] = "keine" end
            return z
        end)

    elseif befehl == "texturen" then
        local f = S.oberflaeche and S.oberflaeche.fenster
        Zeilen("Leistentexturen", f and f.TexturBericht)

    elseif befehl == "seiten" then
        local f = S.oberflaeche and S.oberflaeche.fenster
        if not f or type(f.Seiten) ~= "function" then
            print("|cff66ccff" .. S.NAME .. "|r Fenster nicht geladen")
        else
            print("|cff66ccff" .. S.NAME .. "|r -- Seiten:")
            local jetzt = f.Jetzt()
            for _, schluessel in ipairs(f.Seiten()) do
                print("  " .. schluessel .. (schluessel == jetzt and "  (offen)" or ""))
            end
        end

    elseif befehl == "klick" then
        if rest == "seite" then
            local f = S.oberflaeche and S.oberflaeche.fenster
            if f then f.Oeffnen("klick") end
        else
            Zeilen("Klickzauber", S.klick and S.klick.Bericht, Rahmenrest(rest))
        end

    elseif befehl == "rollen" then
        -- DIE DIAGNOSE ZUM ROLLENSTREIFEN (0.54.1)
        --
        -- "Die Knöpfe zur Gruppenreihenfolge lassen sich nicht mehr
        -- verschieben" war von außen nicht zu beantworten: der
        -- Trockenlauf prüft das Ziehen und ist grün, und ob der
        -- Streifen im SPIEL die Maus annimmt, kann eine Attrappe
        -- nicht sagen -- sie spielt den Vorgabewert der Engine nach.
        local f = S.oberflaeche and S.oberflaeche.fenster
        if not f then
            print("|cff66ccff" .. S.NAME .. "|r Fenster nicht geladen")
        elseif rest == "seite" then
            f.Oeffnen("gruppe")
        else
            -- OHNE GEBAUTE SEITE SAGT DER BERICHT NICHTS. Also erst
            -- öffnen: der Nutzer will die Antwort, nicht den
            -- Hinweis, dass er zuerst woanders hinklicken muss.
            f.Oeffnen("gruppe")
            Zeilen("Rollenstreifen", f.StreifenBericht)
        end

    elseif befehl == "rund" then
        Zeilen("runde Ecken", S.module.grund and S.module.grund.Bericht,
            Rahmenrest(rest))

    elseif befehl == "leben" then
        if rest == "seite" then
            -- SEIT 0.54.0 DER DESIGNER, wie bei den Auren und den
            -- Ressourcen: der Lebensbalken ist ein Indikator, und
            -- seine acht Einstellungen stehen dort.
            local f = S.oberflaeche and S.oberflaeche.fenster
            if f then f.Oeffnen("designer") end
        else
            Zeilen("Gesundheitsleiste", S.module.leben and S.module.leben.Bericht,
                Rahmenrest(rest))
        end

    elseif befehl == "ressourcen" then
        if rest == "seite" then
            -- SEIT 0.53.0 DER DESIGNER, genau wie bei den Auren. Die
            -- Lasche "Ressourcen" gibt es nicht mehr -- Balken und
            -- Punkteleiste sind Indikatoren und werden dort gelegt.
            --
            -- BIS 0.52.1 STAND HIER f.Oeffnen("ressourcen"), und das
            -- war schon tot: eine Seite dieses Namens gab es seit
            -- 0.34.0 nicht mehr, F.Oeffnen gab still false zurück.
            -- Aufgefallen ist es erst beim Umbau -- die Lehre steht
            -- in der Prüfung, die den Befehl jetzt nicht mehr nur
            -- "läuft durch", sondern auf sein Ziel misst.
            local f = S.oberflaeche and S.oberflaeche.fenster
            if f then f.Oeffnen("designer") end
        else
            Zeilen("Ressourcen", S.module.ressourcen and S.module.ressourcen.Bericht, Rahmenrest(rest))
        end

    elseif befehl == "auren" then
        if rest == "seite" then
            -- SEIT 0.20.0 DER DESIGNER. Die Seiten "auren" und
            -- "aurenarten" gibt es nicht mehr -- die Aureneinstellungen
            -- sind Indikatoren und werden dort gelegt. F.Oeffnen mit
            -- einem Schlüssel, den es nicht gibt, täte still nichts.
            local f = S.oberflaeche and S.oberflaeche.fenster
            if f then f.Oeffnen("designer") end
        else
            Zeilen("Auren", S.module.auren and S.module.auren.Bericht, Rahmenrest(rest))
        end

    elseif befehl == "faehigkeiten" then
        Zeilen("Faehigkeitenbalken",
            S.module.faehigkeiten and S.module.faehigkeiten.Bericht,
            Rahmenrest(rest))

    elseif befehl == "heilvorschau" then
        Zeilen("Eintreffende Heilung",
            S.module.heilvorschau and S.module.heilvorschau.Bericht,
            Rahmenrest(rest))

    elseif befehl == "gruppenziel" then
        -- Der Bericht ist hier mehr als Zierde: ob RegisterUnitWatch
        -- den kleinen Knopf wirklich zeigt und ob jeder den Token
        -- seines Besitzers trägt, ist NUR im Spiel zu sehen. Darum
        -- nennt der Bericht je Knopf beides.
        local Zg = S.rahmen.gruppenziel
        if not Zg then
            print("|cff66ccff" .. S.NAME .. "|r Ziel des Mitglieds nicht geladen")
        elseif rest == "neu" then
            Zg.Nachziehen()
            print("|cff66ccff" .. S.NAME .. "|r Zielknoepfe neu nachgezogen")
        else
            Zeilen("Ziel des Mitglieds", Zg.Bericht)
        end

    elseif befehl == "gruppenbegleiter" then
        -- Der Bericht nennt je Knopf Token, Sichtbarkeit und was
        -- UnitExists sagt: ob der Client die Begleiter eines
        -- Schlachtzugs meldet, ist nur im Spiel zu sehen.
        local Bg = S.rahmen.gruppenbegleiter
        if not Bg then
            print("|cff66ccff" .. S.NAME .. "|r Gruppenbegleiter nicht geladen")
        elseif rest == "an" or rest == "aus" then
            Bg.Stellen("an", rest == "an")
            print("|cff66ccff" .. S.NAME .. "|r Gruppenbegleiter "
                .. (rest == "an" and "an" or "aus"))
        elseif rest == "neu" then
            Bg.Aufbauen()
            print("|cff66ccff" .. S.NAME .. "|r Gruppenbegleiter neu aufgebaut")
        else
            Zeilen("Gruppenbegleiter", Bg.Bericht)
        end

    elseif befehl == "mana" then
        -- Die Manaampel (0.143.0): welcher Weg gilt, und was sie je
        -- Einheit zuletzt getan hat.
        local Ma = S.module.manaampel
        if not Ma then
            print("|cff66ccff" .. S.NAME .. "|r Manaampel nicht geladen")
        else
            Zeilen("Manaampel", Ma.Bericht)
        end

    elseif befehl == "warnung" then
        local Wa = S.module.warnung
        if not Wa then
            print("|cff66ccff" .. S.NAME .. "|r Gesundheitswarnung nicht geladen")
        elseif rest == "probe" then
            Wa.Probe()
        else
            Zeilen("Gesundheitswarnung", Wa.Bericht)
        end

    elseif befehl == "neuigkeiten" or befehl == "willkommen" then
        -- Die beiden Fenster jederzeit (0.138.0); "bericht" sagt, was
        -- beim Start faellig waere.
        local Wk = S.oberflaeche and S.oberflaeche.willkommen
        local Ng = S.kern.neuigkeiten
        if not Wk or not Ng then
            print("|cff66ccff" .. S.NAME .. "|r Neuigkeiten nicht geladen")
        elseif rest == "bericht" then
            Zeilen("Neuigkeiten", Ng.Bericht)
        elseif befehl == "willkommen" then
            Wk.WillkommenZeigen()
            print("|cff66ccff" .. S.NAME .. "|r Begrüßungsfenster gezeigt")
        else
            Wk.NeuZeigen()
            print("|cff66ccff" .. S.NAME .. "|r Fenster \"Was ist neu\" gezeigt")
        end

    elseif befehl == "update" then
        local Up = S.module.update
        if not Up then
            print("|cff66ccff" .. S.NAME .. "|r Update-Hinweis nicht geladen")
        elseif rest == "an" or rest == "aus" then
            Up.Setzen(rest == "an")
            print("|cff66ccff" .. S.NAME .. "|r Update-Hinweis "
                .. (rest == "an" and "an" or "aus"))
        else
            Zeilen("Update-Hinweis", Up.Bericht)
        end

    elseif befehl == "gruppentanks" then
        -- Der Bericht nennt je Knopf Token, Sichtbarkeit und Rolle: ob
        -- der Client Rollen liefert, ist nur im Spiel zu sehen.
        local Tk = S.rahmen.gruppentanks
        if not Tk then
            print("|cff66ccff" .. S.NAME .. "|r Tankfenster nicht geladen")
        elseif rest == "an" or rest == "aus" then
            Tk.Stellen("an", rest == "an")
            print("|cff66ccff" .. S.NAME .. "|r Tankfenster "
                .. (rest == "an" and "an" or "aus"))
        elseif rest == "neu" then
            Tk.Aufbauen()
            print("|cff66ccff" .. S.NAME .. "|r Tankfenster neu aufgebaut")
        else
            Zeilen("Tankfenster", Tk.Bericht)
        end

    elseif befehl == "ort" then
        local Op = S.kern.ortsprofil
        if not Op then
            print("|cff66ccff" .. S.NAME .. "|r Profil nach Ort nicht geladen")
        elseif rest == "seite" then
            local f = S.oberflaeche and S.oberflaeche.fenster
            if f then f.Oeffnen("orte") end
        elseif rest == "neu" then
            local ok, grund = Op.Pruefen(true)
            print("|cff66ccff" .. S.NAME .. "|r Ort neu geprüft: "
                .. tostring(grund or (ok and "gewechselt" or "nichts zu tun")))
        else
            Zeilen("Profil nach Ort", Op.Bericht)
        end

    elseif befehl == "rang" then
        local Zk = S.klick
        if type(Zk) ~= "table" or type(Zk.RangBericht) ~= "function" then
            print("|cff66ccff" .. S.NAME .. "|r Klickzauber nicht geladen")
        elseif rest == "an" or rest == "aus" then
            Zk.RangNachStufeSetzen(rest == "an")
            print("|cff66ccff" .. S.NAME .. "|r Rang nach Stufe "
                .. (rest == "an" and "an" or "aus"))
        else
            Zeilen("Rang nach Stufe", Zk.RangBericht)
        end

    elseif befehl == "boss" then
        -- Der Bericht nennt je Platz, ob der Client dort einen Boss
        -- fuehrt: das ist nur im Spiel zu sehen.
        local Bo = S.rahmen.boss
        if not Bo then
            print("|cff66ccff" .. S.NAME .. "|r Bossrahmen nicht geladen")
        elseif rest == "an" or rest == "aus" then
            Bo.Stellen("an", rest == "an")
            print("|cff66ccff" .. S.NAME .. "|r Bossrahmen "
                .. (rest == "an" and "an" or "aus"))
        elseif rest == "neu" then
            Bo.Aufbauen()
            print("|cff66ccff" .. S.NAME .. "|r Bossrahmen neu aufgebaut")
        elseif rest == "vorschau" then
            -- Umschalten (0.159.0): die eigene Vorschau der Bosse.
            local an = Bo.VorschauStellen(not Bo.VorschauGewollt())
            print("|cff66ccff" .. S.NAME .. "|r Vorschau der Bosse "
                .. (an and "an" or (Bo.An() and "aus"
                    or "aus -- die Bossrahmen sind nicht eingeschaltet")))
        else
            Zeilen("Bossrahmen", Bo.Bericht)
        end

    elseif befehl == "eigen" then
        -- Die eigenen Fenster (0.130.0): Bericht, oder die Lasche.
        local Eg = S.rahmen.eigen
        if not Eg then
            print("|cff66ccff" .. S.NAME .. "|r Eigene Fenster nicht geladen")
        elseif rest == "seite" then
            if S.oberflaeche and S.oberflaeche.fenster then
                S.oberflaeche.fenster.Oeffnen("eigen")
            end
        elseif rest == "neu" then
            Eg.Aufbauen()
            print("|cff66ccff" .. S.NAME .. "|r Eigene Fenster neu aufgebaut")
        else
            Zeilen("Eigene Fenster", Eg.Bericht)
        end

    elseif befehl == "preset" then
        -- 0.84.0: "einen Schalter als Text-Option, um das Preset neu zu
        -- schreiben". Ohne Wort: was gerade gilt.
        local Pr = S.kern.profil
        local kopf = "|cff66ccff" .. S.NAME .. "|r "
        if not (Pr and Pr.PresetSchreiben) then
            print(kopf .. "Profile nicht geladen")
        elseif rest == "schreiben" then
            local stand, grund = Pr.PresetSchreiben()
            if stand then
                print(kopf .. "Preset neu geschrieben aus dem aktiven Profil \""
                    .. tostring(Pr.Aktiv()) .. "\" (Stand " .. stand .. ").")
                print("  Es gilt für dieses Konto. Die mitgelieferte Datei ändert"
                    .. " sich erst mit der nächsten Fassung -- ein Addon kann"
                    .. " seine Dateien nicht schreiben.")
            else
                print(kopf .. "Preset nicht geschrieben: " .. tostring(grund))
            end
        elseif rest == "verwerfen" then
            print(kopf .. (Pr.PresetVerwerfen()
                and "Eigenes Preset verworfen -- es gilt wieder das mitgelieferte."
                or "Kein eigenes Preset da."))
        else
            local pr = Pr.Preset()
            print(kopf .. "Preset: " .. (pr and ((pr.eigen and "eigenes" or "mitgeliefert")
                .. ", Stand " .. tostring(pr.stand or "?")) or "keines"))
            print("  /sana preset schreiben   das aktive Profil wird das Preset")
            print("  /sana preset verwerfen   zurück zum mitgelieferten")
        end
    elseif befehl == "profile" or befehl == "profil" then
        local Pr = S.kern.profil
        if not Pr then
            print("|cff66ccff" .. S.NAME .. "|r Profile nicht geladen")
        elseif rest == "seite" then
            local f = S.oberflaeche and S.oberflaeche.fenster
            if f then f.Oeffnen("profile") end
        elseif rest ~= "" then
            -- WECHSELN VOM BEFEHL AUS (0.147.0): seit der Wechsel
            -- sofort wirkt, ist er hier so richtig wie beim Klickprofil.
            local ok, grund = Pr.Wechseln(rest)
            print("|cff66ccff" .. S.NAME .. "|r Profil \""
                .. rest .. "\": " .. (ok and tostring(grund)
                or ("geht nicht -- " .. tostring(grund))))
        else
            Zeilen("Profile", Pr.Bericht)
        end

    elseif befehl == "dispel" or befehl == "dispels" then
        local Dp = S.module and S.module.dispelprobe
        if not Dp then
            print("|cff66ccff" .. S.NAME .. "|r Dispelprobe nicht geladen")
        elseif rest == "probe" then
            -- WARUM DER BEFEHL UMSCHALTET UND NICHT "an"/"aus" NIMMT:
            -- man probt, sieht hin, beendet. Zwei Wörter für zwei
            -- Richtungen wären zwei Wörter zu merken.
            local laeuft, n = Dp.Umschalten()
            print("|cff66ccff" .. S.NAME .. "|r Dispelprobe "
                .. (laeuft and "an" or "aus") .. " -- " .. tostring(n)
                .. (laeuft and " Bilder gestellt" or " Bilder versteckt"))
        elseif rest == "stil" then
            -- ZWISCHEN DEN BEIDEN WEGEN UMSCHALTEN (0.73.0), und zwar
            -- NUR ZUR LAUFZEIT. Woertlich vom eigenen Vorgänger
            -- uebernommen: "ein
            -- gespeicherter Schalter auf einen stummen Weg wuerde die
            -- Anzeige ueber jedes Neuladen hinweg abwuergen; so setzt
            -- ein Neuladen ihn garantiert zurueck."
            --
            -- Darum steht der Stil in M.dispelStil und NICHT in
            -- SanaDB -- wer sich verirrt, laedt neu und ist wieder
            -- auf dem Weg, der vorgesehen ist.
            local A = S.module and S.module.auren
            if type(A) ~= "table" then
                print("|cff66ccff" .. S.NAME .. "|r Aurenmodul nicht geladen")
            else
                A.dispelStil = (A.dispelStil == "eingefaerbt")
                    and "bilder" or "eingefaerbt"
                -- Der Stil wirkt beim BAUEN eines Aurenknopfes --
                -- die stehenden Knoepfe muessen also neu entstehen.
                local R = S.rahmen and S.rahmen.knopf
                if R and type(R.AlleAuffrischen) == "function" then
                    R.AlleAuffrischen("groesse")
                end
                print("|cff66ccff" .. S.NAME .. "|r Dispelstil: "
                    .. A.dispelStil
                    .. ((A.dispelStil == "eingefaerbt")
                        and " -- eigene Flaeche, Blizzard faerbt sie ein"
                        or " -- Bildkarte je Entfernart")
                    .. "  |cff888888(nicht gespeichert; /reload setzt"
                    .. " zurueck)|r")
                print("  Wirkt an NEUEN Aurenknoepfen. Wenn nichts"
                    .. " passiert: einmal /reload, dann der Gruppe"
                    .. " einen entfernbaren Debuff zeigen lassen.")
            end

        elseif rest == "seite" then
            -- DORTHIN, WO ES EINGESTELLT WIRD. Einer der vier
            -- gemeldeten Gründe war, dass man die Dispels gar nicht
            -- findet -- sie hängen am Indikator und nicht auf einer
            -- eigenen Seite.
            local f = S.oberflaeche and S.oberflaeche.fenster
            if f then f.Oeffnen("designer") end
            print("|cff66ccff" .. S.NAME .. "|r Designer: einen Indikator"
                .. " der Quelle \"Auren: Entfernbar\" wählen,"
                .. " Lasche |cff66ccffFilter|r")
        else
            -- BEIDE BERICHTE UNTER EINEM BEFEHL (0.72.3).
            --
            -- Die Dispelprobe sagt, WAS eingestellt ist; Module/Auren
            -- sagt, ob ueberhaupt ein Aurenknopf gebaut wurde -- und
            -- DAS ist die Frage, die bei einer leeren Anzeige zuerst
            -- zu beantworten ist. Sie standen unter zwei Befehlen,
            -- und wer "/sana dispel" tippt, bekam die halbe Antwort
            -- und keinen Hinweis auf die andere Haelfte. Genau so ist
            -- eine Suche nach einer leeren Dispelanzeige zweimal in
            -- die falsche Richtung gelaufen.
            Zeilen("Dispels", function()
                local zeilen = Dp.Bericht(rest ~= "" and rest or nil) or {}
                local A = S.module and S.module.auren
                if type(A) == "table" and type(A.Bericht) == "function" then
                    zeilen[#zeilen + 1] = " "
                    zeilen[#zeilen + 1] = "Aus der Aurenanzeige"
                        .. " (ausfuehrlich: /" .. S.BEFEHL .. " auren):"
                    local a = A.Bericht(Rahmenrest(rest)) or {}
                    -- NUR DIE ZEILEN, DIE HIER ETWAS BEANTWORTEN --
                    -- der ganze Aurenbericht waere dreimal so lang
                    -- wie dieser hier und ertraenkte ihn.
                    for _, z in ipairs(a) do
                        if type(z) == "string"
                            and (z:find("Aurenknoepfe gebaut", 1, true)
                                or z:find("letzter Rand", 1, true)
                                or z:find("letzte Flut", 1, true)
                                or z:find("Bildkarte:", 1, true)
                                or z:find("  Pfad:", 1, true)
                                or z:find("^" .. S.NAME .. " ", 1, false)
                                or z:find("Behälter möglich", 1, true)
                                or z:find("Auren gerade geheim", 1, true)
                                or z:find("ohne Eintrag abgebrochen", 1, true))
                        then
                            zeilen[#zeilen + 1] = "  " .. z
                        end
                    end
                end
                return zeilen
            end)
        end

    elseif befehl == "klickprofil" or befehl == "klickprofile" then
        local Kp = S.kern.klickprofil
        if not Kp then
            print("|cff66ccff" .. S.NAME .. "|r Klickprofile nicht geladen")
        elseif rest == "seite" then
            local f = S.oberflaeche and S.oberflaeche.fenster
            if f then f.Oeffnen("profile") end
        elseif rest ~= "" then
            -- WECHSELN VOM BEFEHL AUS. Der Wechsel wirkt sofort, also
            -- ist er hier richtig.
            local ok, grund = Kp.Wechseln(rest)
            print("|cff66ccff" .. S.NAME .. "|r Klickprofil \""
                .. rest .. "\": " .. (ok and tostring(grund)
                or ("geht nicht -- " .. tostring(grund))))
        else
            Zeilen("Klickprofile", Kp.Bericht)
        end

    elseif befehl == "charaktere" then
        local E = S.rahmen.charakter
        if not E then
            print("|cff66ccff" .. S.NAME .. "|r Einzelrahmen nicht geladen")
        elseif rest == "neu" then
            E.Aufbauen()
            print("|cff66ccff" .. S.NAME .. "|r Einzelrahmen neu hergestellt")
        elseif rest == "zurueck" then
            local sofort = E.Zuruecksetzen()
            print("|cff66ccff" .. S.NAME .. "|r Einzelrahmen in die Anfangsanordnung"
                .. (sofort == false and " -- nach dem Kampf" or ""))
        elseif rest == "seite" then
            -- DASSELBE MUSTER wie bei "vererbung seite" und
            -- "reichweite seite": wer den Bericht liest und stellen
            -- will, soll nicht suchen müssen.
            local f = S.oberflaeche and S.oberflaeche.fenster
            if f then f.Oeffnen("rahmen") end
        else
            Zeilen("Einzelrahmen", E.Bericht)
        end

    else
        Hilfe()
    end
end
