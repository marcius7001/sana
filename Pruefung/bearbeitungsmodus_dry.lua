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
 10. Der Sperrzustand (0.168.19): das Fenster des Spiels zu, der Modus
     nicht beendet -- Sanas Rahmen, Feld und Dialog gehen mit und
     kommen mit ihm wieder.
 11. Die Auswahl bleibt nicht hängen: der gewählte bleibt gelb, "aus"
     löst sie, und wer von Hand schaltet, hat entschieden.
 12. Im Kampf wird nichts gewählt und nichts in die Mitte gestellt.
 13. Ein Griff, der bei offenem Modus dazukommt, hat Rahmen und Haken;
     einer, der geht, verliert seinen Haken.
 14. Der Platz: zweispaltig links, sonst rechts, sonst einspaltig;
     die Skala des Fensters; der Dialog so breit wie das Feld.
 15. Ein Profilwechsel bei offenem Modus stellt Feld und Dialog neu.
 16. Im Kampf sind die Griffe weg und nehmen keinen Klick (0.168.20);
     nach dem Kampf stehen sie wieder, wie der Nutzer sie gestellt hat.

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

-- managerLinks = 600: der Nutzer hat das Fenster des Spiels nach
-- rechts gezogen, links passt das Feld zweispaltig. (Mittig, bei 16:9
-- und Skala 1, passt es das nicht -- Abschnitt 14.)
local S, u, welt = Welt({managerLinks = 600})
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
    -- Der Kampf endet auch (seit 0.168.20 merkt Kern/Verschieben ihn).
    for _, f in ipairs(welt.rahmen or {}) do
        if f._ereignisse and f._ereignisse["PLAYER_REGEN_ENABLED"] and f._skripte.OnEvent then
            pcall(f._skripte.OnEvent, f, "PLAYER_REGEN_ENABLED")
        end
    end
    S.kern.kampf.Nachholen()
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
    pruefe("8b rechts ist Platz für zwei Spalten", f8 and f8.sanaSpalten, 2)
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

