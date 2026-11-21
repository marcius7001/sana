--[==[
Trockenlauf 0.130.0: eigene Fenster (Rahmen/Eigen.lua).

  1. Eingetragen: Ladedateien, Vorgabe (leer), Befehlswort, Lasche.
  2. Anlegen: Kennung "eigen1", angemeldet als Rahmen, als Vorlagenart,
     in der Zauberliste und mit seinem Namen; die Klickbelegung erbt
     von der Gruppe. "Kopie der Gruppe" kopiert das Template (keine
     geteilte Tabelle), "Nur der Name" nicht.
  3. Wer drinsteht: alle, Tanks, Heiler, Schadensklassen -- mit dem
     Token des Mitglieds, in der Reihenfolge der Gruppe. Eine geheime
     Rolle passt auf keinen Filter und wirft nicht.
  4. Die Haken: an, Schlachtzug, 5er-Gruppe. Ohne Gruppe nichts.
  5. Raster wie beim Tankfenster.
  6. Zwei Fenster stören einander nicht.
  7. Umbenennen: Name in den Listen und am Griff.
  8. Löschen: abgemeldet, Daten weg, Knöpfe leer; die Kennung wird
     NICHT wiederverwendet.
  9. Im Kampf: weder anlegen noch löschen; Ordnen gilt danach.
 10. Nach dem Laden einer Datenbank mit Fenstern stehen sie wieder da
     (Sp.Laden ruft das Anmelden), und die festen Rahmen sind
     unberührt.
 11. Die Vorschau der Gruppe füllt ein Fenster.
 12. Der Designer führt das Fenster unter seinem Namen.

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
local function nahe(t, ist, soll)
    if not (type(ist) == "number" and math.abs(ist - soll) < 0.5) then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet etwa " .. tostring(soll))
    end
end

local gedruckt = {}
local welt = {
    print = function(...) gedruckt[#gedruckt + 1] = table.concat({...}, " ") end,
    gruppe = 0, leben = 70, lebenMax = 100,
    name = "Nolaf", reich = "Thrall", klasse = "PRIEST", kraftTyp = 0,
    kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
    verbunden = true, rolle = "DAMAGER",
    vorhanden = {player = true},
}
local S, u = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)
local function Feuern(ereignis, ...)
    for _, f in ipairs(welt.rahmen or {}) do
        if f._ereignisse and f._ereignisse[ereignis] and f._skripte
            and f._skripte.OnEvent then
            pcall(f._skripte.OnEvent, f, ereignis, ...)
        end
    end
end
Feuern("PLAYER_LOGIN"); Feuern("PLAYER_ENTERING_WORLD")

local Sp, V, E = S.kern.speicher, S.kern.vorlage, S.rahmen.eigen
local Kampf = S.kern.kampf
local F = S.oberflaeche.fenster
wahr("0 kein Modul", type(E) == "table")
if type(E) ~= "table" then print("1 Fehler") os.exit(1) end

local raidrolle = {}
u.GetRaidRosterInfo = function(i)
    return "Name" .. i, 0, math.ceil(i / 5), 60, "Krieger", "WARRIOR", "Ort",
        true, false, raidrolle[i], false, "NONE"
end

local function Belegt(k)
    local b = E.bau[k]
    local t = {}
    for _, knopf in ipairs(b and b.knoepfe or {}) do
        if knopf.zustand.charakter then t[#t + 1] = knopf.zustand.charakter end
    end
    return table.concat(t, ",")
end
local function InListe(liste, wert)
    for _, a in ipairs(liste) do if a == wert then return true end end
    return false
end
local FEST = #Sp.RAHMEN
local FEST_ARTEN = #V.ARTEN

-------------------------------------------------
-- 1.
-------------------------------------------------
do
    pruefe("1 Vorgabe: Zahl der Fenster", #E.Liste(), 0)
    pruefe("1 Vorgabe: Zähler", Sp.Teil("eigen")["zaehler"], 0)
    for _, toc in ipairs({"Sana.toc", "Sana_Camelot.toc"}) do
        local f = assert(io.open(WURZEL .. "/" .. toc))
        local text = f:read("*a"):gsub("\r\n", "\n")
        f:close()
        local hier = text:find("Rahmen\\Eigen.lua", 1, true)
        local tanks = text:find("Rahmen\\Gruppentanks.lua", 1, true)
        wahr("1 " .. toc .. ": Datei fehlt oder steht vor Gruppentanks.lua",
            hier and tanks and hier > tanks)
    end
    pruefe("1 englisches Befehlswort", S.BEFEHL_EN["windows"], "eigen")
    pruefe("1 die Lasche gehört nicht zu Allgemein", F.LascheVon("eigen"),
        "allgemein")
    pruefe("1 zehn feste Rahmen", FEST, 10)  -- 10 seit 0.137.0: boss
end

-------------------------------------------------
-- 2. Anlegen
-------------------------------------------------
pruefe("2 leerer Name", (E.Neu("   ", "gruppe")), false)
pruefe("2 zu langer Name", (E.Neu(string.rep("x", 25), "gruppe")), false)
pruefe("2 nichts angelegt", #E.Liste(), 0)
pruefe("2 der Zähler ist bei einem Fehlversuch gewachsen",
    Sp.Teil("eigen")["zaehler"], 0)

-- Die Gruppe bekommt etwas Eigenes, damit die Kopie zu erkennen ist.
V.Hinzufuegen("gruppe", {kennung = "marke", art = "text", quelle = "fest",
    wert = "X"})
local k1 = E.Neu("Decurse", "gruppe")
pruefe("2 Kennung", k1, "eigen1")
Kampf.Nachholen()
do
    local e = E.Finden(k1)
    wahr("2 nicht in der Liste", type(e) == "table")
    pruefe("2 Name", e and e["name"], "Decurse")
    pruefe("2 an", e and e["an"], true)
    pruefe("2 zeigt", e and e["wer"], "alle")
    wahr("2 kein Rahmen", Sp.IstRahmen(k1))
    pruefe("2 gilt als Einzelrahmen", Sp.IstEinzel(k1), false)
    pruefe("2 hinten angehängt", Sp.RAHMEN[FEST + 1], k1)
    wahr("2 keine Vorlagenart", InListe(V.ARTEN, k1))
    wahr("2 V.Holen gibt nichts", type(V.Holen(k1)) == "table")
    pruefe("2 Zauberliste", S.klick.ZAUBERLISTE[k1], "freundlich")
    pruefe("2 Name des Rahmens", F.RAHMEN_NAME[k1], "Decurse")
    pruefe("2 Klick erbt nicht von der Gruppe", Sp.ErbtVon(k1, "klick"),
        "gruppe")
    pruefe("2 das Template erbt (es soll eine Kopie sein)",
        V.Geerbt(k1) and true or false, false)
    -- DIE KOPIE: derselbe Inhalt, eine andere Tabelle.
    wahr("2 die Marke der Gruppe fehlt in der Kopie",
        V.Finden(k1, "marke") ~= nil)
    wahr("2 die Kopie teilt sich die Tabelle mit der Gruppe",
        V.Holen(k1) ~= V.Holen("gruppe")
        and V.Finden(k1, "marke") ~= V.Finden("gruppe", "marke"))
    V.Setzen(k1, "marke", "wert", "Y")
    pruefe("2 eine Änderung am Fenster ändert die Gruppe",
        V.Finden("gruppe", "marke").wert, "X")
    -- Der Rahmen hat seine Bereiche.
    wahr("2 kein Aussehen", type(Sp.Rahmenteil(k1, "aussehen")) == "table")
end

local k2 = E.Neu("Tanks rechts", "leer")
pruefe("2 zweite Kennung", k2, "eigen2")
Kampf.Nachholen()
pruefe("2 leer: die Marke der Gruppe ist mitgekommen", V.Finden(k2, "marke"), nil)
wahr("2 leer: nicht einmal der Name", #V.Indikatoren(k2) >= 1)

-------------------------------------------------
-- 3. Wer drinsteht
-------------------------------------------------
welt.schlachtzug = true; welt.gruppe = 12
welt.vorhanden = {}
for i = 1, 12 do welt.vorhanden["raid" .. i] = true end
welt.rollen = {raid3 = "TANK", raid9 = "TANK", raid5 = "HEALER",
    raid6 = "HEALER", raid1 = "DAMAGER", raid2 = "DAMAGER"}
welt.rolle = "NONE"
Feuern("GROUP_ROSTER_UPDATE"); Kampf.Nachholen()
pruefe("3 alle", Belegt(k1),
    "raid1,raid2,raid3,raid4,raid5,raid6,raid7,raid8,raid9,raid10,raid11,raid12")
wahr("3 Tanks stellen", E.Stellen(k2, "wer", "tanks")); Kampf.Nachholen()
pruefe("3 Tanks", Belegt(k2), "raid3,raid9")
raidrolle[7] = "MAINTANK"
Feuern("GROUP_ROSTER_UPDATE"); Kampf.Nachholen()
pruefe("3 Tanks mit Haupttank", Belegt(k2), "raid3,raid7,raid9")
raidrolle[7] = nil
E.Stellen(k2, "wer", "heiler"); Kampf.Nachholen()
pruefe("3 Heiler", Belegt(k2), "raid5,raid6")
E.Stellen(k2, "wer", "schaden"); Kampf.Nachholen()
pruefe("3 Schadensklassen", Belegt(k2), "raid1,raid2")
pruefe("3 unbekannter Filter", E.Stellen(k2, "wer", "unsinn"), false)
-- Geheime Rolle.
welt.rollenGeheim = {raid1 = true}
Feuern("GROUP_ROSTER_UPDATE"); Kampf.Nachholen()
pruefe("3 geheime Rolle", Belegt(k2), "raid2")
pruefe("3 das Fenster für alle zeigt den mit geheimer Rolle trotzdem",
    #E.bau[k1].knoepfe, 12)
welt.rollenGeheim = nil
E.Stellen(k2, "wer", "tanks"); Kampf.Nachholen()

-- 6. Zwei Fenster, je eigene Knöpfe und eigener Halter.
wahr("6 beide Fenster teilen sich den Halter",
    E.bau[k1].halter ~= E.bau[k2].halter)
pruefe("6 das zweite hat das erste verändert", #E.bau[k1].knoepfe, 12)
pruefe("6 Rahmen der Knöpfe", E.bau[k2].knoepfe[1].rahmen, k2)

-------------------------------------------------
-- 5. Raster
-------------------------------------------------
do
    local b, h = E.Masse(k2)
    local function Punkt(i) local p = E.bau[k2].knoepfe[i]._punkte[1] return p[4], p[5] end
    local x2, y2 = Punkt(2)
    nahe("5 senkrecht: x", x2, 0)
    nahe("5 senkrecht: y", y2, -(h + 3))
    E.Stellen(k2, "senkrecht", false); Kampf.Nachholen()
    x2, y2 = Punkt(2)
    nahe("5 waagerecht: x", x2, b + 3)
    nahe("5 waagerecht: y", y2, 0)
    pruefe("5 unerlaubter Wert", E.Stellen(k2, "jeBlock", 0), false)
    pruefe("5 unbekannter Schlüssel", E.Stellen(k2, "unsinn", true), false)
    pruefe("5 unbekanntes Fenster", E.Stellen("eigen99", "an", true), false)
    E.Stellen(k2, "senkrecht", true); Kampf.Nachholen()
    -- Die Maße kommen aus dem Template des FENSTERS.
    V.MassSetzen(k2, "breite", 77); Kampf.Nachholen()
    pruefe("5 das Template stellt die Breite nicht", (E.Masse(k2)), 77)
    nahe("5 der Knopf folgt dem Template nicht",
        E.bau[k2].knoepfe[1]:GetWidth(), 77)
    wahr("5 das andere Fenster ist mitgewachsen", (E.Masse(k1)) ~= 77)
end

-------------------------------------------------
-- 4. Die Haken
-------------------------------------------------
E.Stellen(k2, "imRaid", false); Kampf.Nachholen()
pruefe("4 Schlachtzug aus", Belegt(k2), "")
E.Stellen(k2, "imRaid", true); Kampf.Nachholen()
pruefe("4 Schlachtzug wieder an", Belegt(k2), "raid3,raid9")
E.Stellen(k2, "an", false); Kampf.Nachholen()
pruefe("4 aus", Belegt(k2), "")
E.Stellen(k2, "an", true); Kampf.Nachholen()

welt.schlachtzug = false; welt.gruppe = 5
welt.vorhanden = {player = true, party1 = true, party2 = true, party3 = true,
    party4 = true}
welt.rollen = {player = "HEALER", party2 = "TANK"}
Feuern("GROUP_ROSTER_UPDATE"); Kampf.Nachholen()
pruefe("4 5er: alle, der Spieler zuerst", Belegt(k1),
    "player,party1,party2,party3,party4")
pruefe("4 5er: Tanks", Belegt(k2), "party2")
E.Stellen(k1, "inGruppe", false); Kampf.Nachholen()
pruefe("4 5er aus", Belegt(k1), "")
E.Stellen(k1, "inGruppe", true); Kampf.Nachholen()

welt.gruppe = 0; welt.vorhanden = {player = true}
Feuern("GROUP_ROSTER_UPDATE"); Kampf.Nachholen()
-- ALLEIN (0.130.1): der Spieler selbst, Vorgabe an.
pruefe("4 allein: Vorgabe", E.Finden(k1)["allein"], true)
pruefe("4 allein steht der Spieler nicht da", Belegt(k1), "player")
pruefe("4 allein gilt nicht", E.Gilt(E.Finden(k1)), true)
-- Der Filter gilt auch allein: k2 zeigt Tanks, der Spieler ist keiner.
welt.rollen = {player = "HEALER"}
Feuern("GROUP_ROSTER_UPDATE"); Kampf.Nachholen()
pruefe("4 allein: der Filter gilt nicht", Belegt(k2), "")
welt.rollen = {player = "TANK"}
Feuern("GROUP_ROSTER_UPDATE"); Kampf.Nachholen()
pruefe("4 allein: ein Tank steht nicht im Tankfenster", Belegt(k2), "player")
-- Ein Fenster, das den Schlüssel noch nicht hat (aus 0.130.0), gilt an.
E.Finden(k1)["allein"] = nil
Feuern("GROUP_ROSTER_UPDATE"); Kampf.Nachholen()
pruefe("4 allein: ohne Eintrag", Belegt(k1), "player")
-- Und abschaltbar.
wahr("4 allein abschalten", E.Stellen(k1, "allein", false)); Kampf.Nachholen()
pruefe("4 allein aus", Belegt(k1), "")
E.Stellen(k2, "allein", false); Kampf.Nachholen()
pruefe("4 allein aus (zweites)", Belegt(k2), "")

-------------------------------------------------
-- 11. Die Vorschau der Gruppe
-------------------------------------------------
do
    local G = S.rahmen.gruppe
    if type(G.VorschauStellen) == "function" then
        G.VorschauStellen(10); Kampf.Nachholen()
        local n = 0
        for _, knopf in ipairs(E.bau[k1].knoepfe) do
            if knopf.zustand.charakter == "player" then n = n + 1 end
        end
        pruefe("11 die Vorschau füllt das Fenster nicht", n, 10)
        G.VorschauStellen(0); Kampf.Nachholen()
        pruefe("11 ohne Vorschau bleibt etwas stehen", Belegt(k1), "")
    else
        melde("11 G.VorschauStellen fehlt -- der Abschnitt misst nichts")
    end
end

-------------------------------------------------
-- 14. DIE BELEBTE GRUPPENPROBE BELEBT AUCH EIGENE FENSTER (0.131.1)
-------------------------------------------------
do
    local Gp = S.module.gruppenprobe
    local G = S.rahmen.gruppe
    wahr("14 keine Gruppenprobe", type(Gp) == "table")
    -- Allein, der Spieler steht echt im Fenster.
    E.Stellen(k1, "allein", true); Kampf.Nachholen()
    pruefe("14 INSTRUMENT: der Spieler steht nicht im Fenster", Belegt(k1),
        "player")
    pruefe("14 ohne Probe gibt es Scheinknöpfe", #E.Scheinknoepfe(), 0)
    pruefe("14 lässt sich nicht einschalten", Gp.Schalten(true), true)
    Kampf.Nachholen()
    local v = G.Vorschau()
    wahr("14 INSTRUMENT: die Vorschau ist nicht aufgefüllt", v >= 5)
    Gp.Takt(0)
    local knoepfe = E.bau[k1].knoepfe
    do
        local belegt = 0
        for _, knopf in ipairs(knoepfe) do
            if knopf.zustand.charakter then belegt = belegt + 1 end
        end
        pruefe("14 das Fenster ist nicht aufgefüllt", belegt, v)
    end
    pruefe("14 DER ECHTE KNOPF TRÄGT EINEN SCHEIN", Gp.Schein(knoepfe[1]), nil)
    local belebt = 0
    for i = 2, v do if Gp.Schein(knoepfe[i]) then belebt = belebt + 1 end end
    pruefe("14 die aufgefüllten Knöpfe leben nicht", belebt, v - 1)
    pruefe("14 der Knopf weiß nichts von seinem Schein", knoepfe[2].schein,
        Gp.Schein(knoepfe[2]))
    -- Die Gruppe lebt daneben weiter.
    wahr("14 die Gruppe hat ihren Schein verloren",
        Gp.Schein(G.knoepfe[v]) ~= nil)
    -- Das zweite Fenster gilt allein nicht (kein echter Knopf), wird
    -- von der Vorschau aber ganz aufgefüllt: v Scheinknöpfe dort,
    -- v - 1 im ersten.
    pruefe("14 Zahl der Scheinknöpfe", #E.Scheinknoepfe(), (v - 1) + v)
    -- 200 Takte: nichts wirft.
    local ok, grund = pcall(function() for _ = 1, 200 do Gp.Takt(0.25) end end)
    wahr("14 der Takt wirft: " .. tostring(grund), ok)
    -- Wird das Fenster ausgeschaltet, gehen die Scheine.
    E.Stellen(k1, "an", false); Kampf.Nachholen(); Gp.Takt(0)
    pruefe("14 ein ausgeschaltetes Fenster lebt weiter", Gp.Schein(knoepfe[2]),
        nil)
    E.Stellen(k1, "an", true); Kampf.Nachholen(); Gp.Takt(0)
    wahr("14 wieder an lebt es nicht", Gp.Schein(knoepfe[2]) ~= nil)
    -- Ausschalten der Probe räumt alles.
    Gp.Schalten(false); Kampf.Nachholen()
    pruefe("14 nach dem Ausschalten bleibt ein Schein", Gp.Schein(knoepfe[2]),
        nil)
    pruefe("14 nach dem Ausschalten bleibt knopf.schein", knoepfe[2].schein, nil)
    G.VorschauStellen(0); Kampf.Nachholen()
    E.Stellen(k1, "allein", false); Kampf.Nachholen()
    pruefe("14 am Ende nicht wieder leer", Belegt(k1), "")
end

-------------------------------------------------
-- 7. Umbenennen
-------------------------------------------------
pruefe("7 leerer Name", (E.Stellen(k1, "name", "  ")), false)
pruefe("7 der alte Name ist verloren", E.Finden(k1)["name"], "Decurse")
wahr("7 umbenennen", E.Stellen(k1, "name", "Entfluchen"))
pruefe("7 Name in der Liste", E.Finden(k1)["name"], "Entfluchen")
pruefe("7 Name des Rahmens", F.RAHMEN_NAME[k1], "Entfluchen")
do
    local griff = E.bau[k1].griff
    wahr("7 kein Griff", type(griff) == "table"
        and type(griff.sanaText) == "table")
    if griff and griff.sanaText then
        pruefe("7 Name am Griff", griff.sanaText:GetText(), "Entfluchen")
    end
end
pruefe("7 die Kennung hat sich geändert", E.Finden(k1)["kennung"], "eigen1")

-------------------------------------------------
-- 12. Der Designer
-------------------------------------------------
do
    local D = S.oberflaeche.designer
    pruefe("12 Designer öffnet nicht", F.Oeffnen("designer"), true)
    local da
    for _, e in ipairs(D.Stufe.Eintraege()) do
        if e.wert == k1 then da = e.text end
    end
    pruefe("12 das Fenster steht nicht in der Liste Template", da, "Entfluchen")
    -- Auf das Fenster schalten; wird es gelöscht (Abschnitt 8), muss
    -- der Designer von selbst auf ein Template wechseln, das es gibt.
    local liste = D.vorlagenwahl and D.vorlagenwahl.liste
    if not KARG and liste and liste.Klicken then
        liste.Klicken(liste, k2)
        pruefe("12 der Designer steht nicht auf dem Fenster",
            D.Vorlagenart(), k2)
        -- und er zeigt dessen Template, ohne zu werfen
        wahr("12 im Designer ist nichts gewählt", D.Gewaehlt() ~= nil)
    end
end

-------------------------------------------------
-- 13. Die Lasche: sie baut, sie stellt, sie legt an
-------------------------------------------------
do
    local MS = S.oberflaeche.modulseiten
    gedruckt = {}
    pruefe("13 die Lasche öffnet nicht", F.Oeffnen("eigen"), true)
    for _, zeile in ipairs(gedruckt) do
        if zeile:find("Seite", 1, true) then melde("13 der Aufbau wirft: " .. zeile) end
    end
    wahr("13 die Lasche hat sich nicht gemerkt", type(MS.eigen) == "table")
    -- Bausteine nach ihrer Beschriftung suchen.
    local function Suche(eltern, text, tiefe)
        if type(eltern) ~= "table" or (tiefe or 0) > 12 then return nil end
        for _, kind in ipairs(eltern._kinder or {}) do
            if type(kind) == "table" then
                local t = kind.GetText and kind:GetText()
                if t == text and kind._skripte and kind._skripte.OnClick then
                    return kind
                end
                local tiefer = Suche(kind, text, (tiefe or 0) + 1)
                if tiefer then return tiefer end
            end
        end
        return nil
    end
    local inh = F.seiten["allgemein"].inhalt
    local anlegen = Suche(inh, "Fenster anlegen")
    local loeschen = Suche(inh, "Fenster löschen")
    wahr("13 kein Knopf zum Anlegen", anlegen ~= nil)
    wahr("13 kein Knopf zum Löschen", loeschen ~= nil)
    if anlegen and loeschen then
        local vorher = #E.Liste()
        -- Ohne Namen: nichts, und eine Meldung im Chat.
        gedruckt = {}
        anlegen._skripte.OnClick(anlegen)
        pruefe("13 ohne Namen ist ein Fenster entstanden", #E.Liste(), vorher)
        wahr("13 ohne Namen keine Meldung", #gedruckt >= 1)
        -- Das gewählte Fenster ist das erste; löschen nimmt genau das.
        pruefe("13 gewählt ist nicht das erste", MS.eigen.Wahl(), k1)
        MS.eigen.Waehlen(k2)
        pruefe("13 die Wahl folgt nicht", MS.eigen.Wahl(), k2)
        MS.eigen.Waehlen(k1)
    end
end

-------------------------------------------------
-- 9. Im Kampf
-------------------------------------------------
welt.schlachtzug = true; welt.gruppe = 12
welt.vorhanden = {}
for i = 1, 12 do welt.vorhanden["raid" .. i] = true end
welt.rollen = {raid3 = "TANK", raid9 = "TANK"}
Feuern("GROUP_ROSTER_UPDATE"); Kampf.Nachholen()
pruefe("9 vor dem Kampf", Belegt(k2), "raid3,raid9")
welt.kampf = true
pruefe("9 anlegen im Kampf", (E.Neu("Im Kampf", "leer")), false)
pruefe("9 löschen im Kampf", (E.Loeschen(k2)), false)
pruefe("9 im Kampf ist ein Fenster dazugekommen", #E.Liste(), 2)
welt.rollen = {raid3 = "TANK", raid9 = "TANK", raid4 = "TANK"}
Feuern("GROUP_ROSTER_UPDATE")
pruefe("9 im Kampf wird umgeordnet", Belegt(k2), "raid3,raid9")
welt.kampf = false
Feuern("PLAYER_REGEN_ENABLED"); Kampf.Nachholen()
pruefe("9 nach dem Kampf", Belegt(k2), "raid3,raid4,raid9")

-------------------------------------------------
-- 10. Neu laden: die Fenster stehen wieder da
-------------------------------------------------
do
    -- Alles abmelden, als wäre frisch gestartet, und neu laden.
    Sp.RahmenAbmelden(k1); Sp.RahmenAbmelden(k2)
    V.ArtAbmelden(k1); V.ArtAbmelden(k2)
    pruefe("10 abgemeldet", Sp.IstRahmen(k1), false)
    pruefe("10 V.Holen kennt die Art noch", V.Holen(k1), nil)
    Sp.Laden()
    wahr("10 nach dem Laden nicht wieder da", Sp.IstRahmen(k1)
        and Sp.IstRahmen(k2))
    wahr("10 die Vorlage ist weg", V.Finden(k1, "marke") ~= nil)
    pruefe("10 die festen Rahmen stehen nicht mehr vorn", Sp.RAHMEN[6], "gruppe")
    pruefe("10 Zahl der Rahmen", #Sp.RAHMEN, FEST + 2)
    pruefe("10 Zahl der Arten", #V.ARTEN, FEST_ARTEN + 2)
    -- Zweimal laden meldet nicht doppelt an.
    Sp.Laden()
    pruefe("10 doppelt angemeldet", #Sp.RAHMEN, FEST + 2)
    -- Ein fester Rahmen lässt sich nicht abmelden.
    pruefe("10 die Gruppe lässt sich abmelden", Sp.RahmenAbmelden("gruppe"),
        false)
    wahr("10 die Gruppe ist weg", Sp.IstRahmen("gruppe"))
end

-------------------------------------------------
-- 8. Löschen
-------------------------------------------------
do
    local halter = E.bau[k2].halter
    pruefe("8 löschen", (E.Loeschen(k2)), true)
    do
        local D = S.oberflaeche.designer
        wahr("8 der Designer steht noch auf dem gelöschten Template",
            D.Vorlagenart() ~= k2 and V.Holen(D.Vorlagenart()) ~= nil)
        gedruckt = {}
        wahr("8 der Designer öffnet nach dem Löschen nicht",
            F.Oeffnen("designer"))
    end
    pruefe("8 noch in der Liste", E.Finden(k2), nil)
    pruefe("8 noch ein Rahmen", Sp.IstRahmen(k2), false)
    pruefe("8 noch eine Vorlagenart", InListe(V.ARTEN, k2), false)
    pruefe("8 die Vorlage liegt noch da", Sp.db["vorlagen"][k2], nil)
    pruefe("8 der Rahmenabschnitt liegt noch da", Sp.db["rahmen"][k2], nil)
    pruefe("8 der Name steht noch da", F.RAHMEN_NAME[k2], nil)
    pruefe("8 die Zauberliste kennt es noch", S.klick.ZAUBERLISTE[k2], nil)
    pruefe("8 die Knöpfe sind noch belegt", Belegt(k2), "")
    pruefe("8 der Halter ist noch zu sehen",
        halter:IsShown() and true or false, false)
    pruefe("8 das andere Fenster ist mit gelöscht", #E.bau[k1].knoepfe, 12)
    pruefe("8 zweimal löschen", (E.Loeschen(k2)), false)
    -- Die Kennung wird nicht wiederverwendet.
    local k3 = E.Neu("Drittes", "leer")
    pruefe("8 die gelöschte Kennung ist wiederverwendet", k3, "eigen3")
    Kampf.Nachholen()
    E.Loeschen(k3); E.Loeschen(k1)
    pruefe("8 am Ende ist die Liste nicht leer", #E.Liste(), 0)
    pruefe("8 am Ende sind es nicht die festen Rahmen", #Sp.RAHMEN, FEST)
    pruefe("8 am Ende sind es nicht die festen Arten", #V.ARTEN, FEST_ARTEN)
    wahr("8 der Bericht wirft", pcall(E.Bericht))
end

-------------------------------------------------
-- 15. DIE BIBLIOTHEK: ein Fenster aus einem anderen Profil holen
-- (0.136.0)
-------------------------------------------------
do
    local Pr = S.kern.profil
    local Sk = S.kern.skala
    wahr("15 P.Roh fehlt", type(Pr.Roh) == "function")
    pruefe("15 ohne andere Profile ist die Bibliothek nicht leer",
        #E.Bibliothek(), 0)
    -- Ein Fenster mit Template, Lage und Skalierung anlegen ...
    local q = E.Neu("Quelle", "gruppe"); Kampf.Nachholen()
    E.Stellen(q, "wer", "tanks"); E.Stellen(q, "jeBlock", 4)
    E.Finden(q)["position"] = {"CENTER", "CENTER", 111, -22}
    V.MassSetzen(q, "breite", 66)
    Sk.EigenStellen(q, 1.3)
    wahr("15 INSTRUMENT: die Quelle hat keine Marke", V.Finden(q, "marke") ~= nil)
    -- ... das Profil kopieren (ein zweiter Charakter) und hier löschen.
    local ok = Pr.Neu("Krieger", Pr.Aktiv())
    pruefe("15 INSTRUMENT: Profil lässt sich nicht kopieren", ok, true)
    -- Im eigenen Profil steht es noch: die Bibliothek zeigt das fremde.
    local bib = E.Bibliothek()
    pruefe("15 Zahl der Einträge", #bib, 1)
    pruefe("15 Profil des Eintrags", bib[1] and bib[1].profil, "Krieger")
    pruefe("15 Name des Eintrags", bib[1] and bib[1].name, "Quelle")
    pruefe("15 Kennung des Eintrags", bib[1] and bib[1].kennung, q)
    pruefe("15 aus dem eigenen Profil holen", (E.Holen(Pr.Aktiv(), q)), false)
    pruefe("15 unbekanntes Fenster", (E.Holen("Krieger", "eigen99")), false)
    pruefe("15 unbekanntes Profil", (E.Holen("Niemand", q)), false)
    E.Loeschen(q)
    pruefe("15 INSTRUMENT: hier nicht gelöscht", #E.Liste(), 0)
    pruefe("15 nach dem Löschen hier fehlt es in der Bibliothek",
        #E.Bibliothek(), 1)

    welt.kampf = true
    pruefe("15 holen im Kampf", (E.Holen("Krieger", q)), false)
    welt.kampf = false

    local roh = Pr.Roh("Krieger")
    local zaehlerVor = Sp.Teil("eigen")["zaehler"]
    local neu = E.Holen("Krieger", q); Kampf.Nachholen()
    wahr("15 holen gelingt nicht: " .. tostring(neu), type(neu) == "string")
    if type(neu) == "string" then
        -- EINE NEUE KENNUNG aus dem Zähler DIESES Profils.
        pruefe("15 Kennung", neu, "eigen" .. (zaehlerVor + 1))
        wahr("15 die Kennung der Quelle ist übernommen", neu ~= q)
        local e = E.Finden(neu)
        pruefe("15 Name", e["name"], "Quelle")
        pruefe("15 Filter", e["wer"], "tanks")
        pruefe("15 je Reihe", e["jeBlock"], 4)
        -- Die Lage ist in den Einheiten der Skalierung gespeichert (111
        -- bei 1 sind 111/1,3 bei 1,3): sie kommt UNVERAENDERT herueber,
        -- und die Skalierung rechnet sie beim Holen nicht ein zweites Mal um.
        local lageDort = roh["eigen"]["liste"][1]["position"][3]
        wahr("15 INSTRUMENT: die Lage dort ist nicht umgerechnet",
            math.abs(lageDort - 111 / 1.3) < 0.001)
        pruefe("15 Lage x", e["position"] and e["position"][3], lageDort)
        wahr("15 kein Rahmen", Sp.IstRahmen(neu))
        pruefe("15 Name des Rahmens", F.RAHMEN_NAME[neu], "Quelle")
        -- Template, Maße, Erbe der Klickbelegung, Skalierung.
        wahr("15 das Template fehlt", V.Finden(neu, "marke") ~= nil)
        pruefe("15 die Breite des Templates fehlt", (E.Masse(neu)), 66)
        pruefe("15 Klick erbt nicht von der Gruppe", Sp.ErbtVon(neu, "klick"),
            "gruppe")
        pruefe("15 die Skalierung fehlt", Sk.Eigen(neu), 1.3)
        -- EINE KOPIE: keine geteilten Tabellen, die Quelle bleibt.
        wahr("15 der Eintrag ist dieselbe Tabelle wie im anderen Profil",
            e ~= roh["eigen"]["liste"][1]
            and e["position"] ~= roh["eigen"]["liste"][1]["position"])
        wahr("15 das Template ist dieselbe Tabelle",
            Sp.db["vorlagen"][neu] ~= roh["vorlagen"][q])
        wahr("15 der Rahmenabschnitt ist dieselbe Tabelle",
            Sp.db["rahmen"][neu] ~= roh["rahmen"][q])
        V.MassSetzen(neu, "breite", 90)
        E.Stellen(neu, "name", "Geholt")
        pruefe("15 eine Änderung hier ändert das andere Profil (Breite)",
            roh["vorlagen"][q]["breite"], 66)
        pruefe("15 eine Änderung hier ändert das andere Profil (Name)",
            roh["eigen"]["liste"][1]["name"], "Quelle")
        pruefe("15 die Quelle hat ihre Kennung verloren",
            roh["eigen"]["liste"][1]["kennung"], q)
        -- Zweimal holen gibt zwei Fenster.
        local nochmal = E.Holen("Krieger", q); Kampf.Nachholen()
        wahr("15 zweimal holen gibt dieselbe Kennung",
            type(nochmal) == "string" and nochmal ~= neu)
        E.Loeschen(nochmal)
        E.Loeschen(neu)
        pruefe("15 nach dem Löschen bleibt die Skalierung", Sk.Eigen(neu), 1)
    end
    -- DER KNOPF auf der Lasche holt das gewählte (hier: das einzige).
    do
        local MS = S.oberflaeche.modulseiten
        local function Suche(eltern, text, tiefe)
            if type(eltern) ~= "table" or (tiefe or 0) > 12 then return nil end
            for _, kind in ipairs(eltern._kinder or {}) do
                if type(kind) == "table" then
                    local t = kind.GetText and kind:GetText()
                    if t == text and kind._skripte and kind._skripte.OnClick then
                        return kind
                    end
                    local tiefer = Suche(kind, text, (tiefe or 0) + 1)
                    if tiefer then return tiefer end
                end
            end
            return nil
        end
        local holen = Suche(F.seiten["allgemein"].inhalt, "Fenster holen")
        wahr("15 kein Knopf zum Holen", holen ~= nil)
        if holen then
            holen._skripte.OnClick(holen); Kampf.Nachholen()
            pruefe("15 der Knopf holt nichts", #E.Liste(), 1)
            local e = E.Liste()[1]
            pruefe("15 der Knopf holt das falsche", e and e["name"], "Quelle")
            pruefe("15 die Wahl springt nicht auf das geholte",
                MS.eigen.Wahl(), e and e["kennung"])
            if e then E.Loeschen(e["kennung"]) end
        end
    end
    pruefe("15 am Ende ist die Liste nicht leer", #E.Liste(), 0)
    pruefe("15 am Ende sind es nicht die festen Rahmen", #Sp.RAHMEN, FEST)
    pruefe("15 die Bibliothek ist am Ende leer geworden", #E.Bibliothek(), 1)
end

-------------------------------------------------
-- 16. NACH ROLLEN SORTIEREN (0.144.0)
--     "für custom windows brauch ich auch die Heiler-Tank-DD-
--     Sortieroption"
-------------------------------------------------
do
    local G = S.rahmen.gruppe
    welt.schlachtzug = false; welt.gruppe = 5
    welt.vorhanden = {player = true, party1 = true, party2 = true,
        party3 = true, party4 = true}
    welt.rollen = {player = "DAMAGER", party1 = "HEALER", party2 = "TANK",
        party3 = "DAMAGER", party4 = "TANK"}
    local k = E.Neu("Sortiert", "leer"); Kampf.Nachholen()
    Feuern("GROUP_ROSTER_UPDATE"); Kampf.Nachholen()
    pruefe("16 Vorgabe: unsortiert", E.Finden(k)["rollen"], nil)
    pruefe("16 ohne Haken", Belegt(k), "player,party1,party2,party3,party4")
    -- Die Gruppe selbst sortiert NICHT -- das eigene Fenster hat
    -- seinen eigenen Haken.
    G.RollenStellen(false)
    G.FolgeStellen({"TANK", "HEALER", "DAMAGER"})
    pruefe("16 Haken setzen", E.Stellen(k, "rollen", true), true)
    Kampf.Nachholen()
    pruefe("16 Tank, Heiler, Schaden", Belegt(k),
        "party2,party4,party1,player,party3")
    -- Die Reihenfolge der Rollen ist die der Gruppe.
    G.FolgeStellen({"HEALER", "DAMAGER", "TANK"})
    E.Aufbauen(); Kampf.Nachholen()
    pruefe("16 Heiler, Schaden, Tank", Belegt(k),
        "party1,player,party3,party2,party4")
    G.FolgeStellen({"TANK", "HEALER", "DAMAGER"})
    -- Mit dem Filter zusammen: nur Heiler und Tanks gibt es so nicht,
    -- aber "alle" sortiert und "tanks" bleibt, was es war.
    E.Stellen(k, "wer", "tanks"); Kampf.Nachholen()
    pruefe("16 Filter Tanks, sortiert", Belegt(k), "party2,party4")
    E.Stellen(k, "wer", "alle"); Kampf.Nachholen()
    -- EINE Rolle unlesbar: die Liste bleibt, wie sie kam.
    welt.rollenGeheim = {party3 = true}
    E.Aufbauen(); Kampf.Nachholen()
    pruefe("16 eine unlesbare Rolle sortiert trotzdem", Belegt(k),
        "player,party1,party2,party3,party4")
    welt.rollenGeheim = nil
    -- Ein Rollenwechsel ordnet um.
    welt.rollen["player"] = "TANK"
    Feuern("PLAYER_ROLES_ASSIGNED"); Kampf.Nachholen()
    pruefe("16 nach dem Rollenwechsel", Belegt(k),
        "player,party2,party4,party1,party3")
    -- Haken wieder weg.
    E.Stellen(k, "rollen", false); Kampf.Nachholen()
    pruefe("16 Haken weg", Belegt(k), "player,party1,party2,party3,party4")
    pruefe("16 falsche Art", E.Stellen(k, "rollen", "ja"), false)
    -- Die Lasche hat den Haken.
    F.Oeffnen("eigen")
    local fach = F.seiten["allgemein"].inhalt._sanaLaschenFaecher["eigen"]
    local haken = fach and Stube.Bausteine(fach.inhalt, "haken", "Nach Rollen sortieren") or {}
    pruefe("16 Haken auf der Lasche", #haken, 1)
    local hoch = fach and fach.inhalt:GetHeight()
    wahr("16 die Lasche ist höher als 440: " .. tostring(hoch),
        type(hoch) == "number" and hoch <= 440)
    E.Loeschen(k)
    welt.gruppe = 0; welt.vorhanden = {player = true}; welt.rollen = nil
    Feuern("GROUP_ROSTER_UPDATE"); Kampf.Nachholen()
end

-------------------------------------------------
-- 17. SCHLACHTZUGSGRUPPEN (0.145.0)
-------------------------------------------------
do
    local m, text = E.GruppenLesen("2, 1;9 x 2")
    pruefe("17 gelesen", text, "1,2")
    wahr("17 Menge", type(m) == "table" and m[1] and m[2] and not m[9])
    pruefe("17 leer heisst alle", (E.GruppenLesen("")), nil)
    pruefe("17 nur Unsinn heisst alle", select(2, E.GruppenLesen("abc 0 9")), "")
    welt.schlachtzug = true; welt.gruppe = 12
    welt.vorhanden = {player = true}
    for i = 1, 12 do welt.vorhanden["raid" .. i] = true end
    local k = E.Neu("Gruppen", "leer"); Kampf.Nachholen()
    Feuern("GROUP_ROSTER_UPDATE"); Kampf.Nachholen()
    local alle = {}
    for i = 1, 12 do alle[i] = "raid" .. i end
    pruefe("17 ohne Feld alle zwoelf", Belegt(k), table.concat(alle, ","))
    -- Gruppe 2 sind raid6..raid10 (die Attrappe: ceil(i / 5)).
    pruefe("17 stellen", E.Stellen(k, "gruppen", "2"), true)
    Kampf.Nachholen()
    pruefe("17 gespeichert", E.Finden(k)["gruppen"], "2")
    pruefe("17 nur Gruppe 2", Belegt(k), "raid6,raid7,raid8,raid9,raid10")
    E.Stellen(k, "gruppen", "3 1"); Kampf.Nachholen()
    pruefe("17 gesaeubert", E.Finden(k)["gruppen"], "1,3")
    pruefe("17 Gruppen 1 und 3", Belegt(k),
        "raid1,raid2,raid3,raid4,raid5,raid11,raid12")
    -- Leer: wieder alle.
    E.Stellen(k, "gruppen", ""); Kampf.Nachholen()
    pruefe("17 leer zeigt alle", Belegt(k), table.concat(alle, ","))
    pruefe("17 falsche Art", E.Stellen(k, "gruppen", 2), false)
    -- Die Gruppe nicht lesbar: das Mitglied bleibt stehen.
    E.Stellen(k, "gruppen", "2"); Kampf.Nachholen()
    local alt = u.GetRaidRosterInfo
    u.GetRaidRosterInfo = function() return nil end
    E.Aufbauen(); Kampf.Nachholen()
    pruefe("17 unlesbar bleibt stehen", Belegt(k), table.concat(alle, ","))
    u.GetRaidRosterInfo = alt
    -- In der 5er-Gruppe gilt das Feld nicht.
    welt.schlachtzug = false; welt.gruppe = 5
    welt.vorhanden = {player = true, party1 = true, party2 = true,
        party3 = true, party4 = true}
    Feuern("GROUP_ROSTER_UPDATE"); Kampf.Nachholen()
    pruefe("17 5er-Gruppe ungefiltert", Belegt(k),
        "player,party1,party2,party3,party4")
    -- Das Feld auf der Lasche, und die Lasche bleibt in der Hoehe.
    F.Oeffnen("eigen")
    local fach = F.seiten["allgemein"].inhalt._sanaLaschenFaecher["eigen"]
    local feld = fach and Stube.Bausteine(fach.inhalt, "kasten",
        "Schlachtzugsgruppen (leer = alle)") or {}
    pruefe("17 Feld auf der Lasche", #feld, 1)
    local hoch = fach and fach.inhalt:GetHeight()
    wahr("17 die Lasche ist höher als 440: " .. tostring(hoch),
        type(hoch) == "number" and hoch <= 440)
    wahr("17 der Bericht nennt die Gruppen nicht",
        table.concat(E.Bericht(), "\n"):find("Gruppen: 2", 1, true) ~= nil)
    E.Loeschen(k)
    welt.gruppe = 0; welt.vorhanden = {player = true}
    Feuern("GROUP_ROSTER_UPDATE"); Kampf.Nachholen()
end

-------------------------------------------------
-- 18. AM REITER ZIEHEN (0.151.0)
--     "noch eine Komfortfunktion: Fenster an den Titelleisten ziehbar
--     machen"
-------------------------------------------------
do
    local Vs = S.kern.verschieben
    welt.schlachtzug = false; welt.gruppe = 5
    welt.vorhanden = {player = true, party1 = true, party2 = true,
        party3 = true, party4 = true}
    local k = E.Neu("Ziehbar", "leer"); Kampf.Nachholen()
    Feuern("GROUP_ROSTER_UPDATE"); Kampf.Nachholen()
    E.Stellen(k, "titel", true); Kampf.Nachholen()
    local halter = E.bau[k].halter
    local r = halter.sanaReiter
    wahr("18 kein Reiter", type(r) == "table" and r:IsShown())
    if type(r) == "table" then
        local start, stopp = r._skripte.OnDragStart, r._skripte.OnDragStop
        wahr("18 kein Ziehen am Reiter", type(start) == "function" and type(stopp) == "function")
        -- Die Attrappe bewegt nichts; gezählt wird, was der Halter hört.
        local bewegt, gehalten = 0, 0
        halter.StartMoving = function() bewegt = bewegt + 1 end
        halter.StopMovingOrSizing = function() gehalten = gehalten + 1 end
        E.Finden(k)["position"] = nil
        halter:ClearAllPoints()
        halter:SetPoint("TOPLEFT", u.UIParent, "TOPLEFT", 321, -123)
        if start and stopp then
            start(r); stopp(r)
            pruefe("18 der Halter wurde nicht bewegt", bewegt, 1)
            pruefe("18 das Ziehen wurde nicht beendet", gehalten, 1)
            local pos = E.Finden(k)["position"]
            wahr("18 die Lage wurde nicht gemerkt", type(pos) == "table")
            if type(pos) == "table" then
                pruefe("18 gemerkter Punkt", pos[1], "TOPLEFT")
                pruefe("18 gemerktes x", pos[3], 321)
                pruefe("18 gemerktes y", pos[4], -123)
            end
            -- IM KAMPF fängt der Zug nicht an -- und das Loslassen
            -- danach schreibt nichts.
            welt.kampf = true
            E.Finden(k)["position"] = nil
            start(r); stopp(r)
            pruefe("18 im Kampf bewegt", bewegt, 1)
            pruefe("18 im Kampf beendet, was nie begann", gehalten, 1)
            pruefe("18 im Kampf gemerkt", E.Finden(k)["position"], nil)
            welt.kampf = false
        end
        -- Der Griff des Bearbeitungsmodus schreibt über dieselbe Stelle.
        halter:ClearAllPoints()
        halter:SetPoint("CENTER", u.UIParent, "CENTER", 7, 8)
        E.bau[k].griff._skripte.OnDragStart(E.bau[k].griff)
        E.bau[k].griff._skripte.OnDragStop(E.bau[k].griff)
        pruefe("18 der Griff merkt nicht mehr", E.Finden(k)["position"][3], 7)
        pruefe("18 V.LageMerken auf einem fremden Rahmen", Vs.LageMerken({}), false)
    end
    -- Auch Tanks und Begleiter bekommen ihren Reiter aus V.Reiter.
    local q = io.open(WURZEL .. "/Kern/Verschieben.lua"):read("*a")
    wahr("18 der Reiter nimmt keine Maus", q:find("r:EnableMouse(true)", 1, true) ~= nil)
    E.Loeschen(k)
    welt.gruppe = 0; welt.vorhanden = {player = true}
    Feuern("GROUP_ROSTER_UPDATE"); Kampf.Nachholen()
end

print("---- eigen_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
