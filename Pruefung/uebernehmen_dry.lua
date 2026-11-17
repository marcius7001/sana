--[==[
Trockenlauf 0.142.0: das Geerbte als Eigenes übernehmen (Sp.Uebernehmen).

Verlangt: "wenn ich Eigenschaften vererbe und die Vererbung auflöse,
möchte ich die Möglichkeit haben, die vererbten Werte als eigen
festzulegen".

  1. Ohne Erbe: nichts zu übernehmen. Unbekanntes wird abgewiesen.
  2. Vorlage: nach dem Übernehmen erbt der Rahmen nicht mehr, zeigt
     aber die Maße und Indikatoren der Quelle -- als KOPIE: eine
     Änderung an der Quelle kommt nicht mehr an, und umgekehrt.
  3. Aussehen (der Eckradius) ebenso.
  4. Klickbelegung ebenso -- und die Tabelle des Rahmens bleibt
     DIESELBE Tabelle (sie hängt auch im Klickprofil).
  5. Eine Kette: übernommen wird vom ENDE der Kette.
  6. Zum Vergleich: "eigen" in der Auswahl löst nur -- der Rahmen steht
     danach auf seinen alten eigenen Werten.
  7. Die Seite: je Zeile ein Knopf, gesperrt ohne Erbe; er übernimmt.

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
local welt = {
    print = function(...) gedruckt[#gedruckt + 1] = table.concat({...}, " ") end,
    gruppe = 0, leben = 70, lebenMax = 100,
    name = "Nolaf", reich = "Thrall", klasse = "PRIEST", kraftTyp = 0,
    kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
    verbunden = true, rolle = "DAMAGER",
    vorhanden = {player = true},
}
local S, u = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)
for _, f in ipairs(welt.rahmen or {}) do
    for _, e in ipairs({"PLAYER_LOGIN", "PLAYER_ENTERING_WORLD"}) do
        if f._ereignisse and f._ereignisse[e] and f._skripte
            and f._skripte.OnEvent then
            pcall(f._skripte.OnEvent, f, e)
        end
    end
end
local Sp, V, Z = S.kern.speicher, S.kern.vorlage, S.klick
local Kampf = S.kern.kampf
local F = S.oberflaeche.fenster
wahr("0 kein Sp.Uebernehmen", type(Sp.Uebernehmen) == "function")
if type(Sp.Uebernehmen) ~= "function" then print("1 Fehler") os.exit(1) end

-------------------------------------------------
-- 1.
-------------------------------------------------
pruefe("1 ohne Erbe", (Sp.Uebernehmen("fokus", "vorlage")), false)
pruefe("1 unbekannter Rahmen", (Sp.Uebernehmen("quatsch", "vorlage")), false)
pruefe("1 unbekannter Bereich", (Sp.Uebernehmen("fokus", "quatsch")), false)
pruefe("1 nil", (Sp.Uebernehmen(nil, nil)), false)

-------------------------------------------------
-- 2. Die Vorlage
-------------------------------------------------
do
    -- Der Fokus hat EIGENES, das Ziel anderes.
    V.MassSetzen("fokus", "breite", 77)
    V.MassSetzen("ziel", "breite", 155)
    V.MassSetzen("ziel", "hoehe", 51)
    local zahlZiel = #(V.Holen("ziel").indikatoren or {})
    wahr("2 INSTRUMENT: das Ziel hat keine Indikatoren", zahlZiel > 0)
    -- Etwas, das NUR der Fokus hat: nach dem Übernehmen ist es weg --
    -- sonst bliebe ein Rest des Alten im Neuen.
    V.Holen("fokus")
    Sp.db["vorlagen"]["fokus"]["nurHier"] = 1
    pruefe("2 erben", (Sp.Erben("fokus", "vorlage", "ziel")), true)
    pruefe("2 geerbt: Breite", V.Holen("fokus").breite, 155)
    local ok, von = Sp.Uebernehmen("fokus", "vorlage")
    pruefe("2 übernehmen", ok, true)
    pruefe("2 die Quelle", von, "ziel")
    pruefe("2 erbt danach noch", Sp.ErbtVon("fokus", "vorlage"), nil)
    pruefe("2 Breite übernommen", V.Holen("fokus").breite, 155)
    pruefe("2 Höhe übernommen", V.Holen("fokus").hoehe, 51)
    pruefe("2 ein Rest der alten eigenen Vorlage bleibt",
        Sp.db["vorlagen"]["fokus"]["nurHier"], nil)
    pruefe("2 Indikatoren übernommen", #(V.Holen("fokus").indikatoren or {}), zahlZiel)
    wahr("2 dieselbe Tabelle wie die Quelle",
        Sp.db["vorlagen"]["fokus"] ~= Sp.db["vorlagen"]["ziel"]
        and Sp.db["vorlagen"]["fokus"].indikatoren
            ~= Sp.db["vorlagen"]["ziel"].indikatoren
        and Sp.db["vorlagen"]["fokus"].indikatoren[1]
            ~= Sp.db["vorlagen"]["ziel"].indikatoren[1])
    -- Unabhängig, in beide Richtungen.
    V.MassSetzen("ziel", "breite", 199)
    pruefe("2 eine Änderung an der Quelle kommt noch an", V.Holen("fokus").breite, 155)
    V.MassSetzen("fokus", "breite", 88)
    pruefe("2 eine Änderung hier ändert die Quelle", V.Holen("ziel").breite, 199)
    pruefe("2 zweimal übernehmen", (Sp.Uebernehmen("fokus", "vorlage")), false)
end

-------------------------------------------------
-- 3. Das Aussehen
-------------------------------------------------
do
    Sp.Rahmenteil("fokus", "aussehen")["radius"] = 1
    Sp.Rahmenteil("ziel", "aussehen")["radius"] = 9
    Sp.Erben("fokus", "aussehen", "ziel")
    pruefe("3 geerbt", Sp.Rahmenteil("fokus", "aussehen")["radius"], 9)
    pruefe("3 übernehmen", (Sp.Uebernehmen("fokus", "aussehen")), true)
    pruefe("3 erbt danach noch", Sp.ErbtVon("fokus", "aussehen"), nil)
    pruefe("3 der Radius", Sp.Rahmenteil("fokus", "aussehen")["radius"], 9)
    Sp.Rahmenteil("ziel", "aussehen")["radius"] = 2
    pruefe("3 unabhängig", Sp.Rahmenteil("fokus", "aussehen")["radius"], 9)
end

-------------------------------------------------
-- 4. Die Klickbelegung
-------------------------------------------------
do
    while #Z.Liste("fokus") > 0 do Z.Entfernen("fokus", 1) end
    while #Z.Liste("ziel") > 0 do Z.Entfernen("ziel", 1) end
    Z.Hinzufuegen("fokus", {["taste"] = 5, ["vorsatz"] = "", ["art"] = "ziel"})
    Z.Hinzufuegen("ziel", {["taste"] = 1, ["vorsatz"] = "", ["art"] = "ziel"})
    Z.Hinzufuegen("ziel", {["taste"] = 2, ["vorsatz"] = "shift-", ["art"] = "menue"})
    Kampf.Nachholen()
    local eigeneTabelle = Sp.db["rahmen"]["fokus"]["klick"]
    wahr("4 INSTRUMENT: keine Klicktabelle", type(eigeneTabelle) == "table")
    Sp.Erben("fokus", "klick", "ziel")
    pruefe("4 geerbt: Zeilen", #Z.Liste("fokus"), 2)
    pruefe("4 übernehmen", (Sp.Uebernehmen("fokus", "klick")), true)
    pruefe("4 erbt danach noch", Sp.ErbtVon("fokus", "klick"), nil)
    pruefe("4 Zeilen", #Z.Liste("fokus"), 2)
    pruefe("4 zweite Zeile", Z.Liste("fokus")[2]["vorsatz"], "shift-")
    -- DIESELBE Tabelle wie vorher (sie hängt im Klickprofil), aber
    -- nicht die der Quelle.
    wahr("4 die Tabelle des Rahmens ist ausgetauscht worden",
        Sp.db["rahmen"]["fokus"]["klick"] == eigeneTabelle)
    wahr("4 die Liste ist die der Quelle", Z.Liste("fokus") ~= Z.Liste("ziel")
        and Z.Liste("fokus")[1] ~= Z.Liste("ziel")[1])
    Z.Entfernen("ziel", 1); Kampf.Nachholen()
    pruefe("4 unabhängig", #Z.Liste("fokus"), 2)
end

-------------------------------------------------
-- 5. Eine Kette: vom Ende
-------------------------------------------------
do
    V.MassSetzen("spieler", "breite", 222)
    Sp.Erben("ziel", "vorlage", "spieler")
    Sp.Erben("begleiter", "vorlage", "ziel")
    pruefe("5 INSTRUMENT: Kette", V.Holen("begleiter").breite, 222)
    local ok, von = Sp.Uebernehmen("begleiter", "vorlage")
    pruefe("5 übernehmen", ok, true)
    pruefe("5 vom Ende der Kette", von, "spieler")
    pruefe("5 Breite", V.Holen("begleiter").breite, 222)
    pruefe("5 das Ziel erbt nicht mehr vom Spieler", Sp.ErbtVon("ziel", "vorlage"),
        "spieler")
    Sp.Erben("ziel", "vorlage", nil)
end

-------------------------------------------------
-- 6. Zum Vergleich: "eigen" löst nur
-------------------------------------------------
do
    V.MassSetzen("zielziel", "breite", 66)
    Sp.Erben("zielziel", "vorlage", "spieler")
    pruefe("6 geerbt", V.Holen("zielziel").breite, 222)
    Sp.Erben("zielziel", "vorlage", nil)
    pruefe("6 lösen bringt nicht die alten eigenen Werte", V.Holen("zielziel").breite, 66)
end

-------------------------------------------------
-- 7. Die Seite
-------------------------------------------------
do
    pruefe("7 die Seite öffnet nicht", F.Oeffnen("vererbung"), true)
    local seite = F.seiten["vererbung"]
    local inh = seite.inhalt
    local knoepfe = Stube.Bausteine(inh, "knopf", "Als eigen übernehmen")
    pruefe("7 Knöpfe", #knoepfe, #Sp.ERBBAR)
    -- Das Unitframe wählen, wie der Nutzer es tut: über die Auswahl.
    local wahl = Stube.Bausteine(inh, "liste", "Unitframe")[1]
    wahr("7 keine Auswahl des Unitframes", wahl ~= nil and wahl.liste ~= nil)
    if wahl and wahl.liste then wahl.liste:Klicken("zielziel") end
    pruefe("7 INSTRUMENT: gewählt", F.Rahmen(), "zielziel")
    F.Alles(inh)
    for i, b in ipairs(knoepfe) do
        pruefe("7 ohne Erbe nicht gesperrt (" .. i .. ")", b._gesperrt, true)
    end
    -- Die Reihenfolge der Knöpfe ist die von Sp.ERBBAR.
    local nr = nil
    for i, was in ipairs(Sp.ERBBAR) do if was == "vorlage" then nr = i end end
    Sp.Erben("zielziel", "vorlage", "spieler"); F.Alles(inh)
    pruefe("7 mit Erbe gesperrt", knoepfe[nr]._gesperrt, false)
    for i, b in ipairs(knoepfe) do
        if i ~= nr then
            pruefe("7 der Knopf eines anderen Bereichs ist frei (" .. i .. ")",
                b._gesperrt, true)
        end
    end
    local k = knoepfe[nr].knopf
    k._skripte.OnClick(k); Kampf.Nachholen()
    pruefe("7 der Knopf löst nicht", Sp.ErbtVon("zielziel", "vorlage"), nil)
    pruefe("7 der Knopf übernimmt nicht", V.Holen("zielziel").breite, 222)
    pruefe("7 nach dem Übernehmen nicht wieder gesperrt", knoepfe[nr]._gesperrt, true)
end

print(fehler == 0 and "---- uebernehmen_dry: alles gut"
    or ("---- uebernehmen_dry: " .. fehler .. " Fehler"))
os.exit(fehler == 0 and 0 or 1)