-------------------------------------------------
-- 10. Der Sperrzustand (0.168.19, Revision 2, M2)
--
-- Blizzard_EditMode/Shared/EditModeManager.lua:130-161: aus dem
-- Bearbeitungsmodus die Schnelltasten oder die Einstellungen geöffnet
-- -- das Fenster des Spiels geht zu, "EditMode.Exit" kommt NICHT.
-------------------------------------------------
if not KARG then
    local S0, u0, w0 = Welt({managerLinks = 600})
    local V0, B0, M0 = S0.kern.verschieben, S0.oberflaeche.bearbeitungsmodus, u0.EditModeManagerFrame
    local function Zu_sehen()
        local n = 0
        for _, e in ipairs(V0.griffe) do if e.griff:IsShown() then n = n + 1 end end
        return n
    end
    local e1 = V0.griffe[1]
    M0:Show()
    pruefe("10 das Öffnen des Fensters meldet den Modus nicht", V0.ImModus(), true)
    pruefe("10 nach dem Öffnen fehlen Griffe", Zu_sehen(), #V0.griffe)
    e1.auswahl._skripte.OnMouseDown(e1.auswahl)
    local feld, d = B0.Feld(), B0.Dialog()
    wahr("10 kein Dialog", d and d:IsShown())
    e1.griff.sanaZugAn()
    wahr("10 der Zug begann nicht", e1.griff.sanaZieht)

    M0:CheckHideAndLockEditMode()
    pruefe("10 die Attrappe hat den Modus beendet", M0.editModeActive, true)
    pruefe("10 gesperrt: Sana ruht nicht", V0.Ruht(), true)
    pruefe("10 gesperrt: V.ImModus sagt noch ja", V0.ImModus(), false)
    pruefe("10 gesperrt: es stehen noch Griffe über dem anderen Fenster", Zu_sehen(), 0)
    pruefe("10 gesperrt: das Verschieben ist noch an", V0.offen, false)
    pruefe("10 gesperrt: das Feld steht noch", feld:IsShown(), false)
    pruefe("10 gesperrt: der Dialog steht noch", d:IsShown(), false)
    pruefe("10 gesperrt: noch etwas gewählt", V0.Gewaehlt(), nil)
    pruefe("10 gesperrt: der Zug läuft weiter", e1.griff.sanaZieht, nil)

    pruefe("10 die Attrappe öffnet nicht wieder", M0:ShowIfActive(), true)
    pruefe("10 zurück: Sana ruht noch", V0.Ruht(), false)
    pruefe("10 zurück: Griffe fehlen", Zu_sehen(), #V0.griffe)
    pruefe("10 zurück: das Feld fehlt", feld:IsShown(), true)
    pruefe("10 zurück: kein Rahmen des Spiels", e1.auswahl:IsShown() and e1.auswahl._bild, "highlight")
    pruefe("10 zurück: die blaue Fläche steht", e1.griff.sanaFlaeche:IsShown(), false)
    M0:Hide()
    pruefe("10 geschlossen: der Modus ist noch an", V0.ImModus(), false)
    pruefe("10 geschlossen: Griffe stehen noch", Zu_sehen(), 0)
    pruefe("10 geschlossen: das Verschieben ist noch an", V0.offen, false)

    -- WER VORHER SCHON VERSCHOB, behält im Sperrzustand seine blauen
    -- Flächen, und nach dem Schließen auch.
    V0.Umschalten(true)
    M0:Show()
    M0:CheckHideAndLockEditMode()
    pruefe("10 vorher an, gesperrt: Griffe fehlen", Zu_sehen(), #V0.griffe)
    pruefe("10 vorher an, gesperrt: keine blaue Fläche", e1.griff.sanaFlaeche:IsShown(), true)
    pruefe("10 vorher an, gesperrt: der Rahmen des Spiels steht", e1.auswahl:IsShown(), false)
    pruefe("10 vorher an, gesperrt: das Feld steht", feld:IsShown(), false)
    M0:ShowIfActive()
    pruefe("10 vorher an, zurück: kein Rahmen des Spiels", e1.auswahl:IsShown(), true)
    M0:Hide()
    pruefe("10 vorher an: nach dem Schließen ist das Verschieben aus", V0.offen, true)
    V0.Umschalten(false)

    -- Im Sperrzustand von Hand eingeschaltet: das gilt, auch nach dem Ende.
    M0:Show()
    M0:CheckHideAndLockEditMode()
    V0.Umschalten(true)
    pruefe("10 gesperrt, von Hand an: Rahmen des Spiels statt der blauen Fläche",
        e1.griff.sanaFlaeche:IsShown(), true)
    M0:ShowIfActive()
    M0:Hide()
    pruefe("10 gesperrt von Hand an: das Schließen schaltet aus", V0.offen, true)
    V0.Umschalten(false)

    -- Wer beim SCHLIESSEN noch einen Griff hält: der Zug endet.
    M0:Show()
    e1.griff.sanaZugAn()
    M0:Hide()
    pruefe("10 der Zug überlebt das Schließen", e1.griff.sanaZieht, nil)
    pruefe("10 V.Zieht sagt noch ja", V0.Zieht(), false)
    -- "EditMode.Exit" OHNE Enter fasst nichts an: ein Zug von /sana frei bleibt.
    V0.Umschalten(true)
    e1.griff.sanaZugAn()
    u0.EventRegistry:TriggerEvent("EditMode.Exit")
    pruefe("10 Exit ohne Enter beendet einen fremden Zug", e1.griff.sanaZieht, true)
    e1.griff.sanaZugAus()
    V0.Umschalten(false)
end

-------------------------------------------------
-- 11. Die Auswahl bleibt nicht hängen (0.168.19, Revision 2, M4)
-------------------------------------------------
if not KARG then
    local S1, u1 = Welt({managerLinks = 600})
    local V1, B1, M1 = S1.kern.verschieben, S1.oberflaeche.bearbeitungsmodus, u1.EditModeManagerFrame
    local e1, e2 = V1.griffe[1], V1.griffe[2]
    M1:Show()
    e1.auswahl._skripte.OnMouseDown(e1.auswahl)
    pruefe("11 angeklickt und nicht gelb", e1.auswahl._bild, "selected")
    -- a) Ein Haken im Feld stellt alle Rahmen neu: der gewählte bleibt gelb.
    Stube.HakenKlick(B1.haken[e2.name])
    pruefe("11a nach einem Haken ist der gewählte blau -- gewählt ist er weiter, "
        .. "ein Klick täte nichts", e1.auswahl._bild, "selected")
    pruefe("11a nach einem Haken ist nichts mehr gewählt", V1.Gewaehlt(), e1)
    Stube.HakenKlick(B1.haken[e2.name])
    pruefe("11a der Nachbar ist nach dem Wiedereinblenden nicht blau", e2.auswahl._bild, "highlight")
    -- b) Noch einmal auf den gewählten: nichts geschieht.
    local geloest, rufe = M1._geloest, 0
    local alt = V1.beiAuswahl
    V1.beiAuswahl = function(e) rufe = rufe + 1 return alt(e) end
    e1.auswahl._skripte.OnMouseDown(e1.auswahl)
    pruefe("11b der zweite Klick hat die Auswahl des Spiels noch einmal gelöst", M1._geloest, geloest)
    pruefe("11b der zweite Klick hat den Dialog neu gestellt", rufe, 0)
    -- c) Das Kreuz des Dialogs löst die Auswahl.
    local d = B1.Dialog()
    wahr("11c kein Kreuz am Dialog", type(d.sanaZu) == "table")
    d.sanaZu._skripte.OnClick(d.sanaZu)
    pruefe("11c das Kreuz löst die Auswahl nicht", V1.Gewaehlt(), nil)
    pruefe("11c das Kreuz schließt den Dialog nicht", d:IsShown(), false)
    pruefe("11c nach dem Kreuz ist der Rahmen nicht blau", e1.auswahl._bild, "highlight")
    -- d) Ist nichts gewählt, meldet ein Lösen auch nichts.
    rufe = 0
    M1:SelectSystem({})
    M1:SelectSystem({})
    pruefe("11d ohne Auswahl wurde ein Wechsel gemeldet", rufe, 0)
    V1.beiAuswahl = alt
    -- e) Von Hand aus: nichts mehr gewählt, der Dialog zu.
    e1.auswahl._skripte.OnMouseDown(e1.auswahl)
    V1.Umschalten(false)
    pruefe("11e von Hand aus und noch gewählt", V1.Gewaehlt(), nil)
    pruefe("11e von Hand aus und der Dialog steht", d:IsShown(), false)
    -- f) Von Hand wieder an: das hat der Nutzer entschieden -- das
    -- Schließen schaltet es nicht aus.
    V1.Umschalten(true)
    pruefe("11f von Hand an im Modus: kein Rahmen des Spiels", e1.auswahl:IsShown(), true)
    e1.auswahl._skripte.OnMouseDown(e1.auswahl)
    pruefe("11f nach aus/an lässt sich nicht mehr wählen", V1.Gewaehlt(), e1)
    M1:Hide()
    pruefe("11f das Schließen schaltet aus, was der Nutzer einschaltete", V1.offen, true)
    pruefe("11f nach dem Schließen keine blaue Fläche", e1.griff.sanaFlaeche:IsShown(), true)
    V1.Umschalten(false)
