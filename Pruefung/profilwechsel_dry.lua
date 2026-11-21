--[==[
Trockenlauf 0.147.0: der Profilwechsel OHNE /reload.

Verlangt: "ist es möglich, das Umschalten von Profilen ohne reload zu
ermöglichen?"

DER MASSSTAB IST DAS ANMELDEN. Zwei Welten:

  X  meldet sich mit Profil A an und wechselt zur Laufzeit nach B.
  Y  meldet sich gleich mit B an -- das ist, was ein /reload ergäbe.

Danach muss in X stehen, was in Y steht: die Berichte aller Module, die
Lage und Größe der Halter, je Knopf Rahmenart und Maße.

  1. Der Tausch: SanaDB, inDB, jedes Profil genau einmal.
  2. X gleich Y (Berichte, Halter, Knöpfe).
  3. NICHTS ZEIGT MEHR AUF DAS ALTE PROFIL: dessen Tabellen werden nach
     dem Wechsel vergiftet -- jeder Zugriff wird gezählt --, und dann
     läuft alles einmal: Ereignisse, Auffrischen, Berichte, alle Seiten
     des Fensters, das Ziehen an jedem Griff.
  4. Zurück nach A, und A steht wieder wie am Anfang.
  5. Im Kampf wird aufgeschoben; nach dem Kampf gilt der LETZTE Wunsch.
  6. Jeder Schritt des Neuaufbaus ist gelaufen, keiner fehlt oder wirft.

Umgebungsvariablen: SANA, TOC, KARG, LAUT (druckt die Unterschiede).
]==]
local WURZEL = os.getenv("SANA") or ".."
local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")
local TOC = os.getenv("TOC") or "Sana.toc"
local KARG = os.getenv("KARG") == "1"
local LAUT = os.getenv("LAUT") == "1"
local DATEIEN = Stube.AusToc(WURZEL, TOC)

local fehler = 0
local function melde(t) print("FEHLER: " .. t) fehler = fehler + 1 end
local function pruefe(t, ist, soll)
    if ist ~= soll then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
    end
end
local function wahr(t, ist) if not ist then melde(t) end end

local function Tief(t, gesehen)
    if type(t) ~= "table" then return t end
    gesehen = gesehen or {}
    if gesehen[t] then return gesehen[t] end
    local n = {}
    gesehen[t] = n
    for k, v in pairs(t) do n[k] = Tief(v, gesehen) end
    return n
end

local ICH = "Nolaf - Thrall"

