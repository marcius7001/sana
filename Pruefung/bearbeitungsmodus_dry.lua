--[==[
bearbeitungsmodus_dry: Sanas Verschieben in Blizzards Bearbeitungsmodus
(0.168.12).

Verlangt: "können wir die Verschiebefunktion auch noch zusätzlich im
Bearbeitungsmodus mit anbieten".

  1. "EditMode.Enter" zeigt die Griffe, "EditMode.Exit" versteckt sie.
  2. Wer vorher schon verschiebt, behält es nach dem Schließen.
  3. Wer mittendrin von Hand ausschaltet, bekommt nichts zurück.
  4. Im Kampf: das Verstecken der Griffe ist keine gesperrte Handlung.
  5. Ein Client ohne EventRegistry lädt trotzdem.
  6. Im Bearbeitungsmodus trägt jeder Griff den Auswahlrahmen des
     Spiels: blau, angeklickt gelb mit Namen, am Rahmen ziehbar.
  7. Ein Client ohne die Vorlage behält die blaue Fläche.
  8. Das Feld neben dem Fenster des Spiels: ein Haken je Unitframe,
     ausgeblendet heißt kein Griff, gemerkt wird nur der Klick.
  9. Der Dialog zum gewählten Unitframe: Name, eigene Skalierung,
     "In die Bildmitte"; er folgt der Auswahl und schließt mit ihr.

WAS DIE ATTRAPPE NICHT KANN: den Bearbeitungsmodus öffnen. Dass er
genau diese beiden Ereignisse meldet, steht in
Blizzard_EditMode/Shared/EditModeManager.lua:107 und :126 (forever).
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

local function Welt(zusatz)
    local welt = {print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
        kraft = 40, name = "Priester", klasse = "PRIEST", kraftTyp = 0,
        kraftToken = "MANA", zeiger = {0, 0}, zeit = 100,
        keineVorlagen = KARG, verbunden = true, rolle = "HEALER",
        zauberBekannt = {}, zauberImBuch = {}}
    for k, v in pairs(zusatz or {}) do welt[k] = v end
    local S, u = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)
    for _, e in ipairs({"ADDON_LOADED", "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "GROUP_ROSTER_UPDATE"}) do
        for _, f in ipairs(welt.rahmen or {}) do
            if f._ereignisse and f._ereignisse[e] and f._skripte and f._skripte.OnEvent then
                pcall(f._skripte.OnEvent, f, e, e == "ADDON_LOADED" and "Sana" or nil)
            end
        end
    end
    S.kern.kampf.Nachholen()
    return S, u, welt
end

local S, u, welt = Welt()
local V = S.kern.verschieben
local R = u.EventRegistry
wahr("0 die Attrappe hat kein EventRegistry", type(R) == "table")
wahr("0 keine Griffe angemeldet -- der Lauf prüfte nichts", #V.griffe > 0)
local function Sichtbar()
    local n = 0
    for _, e in ipairs(V.griffe) do if e.griff:IsShown() then n = n + 1 end end
    return n
end

-- 1.
do
    pruefe("1 vor dem Bearbeitungsmodus sind Griffe zu sehen", Sichtbar(), 0)
    R:TriggerEvent("EditMode.Enter")
    pruefe("1 im Bearbeitungsmodus ist das Verschieben nicht an", V.offen, true)
    pruefe("1 im Bearbeitungsmodus fehlen Griffe", Sichtbar(), #V.griffe)
    R:TriggerEvent("EditMode.Exit")
    pruefe("1 nach dem Bearbeitungsmodus ist das Verschieben noch an", V.offen, false)
    pruefe("1 nach dem Bearbeitungsmodus stehen noch Griffe", Sichtbar(), 0)
    -- Je Besitzer EIN Hörer: Kern/Verschieben und, seit 0.168.14,
    -- Oberflaeche/Bearbeitungsmodus.
    local n = 0
    for _ in pairs(R._hoerer["EditMode.Enter"] or {}) do n = n + 1 end
    pruefe("1 nicht genau zwei Hörer", n, 2)
end

-- 2.
do
    V.Umschalten(true)
    R:TriggerEvent("EditMode.Enter")
    R:TriggerEvent("EditMode.Exit")
    pruefe("2 wer vorher verschob, wurde beim Schließen ausgeschaltet", V.offen, true)
    V.Umschalten(false)
end

-- 3.
do
    R:TriggerEvent("EditMode.Enter")
    V.Umschalten(false)             -- von Hand aus
    V.Umschalten(true)              -- und wieder an: jetzt ist es SEINS
    V.Umschalten(false)
    R:TriggerEvent("EditMode.Exit")
    pruefe("3 nach dem Ausschalten von Hand ist es wieder an", V.offen, false)
    -- Ein Exit ohne Enter tut nichts.
    V.Umschalten(true)
    R:TriggerEvent("EditMode.Exit")
    pruefe("3 ein Schließen ohne Öffnen schaltet aus", V.offen, true)
    V.Umschalten(false)
end

-- 4.
do
    R:TriggerEvent("EditMode.Enter")
    local vorher = #(Stube.verboten or {})
    local gemeldet = #(Stube.gemeldet or {})
    welt.kampf = true
    for _, f in ipairs(welt.rahmen or {}) do
        if f._ereignisse and f._ereignisse["PLAYER_REGEN_DISABLED"] and f._skripte.OnEvent then
            pcall(f._skripte.OnEvent, f, "PLAYER_REGEN_DISABLED")
        end
    end
    R:TriggerEvent("EditMode.Exit")
    pruefe("4 im Kampf geschlossen: noch an", V.offen, false)
    pruefe("4 im Kampf geschlossen: Griffe stehen noch", Sichtbar(), 0)
    pruefe("4 das Schließen im Kampf ruft etwas Geschütztes",
        #(Stube.verboten or {}) - vorher, 0)
    pruefe("4 das Schließen im Kampf wirft", #(Stube.gemeldet or {}) - gemeldet, 0)
    welt.kampf = false
end

-- 5.
do
    local S5, u5 = Welt({ohneRegistry = true})
    pruefe("5 die Welt hat doch ein EventRegistry", u5.EventRegistry, nil)
    wahr("5 ohne EventRegistry lädt Kern/Verschieben.lua nicht",
        type(S5.kern.verschieben) == "table"
        and type(S5.kern.verschieben.ModusBetreten) == "function")
    pruefe("5 von Hand geht es weiter", S5.kern.verschieben.Umschalten(true), true)
end

-------------------------------------------------
-- 6. Der Auswahlrahmen des Spiels (0.168.13)
--
-- NICHT IN DER KARGEN WELT: die stellt einen Client ohne Blizzards
-- Vorlagen, und dort gibt es weder Rahmen noch Feld -- das prüfen 7
-- und 8c, in jeder Welt.
-------------------------------------------------
if not KARG then
    local M = u.EditModeManagerFrame
    wahr("6 die Attrappe hat kein EditModeManagerFrame", type(M) == "table")
    R:TriggerEvent("EditMode.Enter")
    local mit = 0
    for _, e in ipairs(V.griffe) do
        local sel = e.auswahl
        if type(sel) == "table" then
            mit = mit + 1
            wahr("6 der Rahmen ist nicht zu sehen", sel:IsShown())
            pruefe("6 der Rahmen ist nicht blau (hervorgehoben)", sel._bild, "highlight")
            pruefe("6 der Rahmen hängt nicht am Griff", sel._eltern, e.griff)
            pruefe("6 die blaue Fläche steht noch", e.griff.sanaFlaeche:IsShown(), false)
            pruefe("6 der Text des Griffs steht noch", e.griff.sanaText:IsShown(), false)
            -- Die drei Skripte der Vorlage sind ersetzt: die der Attrappe
            -- werfen an einem fremden Rahmen.
            for _, n in ipairs({"OnMouseDown", "OnDragStart", "OnDragStop"}) do
                local ok = pcall(sel._skripte[n], sel)
                wahr("6 " .. n .. " ist noch das Skript der Vorlage", ok)
            end
        end
    end
    pruefe("6 nicht jeder Griff trägt den Rahmen des Spiels", mit, #V.griffe)

    -- ANKLICKEN: gelb, mit Namen; die Auswahl des Spiels wird gelöst.
    local e1, e2 = V.griffe[1], V.griffe[2]
    local vorher = M._geloest
    e1.auswahl._skripte.OnMouseDown(e1.auswahl)
    pruefe("6 angeklickt und nicht gelb", e1.auswahl._bild, "selected")
    pruefe("6 der Name im Rahmen ist nicht der des Griffs",
        e1.auswahl._name, e1.griff.sanaText:GetText())
    wahr("6 der Name ist leer", type(e1.auswahl._name) == "string" and e1.auswahl._name ~= "")
    pruefe("6 die Auswahl des Spiels wurde nicht gelöst", M._geloest, vorher + 1)
    pruefe("6 V.Gewaehlt nennt ihn nicht", V.Gewaehlt(), e1)
    -- Ein zweiter: der erste wird wieder blau.
    if e2 then
        e2.auswahl._skripte.OnMouseDown(e2.auswahl)
        pruefe("6 der zweite ist nicht gelb", e2.auswahl._bild, "selected")
        pruefe("6 der erste ist noch gelb", e1.auswahl._bild, "highlight")
    end
    -- Wählt der Nutzer ein Element des SPIELS, ist Sanas nicht mehr gelb.
    M:SelectSystem({})
    pruefe("6 nach SelectSystem ist noch etwas von Sana gewählt", V.Gewaehlt(), nil)
    if e2 then pruefe("6 nach SelectSystem ist der Rahmen noch gelb", e2.auswahl._bild, "highlight") end

    -- ZIEHEN am Rahmen: derselbe Weg wie am Griff -- bewegt, gemerkt.
    local ziel = e1.ziel
    local bewegt, gehalten = 0, 0
    rawset(ziel, "StartMoving", function() bewegt = bewegt + 1 end)
    rawset(ziel, "StopMovingOrSizing", function() gehalten = gehalten + 1 end)
    e1.auswahl._skripte.OnDragStart(e1.auswahl)
    pruefe("6 das Ziehen am Rahmen bewegt nichts", bewegt, 1)
    wahr("6 der Zug ist nicht gemerkt", V.Zieht())
    e1.auswahl._skripte.OnDragStop(e1.auswahl)
    pruefe("6 das Loslassen hält nicht an", gehalten, 1)
    pruefe("6 nach dem Loslassen zieht noch etwas", V.Zieht(), false)
    -- Im Kampf beginnt kein Zug.
    welt.kampf = true
    e1.auswahl._skripte.OnDragStart(e1.auswahl)
    pruefe("6 im Kampf wurde am Rahmen gezogen", bewegt, 1)
    welt.kampf = false
    rawset(ziel, "StartMoving", nil); rawset(ziel, "StopMovingOrSizing", nil)

    -- SCHLIESSEN: Rahmen weg, und beim nächsten /sana frei ist die
    -- blaue Fläche wieder da.
    R:TriggerEvent("EditMode.Exit")
    for _, e in ipairs(V.griffe) do
        if e.auswahl then pruefe("6 nach dem Schließen steht der Rahmen noch", e.auswahl:IsShown(), false) end
    end
    V.Umschalten(true)
    for _, e in ipairs(V.griffe) do
        pruefe("6 nach dem Schließen fehlt die blaue Fläche", e.griff.sanaFlaeche:IsShown(), true)
        pruefe("6 nach dem Schließen fehlt der Text", e.griff.sanaText:IsShown(), true)
        if e.auswahl then pruefe("6 /sana frei zeigt den Rahmen des Spiels", e.auswahl:IsShown(), false) end
    end
    -- Wer vorher schon verschob: im Modus der Rahmen des Spiels,
    -- danach wieder blau und weiter an.
    R:TriggerEvent("EditMode.Enter")
    pruefe("6 vorher an: im Modus steht die blaue Fläche",
        V.griffe[1].griff.sanaFlaeche:IsShown(), false)
    R:TriggerEvent("EditMode.Exit")
    pruefe("6 vorher an: danach aus", V.offen, true)
    pruefe("6 vorher an: danach fehlt die blaue Fläche",
        V.griffe[1].griff.sanaFlaeche:IsShown(), true)
    pruefe("6 vorher an: der Griff nimmt die Maus nicht wieder",
        V.griffe[1].griff._maus, true)
    V.Umschalten(false)
end

-------------------------------------------------
-- 7. Ein Client ohne die Vorlage: die blaue Fläche bleibt
-------------------------------------------------
do
    local S7, u7 = Welt({ohneAuswahl = true})
    local V7 = S7.kern.verschieben
    u7.EventRegistry:TriggerEvent("EditMode.Enter")
    pruefe("7 ohne Vorlage ist das Verschieben nicht an", V7.offen, true)
    for _, e in ipairs(V7.griffe) do
        pruefe("7 ohne Vorlage gibt es doch einen Rahmen", e.auswahl, false)
        pruefe("7 ohne Vorlage fehlt die blaue Fläche", e.griff.sanaFlaeche:IsShown(), true)
        pruefe("7 ohne Vorlage nimmt der Griff die Maus nicht", e.griff._maus, true)
    end
    u7.EventRegistry:TriggerEvent("EditMode.Exit")
    pruefe("7 ohne Vorlage: nach dem Schließen noch an", V7.offen, false)
end

-------------------------------------------------
-- 8. Das Feld mit den Haken (0.168.14)
-------------------------------------------------
if not KARG then
    local B = S.oberflaeche.bearbeitungsmodus
    local Sp = S.kern.speicher
    wahr("8 Oberflaeche/Bearbeitungsmodus.lua nicht geladen", type(B) == "table")
    for _, toc in ipairs({"Sana.toc", "Sana_Camelot.toc"}) do
        local f = assert(io.open(WURZEL .. "/" .. toc, "rb"))
        local t = f:read("*a") f:close()
        wahr("8 die Datei steht nicht in " .. toc,
            t:find("Oberflaeche\\Bearbeitungsmodus.lua", 1, true) ~= nil)
    end
    -- Die Abschnitte davor haben den Modus schon geöffnet und
    -- geschlossen: das Feld gibt es, und es ist zu.
    pruefe("8 außerhalb des Bearbeitungsmodus steht das Feld",
        B.Feld() and B.Feld():IsShown() or false, false)
    R:TriggerEvent("EditMode.Enter")
    local feld = B.Feld()
    wahr("8 kein Feld", type(feld) == "table")
    wahr("8 das Feld ist nicht zu sehen", feld and feld:IsShown())
    -- EIN HAKEN JE GRIFF, beschriftet wie der Griff, alle gesetzt.
    local n = 0
    for _, e in ipairs(V.griffe) do
        local cb = B.haken[e.name]
        wahr("8 kein Haken für " .. tostring(e.name), type(cb) == "table")
        if cb then
            n = n + 1
            pruefe("8 der Haken heißt nicht wie der Griff", cb.labelText, e.griff.sanaText:GetText())
            pruefe("8 der Haken ist nicht gesetzt", cb:IsControlChecked(), true)
            wahr("8 der Haken ist nicht zu sehen", cb:IsShown())
        end
    end
    pruefe("8 nicht ein Haken je Griff", n, #V.griffe)
    -- DAS BLOSSE OEFFNEN MERKT NICHTS.
    local aus = Sp.Teil("bearbeitungsmodus")["aus"]
    pruefe("8 das Öffnen hat etwas gemerkt", next(aus), nil)
    -- Die Maße: zwei Spalten, Zeilen nach Bedarf.
    pruefe("8 die Breite", feld._breite, 2 * 16 + B.SPALTEN * B.SPALTE)
    pruefe("8 die Höhe", feld._hoehe, 2 * 16 + 26 + math.ceil(n / B.SPALTEN) * B.ZEILE)
    -- LINKS neben dem Fenster des Spiels (dort ist in dieser Welt Platz).
    pruefe("8 das Feld hängt nicht links", feld.sanaSeite, "links")

    -- EIN KLICK: der Griff verschwindet, gemerkt wird der Name.
    local e1, e2 = V.griffe[1], V.griffe[2]
    e1.auswahl._skripte.OnMouseDown(e1.auswahl)     -- erst gewählt ...
    Stube.HakenKlick(B.haken[e1.name])              -- ... dann ausgeblendet
    pruefe("8 ausgeblendet und nicht gemerkt", aus[e1.name], true)
    pruefe("8 ausgeblendet: der Griff steht noch", e1.griff:IsShown(), false)
    pruefe("8 ausgeblendet: noch gewählt", V.Gewaehlt(), nil)
    if e2 then pruefe("8 der Nachbar ist mit verschwunden", e2.griff:IsShown(), true) end
    pruefe("8 B.Gezeigt sagt ja", B.Gezeigt(e1.name), false)
    -- Schließen und wieder öffnen: der Haken ist aus, der Griff bleibt weg.
    R:TriggerEvent("EditMode.Exit")
    pruefe("8 nach dem Schließen steht das Feld noch", feld:IsShown(), false)
    R:TriggerEvent("EditMode.Enter")
    pruefe("8 der Haken ist nach dem Wiederöffnen gesetzt",
        B.haken[e1.name]:IsControlChecked(), false)
    pruefe("8 der Griff ist nach dem Wiederöffnen da", e1.griff:IsShown(), false)
    -- /sana frei AUSSERHALB des Bearbeitungsmodus zeigt ihn weiter:
    -- der Haken gilt nur dort.
    R:TriggerEvent("EditMode.Exit")
    V.Umschalten(true)
    pruefe("8 /sana frei zeigt das ausgeblendete Unitframe nicht", e1.griff:IsShown(), true)
    V.Umschalten(false)
    -- Wer VORHER schon verschob: nach dem Schließen ist auch der
    -- ausgeblendete Griff wieder da, blau.
    V.Umschalten(true)
    R:TriggerEvent("EditMode.Enter")
    pruefe("8 vorher an: im Modus steht der ausgeblendete Griff", e1.griff:IsShown(), false)
    R:TriggerEvent("EditMode.Exit")
    pruefe("8 vorher an: nach dem Schließen fehlt der ausgeblendete Griff",
        e1.griff:IsShown(), true)
    V.Umschalten(false)
    -- Wieder einblenden: der Schlüssel ist WEG, nicht false.
    R:TriggerEvent("EditMode.Enter")
    Stube.HakenKlick(B.haken[e1.name])
    pruefe("8 eingeblendet und noch gemerkt", aus[e1.name], nil)
    pruefe("8 eingeblendet: der Griff fehlt", e1.griff:IsShown(), true)
    pruefe("8 eingeblendet: kein Rahmen des Spiels", e1.auswahl:IsShown(), true)
    R:TriggerEvent("EditMode.Exit")
end

-- 8b. Kein Platz links: rechts daneben.
if not KARG then
    local S8, u8 = Welt({managerLinks = 100})
    u8.EventRegistry:TriggerEvent("EditMode.Enter")
    local f8 = S8.oberflaeche.bearbeitungsmodus.Feld()
    pruefe("8b ohne Platz links hängt das Feld nicht rechts", f8 and f8.sanaSeite, "rechts")
end

-- 8c. Ohne die Vorlagen: kein Feld, kein Fehler.
do
    local S8, u8 = Welt({ohneAuswahl = true})
    local vorher = #(Stube.gemeldet or {})
    u8.EventRegistry:TriggerEvent("EditMode.Enter")
    pruefe("8c ohne Vorlagen gibt es ein Feld", S8.oberflaeche.bearbeitungsmodus.Feld(), nil)
    pruefe("8c ohne Vorlagen wirft das Öffnen", #(Stube.gemeldet or {}) - vorher, 0)
end

-------------------------------------------------
-- 9. Der Dialog (0.168.15)
-------------------------------------------------
if not KARG then
    local B = S.oberflaeche.bearbeitungsmodus
    local Sk = S.kern.skala
    local M = u.EditModeManagerFrame
    R:TriggerEvent("EditMode.Enter")
    local e1, e2 = V.griffe[1], V.griffe[2]
    pruefe("9 ohne Auswahl gibt es schon einen offenen Dialog",
        B.Dialog() and B.Dialog():IsShown() or false, false)

    e1.auswahl._skripte.OnMouseDown(e1.auswahl)
    local d = B.Dialog()
    wahr("9 kein Dialog nach dem Anklicken", type(d) == "table")
    wahr("9 der Dialog ist nicht zu sehen", d and d:IsShown())
    pruefe("9 der Dialog zeigt nicht das gewählte Unitframe", B.DialogFuer(), e1)
    pruefe("9 der Titel ist nicht der Name des Unitframes",
        d.sanaTitel:GetText(), e1.griff.sanaText:GetText())
    wahr("9 kein Regler für die Skalierung", type(d.sanaRegler) == "table")
    -- Der Regler steht auf der eigenen Skalierung, in den Grenzen von
    -- Kern/Skala, und das Öffnen hat NICHTS gestellt.
    pruefe("9 der Regler steht nicht auf der eigenen Skalierung",
        d.sanaRegler:GetValue(), Sk.Eigen(e1.name))
    pruefe("9 der Regler beginnt nicht bei Sk.MIN", d.sanaRegler._min, Sk.MIN)
    pruefe("9 der Regler endet nicht bei Sk.MAX", d.sanaRegler._max, Sk.MAX)
    -- 150 SEIT 0.168.16 (ein Hundertstel wie auf Sanas Seite): mit 30
    -- sprang das Unitframe in Stufen von 5 %.
    pruefe("9 die Stufenzahl", d.sanaRegler._stufen, 150)
    pruefe("9 das Öffnen hat die Skalierung gestellt", Sk.Eigen(e1.name), 1)

    -- STELLEN: wirkt auf DIESES Unitframe und auf kein anderes.
    d.sanaRegler:SetValue(1.25)
    pruefe("9 der Regler stellt die eigene Skalierung nicht", Sk.Eigen(e1.name), 1.25)
    if e2 then pruefe("9 der Regler stellt auch den Nachbarn", Sk.Eigen(e2.name), 1) end

    -- EIN ANDERES ANKLICKEN: der Dialog folgt, der Regler springt um --
    -- und stellt dabei nichts (Init feuert den Rückruf).
    if e2 then
        e2.auswahl._skripte.OnMouseDown(e2.auswahl)
        pruefe("9 der Dialog folgt der Auswahl nicht", B.DialogFuer(), e2)
        pruefe("9 der Regler zeigt noch den alten Wert", d.sanaRegler:GetValue(), 1)
        pruefe("9 der Wechsel hat den Neuen gestellt", Sk.Eigen(e2.name), 1)
        pruefe("9 der Wechsel hat den Alten zurückgestellt", Sk.Eigen(e1.name), 1.25)
        e1.auswahl._skripte.OnMouseDown(e1.auswahl)
        pruefe("9 zurück: der Regler zeigt nicht 1,25", d.sanaRegler:GetValue(), 1.25)
    end

    -- EIN WERT NEBEN DEM RASTER BLEIBT. Das bloße Anklicken darf einen
    -- Wert, den der Regler nicht trifft, nicht auf sein Raster ziehen.
    -- (Seit 0.168.16 rastet er in Hundertsteln wie Sanas Seite; der
    -- Fall bleibt, mit einem Wert dazwischen aus einer alten Datenbank.)
    if e2 then
        local je = S.kern.speicher.Teil("skala")["je"] or {}
        S.kern.speicher.Teil("skala")["je"] = je
        je[e2.name] = 1.234
        local vorher = Sk.Eigen(e2.name)
        e2.auswahl._skripte.OnMouseDown(e2.auswahl)
        pruefe("9 das Anklicken hat die Skalierung gestellt",
            je[e2.name], 1.234)
        pruefe("9 das Anklicken hat die wirksame Skalierung geändert",
            Sk.Eigen(e2.name), vorher)
        Sk.EigenStellen(e2.name, 1)
        e1.auswahl._skripte.OnMouseDown(e1.auswahl)
    end

    -- DIE TEILE ERST, WENN DER REGLER STEHT (0.168.16). Gemeldet:
    -- "der Regler und die Animation sind ziemlich ruckelig". Jeder
    -- Schritt frischte jeden Knopf jedes Unitframes auf.
    do
        local K = S.rahmen.knopf
        local groesse = 0
        K.ModulAnmelden("modusprobe", nil, function(knopf, charakter, was)
            if was == "groesse" then groesse = groesse + 1 end
        end)
        for i = 1, 20 do d.sanaRegler:SetValue(1 + i / 100) end
        pruefe("9 beim Ziehen wurden die Teile der Knöpfe aufgefrischt", groesse, 0)
        pruefe("9 beim Ziehen wurde die Skalierung nicht gestellt", Sk.Eigen(e1.name), 1.2)
        wahr("9 nach dem Ziehen ist kein Nachziehen vorgemerkt", B.TeileOffen())
        -- Noch in Bewegung: die Frist beginnt neu.
        d._skripte.OnUpdate(d, 0.2)
        pruefe("9 nach 0,2 s wurde schon nachgezogen", groesse, 0)
        d.sanaRegler:SetValue(1.22)
        d._skripte.OnUpdate(d, 0.2)
        pruefe("9 die Frist begann nach der Bewegung nicht neu", groesse, 0)
        d._skripte.OnUpdate(d, 0.1)
        wahr("9 der Regler steht und nichts wurde nachgezogen", groesse > 0)
        pruefe("9 nachgezogen und noch vorgemerkt", B.TeileOffen(), false)
        pruefe("9 der Wecker läuft weiter", d._skripte.OnUpdate, nil)
        -- Wechselt die Auswahl mitten im Ziehen: sofort.
        groesse = 0
        d.sanaRegler:SetValue(1.25)
        pruefe("9 der Schritt allein zog nach", groesse, 0)
        if e2 then
            e2.auswahl._skripte.OnMouseDown(e2.auswahl)
            wahr("9 beim Wechsel der Auswahl blieb das Nachziehen offen", groesse > 0)
            e1.auswahl._skripte.OnMouseDown(e1.auswahl)
        end
        -- Sanas eigene Seite ruft ohne den dritten Wert: wie bisher sofort.
        groesse = 0
        Sk.EigenStellen(e1.name, 1.25)
        wahr("9 ohne ohneTeile zieht Sk.EigenStellen nicht mehr nach", groesse > 0)
    end

    -- IN DIE BILDMITTE: nur dieses, und die gemerkte Lage ist weg.
    wahr("9 kein Knopf In die Bildmitte", type(d.sanaMitte) == "table")
    e1.speicher["position"] = {"TOPLEFT", "TOPLEFT", 40, -40}
    local nachbar = e2 and e2.speicher
    if nachbar then nachbar["position"] = {"TOPLEFT", "TOPLEFT", 7, -7} end
    d.sanaMitte._skripte.OnClick(d.sanaMitte)
    pruefe("9 die Lage ist noch gemerkt", e1.speicher["position"], nil)
    local punkt = e1.ziel:GetPoint(1)
    pruefe("9 das Unitframe hängt nicht in der Mitte", punkt, "CENTER")
    if nachbar then wahr("9 die Lage des Nachbarn ist weg", nachbar["position"] ~= nil) end
    if nachbar then nachbar["position"] = nil end

    -- EIN ELEMENT DES SPIELS GEWAEHLT: der Dialog schließt.
    M:SelectSystem({})
    pruefe("9 nach SelectSystem steht der Dialog noch", d:IsShown(), false)
    pruefe("9 nach SelectSystem zeigt er noch jemanden", B.DialogFuer(), nil)
    -- Das Kreuz löst die Auswahl.
    e1.auswahl._skripte.OnMouseDown(e1.auswahl)
    pruefe("9 wieder angeklickt und kein Dialog", d:IsShown(), true)
    -- AUSBLENDEN des gewählten: der Dialog geht mit.
    Stube.HakenKlick(B.haken[e1.name])
    pruefe("9 ausgeblendet und der Dialog steht noch", d:IsShown(), false)
    Stube.HakenKlick(B.haken[e1.name])
    -- SCHLIESSEN des Bearbeitungsmodus: der Dialog geht mit.
    e1.auswahl._skripte.OnMouseDown(e1.auswahl)
    R:TriggerEvent("EditMode.Exit")
    pruefe("9 nach dem Schließen steht der Dialog noch", d:IsShown(), false)

    Sk.EigenStellen(e1.name, 1)
end

print("---- bearbeitungsmodus_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