end

-------------------------------------------------
-- 12. Im Kampf (0.168.19, Revision 2, M3 und Prüfer 3, Probe 8)
--
-- Das Spiel schließt den Bearbeitungsmodus bei Kampfbeginn NICHT.
-- ClearSelectedSystem läuft dort aus Addon-Code ungeschirmt
-- (EditModeManager.lua:766-772); die Attrappe schreibt es in
-- Stube.verboten.
-------------------------------------------------
if not KARG then
    local S2, u2, w2 = Welt({managerLinks = 600})
    local V2, B2, M2 = S2.kern.verschieben, S2.oberflaeche.bearbeitungsmodus, u2.EditModeManagerFrame
    local e1, e2 = V2.griffe[1], V2.griffe[2]
    M2:Show()
    e1.auswahl._skripte.OnMouseDown(e1.auswahl)        -- vor dem Kampf gewählt
    local d = B2.Dialog()
    e1.speicher["position"] = {"TOPLEFT", "TOPLEFT", 40, -40}
    e1.ziel:ClearAllPoints()
    e1.ziel:SetPoint("TOPLEFT", u2.UIParent, "TOPLEFT", 40, -40)

    w2.kampf = true
    local vorher, geloest = #(Stube.verboten or {}), M2._geloest
    if e2 then
        e2.auswahl._skripte.OnMouseDown(e2.auswahl)
        pruefe("12 im Kampf wurde gewählt", V2.Gewaehlt(), e1)
        pruefe("12 im Kampf wurde die Auswahl des Spiels gelöst", M2._geloest, geloest)
    end
    -- "In die Bildmitte" im Kampf: vorgemerkt, nichts angefasst.
    d.sanaMitte._skripte.OnClick(d.sanaMitte)
    wahr("12 im Kampf ist die gemerkte Lage schon weg", e1.speicher["position"] ~= nil)
    pruefe("12 im Kampf wurde der Halter umgehängt", (e1.ziel:GetPoint(1)), "TOPLEFT")
    for i = vorher + 1, #(Stube.verboten or {}) do
        melde("12 gesperrte Handlung im Kampf: " .. tostring(Stube.verboten[i]))
    end
    w2.kampf = false
    S2.kern.kampf.Nachholen()
    pruefe("12 nach dem Kampf ist die Lage noch gemerkt", e1.speicher["position"], nil)
    pruefe("12 nach dem Kampf hängt der Halter nicht in der Mitte", (e1.ziel:GetPoint(1)), "CENTER")
    -- Und außerhalb des Kampfes wird die Auswahl des Spiels gelöst.
    if e2 then
        e2.auswahl._skripte.OnMouseDown(e2.auswahl)
        pruefe("12 außerhalb des Kampfes wird nicht gewählt", V2.Gewaehlt(), e2)
        pruefe("12 außerhalb des Kampfes wird die Auswahl des Spiels nicht gelöst",
            M2._geloest, geloest + 1)
    end
    M2:Hide()