-- JEDES OBJEKT DER WELT MERKEN. Die Attrappe führt Kinder und Regionen
-- nicht lückenlos -- von unten nach oben (über _eltern) findet man
-- dagegen alles.
local objekte = {}
do
    local roh = Stube.Attrappe
    Stube.Attrappe = function(...)
        local o = roh(...)
        objekte[#objekte + 1] = o
        return o
    end
end

-- Eine Welt laden. vorher(u) legt die gespeicherten Variablen hin,
-- BEVOR das Anmelden läuft -- wie der Client.
local function Welt(vorher)
    local w = {
        print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
        name = "Nolaf", reich = "Thrall", klasse = "PRIEST", kraftTyp = 0,
        kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
        verbunden = true, rolle = "HEALER",
        zauberBekannt = {}, zauberImBuch = {},
        vorhanden = {player = true, party1 = true, party2 = true,
            party3 = true, party4 = true, target = true},
    }
    objekte = {}
    w.objekte = objekte
    local S, u = Stube.Laden(WURZEL, DATEIEN, w)
    if vorher then vorher(u) end
    local function Feuern(e, ...)
        -- Über eine Kopie: ein Hörer, der Rahmen baut, verlängert die
        -- Liste, über die gerade gelaufen wird.
        local liste = {}
        for i, f in ipairs(w.rahmen or {}) do liste[i] = f end
        for _, f in ipairs(liste) do
            if f._ereignisse and f._ereignisse[e] and f._skripte
                and f._skripte.OnEvent then
                pcall(f._skripte.OnEvent, f, e, ...)
            end
        end
    end
    Feuern("ADDON_LOADED", "Sana")
    Feuern("PLAYER_LOGIN")
    Feuern("PLAYER_ENTERING_WORLD")
    Feuern("GROUP_ROSTER_UPDATE")
    S.kern.kampf.Nachholen()
    return S, u, w, Feuern
end

-- Profil B: eine Kopie von A, an vielen Stellen anders. DIESELBE
-- Funktion für beide Welten -- sonst vergliche der Lauf zwei
-- verschiedene Profile.
local function BMachen(S, u)
    local P = S.kern.profil
    wahr("B anlegen", (P.Neu("B", "Standard")))
    local b = u._G.SanaProfile.profile["B"]
    wahr("B liegt nicht bereit", type(b) == "table")
    if type(b) ~= "table" then return end
    -- Die Gruppe: Raster und Lage.
    b.gruppe = b.gruppe or {}
    b.gruppe.jeBlock = 2
    b.gruppe.abstandX = 11
    b.gruppe.position = {"TOPLEFT", "TOPLEFT", 123, -77}
    -- Zwei Einzelrahmen woanders. (Ein Rahmen, den B ABSCHALTET, bleibt
    -- nach dem Wechsel als versteckte Hülle stehen und fehlte nach
    -- einem /reload ganz -- das ist Abschnitt 4, nicht dieser Vergleich.)
    b.charaktere = b.charaktere or {}
    b.charaktere.ziel = b.charaktere.ziel or {}
    b.charaktere.ziel.position = {"CENTER", "CENTER", 55, 66}
    b.charaktere.spieler = b.charaktere.spieler or {}
    b.charaktere.spieler.position = {"CENTER", "CENTER", -321, 45}
    -- Die Vorlage der Gruppe: andere Maße, ein Indikator weniger.
    b.vorlagen = b.vorlagen or {}
    local vg = b.vorlagen.gruppe
    if type(vg) == "table" then
        vg.breite = 77
        vg.hoehe = 33
        if type(vg.indikatoren) == "table" and #vg.indikatoren > 1 then
            table.remove(vg.indikatoren, 1)
        end
    end
    -- Ein eigenes Fenster, das A nicht hat.
    b.eigen = b.eigen or {}
    b.eigen.liste = {{kennung = "eigen1", name = "NurInB", an = true,
        wer = "alle", jeBlock = 3, position = {"CENTER", "CENTER", 250, 250}}}
    b.eigen.zaehler = 1
    -- Die Skala.
    b.skala = b.skala or {}
    b.skala.wert = 1.25
    -- UND JEDER ANDERE ABSCHNITT, damit der Vergleich jeden Schritt des
    -- Neuaufbaus sieht: was hier gleich bliebe, prüfte nichts.
    b.boss = b.boss or {}
    b.boss.an = true; b.boss.senkrecht = false; b.boss.abstand = 14
    b.bufftracker = b.bufftracker or {}
    b.bufftracker.an = false; b.bufftracker.x = 77
    b.deckkraft = b.deckkraft or {}
    b.deckkraft.dauer = 0.6
    b.gruppenbegleiter = b.gruppenbegleiter or {}
    b.gruppenbegleiter.an = true; b.gruppenbegleiter.jeBlock = 2
    b.gruppentanks = b.gruppentanks or {}
    b.gruppentanks.an = true; b.gruppentanks.inGruppe = true
    b.gruppenziel = b.gruppenziel or {}
    b.gruppenziel.an = true; b.gruppenziel.seite = "links"
    b.minimap = b.minimap or {}
    b.minimap.winkel = 45
    b.reichweite = b.reichweite or {}
    b.reichweite.alpha = 0.2
    b.gruppe.nachRollen = true
    b.gruppe.rollenFolge = {"HEALER", "TANK", "DAMAGER"}
    -- Die Belegung der Gruppe gehört dem KLICKPROFIL und bleibt; die
    -- Vererbung aber steht im Einstellungsprofil.
    b.rahmen = b.rahmen or {}
    for _, name in ipairs({"gruppe", "spieler"}) do
        b.rahmen[name] = b.rahmen[name] or {}
        b.rahmen[name].aussehen = b.rahmen[name].aussehen or {}
        b.rahmen[name].aussehen.radius = 9
        b.rahmen[name].aggro = b.rahmen[name].aggro or {}
        b.rahmen[name].aggro.abStufe = 3
        b.rahmen[name].aggro.statusFarbe = true
    end
end

-- Was man von einer Welt SEHEN kann.
local function Bild(S, w)
    local z = {}
    local function Bericht(marke, modul, ...)
        if type(modul) ~= "table" or type(modul.Bericht) ~= "function" then return end
        local ok, liste = pcall(modul.Bericht, ...)
        if not ok or type(liste) ~= "table" then
            z[#z + 1] = marke .. ": WIRFT " .. tostring(liste)
            return
        end
        -- OHNE ZEILENNUMMER: die Rahmen melden sich in anderer Folge
        -- an, also stehen sie in anderer Folge im Bericht.
        for _, zeile in ipairs(liste) do
            zeile = tostring(zeile)
            -- Die Einzelheiten EINES Beispielknopfs (Module/Auren):
            -- welcher das ist, hängt an der Reihenfolge des Entstehens.
            -- Und was ZÄHLT, was je gebaut wurde: ein Behälter, den das
            -- neue Profil nicht braucht, bleibt als abgeschaltete Hülle
            -- liegen ("verwaist") -- nach einem /reload gäbe es ihn nicht.
            if marke == "module.auren" then
                zeile = zeile:gsub(", verwaist: %d+", "")
            end
            if not (marke == "module.auren" and (zeile:find("^Behälter ")
                or zeile:find("^%s+nachgezogen") or zeile:find("^Aurenknoepfe gebaut")
                or zeile:find("^letzter Rand") or zeile:find("^letzte Flut"))) then
                z[#z + 1] = marke .. ": " .. zeile
            end
        end
    end
    local namen = {}
    for _, gruppe in ipairs({"kern", "rahmen", "module", "oberflaeche"}) do
        for name in pairs(S[gruppe] or {}) do namen[#namen + 1] = gruppe .. "." .. name end
    end
    table.sort(namen)
    for _, voll in ipairs(namen) do
        local g, n = voll:match("^(%a+)%.(.+)$")
        -- Nicht verglichen: Profil und Klickprofil nennen Namen und
        -- Reihenfolge der Profile; Neuigkeiten und Update hängen am
        -- Konto; der Designer an der Auswahl im Fenster.
        if voll ~= "kern.profil" and voll ~= "kern.neuigkeiten"
            and voll ~= "module.update" and voll ~= "oberflaeche.designer"
            and voll ~= "oberflaeche.modulseiten" then
            Bericht(voll, S[g][n])
        end
    end
    Bericht("klick", S.klick, "gruppe")
    -- Die Halter.
    local griffe = {}
    for _, e in ipairs(S.kern.verschieben.griffe) do
        local ziel = e.ziel
        local p = ziel._punkte and ziel._punkte[1] or {}
        griffe[#griffe + 1] = string.format("halter %s: %s %s %s,%s  %sx%s  gezeigt %s  skala %s",
            tostring(e.name), tostring(p[1]), tostring(p[3]), tostring(p[4]),
            tostring(p[5]), tostring(ziel:GetWidth()), tostring(ziel:GetHeight()),
            tostring(ziel:IsShown()), tostring(ziel.GetScale and ziel:GetScale()))
    end
    table.sort(griffe)
    for _, g in ipairs(griffe) do z[#z + 1] = g end
    -- Die Knöpfe.
    local knoepfe = {}
    for k in pairs(S.rahmen.knopf.alle or {}) do
        local teile = {}
        for name in pairs(k.teile or {}) do teile[#teile + 1] = tostring(name) end
        table.sort(teile)
        -- OHNE NAMEN: die Knöpfe entstehen in anderer Reihenfolge.
        knoepfe[#knoepfe + 1] = string.format("knopf [%s] %sx%s %s einheit %s",
            tostring(k.rahmen), tostring(k:GetWidth()),
            tostring(k:GetHeight()), tostring(k:IsShown()),
            tostring(k.zustand and k.zustand.charakter))
    end
    table.sort(knoepfe)
    for _, k in ipairs(knoepfe) do z[#z + 1] = k end
    -- WAS AN JEDEM KNOPF ZU SEHEN IST: alles Gezeigte darunter, mit
    -- Art, Maßen, Lage, Text und Farbe. Versteckte Hüllen zählen nicht
    -- -- die gäbe es nach einem /reload nicht.
    local function Zahl(n)
        return type(n) == "number" and string.format("%.2f", n) or tostring(n)
    end
    local knopfVon = {}
    for k in pairs(S.rahmen.knopf.alle or {}) do knopfVon[k] = true end
    local laub = {}
    for _, o in ipairs(w.objekte or {}) do
        -- NUR WAS MALT. Ein leerer Rahmen, der stehen blieb (ein
        -- Indikator, den das neue Profil nicht hat; ein abgeschalteter
        -- Aurenbehälter), ist nicht zu sehen.
        -- Auch der Aurenbehälter nicht: stillgelegt wird er ABGESCHALTET
        -- und nicht versteckt (Module/Auren, Stilllegen) -- was er
        -- zeigt, steht im Bericht des Moduls ("Behälter: N").
        if o._art ~= "Frame" and o._art ~= "Button" and o._art ~= "AuraContainer" then
            -- Hinauf bis zum Knopf; ist unterwegs etwas versteckt, ist
            -- auch dies nicht zu sehen.
            local x, sichtbar, knopf, tiefe = o, true, nil, 0
            while type(x) == "table" and tiefe < 12 do
                if x._gezeigt == false then sichtbar = false break end
                if knopfVon[x] then knopf = x break end
                x = x._eltern
                tiefe = tiefe + 1
            end
            if sichtbar and knopf and knopf.zustand and knopf.zustand.charakter then
                local p = o._punkte and o._punkte[1] or {}
                local farbe = ""
                if type(o._farbe) == "table" then
                    farbe = Zahl(o._farbe[1]) .. "/" .. Zahl(o._farbe[2]) .. "/" .. Zahl(o._farbe[3])
                end
                -- Die Maße nur, wo das Objekt an EINEM Punkt hängt: wer
                -- alle Punkte seines Elternteils nimmt, hat in der
                -- Attrappe nur ein Vorgabemaß.
                local mass = p[1] and (Zahl(o._breite) .. "x" .. Zahl(o._hoehe)) or "-"
                laub[#laub + 1] = "sicht [" .. tostring(knopf.rahmen) .. "/"
                    .. tostring(knopf.zustand.charakter) .. "] " .. tostring(o._art)
                    .. " " .. mass .. " " .. tostring(p[1]) .. " " .. Zahl(p[4]) .. ","
                    .. Zahl(p[5]) .. " a" .. Zahl(o._alpha) .. " ["
                    .. tostring(o._text or "") .. "] " .. farbe
            end
        end
    end
    table.sort(laub)
    for _, l in ipairs(laub) do z[#z + 1] = l end
    -- JEDER BENANNTE RAHMEN: Lage, Maße, ob gezeigt. Das trifft, was
    -- kein Knopf ist -- Bufftracker, Minimapknopf, die Halter. Die
    -- Knöpfe selbst tragen eine laufende Nummer und stehen oben.
    local benannt = {}
    for _, f in ipairs(w.rahmen or {}) do
        local n = f._name
        -- Ohne das Begrüßungsfenster: das hängt am KONTO (erster Start),
        -- und die Welt, die neu lädt, ist kein erster Start mehr.
        if type(n) == "string" and n:find("^Sana") and not n:find("%d+$")
            and n ~= "SanaWillkommen" then
            local p = f._punkte and f._punkte[1] or {}
            benannt[#benannt + 1] = "rahmen " .. n .. ": " .. tostring(p[1]) .. " "
                .. Zahl(p[4]) .. "," .. Zahl(p[5]) .. " " .. Zahl(f._breite) .. "x"
                .. Zahl(f._hoehe) .. " gezeigt " .. tostring(f._gezeigt ~= false)
                .. " a" .. Zahl(f._alpha)
        end
    end
    table.sort(benannt)
    for _, l in ipairs(benannt) do z[#z + 1] = l end
    -- DIE ATTRIBUTE JEDES BELEGTEN KNOPFS: die Klickbelegung und die
    -- Einheit, wie der sichere Code sie liest.
    local attribute = {}
    for k in pairs(S.rahmen.knopf.alle or {}) do
        if k.zustand and k.zustand.charakter then
            local teile = {}
            for name, wert in pairs(k._attribute or {}) do
                if type(wert) ~= "table" and type(wert) ~= "function" then
                    teile[#teile + 1] = tostring(name) .. "=" .. tostring(wert)
                end
            end
            table.sort(teile)
            attribute[#attribute + 1] = "attribute [" .. tostring(k.rahmen) .. "/"
                .. tostring(k.zustand.charakter) .. "] " .. table.concat(teile, " ")
        end
    end
    table.sort(attribute)
    for _, l in ipairs(attribute) do z[#z + 1] = l end
    return z
end

-------------------------------------------------
-- Welt X: mit A anmelden, zur Laufzeit nach B
-------------------------------------------------
local SX, uX, wX, FeuernX = Welt()
local PX = SX.kern.profil
BMachen(SX, uX)
-- Was ein /reload vorfände: der Stand VOR dem Wechsel.
local dbVorher = Tief(uX._G.SanaDB)
local profileVorher = Tief(uX._G.SanaProfile)
local bildA = Bild(SX, wX)
local altA = uX._G.SanaDB

local ok, wie = PX.Wechseln("B")
pruefe("1 Wechseln", ok, true)
pruefe("1 wirkt sofort", wie, "sofort")
pruefe("1 aktiv", PX.Aktiv(), "B")
wahr("1 SanaDB ist noch die alte Tabelle", uX._G.SanaDB ~= altA)
pruefe("1 B steht doppelt", uX._G.SanaProfile.profile["B"], nil)
pruefe("1 A ist weggelegt", uX._G.SanaProfile.profile["Standard"], altA)
pruefe("1 Speicher zeigt auf SanaDB", SX.kern.speicher.db, uX._G.SanaDB)
pruefe("1 der Charakter will B", uX._G.SanaProfile.charaktere[ICH], "B")
pruefe("1 die Gruppe liest B", SX.kern.speicher.Teil("gruppe").jeBlock, 2)

-- 6. Die Schritte
wahr("6 kein Schritt gelaufen", #SX.ProfilSchritte > 20)
for _, s in ipairs(SX.ProfilSchritte) do
    wahr("6 Schritt " .. s, not s:find(" fehlt", 1, true) and not s:find("FEHLER", 1, true))
end

local bildX = Bild(SX, wX)

-------------------------------------------------
-- Welt Y: gleich mit B anmelden
-------------------------------------------------
local SY, uY, wY = Welt(function(u)
    u._G.SanaDB = Tief(dbVorher)
    local p = Tief(profileVorher)
    p.charaktere[ICH] = "B"
    u._G.SanaProfile = p
end)
pruefe("2 Y ist mit B angemeldet", SY.kern.profil.Aktiv(), "B")
local bildY = Bild(SY, wY)

-- 2. X gleich Y
do
    local inY = {}
    for _, z in ipairs(bildY) do inY[z] = (inY[z] or 0) + 1 end
    local nurX, nurY = {}, {}
    for _, z in ipairs(bildX) do
        if (inY[z] or 0) > 0 then inY[z] = inY[z] - 1 else nurX[#nurX + 1] = z end
    end
    for z, n in pairs(inY) do for _ = 1, n do nurY[#nurY + 1] = z end end
    table.sort(nurY)
    if LAUT then
        for _, z in ipairs(nurX) do print("  nur nach Wechsel: " .. z) end
        for _, z in ipairs(nurY) do print("  nur nach Reload:  " .. z) end
    end
    -- Der Vergleich ist nur etwas wert, wenn er etwas SIEHT.
    local sicht, berichte = 0, 0
    for _, z in ipairs(bildX) do
        if z:find("^sicht ") then sicht = sicht + 1
        elseif not z:find("^knopf ") and not z:find("^halter ") then berichte = berichte + 1 end
    end
    if LAUT then print("  verglichen: " .. #bildX .. " Zeilen, davon sichtbar " .. sicht
        .. ", Berichte " .. berichte) end
    wahr("2 kaum Sichtbares verglichen: " .. sicht, sicht > 30)
    wahr("2 kaum Berichtszeilen verglichen: " .. berichte, berichte > 200)
    pruefe("2 Zeilen, die nur der Wechsel hat", #nurX, 0)
    pruefe("2 Zeilen, die nur das Neuladen hat", #nurY, 0)
    if not LAUT and (#nurX > 0 or #nurY > 0) then
        print("  (LAUT=1 druckt die Unterschiede; erste: "
            .. tostring(nurX[1] or nurY[1]):sub(1, 150) .. ")")
    end
    -- Und der Wechsel hat überhaupt etwas geändert.
    local gleich = 0
    local inA = {}
    for _, z in ipairs(bildA) do inA[z] = true end
    for _, z in ipairs(bildX) do if inA[z] then gleich = gleich + 1 end end
    wahr("2 nach dem Wechsel sieht alles aus wie vorher", gleich < #bildX)
end

-------------------------------------------------
-- 3. Gift auf dem alten Profil
-------------------------------------------------
do
    local zugriffe = {}
    local function Vergiften(t, pfad, gesehen)
        if type(t) ~= "table" or gesehen[t] then return end
        gesehen[t] = true
        local schatten = {}
        for k, v in pairs(t) do schatten[k] = v end
        for k, v in pairs(schatten) do
            Vergiften(v, pfad .. "." .. tostring(k), gesehen)
            t[k] = nil
        end
        setmetatable(t, {
            __index = function(_, k)
                -- E.Bibliothek LIEST die anderen Profile mit Absicht
                -- (eigene Fenster aus einem anderen Profil holen).
                for stufe = 2, 12 do
                    local info = debug.getinfo(stufe, "f")
                    if not info then break end
                    if info.func == SX.rahmen.eigen.Bibliothek then return schatten[k] end
                end
                local wo = (debug.traceback("", 2):gsub("^[^\n]*\n[^\n]*\n", "")):match("^%s*([^\n]+)") or "?"
                zugriffe[#zugriffe + 1] = "liest " .. pfad .. "." .. tostring(k) .. "  <- " .. wo
                return schatten[k]
            end,
            __newindex = function(_, k, v)
                local wo = (debug.traceback("", 2):gsub("^[^\n]*\n[^\n]*\n", "")):match("^%s*([^\n]+)") or "?"
                zugriffe[#zugriffe + 1] = "SCHREIBT " .. pfad .. "." .. tostring(k) .. "  <- " .. wo
                schatten[k] = v
            end,
        })
    end
    -- DIE KLICKTABELLEN SIND GETEILT (Kern/Klickprofil): sie hängen im
    -- alten wie im neuen Profil und gehören dem Klickprofil. Sie
    -- werden vorher aus dem alten herausgenommen.
    for _, r in pairs(type(altA.rahmen) == "table" and altA.rahmen or {}) do
        if type(r) == "table" then r.klick = nil end
    end
    Vergiften(altA, "A", {})

    for _, e in ipairs({"PLAYER_ENTERING_WORLD", "GROUP_ROSTER_UPDATE",
        "PLAYER_TARGET_CHANGED", "PLAYER_ROLES_ASSIGNED", "PLAYER_REGEN_ENABLED"}) do
        FeuernX(e)
    end
    for _, e in ipairs({"UNIT_HEALTH", "UNIT_AURA", "UNIT_POWER_UPDATE",
        "UNIT_MAXHEALTH", "UNIT_NAME_UPDATE", "UNIT_THREAT_SITUATION_UPDATE"}) do
        for _, einheit in ipairs({"player", "party1", "target"}) do FeuernX(e, einheit) end
    end
    SX.kern.kampf.Nachholen()
    pcall(SX.rahmen.knopf.AlleAuffrischen)
    pcall(SX.klick.AlleAnwenden)
    Bild(SX, wX)
    -- Jeder Griff einmal gezogen: die Lage gehört ins NEUE Profil.
    for _, e in ipairs(SX.kern.verschieben.griffe) do
        -- ERST ANFANGEN (0.167.1): OnDragStop beendet nur, was
        -- OnDragStart begonnen hat.
        local an = e.griff._skripte and e.griff._skripte.OnDragStart
        if an then pcall(an, e.griff) end
        local fn = e.griff._skripte and e.griff._skripte.OnDragStop
        if fn then pcall(fn, e.griff) end
    end
    -- Alle Seiten und Laschen des Fensters.
    local F = SX.oberflaeche.fenster
    pcall(F.Zeigen)
    for _, seite in ipairs(F.Seiten()) do
        pcall(F.Oeffnen, seite)
        for _, l in ipairs(F.Laschenliste(seite)) do
            pcall(F.LascheWaehlen, seite, l.schluessel)
        end
    end
    -- Die Regler und Haken schreiben über ihre Setter; hier genügt,
    -- dass das LESEN aller Seiten nichts Altes anfasst.
    local gezeigt = {}
    for _, z in ipairs(zugriffe) do
        local kurz = z:gsub("%s+", " ")
        if not gezeigt[kurz] then
            gezeigt[kurz] = true
            if LAUT or #zugriffe <= 6 then print("  " .. kurz:sub(1, 230)) end
        end
    end
    pruefe("3 Zugriffe auf das alte Profil", #zugriffe, 0)
end

-------------------------------------------------
-- 2b. Dasselbe mit einem LEEREN Profil: dort greifen die Vorgaben,
--     und die müssen nach dem Wechsel dieselben sein wie nach /reload.
-------------------------------------------------
do
    local S1, u1, w1 = Welt()
    wahr("2b Leer anlegen", (S1.kern.profil.Neu("Leer")))
    local db0, pr0 = Tief(u1._G.SanaDB), Tief(u1._G.SanaProfile)
    pruefe("2b Wechseln", (S1.kern.profil.Wechseln("Leer")), true)
    local b1 = Bild(S1, w1)
    local S2, u2, w2 = Welt(function(u)
        u._G.SanaDB = Tief(db0)
        local p = Tief(pr0)
        p.charaktere[ICH] = "Leer"
        u._G.SanaProfile = p
    end)
    pruefe("2b die zweite Welt ist in Leer", S2.kern.profil.Aktiv(), "Leer")
    local b2 = Bild(S2, w2)
    local in2 = {}
    for _, z in ipairs(b2) do in2[z] = (in2[z] or 0) + 1 end
    local nur1, nur2 = 0, 0
    for _, z in ipairs(b1) do
        if (in2[z] or 0) > 0 then in2[z] = in2[z] - 1
        else
            nur1 = nur1 + 1
            if LAUT then print("  leer, nur nach Wechsel: " .. z) end
        end
    end
    for z, n in pairs(in2) do
        nur2 = nur2 + n
        if LAUT and n > 0 then print("  leer, nur nach Reload:  " .. z) end
    end
    pruefe("2b Zeilen, die nur der Wechsel hat", nur1, 0)
    pruefe("2b Zeilen, die nur das Neuladen hat", nur2, 0)
end

-------------------------------------------------
-- 4. Zurück nach A -- in einer frischen Welt, das Gift ist nicht
--    wegzunehmen. A hat, was B nicht hat, und umgekehrt.
-------------------------------------------------
do
    local S4, u4, w4 = Welt()
    local P4 = S4.kern.profil
    local E4 = S4.rahmen.eigen
    local Sp4 = S4.kern.speicher
    -- A bekommt ein eigenes Fenster und eine Lage; B (leer angelegt)
    -- hat beides nicht.
    local k = E4.Neu("NurInA", "leer"); S4.kern.kampf.Nachholen()
    wahr("4 Fenster in A", type(k) == "string")
    local halterA = E4.bau[k] and E4.bau[k].halter
    wahr("4 Halter in A", type(halterA) == "table" and halterA:IsShown())
    Sp4.Teil("gruppe").position = {"TOPLEFT", "TOPLEFT", 40, -40}
    S4.kern.verschieben.AlleStellen()
    local gruppe = S4.rahmen.gruppe.Halter()
    pruefe("4 A: Gruppe liegt links oben", gruppe._punkte[1][1], "TOPLEFT")
    wahr("4 Ziel in A gebaut", w4.vorhanden.target)

    -- Der Designer steht auf dem Fenster, das es nur in A gibt.
    local D4, F4 = S4.oberflaeche.designer, S4.oberflaeche.fenster
    pruefe("4 Designer öffnet", F4.Oeffnen("designer"), true)
    local wahlListe = D4.vorlagenwahl and D4.vorlagenwahl.liste
    local gewaehlt = false
    if not KARG and wahlListe and wahlListe.Klicken then
        wahlListe.Klicken(wahlListe, k)
        pruefe("4 der Designer steht auf dem Fenster", D4.Vorlagenart(), k)
        gewaehlt = true
    end
    -- Der Zielrahmen ist in A an und gebaut; Leer schaltet ihn ab.
    local zielKnopf
    for kn in pairs(S4.rahmen.knopf.alle) do
        if kn.rahmen == "ziel" then zielKnopf = kn end
    end
    wahr("4 kein Zielknopf in A", type(zielKnopf) == "table")
    local zielHalter = zielKnopf and zielKnopf._eltern
    pruefe("4 A: Ziel gezeigt", zielHalter and zielHalter:IsShown(), true)

    -- Das Bild bei GESCHLOSSENEM Fenster: offen zeichnet es einen
    -- roten Rand um das Unitframe, dessen Template gewählt ist -- und
    -- welches das ist, ändert der Wechsel mit Absicht.
    -- (Die Attrappe ruft OnHide nicht; das Schließen des Designers
    -- wird darum von Hand gemeldet.)
    F4.Verstecken(); D4.Rand.Oeffnen(false)
    local bildA4 = Bild(S4, w4)
    F4.Zeigen(); D4.Rand.Oeffnen(true)

    wahr("4 B leer anlegen", (P4.Neu("Leer")))
    u4._G.SanaProfile.profile["Leer"].charaktere = {ziel = {an = false}}
    pruefe("4 nach Leer", (P4.Wechseln("Leer")), true)
    pruefe("4 Leer aktiv", P4.Aktiv(), "Leer")
    pruefe("4 Leer kennt das Fenster nicht", E4.Finden(k), nil)
    -- Abgeschaltet heißt versteckt und ohne Einheit -- die Hülle bleibt.
    pruefe("4 Leer: Ziel versteckt", zielHalter and zielHalter:IsShown(), false)
    pruefe("4 Leer: Ziel ohne Einheit", zielKnopf and zielKnopf.zustand.charakter, nil)
    pruefe("4 Leer: Ziel aus", S4.rahmen.charakter.An("ziel"), false)
    -- Der Designer steht nicht mehr auf einem Template, das es nicht gibt.
    if gewaehlt then
        wahr("4 der Designer steht noch auf dem Fenster aus A: "
            .. tostring(D4.Vorlagenart()), D4.Vorlagenart() ~= k
            and S4.kern.vorlage.Holen(D4.Vorlagenart()) ~= nil)
    end
    wahr("4 der Bericht des Designers wirft", (pcall(D4.Bericht)))
    pruefe("4 das Fenster aus A ist versteckt", halterA:IsShown(), false)
    pruefe("4 Leer: keine eigenen Fenster", #E4.Liste(), 0)
    pruefe("4 der Rahmen ist abgemeldet", Sp4.IstRahmen(k), false)
    -- Die Gruppe steht wieder auf ihrem Anfangspunkt, nicht auf dem
    -- von A.
    pruefe("4 Leer: Gruppe auf dem Anfangspunkt", gruppe._punkte[1][1], "CENTER")
    pruefe("4 Leer: keine Lage gespeichert", Sp4.Teil("gruppe").position, nil)
    -- Ziehen schreibt nach Leer, nicht nach A.
    local altA = u4._G.SanaProfile.profile["Standard"]
    for _, e in ipairs(S4.kern.verschieben.griffe) do
        if e.ziel == gruppe then
            e.griff._skripte.OnDragStart(e.griff)
            e.griff._skripte.OnDragStop(e.griff)
        end
    end
    wahr("4 das Ziehen hat nichts gespeichert",
        type(Sp4.Teil("gruppe").position) == "table")
    pruefe("4 A behält seine Lage", altA.gruppe.position[3], 40)

    -- Und zurück: A steht wie am Anfang.
    pruefe("4 zurück", (P4.Wechseln("Standard")), true)
    pruefe("4 das Fenster ist wieder da", halterA:IsShown(), true)
    pruefe("4 das Ziel ist wieder da", zielHalter and zielHalter:IsShown(), true)
    pruefe("4 das Ziel hat wieder seine Einheit",
        zielKnopf and zielKnopf.zustand.charakter, "target")
    pruefe("4 A kennt es wieder", type(E4.Finden(k)), "table")
    pruefe("4 die Gruppe liegt wieder links oben", gruppe._punkte[1][1], "TOPLEFT")
    F4.Verstecken(); D4.Rand.Oeffnen(false)
    local bildA5 = Bild(S4, w4)
    local vorher = {}
    for _, z in ipairs(bildA4) do vorher[z] = (vorher[z] or 0) + 1 end
    local anders = 0
    for _, z in ipairs(bildA5) do
        if (vorher[z] or 0) > 0 then vorher[z] = vorher[z] - 1
        else
            anders = anders + 1
            if LAUT then print("  nach Hin und Zurück neu: " .. z) end
        end
    end
    pruefe("4 Hin und Zurück ändert das Bild", anders, 0)

    -------------------------------------------------
    -- 5. Im Kampf: aufgeschoben, und der LETZTE Wunsch gilt
    -------------------------------------------------
    wahr("5 Drittes anlegen", (P4.Neu("Drittes")))
    w4.kampf = true
    local ok5, wie5 = P4.Wechseln("Leer")
    pruefe("5 im Kampf angenommen", ok5, true)
    pruefe("5 im Kampf: nach dem Kampf", wie5, "nach dem Kampf")
    pruefe("5 im Kampf nicht getauscht", P4.Aktiv(), "Standard")
    P4.Wechseln("Drittes")
    pruefe("5 noch immer nicht getauscht", P4.Aktiv(), "Standard")
    w4.kampf = false
    S4.kern.kampf.Nachholen()
    pruefe("5 nach dem Kampf der letzte Wunsch", P4.Aktiv(), "Drittes")
    -- Im Kampf zurück auf das aktive gewählt: es bleibt.
    w4.kampf = true
    P4.Wechseln("Leer"); P4.Wechseln("Drittes")
    w4.kampf = false
    S4.kern.kampf.Nachholen()
    pruefe("5 hin und her im Kampf", P4.Aktiv(), "Drittes")
    pruefe("5 gibt es nicht", (P4.Wechseln("Nirgends")), false)
    -- Jedes Profil genau einmal.
    local namen = {}
    for n in pairs(u4._G.SanaProfile.profile) do namen[#namen + 1] = n end
    table.sort(namen)
    pruefe("5 weggelegt sind die anderen", table.concat(namen, ","), "Leer,Standard")
end

print(fehler == 0 and "---- profilwechsel_dry: alles gut"
    or ("---- profilwechsel_dry: " .. fehler .. " Fehler"))
os.exit(fehler == 0 and 0 or 1)
