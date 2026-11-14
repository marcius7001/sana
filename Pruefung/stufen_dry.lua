--[==[
Trockenlauf 0.113.0: Profile je Gruppengrösse (Kern/Vorlage.lua,
Rahmen/Gruppe.lua).

  1. Die Stufe folgt der Zahl der Plätze, die Vorschau zählt mit.
  2. Ohne eigenes Profil gilt überall die Grundvorlage.
  3. Ein eigenes Profil beginnt als KOPIE (Vorlage und Raster) und ist
     danach unabhängig: Änderungen treffen nur diese Stufe.
  4. Vererbung: eine Stufe ohne eigenes Profil nimmt das der
     nächstkleineren, die eines hat.
  5. Der Wechsel der Stufe erreicht Knöpfe und Module.
  6. Im Kampf wird nicht gewechselt; danach nachgeholt.
  7. Abschalten löscht nicht.
  8. Die Seite Gruppe stellt das Raster der Stufe.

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
    -- Nur die Zeilen zum Profil; die Begrüssung beim Laden zählt nicht.
    print = function(...)
        local z = table.concat({...}, " ")
        if z:find("Profil", 1, true) then gedruckt[#gedruckt + 1] = z end
    end,
    gruppe = 0, leben = 70, lebenMax = 100,
    name = "Nolaf", reich = "Thrall", klasse = "PRIEST", kraftTyp = 0,
    kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
    verbunden = true, rolle = "HEALER",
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
local G, V, Kampf, Sp = S.rahmen.gruppe, S.kern.vorlage, S.kern.kampf, S.kern.speicher
Kampf.Nachholen()
local function Vor(n) G.VorschauStellen(n); Kampf.Nachholen() end

-------------------------------------------------
-- 1. Die Stufe
-------------------------------------------------
pruefe("1 allein", G.Stufe(), 5)
for _, p in ipairs({{5, 5}, {6, 10}, {10, 10}, {11, 25}, {25, 25}, {26, 40}, {40, 40}}) do
    Vor(p[1])
    pruefe("1 Stufe bei " .. p[1] .. " Plätzen", G.Stufe(), p[2])
end

-------------------------------------------------
-- 2. Ohne eigenes Profil
-------------------------------------------------
local grund = V.Holen("gruppe")
for _, n in ipairs({5, 10, 25, 40}) do
    Vor(n)
    pruefe("2 bei " .. n .. " wirkt nicht die Grundstufe", G.WirksameStufe(), 5)
    wahr("2 bei " .. n .. " ist es nicht die Grundvorlage", V.Holen("gruppe") == grund)
    wahr("2 bei " .. n .. " ist es nicht das Grundraster", G.Raster() == G.Einstellung())
end
pruefe("2 ohne Profil wurde etwas gemeldet", #gedruckt, 0)

-------------------------------------------------
-- 3. Ein eigenes Profil für 25
-------------------------------------------------
Vor(25)
local b0, h0 = grund.breite, grund.hoehe
pruefe("3 lässt sich nicht anlegen", G.StufeSchalten(25, true), true)
Kampf.Nachholen()
wahr("3 nicht eigen", G.StufeEigen(25) and V.StufeEigen(25))
pruefe("3 wirksam", G.WirksameStufe(), 25)
pruefe("3 aktiv", G.AktiveStufe(), 25)
local v25 = V.Holen("gruppe")
wahr("3 die Vorlage ist noch die Grundvorlage", v25 ~= grund)
pruefe("3 die Kopie hat nicht die Breite", v25.breite, b0)
pruefe("3 die Kopie hat nicht gleich viele Indikatoren",
    #v25.indikatoren, #grund.indikatoren)
wahr("3 die Indikatoren sind dieselbe Tabelle (keine Kopie)",
    v25.indikatoren ~= grund.indikatoren
    and v25.indikatoren[1] ~= grund.indikatoren[1])
wahr("3 es wurde nichts gemeldet", #gedruckt == 1
    and gedruckt[1]:find("25", 1, true) ~= nil)
-- Unabhängig: kleiner machen trifft nur die 25.
v25.breite, v25.hoehe = 60, 30
V.Geaendert("gruppe"); Kampf.Nachholen()
pruefe("3 die Grundvorlage hat sich mitgeändert", grund.breite, b0)
do
    local bb, hh = G.Masse()
    pruefe("3 G.Masse gibt nicht die Breite der Stufe", bb, 60)
    local k = G.knoepfe[1]
    wahr("3 DER KNOPF HAT NICHT DIE BREITE DER STUFE (" .. tostring(k:GetWidth()) .. ")",
        math.abs(k:GetWidth() - 60) < 1.5)
end
-- Das Raster: eigene Tabelle, mit den bisherigen Werten.
do
    local r = G.Raster()
    wahr("3 das Raster ist noch die Grundeinstellung", r ~= G.Einstellung())
    pruefe("3 das Raster hat nicht den bisherigen Wert", r.jeBlock, G.Einstellung().jeBlock)
    r.jeBlock = 8
    pruefe("3 die Grundeinstellung hat sich mitgeändert", G.Einstellung().jeBlock ~= 8, true)
    G.AuslegenJetzt()
    local _, _, _, x8, y8 = G.knoepfe[8]:GetPoint(1)
    local _, _, _, x9, y9 = G.knoepfe[9]:GetPoint(1)
    wahr("3 je Block 8: Platz 8 und 9 stehen in derselben Reihe", y8 ~= y9 or x9 < x8)
end

-------------------------------------------------
-- 4. Vererbung
-------------------------------------------------
Vor(40)
pruefe("4 die 40 erbt nicht von der 25", G.WirksameStufe(), 25)
wahr("4 bei 40 ist es nicht die Vorlage der 25", V.Holen("gruppe") == v25)
Vor(10)
pruefe("4 die 10 erbt von der 25 (nach oben wird nicht geerbt)", G.WirksameStufe(), 5)
wahr("4 bei 10 ist es nicht die Grundvorlage", V.Holen("gruppe") == grund)
do
    local k = G.knoepfe[1]
    wahr("4 zurück in der Grundstufe hat der Knopf nicht die alte Breite ("
        .. tostring(k:GetWidth()) .. ")", math.abs(k:GetWidth() - b0) < 1.5)
end
-- Eine 10 anlegen: kopiert die GRUNDvorlage, nicht die 25.
G.StufeSchalten(10, true); Kampf.Nachholen()
pruefe("4 die 10 hat nicht die Grundbreite kopiert", V.Holen("gruppe").breite, b0)
-- Eine 40 anlegen: kopiert die 25.
Vor(40)
G.StufeSchalten(40, true); Kampf.Nachholen()
pruefe("4 die 40 hat nicht die 25 kopiert", V.Holen("gruppe").breite, 60)
pruefe("4 die 40 hat nicht das Raster der 25 kopiert", G.Raster().jeBlock, 8)
wahr("4 die 40 ist dieselbe Tabelle wie die 25", V.Holen("gruppe") ~= v25)

-------------------------------------------------
-- 5. Die Module folgen: ein Indikator nur in der 25
-------------------------------------------------
do
    Vor(25)
    wahr("5 kein Eintrag in die Stufe", V.Hinzufuegen("gruppe",
        {art = "kasten", kennung = "nurin25", quelle = "fest"}) ~= nil)
    wahr("5 der Eintrag steht nicht in der 25", V.Finden("gruppe", "nurin25") ~= nil)
    Vor(5)
    pruefe("5 der Eintrag steht auch in der Grundvorlage",
        V.Finden("gruppe", "nurin25"), nil)
    local function Hat(knopf)
        for _, st in ipairs(knopf.teile.indikatoren or {}) do
            if st.eintrag and st.eintrag.kennung == "nurin25" then return true end
        end
        return false
    end
    pruefe("5 in der Grundstufe trägt der Knopf den Indikator der 25", Hat(G.knoepfe[1]), false)
    Vor(25)
    pruefe("5 IN DER 25 TRÄGT DER KNOPF IHREN INDIKATOR NICHT", Hat(G.knoepfe[1]), true)
end

-------------------------------------------------
-- 6. Im Kampf
-------------------------------------------------
Vor(25)
welt.kampf = true
G.VorschauStellen(5)
pruefe("6 IM KAMPF WURDE DIE STUFE GEWECHSELT", G.AktiveStufe(), 25)
wahr("6 im Kampf gibt V.Holen schon die andere Vorlage", V.Holen("gruppe") == v25)
welt.kampf = false
Feuern("PLAYER_REGEN_ENABLED"); Kampf.Nachholen()
pruefe("6 nach dem Kampf wurde nicht gewechselt", G.AktiveStufe(), 5)

-------------------------------------------------
-- 7. Abschalten löscht nicht
-------------------------------------------------
Vor(25)
G.StufeSchalten(25, false); Kampf.Nachholen()
pruefe("7 abgeschaltet gilt die 25 noch", G.StufeEigen(25), false)
pruefe("7 abgeschaltet wirkt nicht die 10", G.WirksameStufe(), 10)
wahr("7 DIE VORLAGE IST GELÖSCHT", V.StufeEigen(25))
G.StufeSchalten(25, true); Kampf.Nachholen()
pruefe("7 wieder an: die Breite ist verloren", V.Holen("gruppe").breite, 60)
pruefe("7 wieder an: das Raster ist verloren", G.Raster().jeBlock, 8)
wahr("7 wieder an: der Indikator ist verloren", V.Finden("gruppe", "nurin25") ~= nil)
pruefe("7 eine ungültige Stufe lässt sich anlegen", G.StufeAnlegen(17), false)
pruefe("7 die 5 lässt sich als eigene anlegen", G.StufeAnlegen(5), false)

-------------------------------------------------
-- 8. Gespeichert wird, wo es das Profil mitnimmt
-------------------------------------------------
do
    local db = Sp.db
    wahr("8 die Vorlage steht nicht unter vorlagen",
        type(db["vorlagen"]["gruppe@25"]) == "table")
    wahr("8 das Raster steht nicht unter gruppe.stufen",
        type(db["gruppe"]["stufen"]) == "table"
        and type(db["gruppe"]["stufen"]["25"]) == "table")
    for _, r in ipairs(Sp.RAHMEN) do
        wahr("8 ein Stufenschlüssel ist ein Rahmen", r:find("@", 1, true) == nil)
    end
    pruefe("8 der Stufenschlüssel lässt sich als Rahmen holen", V.Holen("gruppe@25"), nil)
end
Vor(0)

-------------------------------------------------
-- 9. Die Profile in der Unitframe-Auswahl (0.113.1)
-------------------------------------------------
do
    local F = S.oberflaeche.fenster
    -- a) Die Bearbeitungsstufe selbst.
    gedruckt = {}
    pruefe("9a ohne Vorschau gilt nicht die Grundstufe", G.Stufe(), 5)
    pruefe("9a lässt sich nicht stellen", G.BearbeitenStellen(25), true)
    Kampf.Nachholen()
    pruefe("9a die Stufe folgt nicht der Bearbeitung", G.Stufe(), 25)
    wahr("9a V.Holen gibt nicht die Vorlage der 25", V.Holen("gruppe") == v25)
    pruefe("9a beim Bearbeiten wurde in den Chat geschrieben", #gedruckt, 0)
    Vor(40)
    pruefe("9a die Vorschau überstimmt die Bearbeitung", G.Stufe(), 25)
    G.BearbeitenStellen(5); Kampf.Nachholen()
    wahr("9a die Grundstufe lässt sich nicht erzwingen", V.Holen("gruppe") == grund)
    pruefe("9a eine ungültige Stufe wird angenommen", G.BearbeitenStellen(17), false)
    G.BearbeitenStellen(nil); Kampf.Nachholen()
    pruefe("9a ohne Bearbeitung gilt nicht wieder die Grösse", G.Stufe(), 40)
    Vor(0)

    -- b) Die Einträge der Liste.
    local function Werte()
        local t = {}
        for _, e in ipairs(F.RahmenEintraege()) do t[#t + 1] = e.wert end
        return table.concat(t, " ")
    end
    wahr("9b die eigenen Profile stehen nicht unter der Gruppe",
        Werte():find("gruppe gruppe@10 gruppe@25 gruppe@40 ", 1, true) ~= nil)
    for _, e in ipairs(F.RahmenEintraege()) do
        if e.wert == "gruppe@25" then
            pruefe("9b der Eintrag heisst nicht wie gedacht", e.text, "Gruppe (bis 25)")
        end
    end
    G.StufeSchalten(10, false); Kampf.Nachholen()
    wahr("9b ein abgeschaltetes Profil steht noch in der Liste",
        Werte():find("gruppe@10", 1, true) == nil)
    pruefe("9b nicht ein Eintrag je Rahmen plus zwei Profile",
        #F.RahmenEintraege(), #Sp.RAHMEN + 2)

    -- c) Wählen über die Oberfläche: eine Seite mit Rahmenauswahl (es
    --    ist auf jeder dieselbe, F.Rahmenauswahl).
    pruefe("9c die Seite öffnet nicht", F.Oeffnen("vererbung"), true)
    local seite = F.seiten["vererbung"]
    local wahl
    for _, b in ipairs((seite and seite.inhalt and seite.inhalt._sanaBausteine) or {}) do
        if b.liste and not wahl then wahl = b end
    end
    wahr("9c INSTRUMENT: keine Auswahl auf der Seite", wahl ~= nil)
    if wahl then
        wahl.liste:Klicken("gruppe@25"); Kampf.Nachholen()
        pruefe("9c gewählt ist nicht die Gruppe", F.Rahmen(), "gruppe")
        pruefe("9c die Liste zeigt nicht das Profil", F.RahmenWert(), "gruppe@25")
        pruefe("9c DIE GRUPPE BEARBEITET NICHT DIE 25", G.Bearbeiten(), 25)
        wahr("9c der Designer bekäme nicht die Vorlage der 25", V.Holen("gruppe") == v25)
        -- Der einfache Eintrag ist die Grundeinstellung.
        wahl.liste:Klicken("gruppe"); Kampf.Nachholen()
        pruefe("9c \"Gruppe\" bearbeitet nicht die Grundstufe", G.Bearbeiten(), 5)
        wahr("9c \"Gruppe\" gibt nicht die Grundvorlage", V.Holen("gruppe") == grund)
        -- Ein anderer Rahmen: kein Eingriff.
        wahl.liste:Klicken("spieler"); Kampf.Nachholen()
        pruefe("9c bei \"spieler\" bleibt die Bearbeitung stehen", G.Bearbeiten(), nil)
        -- Zurück auf das Profil, dann die Seite schliessen.
        wahl.liste:Klicken("gruppe@25"); Kampf.Nachholen()
        local w = seite.inhalt._sanaStufenWaechter
        wahr("9c INSTRUMENT: kein Stufenwächter", w ~= nil)
        if w then
            w._skripte.OnHide(w); Kampf.Nachholen()
            pruefe("9c NACH DEM SCHLIESSEN BLEIBT DIE BEARBEITUNG", G.Bearbeiten(), nil)
            pruefe("9c nach dem Schliessen gilt nicht die Grösse", G.Stufe(), 5)
            w._skripte.OnShow(w); Kampf.Nachholen()
            pruefe("9c beim Öffnen kommt die Wahl nicht zurück", G.Bearbeiten(), 25)
            w._skripte.OnHide(w); Kampf.Nachholen()
        end
    end
end

-------------------------------------------------
-- 10. Die Liste "Template" des DESIGNERS (0.113.2) -- dort war es
--     gemeint, und dort stand es nicht.
-------------------------------------------------
do
    local F = S.oberflaeche.fenster
    local D = S.oberflaeche.designer
    pruefe("10 der Designer öffnet nicht", F.Oeffnen("designer"), true)
    local wahl = D.vorlagenwahl and D.vorlagenwahl.liste
    wahr("10 INSTRUMENT: keine Vorlagenwahl im Designer", wahl ~= nil)
    if wahl then
        local werte = {}
        for _, e in ipairs(D.Stufe.Eintraege()) do werte[#werte + 1] = e.wert end
        werte = table.concat(werte, " ")
        wahr("10 DIE PROFILE STEHEN NICHT IN DER LISTE DES DESIGNERS (" .. werte .. ")",
            werte:find("gruppe gruppe@25 gruppe@40 ", 1, true) ~= nil)
        -- Der Grundeintrag trägt die 5, solange es andere gibt (0.113.3).
        local function Grundtext(liste)
            for _, e in ipairs(liste) do
                if e.wert == "gruppe" then return e.text end
            end
        end
        pruefe("10 \"Gruppe\" trägt im Designer nicht die 5",
            Grundtext(D.Stufe.Eintraege()), "Gruppe (bis 5)")
        pruefe("10 \"Gruppe\" trägt auf den Seiten nicht die 5",
            Grundtext(F.RahmenEintraege()), "Gruppe (bis 5)")
        G.StufeSchalten(25, false); G.StufeSchalten(40, false); Kampf.Nachholen()
        pruefe("10 ohne andere Profile trägt \"Gruppe\" im Designer die 5",
            Grundtext(D.Stufe.Eintraege()), "Gruppe")
        pruefe("10 ohne andere Profile trägt \"Gruppe\" auf den Seiten die 5",
            Grundtext(F.RahmenEintraege()), "Gruppe")
        G.StufeSchalten(25, true); G.StufeSchalten(40, true); Kampf.Nachholen()
        for _, e in ipairs(D.Stufe.Eintraege()) do
            if e.wert == "gruppe@40" then
                pruefe("10 der Eintrag heisst nicht wie gedacht", e.text, "Gruppe (bis 40)")
            end
        end
        D.Rand.Oeffnen(true)
        wahl:Klicken("gruppe@25"); Kampf.Nachholen()
        pruefe("10 die Vorlagenart ist nicht die Gruppe", D.Vorlagenart(), "gruppe")
        pruefe("10 die Liste zeigt nicht das Profil", D.Stufe.Wert(), "gruppe@25")
        pruefe("10 DER DESIGNER BEARBEITET NICHT DIE 25", G.Bearbeiten(), 25)
        wahr("10 V.Holen gibt nicht die Vorlage der 25", V.Holen("gruppe") == v25)
        -- Breite über den Designer ändern trifft die 25, nicht den Grund.
        local vorher = grund.breite
        V.Holen(D.Vorlagenart()).breite = 64
        pruefe("10 die Änderung trifft die Grundvorlage", grund.breite, vorher)
        pruefe("10 die Änderung trifft die 25 nicht", v25.breite, 64)
        -- Die Seiten wissen es auch.
        pruefe("10 die Seiten kennen die Wahl des Designers nicht", F.RahmenWert(), "gruppe@25")
        wahl:Klicken("gruppe"); Kampf.Nachholen()
        pruefe("10 \"Gruppe\" bearbeitet nicht die Grundstufe", G.Bearbeiten(), 5)
        wahl:Klicken("spieler"); Kampf.Nachholen()
        pruefe("10 bei \"spieler\" bleibt die Bearbeitung", G.Bearbeiten(), nil)
        wahl:Klicken("gruppe@40"); Kampf.Nachholen()
        pruefe("10 die 40 wird nicht bearbeitet", G.Bearbeiten(), 40)
        D.Rand.Oeffnen(false); Kampf.Nachholen()
        pruefe("10 NACH DEM SCHLIESSEN BLEIBT DIE BEARBEITUNG", G.Bearbeiten(), nil)
        D.Rand.Oeffnen(true); Kampf.Nachholen()
        pruefe("10 beim Öffnen kommt die Wahl nicht zurück", G.Bearbeiten(), 40)
        D.Rand.Oeffnen(false); Kampf.Nachholen()
    end
end

print("---- stufen_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler > 0 and 1 or 0)