end

-------------------------------------------------
-- 13. Griffe kommen und gehen bei offenem Modus (0.168.19, G1)
-------------------------------------------------
if not KARG then
    local S3, u3 = Welt({managerLinks = 600})
    local V3, B3, M3 = S3.kern.verschieben, S3.oberflaeche.bearbeitungsmodus, u3.EditModeManagerFrame
    M3:Show()
    local feld = B3.Feld()
    local n = #V3.griffe
    pruefe("13 die Höhe vorher", feld._hoehe, 2 * 16 + 26 + math.ceil(n / 2) * B3.ZEILE)
    local ziel = u3.CreateFrame("Frame", "SanaProbeHalter", u3.UIParent)
    local ablage = {}
    V3.Griff(ziel, "Probe", ablage, "probe")
    local neu = V3.griffe[#V3.griffe]
    pruefe("13 der neue Griff ist nicht angemeldet", neu and neu.name, "probe")
    wahr("13 der neue Griff hat keinen Rahmen des Spiels",
        type(neu.auswahl) == "table" and neu.auswahl:IsShown())
    pruefe("13 der neue Rahmen ist nicht blau", neu.auswahl and neu.auswahl._bild, "highlight")
    pruefe("13 der neue Griff zeigt die blaue Fläche", neu.griff.sanaFlaeche:IsShown(), false)
    wahr("13 der neue Griff ist nicht zu sehen", neu.griff:IsShown())
    local cb = B3.haken["probe"]
    wahr("13 der neue Griff hat keinen Haken", type(cb) == "table" and cb:IsShown())
    -- n und n + 1: eine der beiden Zahlen ist ungerade -- die letzte
    -- Zeile ist dann halb voll und zählt trotzdem.
    pruefe("13 die Höhe nachher", feld._hoehe, 2 * 16 + 26 + math.ceil((n + 1) / 2) * B3.ZEILE)
    -- Außerhalb des Modus angemeldet: nichts dergleichen.
    M3:Hide()
    local ziel2 = u3.CreateFrame("Frame", "SanaProbeHalter2", u3.UIParent)
    V3.Griff(ziel2, "Probe2", {}, "probe2")
    local neu2 = V3.griffe[#V3.griffe]
    pruefe("13 außerhalb des Modus bekam ein neuer Griff den Rahmen des Spiels", neu2.auswahl, nil)
    -- EINER GEHT (ein eigenes Fenster gelöscht): sein Haken auch.
    M3:Show()
    wahr("13 kein Haken für den zweiten", B3.haken["probe2"] and B3.haken["probe2"]:IsShown())
    table.remove(V3.griffe)
    B3.Auffrischen()
    pruefe("13 der Haken eines gegangenen Griffs steht noch", B3.haken["probe2"]:IsShown(), false)
    pruefe("13 der Haken des gebliebenen ist weg", B3.haken["probe"]:IsShown(), true)
    M3:Hide()
end

-------------------------------------------------
-- 14. Der Platz (0.168.19, Revision 2, M5)
--
-- Das Fenster des Spiels ist 510 breit und steht mittig; das Feld
-- braucht zweispaltig 482 + 4, einspaltig 257 + 4.
-------------------------------------------------
if not KARG then
    local function Fall(zusatz)
        local Sx, ux = Welt(zusatz)
        local Bx = Sx.oberflaeche.bearbeitungsmodus
        ux.EditModeManagerFrame:Show()
        return Bx.Feld(), Sx, ux, Bx
    end
    -- a) 16:9, Skala 1, mittig: je Seite 427 -- einspaltig, links.
    do
        local f, Sx, ux, Bx = Fall()
        local n = #Sx.kern.verschieben.griffe
        pruefe("14a mittig bei 16:9: nicht einspaltig", f.sanaSpalten, 1)
        pruefe("14a die Seite", f.sanaSeite, "links")
        pruefe("14a die Breite", f._breite, 2 * 16 + Bx.SPALTE)
        pruefe("14a die Höhe", f._hoehe, 2 * 16 + 26 + n * Bx.ZEILE)
        pruefe("14a das Feld ist nicht ans Bild geklemmt", f:IsClampedToScreen(), true)
        -- Der zweite Haken steht UNTER dem ersten, nicht daneben.
        local e1, e2 = Sx.kern.verschieben.griffe[1], Sx.kern.verschieben.griffe[2]
        if e2 then
            local p1, p2 = Bx.haken[e1.name]._punkte[1], Bx.haken[e2.name]._punkte[1]
            pruefe("14a der zweite Haken steht nicht in derselben Spalte", p2[4], p1[4])
            pruefe("14a der zweite Haken steht nicht eine Zeile tiefer", p2[5], p1[5] - Bx.ZEILE)
        end
        -- Der Dialog ist so breit wie das Feld; seine Teile passen hinein.
        e1.auswahl._skripte.OnMouseDown(e1.auswahl)
        local d = Bx.Dialog()
        pruefe("14a der Dialog ist nicht so breit wie das Feld", d._breite, f._breite)
        wahr("14a der Regler ragt aus dem Dialog",
            d.sanaRegler and 16 + d.sanaRegler._breite + 50 <= d._breite)
        pruefe("14a der Knopf ist nicht so breit wie der Dialog innen",
            d.sanaMitte._breite, d._breite - 2 * 16)
        -- Die Beschriftung steht ÜBER dem Regler.
        local pt, pr = d.sanaReglerText._punkte[1], d.sanaRegler._punkte[1]
        wahr("14a die Beschriftung steht nicht über dem Regler", pt[5] > pr[5])
    end
    -- b) Die Grenze: genau 486 links reicht für zwei Spalten, darunter nicht.
    do
        local f, _, _, Bx = Fall({managerLinks = 486})
        pruefe("14b bei genau 486 links: nicht zweispaltig", f.sanaSpalten, 2)
        pruefe("14b bei genau 486 links: nicht links", f.sanaSeite, "links")
        local g = Fall({managerLinks = 485})
        wahr("14b bei 485 links: zweispaltig links",
            not (g.sanaSpalten == 2 and g.sanaSeite == "links"))
    end
    -- c) 4:3: je Seite 257 -- nicht einmal eine Spalte. Einspaltig, geklemmt.
    do
        local f = Fall({schirm = {1024, 768}})
        pruefe("14c 4:3: nicht einspaltig", f.sanaSpalten, 1)
        wahr("14c 4:3: nicht geklemmt", f:IsClampedToScreen())
        local g = Fall({schirm = {1024, 768}, managerLinks = 200})
        pruefe("14c 4:3, links 200: nicht rechts (dort sind 314)", g.sanaSeite, "rechts")
        pruefe("14c 4:3, links 200: nicht einspaltig", g.sanaSpalten, 1)
        -- Links 400, rechts 455: zwei Spalten passen nirgends, eine
        -- passt links -- und links geht vor, auch wenn rechts mehr ist.
        local h = Fall({managerLinks = 400})
        pruefe("14c links 400, rechts 455: nicht einspaltig", h.sanaSpalten, 1)
        pruefe("14c links 400, rechts 455: nicht links", h.sanaSeite, "links")
        -- Links 240, rechts 250: nichts passt -- die Seite mit mehr Platz.
        local k = Fall({schirm = {1000, 768}, managerLinks = 240})
        pruefe("14c nichts passt: nicht die Seite mit mehr Platz", k.sanaSeite, "rechts")
    end
    -- d) Die Skala des Fensters: das Feld und der Dialog tragen sie,
    -- und gemessen wird in SEINEN Einheiten (1365 / 0,8 = 1706).
    do
        local f, Sx, ux, Bx = Fall({managerSkala = 0.8})
        pruefe("14d das Feld trägt die Skala des Fensters nicht", f:GetScale(), 0.8)
        pruefe("14d bei Skala 0,8 ist mittig Platz für zwei Spalten", f.sanaSpalten, 2)
        local e1 = Sx.kern.verschieben.griffe[1]
        e1.auswahl._skripte.OnMouseDown(e1.auswahl)
        pruefe("14d der Dialog trägt die Skala des Feldes nicht", Bx.Dialog():GetScale(), 0.8)
        pruefe("14d zweispaltig: der Dialog ist nicht 482 breit", Bx.Dialog()._breite, 482)
        pruefe("14d zweispaltig: der Regler ist nicht 200 breit", Bx.Dialog().sanaRegler._breite, 200)
    end
