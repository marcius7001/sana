--[==[
Trockenlauf 0.152.0: der Rang nach der Stufe des Ziels.

Gemeldet: "ein Spieler, der 12 Level unter mir ist, kann meine
Verjüngung mit max. Rang nicht annehmen, weil er zu klein ist."

  1. Die Ränge kommen aus dem Zauberbuch, nach Lernstufe geordnet.
  2. Z.RangFuer: der höchste Rang, dessen Lernstufe höchstens
     Z.RANG_ABSTAND über der Stufe des Charakters liegt; passt der
     höchste, nil (der blosse Name, wie bisher).
  3. Nur an Token mit festem Charakter -- nicht an Ziel und Fokus.
  4. Nicht lesbar heisst: wie bisher der höchste.
  5. Am Knopf: der Makrotext trägt den Rang; ein fest gewählter Rang
     und eine Zeile ohne "Max. Rang" bleiben unberührt.
  6. Ein anderer Charakter auf dem Knopf, ein Aufstieg, ein neu
     gelernter Rang: der Knopf zieht nach -- und nur dann.
  7. Abgeschaltet gilt wieder der blosse Name.
  8. Der Haken auf der Seite und der Bericht.

WAS DIE ATTRAPPE NICHT KANN: wirken. Ob Forever genau zehn Stufen
zulässt, misst nur das Spiel (/sana rang druckt, was Sana daraus macht).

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

-- Verjüngung: fünf Ränge, gelernt mit 8, 14, 20, 26, 32. Dazu ein
-- Zauber ohne Ränge.
local LERN = {[139] = 8, [6074] = 14, [6075] = 20, [6076] = 26, [6077] = 32,
    [61295] = 10}
local welt = {print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
    name = "Nolaf", klasse = "PRIEST", kraftTyp = 0, kraftToken = "MANA",
    zeiger = {0, 0}, keineVorlagen = KARG, verbunden = true, rolle = "HEALER",
    zauber = {[139] = "Verjüngung", [6074] = "Verjüngung", [6075] = "Verjüngung",
        [6076] = "Verjüngung", [6077] = "Verjüngung", [61295] = "Flutwelle"},
    untertitel = {[139] = "Rang 1", [6074] = "Rang 2", [6075] = "Rang 3",
        [6076] = "Rang 4", [6077] = "Rang 5"},
    zauberBekannt = {}, zauberImBuch = {},
    -- Im Buch NICHT in der Reihenfolge der Ränge.
    zauberbuch = {{name = "Heilig", eintraege = {
        {kennung = 6076, name = "Verjüngung", rang = "Rang 4"},
        {kennung = 139, name = "Verjüngung", rang = "Rang 1"},
        {kennung = 6077, name = "Verjüngung", rang = "Rang 5"},
        {kennung = 6074, name = "Verjüngung"},      -- Rang wird nachgefragt
        {kennung = 6075, name = "Verjüngung", rang = "Rang 3"},
        {kennung = 61295, name = "Flutwelle"},
    }}},
    vorhanden = {player = true, party1 = true, party2 = true, party3 = true,
        party4 = true, target = true},
}
for k in pairs(LERN) do welt.zauberBekannt[k] = true; welt.zauberImBuch[k] = true end
local S, u = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)
local lernRufe = 0
u.C_Spell.GetSpellLevelLearned = function(kennung)
    lernRufe = lernRufe + 1
    return LERN[kennung]
end
local STUFE = {player = 36, party1 = 36, party2 = 24, party3 = 12, party4 = 1,
    target = 5}
u.UnitLevel = function(einheit) return STUFE[einheit] or 36 end
local function Feuern(e, ...)
    local liste = {}
    for i, f in ipairs(welt.rahmen or {}) do liste[i] = f end
    for _, f in ipairs(liste) do
        if f._ereignisse and f._ereignisse[e] and f._skripte and f._skripte.OnEvent then
            pcall(f._skripte.OnEvent, f, e, ...)
        end
    end
end
Feuern("ADDON_LOADED", "Sana")
Feuern("PLAYER_LOGIN")
Feuern("PLAYER_ENTERING_WORLD")
Feuern("GROUP_ROSTER_UPDATE")
local Kampf = S.kern.kampf
Kampf.Nachholen()
local Z, K = S.klick, S.rahmen.knopf
wahr("0 Z.RangFuer fehlt", type(Z.RangFuer) == "function")
pruefe("0 der Abstand", Z.RANG_ABSTAND, 10)
pruefe("0 Vorgabe: an", Z.RangNachStufe(), true)
Z.RaengeVergessen()

-- 2. Z.RangFuer. Grenze = Stufe + 10.
pruefe("2 Stufe 36: der höchste passt", (Z.RangFuer(6077, "party1")), nil)
pruefe("2 Stufe 24 (Grenze 34): der höchste passt", (Z.RangFuer(6077, "party2")), nil)
STUFE.party2 = 21      -- Grenze 31: Rang 5 (32) nicht mehr, Rang 4 (26) ja
pruefe("2 Stufe 21: Rang 4", (Z.RangFuer(6077, "party2")), "Verjüngung(Rang 4)")
STUFE.party2 = 22      -- Grenze 32: Rang 5 gerade noch
pruefe("2 Stufe 22: genau an der Grenze passt der höchste", (Z.RangFuer(6077, "party2")), nil)
pruefe("2 Stufe 12 (Grenze 22): Rang 3", (Z.RangFuer(6077, "party3")), "Verjüngung(Rang 3)")
pruefe("2 Stufe 1 (Grenze 11): Rang 1", (Z.RangFuer(6077, "party4")), "Verjüngung(Rang 1)")
-- Der nachgefragte Untertitel (6074 steht ohne Rang im Buch).
STUFE.party3 = 5       -- Grenze 15: Rang 2 (14)
pruefe("2 Stufe 5: Rang 2, Untertitel nachgefragt", (Z.RangFuer(6077, "party3")),
    "Verjüngung(Rang 2)")
STUFE.party3 = 12
-- Gleich, mit welchem Rang gefragt wird: gemeint ist der Zauber.
pruefe("2 mit Rang 1 gefragt", (Z.RangFuer(139, "party3")), "Verjüngung(Rang 3)")
-- Ein Zauber ohne Ränge.
pruefe("2 ein Zauber ohne Ränge", (Z.RangFuer(61295, "party4")), nil)
pruefe("2 eine Kennung, die es nicht gibt", (Z.RangFuer(999999, "party4")), nil)
-- Gemerkt: das Buch wird nicht je Frage neu gelesen.
local vorher = lernRufe
for _ = 1, 20 do Z.RangFuer(6077, "party3") end
pruefe("2 das Buch wird je Frage neu gelesen", lernRufe, vorher)

-- 3. Nur feste Token.
for _, token in ipairs({"target", "focus", "targettarget", "boss1", "party1target",
    "mouseover", "", "raid"}) do
    pruefe("3 " .. token .. " gilt als fest", Z.FesterToken(token), false)
end
for _, token in ipairs({"player", "pet", "party3", "raid40", "partypet2", "raidpet17"}) do
    pruefe("3 " .. token .. " gilt nicht als fest", Z.FesterToken(token), true)
end
pruefe("3 am Ziel der höchste, auch bei Stufe 5", (Z.RangFuer(6077, "target")), nil)

-- 4. Nicht lesbar.
do
    local alt = u.UnitLevel
    u.UnitLevel = function() return -1 end
    pruefe("4 Stufe unbekannt (-1)", (Z.RangFuer(6077, "party4")), nil)
    u.UnitLevel = function() return "GEHEIM" end
    pruefe("4 Stufe geheim", (Z.RangFuer(6077, "party4")), nil)
    u.UnitLevel = alt
    -- Eine Lernstufe fehlt: der Rang zählt nicht mit.
    LERN[6076] = nil
    Z.RaengeVergessen()
    STUFE.party2 = 21
    pruefe("4 Rang ohne Lernstufe wird übergangen", (Z.RangFuer(6077, "party2")),
        "Verjüngung(Rang 3)")
    LERN[6076] = 26
    Z.RaengeVergessen()
end

-- 5. Am Knopf.
local function Knopf(einheit)
    for k in pairs(K.alle) do
        if k.rahmen == "gruppe" and k.zustand.charakter == einheit then return k end
    end
end
local function Makro(k, attribut) return k and k:GetAttribute(attribut) end
do
    local liste = Z.Liste("gruppe")
    for i = #liste, 1, -1 do liste[i] = nil end
    liste[1] = {taste = 1, vorsatz = "", art = "zauber", zauber = 6077,
        hoechsterRang = true}
    liste[2] = {taste = 2, vorsatz = "", art = "zauber", zauber = 6077}
    liste[3] = {taste = 3, vorsatz = "", art = "zauber", zauber = 61295,
        hoechsterRang = true}
    STUFE.party2, STUFE.party3 = 21, 12
    Z.AlleAnwenden(); Kampf.Nachholen()
    local k1, k2, k3 = Knopf("party1"), Knopf("party2"), Knopf("party3")
    wahr("5 Knöpfe fehlen", k1 and k2 and k3)
    local function Text(k, n) return tostring(Makro(k, "macrotext" .. n)) end
    wahr("5 Stufe 36: der blosse Name: " .. Text(k1, 1),
        Text(k1, 1):find("] Verjüngung\n", 1, true) ~= nil)
    wahr("5 Stufe 21: Rang 4: " .. Text(k2, 1),
        Text(k2, 1):find("Verjüngung(Rang 4)", 1, true) ~= nil)
    wahr("5 Stufe 12: Rang 3: " .. Text(k3, 1),
        Text(k3, 1):find("Verjüngung(Rang 3)", 1, true) ~= nil)
    -- Ein fest gewählter Rang bleibt, wie er gewählt ist.
    wahr("5 fester Rang verändert: " .. Text(k3, 2),
        Text(k3, 2):find("Verjüngung(Rang 5)", 1, true) ~= nil)
    wahr("5 Zauber ohne Rang verändert: " .. Text(k3, 3),
        Text(k3, 3):find("] Flutwelle\n", 1, true) ~= nil)
    -- Die Seite und der Bericht deuten ohne Einheit: der blosse Name.
    pruefe("5 Deuten ohne Einheit", Z.Deuten(liste[1]).name, "Verjüngung")
    pruefe("5 Deuten mit Einheit", Z.Deuten(liste[1], "party3").name, "Verjüngung(Rang 3)")

    -- 6. Nachziehen.
    local gesetzt = 0
    local roh = k3.SetAttribute
    -- Gezählt wird die KLICKBELEGUNG; "unit" setzt die Gruppe bei jeder
    -- Rosteränderung selbst.
    k3.SetAttribute = function(self, a, w)
        if type(a) == "string" and a:find("macrotext", 1, true) then gesetzt = gesetzt + 1 end
        return roh(self, a, w)
    end
    Feuern("GROUP_ROSTER_UPDATE"); Kampf.Nachholen()
    S.rahmen.knopf.AlleAuffrischen(); Kampf.Nachholen()
    pruefe("6 ohne Änderung wurde neu gesetzt", gesetzt, 0)
    STUFE.party3 = 30
    Feuern("UNIT_LEVEL", "party3"); Kampf.Nachholen()
    wahr("6 nach dem Aufstieg nicht neu gesetzt", gesetzt > 0)
    wahr("6 nach dem Aufstieg der blosse Name: " .. Text(k3, 1),
        Text(k3, 1):find("] Verjüngung\n", 1, true) ~= nil)
    -- Im Kampf wird aufgeschoben.
    welt.kampf = true
    STUFE.party3 = 12
    local davor = gesetzt
    Feuern("UNIT_LEVEL", "party3")
    pruefe("6 im Kampf gesetzt", gesetzt, davor)
    welt.kampf = false; Kampf.Nachholen()
    wahr("6 nach dem Kampf nachgeholt: " .. Text(k3, 1),
        Text(k3, 1):find("Verjüngung(Rang 3)", 1, true) ~= nil)
    -- Ein neu gelernter Rang (Lernstufe 22) schiebt sich dazwischen.
    welt.zauber[25315] = "Verjüngung"; welt.untertitel[25315] = "Rang 3b"
    LERN[25315] = 22
    table.insert(welt.zauberbuch[1].eintraege, {kennung = 25315, name = "Verjüngung",
        rang = "Rang 3b"})
    Feuern("SPELLS_CHANGED"); Kampf.Nachholen()
    wahr("6 der neu gelernte Rang gilt nicht: " .. Text(k3, 1),
        Text(k3, 1):find("Verjüngung(Rang 3b)", 1, true) ~= nil)
    k3.SetAttribute = roh

    -- 7. Abgeschaltet.
    pruefe("7 abschalten", Z.RangNachStufeSetzen(false), true)
    Kampf.Nachholen()
    pruefe("7 aus", Z.RangNachStufe(), false)
    wahr("7 abgeschaltet steht noch ein Rang: " .. Text(k3, 1),
        Text(k3, 1):find("] Verjüngung\n", 1, true) ~= nil)
    pruefe("7 RangFuer abgeschaltet", (Z.RangFuer(6077, "party3")), nil)
    Z.RangNachStufeSetzen(true); Kampf.Nachholen()
    wahr("7 wieder an: " .. Text(k3, 1),
        Text(k3, 1):find("Verjüngung(Rang 3b)", 1, true) ~= nil)
end

-- 8. Die Seite und der Bericht.
do
    local F = S.oberflaeche.fenster
    pruefe("8 die Seite öffnet", F.Oeffnen("klick"), true)
    local inhalt = F.seiten["klick"].inhalt
    local haken = Stube.Bausteine(inhalt, "haken", "Rang an die Stufe des Ziels anpassen")
    pruefe("8 ein Haken auf der Seite", #haken, 1)
    pruefe("8 der Regler für das Mausrad steht noch da",
        #Stube.Bausteine(inhalt, "regler", "Mausrad"), 1)
    wahr("8 der Bericht wirft", (pcall(Z.RangBericht)))
    local text = table.concat(Z.RangBericht(), "\n")
    wahr("8 der Bericht nennt den gewählten Rang nicht",
        text:find("party3 (Stufe 12): Verjüngung(Rang 3b)", 1, true) ~= nil)
    wahr("8 der Bericht nennt die Lernstufen nicht",
        text:find("Lernstufen 8, 14, 20, 22, 26, 32", 1, true) ~= nil)
    wahr("8 der Bericht sagt nicht, dass der Abstand zu messen ist",
        text:find("zu messen", 1, true) ~= nil)
end

-- 9. Der Bufftracker wählt den Rang genauso (0.157.0).
-- Gefragt: "benutzt der Bufftracker immer max Rang und können wir dort
-- ebenfalls die Downgrade-Automatik ... einbauen".
do
    local B = S.module.bufftracker
    wahr("9 M.Zauber fehlt", type(B) == "table" and type(B.Zauber) == "function")
    wahr("9 Z.RangFuerName fehlt", type(Z.RangFuerName) == "function")
    STUFE.party1, STUFE.party3, STUFE.party4 = 36, 12, 1
    pruefe("9 hohe Stufe: der blosse Name", B.Zauber("Verjüngung", "party1"), "Verjüngung")
    wahr("9 Stufe 12 ohne Rang: " .. tostring(B.Zauber("Verjüngung", "party3")),
        tostring(B.Zauber("Verjüngung", "party3")):find("^Verjüngung%(Rang 3") ~= nil)
    pruefe("9 Stufe 1: Rang 1", B.Zauber("Verjüngung", "party4"), "Verjüngung(Rang 1)")
    pruefe("9 ein Buff ohne Ränge im Buch", B.Zauber("Gibtesnicht", "party4"), "Gibtesnicht")
    pruefe("9 kein fester Charakter", B.Zauber("Verjüngung", "target"), "Verjüngung")
    pruefe("9 ohne Charakter", B.Zauber("Verjüngung", nil), "Verjüngung")
    -- nach Kennung und nach Name: dieselbe Antwort
    pruefe("9 Name und Kennung einig", (Z.RangFuerName("Verjüngung", "party4")),
        (Z.RangFuer(6077, "party4")))
    -- derselbe Schalter
    Z.RangNachStufeSetzen(false); Kampf.Nachholen()
    pruefe("9 abgeschaltet: der blosse Name", B.Zauber("Verjüngung", "party4"), "Verjüngung")
    Z.RangNachStufeSetzen(true); Kampf.Nachholen()
    -- ohne die Klickzauber fällt er auf den Namen zurück
    local merk = Z.RangFuerName
    Z.RangFuerName = nil
    pruefe("9 ohne Rangwahl: der blosse Name", B.Zauber("Verjüngung", "party4"), "Verjüngung")
    Z.RangFuerName = function() error("wirft") end
    pruefe("9 wirft die Rangwahl: der blosse Name", B.Zauber("Verjüngung", "party4"), "Verjüngung")
    Z.RangFuerName = merk

    -- Am Knopf: der Zauber kommt aus M.Zauber, für den Charakter am Knopf.
    local q = assert(io.open(WURZEL .. "/Module/Bufftracker.lua", "rb")):read("*a"):gsub("\r\n", "\n")
    wahr("9 der Knopf fragt M.Zauber für seinen Charakter",
        q:find('local zauber = e and M.Zauber(e.buff, e.einheiten[1]) or nil', 1, true) ~= nil
        and q:find('W.Gelingt(k.SetAttribute, k, "spell", zauber)', 1, true) ~= nil)
    wahr("9 der blosse Buffname steht nicht mehr am Attribut",
        q:find('"spell", e and e.buff or nil', 1, true) == nil)
    -- Stufenwechsel stösst den Bufftracker an
    local rufe = 0
    local alt = B.Anstossen
    B.Anstossen = function(...) rufe = rufe + 1 return alt(...) end
    Feuern("UNIT_LEVEL", "party3")
    wahr("9 UNIT_LEVEL stösst den Bufftracker nicht an", rufe >= 1)
    B.Anstossen = alt
    wahr("9 der Bericht wirft", (pcall(B.Bericht)))
end

print(fehler == 0 and "---- klickrang_dry: alles gut"
    or ("---- klickrang_dry: " .. fehler .. " Fehler"))
os.exit(fehler == 0 and 0 or 1)