end

-------------------------------------------------
-- 15. Profilwechsel bei offenem Modus (0.168.19, Revision 2, G2)
-------------------------------------------------
do
    local f = assert(io.open(WURZEL .. "/Sana.lua", "rb"))
    local t = f:read("*a") f:close()
    wahr("15 der Schritt steht nicht in Sana.lua", t:find('Ruf("bearbeitungsmodus"', 1, true) ~= nil)
end
if not KARG then
    local S5, u5 = Welt({managerLinks = 600})
    local V5, B5, M5 = S5.kern.verschieben, S5.oberflaeche.bearbeitungsmodus, u5.EditModeManagerFrame
    local Sk5, Sp5 = S5.kern.skala, S5.kern.speicher
    local e1, e2 = V5.griffe[1], V5.griffe[2]
    pruefe("15 außerhalb des Modus tut der Schritt etwas", B5.ProfilGewechselt(), false)
    pruefe("15 außerhalb des Modus hat der Schritt das Feld gebaut", B5.Feld(), nil)
    M5:Show()
    if e2 then
        e2.auswahl._skripte.OnMouseDown(e2.auswahl)
        -- "Das neue Profil": e1 ausgeblendet, e2 mit anderer Skalierung.
        Sp5.Teil("bearbeitungsmodus")["aus"][e1.name] = true
        local je = Sp5.Teil("skala")["je"] or {}
        Sp5.Teil("skala")["je"] = je
        je[e2.name] = 1.3
        pruefe("15 der Schritt lief nicht", B5.ProfilGewechselt(), true)
        pruefe("15 der Haken zeigt das alte Profil", B5.haken[e1.name]:IsControlChecked(), false)
        pruefe("15 der ausgeblendete Griff steht noch", e1.griff:IsShown(), false)
        pruefe("15 der Regler zeigt das alte Profil", B5.Dialog().sanaRegler:GetValue(), Sk5.Eigen(e2.name))
        pruefe("15 der gewählte ist nicht mehr gelb", e2.auswahl._bild, "selected")
        -- Ist der GEWAEHLTE im neuen Profil ausgeblendet: Dialog zu.
        Sp5.Teil("bearbeitungsmodus")["aus"][e2.name] = true
        B5.ProfilGewechselt()
        pruefe("15 der gewählte ist ausgeblendet und der Dialog steht", B5.Dialog():IsShown(), false)
        pruefe("15 der gewählte ist ausgeblendet und noch gewählt", V5.Gewaehlt(), nil)
    end
    M5:Hide()
end

-------------------------------------------------
-- 16. Im Kampf sind die Griffe weg (0.168.20, Revision 2, Prüfer 1,
-- Beleg 08). In JEDER Welt: in der kargen sind es die blauen Flächen.
-------------------------------------------------
do
    local S6, u6, w6 = Welt({managerLinks = 600})
    local V6 = S6.kern.verschieben
    local B6 = S6.oberflaeche.bearbeitungsmodus
    local function Ereignis(e)
        for _, f in ipairs(w6.rahmen or {}) do
            if f._ereignisse and f._ereignisse[e] and f._skripte and f._skripte.OnEvent then
                local ok, wie = pcall(f._skripte.OnEvent, f, e)
                if not ok then melde("16 " .. e .. " wirft: " .. tostring(wie)) end
            end
        end
    end
    local function Kampf(an)
        -- Wie im Spiel: PLAYER_REGEN_DISABLED kommt, BEVOR die Sperre greift.
        if an then Ereignis("PLAYER_REGEN_DISABLED") w6.kampf = true
        else w6.kampf = false Ereignis("PLAYER_REGEN_ENABLED") S6.kern.kampf.Nachholen() end
    end
    local function Offen()
        local zu_sehen, maus = 0, 0
        for _, e in ipairs(V6.griffe) do
            if e.griff:IsShown() then
                zu_sehen = zu_sehen + 1
                if e.griff:IsMouseEnabled() then maus = maus + 1 end
            end
        end
        return zu_sehen, maus
    end
    local n = #V6.griffe
    -- a) /sana frei, dann Kampf.
    V6.Umschalten(true)
    pruefe("16a vor dem Kampf fehlen Griffe", (Offen()), n)
    local vorher = #(Stube.verboten or {})
    Kampf(true)
    pruefe("16a im Kampf stehen Griffe über den Unitframes", (Offen()), 0)
    pruefe("16a im Kampf ist das Verschieben ausgeschaltet worden", V6.offen, true)
    pruefe("16a das Verstecken im Kampf ruft etwas Geschütztes", #(Stube.verboten or {}) - vorher, 0)
    -- Im Kampf aus und wieder an: gemerkt, aber nichts zu sehen.
    V6.Umschalten(false)
    V6.Umschalten(true)
    pruefe("16a im Kampf eingeschaltet: Griffe stehen", (Offen()), 0)
    V6.Aussehen("sana")
    pruefe("16a V.Aussehen zeigt im Kampf Griffe", (Offen()), 0)
    Kampf(false)
    local z, m = Offen()
    pruefe("16a nach dem Kampf fehlen Griffe", z, n)
    pruefe("16a nach dem Kampf nehmen die Griffe keine Maus", m, n)
    -- Im Kampf ausgeschaltet: nach dem Kampf bleibt es aus.
    Kampf(true)
    V6.Umschalten(false)
    Kampf(false)
    pruefe("16a im Kampf ausgeschaltet und danach wieder da", (Offen()), 0)

    -- b) Im Bearbeitungsmodus: dasselbe, und der Dialog schließt.
    if not KARG then
        local M6 = u6.EditModeManagerFrame
        local e1 = V6.griffe[1]
        M6:Show()
        e1.auswahl._skripte.OnMouseDown(e1.auswahl)
        local d = B6.Dialog()
        Kampf(true)
        pruefe("16b im Kampf stehen Griffe (Bearbeitungsmodus)", (Offen()), 0)
        pruefe("16b im Kampf ist noch etwas gewählt", V6.Gewaehlt(), nil)
        pruefe("16b im Kampf steht der Dialog", d:IsShown(), false)
        -- Ein Haken im Feld stellt alle Rahmen neu -- auch dann kein Griff.
        Stube.HakenKlick(B6.haken[e1.name])
        Stube.HakenKlick(B6.haken[e1.name])
        pruefe("16b ein Haken im Kampf zeigt Griffe", (Offen()), 0)
        Kampf(false)
        pruefe("16b nach dem Kampf fehlen Griffe (Bearbeitungsmodus)", (Offen()), n)
        pruefe("16b nach dem Kampf kein Rahmen des Spiels", e1.auswahl:IsShown() and e1.auswahl._bild, "highlight")
        pruefe("16b nach dem Kampf steht die blaue Fläche", e1.griff.sanaFlaeche:IsShown(), false)
        -- Im Kampf geschlossen: danach nichts.
        Kampf(true)
        M6:Hide()
        Kampf(false)
        pruefe("16b im Kampf geschlossen und danach Griffe da", (Offen()), 0)
        pruefe("16b im Kampf geschlossen und noch an", V6.offen, false)
    end
    -- Das Ereignis ist da, die Sperre noch nicht: wer in diesem
    -- Augenblick neu stellt, zeigt trotzdem keinen Griff.
    V6.Umschalten(true)
    Ereignis("PLAYER_REGEN_DISABLED")
    V6.Aussehen("sana")
    pruefe("16c zwischen Ereignis und Sperre zeigt V.Aussehen Griffe", (Offen()), 0)
    Kampf(false)
    V6.Umschalten(false)
    -- c) /reload im Kampf: kein Ereignis, InCombatLockdown sagt ja.
    w6.kampf = true
    V6.Umschalten(true)
    pruefe("16c ohne Ereignis im Kampf eingeschaltet: Griffe stehen", (Offen()), 0)
    Kampf(false)
    pruefe("16c danach fehlen Griffe", (Offen()), n)
    V6.Umschalten(false)
end

print("---- bearbeitungsmodus_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
