--[[
tafel_dry: die drei Bereiche des Designers (0.104.0).

  1. Oben steht die Überschrift "Unitframe", als ERSTER Baustein; die
     Kopfreihe mit Vorlage und Maßen folgt.
  2. Der Indikatorbereich hat eine Tafel: unter den Spalten, ohne Maus,
     mit Titelzeile -- und die Spalten beginnen UNTER der Titelzeile.
  3. Die Titelzeile nennt den gewählten Indikator und folgt der Auswahl.
  4. Die Werkzeuge haben ihren Kasten, ebenfalls ohne Maus.
  5. Die nutzbare Höhe der Spalten rechnet die Titelzeile ab.
  6. Über der Liste steht ein Kopf: "Name" und, über dem Kästchen,
     "Verstecken"; die Liste beginnt darunter.
  7. Der rote Rand: an jedem echten Knopf der gewählten Art und nur
     dort; er wandert mit dem Template und verschwindet mit der Seite.
  8. Derselbe Rand auf der Klickseite: nach der Unitframe-Auswahl, er
     wandert mit ihr, und ein Seitenwechsel löscht nicht den falschen.

WAS DIE ATTRAPPE NICHT KANN: zeigen, wie es aussieht.
]]
local WURZEL = os.getenv("SANA") or ".."
local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")

local TOC = os.getenv("TOC") or "Sana.toc"
local KARG = os.getenv("KARG") == "1"
local LAUT = os.getenv("LAUT") == "1"

local fehler = 0
local function melde(t) print("FEHLER: " .. t) fehler = fehler + 1 end
local function pruefe(t, ist, soll)
    if ist ~= soll then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
    end
end
local function wahr(t, ist) if not ist then melde(t) end end
local function nah(t, ist, soll, luft)
    if type(ist) ~= "number" or math.abs(ist - soll) > (luft or 1e-6) then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
    end
end
local function laeuft(t, fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then melde(t .. " wirft: " .. tostring(err)) end
    return ok
end

local DATEIEN = Stube.AusToc(WURZEL, TOC)

local welt = {print = function() end, gruppe = 5, leben = 70,
    lebenMax = 100, name = "Nolaf", klasse = "PRIEST", kraftTyp = 0,
    kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
    verbunden = true, rolle = "HEALER"}

local S, u = Stube.Laden(WURZEL, DATEIEN, welt)

local function Feuern(ereignis, ...)
    for _, f in ipairs(welt.rahmen or {}) do
        if f._ereignisse and f._ereignisse[ereignis] and f._skripte
            and f._skripte.OnEvent then
            local ok, err = pcall(f._skripte.OnEvent, f, ereignis, ...)
            if not ok then melde(ereignis .. " wirft: " .. tostring(err)) end
        end
    end
end

Feuern("PLAYER_LOGIN")
Feuern("PLAYER_ENTERING_WORLD")

local V  = S.kern.vorlage
local Px = S.kern.pixel
local Sp = S.kern.speicher
local I  = S.rahmen.indikator
local D  = S.oberflaeche.designer
local F  = S.oberflaeche.fenster

wahr("0 Designer nicht geladen", type(D) == "table")
wahr("0 RasterSetzen nicht nach außen gegeben",
    type(D) == "table" and type(D.Tafel) == "table")
if not (type(D) == "table" and type(D.Tafel) == "table") then
    print("---- tafel_dry: " .. fehler .. " Fehler")
    os.exit(1)
end


pruefe("0 F.Oeffnen meldet keinen Erfolg", F.Oeffnen("designer"), true)
wahr("0 Vorschau nicht gebaut", D.vorschau ~= nil)

local T = D.Tafel
local inhalt = F.seiten["designer"].inhalt

-------------------------------------------------
-- 1. Die Überschrift
-------------------------------------------------
do
    local erster = inhalt._sanaBausteine and inhalt._sanaBausteine[1]
    pruefe("1 die Überschrift ist nicht der erste Baustein", erster, T.kopf)
    local zweiter = inhalt._sanaBausteine and inhalt._sanaBausteine[2]
    wahr("1 die Kopfreihe folgt nicht (keine Fächer)",
        zweiter and zweiter._sanaFaecher ~= nil)
    local q = io.open(WURZEL .. "/Oberflaeche/Designer.lua", "rb")
    local text = q:read("*a") q:close()
    -- Gefärbt wie die Titelzeile der Tafel (0.104.1): ein Band unter
    -- der Schrift, ohne Maus.
    wahr("1 DIE ÜBERSCHRIFT HAT KEIN BAND", type(T.kopfBand) == "table")
    if T.kopfBand then
        pruefe("1 das Band hängt nicht an der Überschrift", T.kopfBand._eltern, T.kopf)
        pruefe("1 das Band fängt die Maus", T.kopfBand._maus == true, false)
    end
    wahr("1 die Überschrift heißt nicht Unitframe",
        text:find('F.Ueberschrift(inhalt, "Unitframe")', 1, true) ~= nil)
end

-------------------------------------------------
-- 2. Die Tafel
-------------------------------------------------
do
    local tafel = D.tafel
    wahr("2 keine Tafel", type(tafel) == "table")
    pruefe("2 die Tafel hängt nicht an der Seite", tafel._eltern, inhalt)
    wahr("2 DIE TAFEL LIEGT ÜBER DEN SPALTEN",
        (tafel:GetFrameLevel() or 99) <= (D.haupt:GetFrameLevel() or 0))
    pruefe("2 die Tafel fängt die Maus", tafel._maus == true, false)
    -- Sie reicht um die Titelzeile über die Spalten hinaus.
    local oben
    for _, p in ipairs(tafel._punkte or {}) do
        if p[1] == "TOPLEFT" then oben = p end
    end
    wahr("2 INSTRUMENT: kein Ankerpunkt oben links", oben ~= nil)
    if oben then
        pruefe("2 die Tafel hängt nicht an den Spalten", oben[2], D.haupt)
        nah("2 KEIN PLATZ FÜR DIE TITELZEILE", oben[5], T.KOPF + 4, 0.6)
        nah("2 die Tafel ragt links nicht hinaus", oben[4], -T.RAUS, 0.6)
    end
    wahr("2 kein Band für den Titel", T.band ~= nil)
    wahr("2 keine Linie zwischen Liste und Eigenschaften", T.naht ~= nil)
end

-------------------------------------------------
-- 3. Der Name in der Titelzeile
-------------------------------------------------
do
    local liste = V.Indikatoren(D.Vorlagenart())
    wahr("3 INSTRUMENT: weniger als zwei Indikatoren", #liste >= 2)
    local a, b = liste[1], liste[2]
    D.Waehlen(a.kennung)
    local erster = T.name:GetText()
    wahr("3 die Titelzeile nennt keinen Indikator",
        type(erster) == "string" and erster ~= "")
    D.Waehlen(b.kennung)
    local zweiter = T.name:GetText()
    wahr("3 DIE TITELZEILE FOLGT DER AUSWAHL NICHT: " .. tostring(zweiter),
        type(zweiter) == "string" and zweiter ~= "" and zweiter ~= erster)
    -- Nichts gewählt: leer, nicht der alte Name.
    D.Waehlen(nil)
    pruefe("3 ohne Auswahl steht noch ein Name da", T.name:GetText(), "")
    D.Waehlen(a.kennung)
    D.Auffrischen()
    pruefe("3 nach dem Auffrischen fehlt der Name", T.name:GetText(), erster)
end

-------------------------------------------------
-- 3b. DER UNITFRAME-BEREICH IST EIN KASTEN WIE DER INDIKATOR (0.129.1)
-------------------------------------------------
do
    local um, tafel = T.kopfKasten, D.tafel
    wahr("3b kein Kasten um den Unitframe-Bereich", type(um) == "table")
    if um then
        pruefe("3b der Kasten hängt nicht an der Seite", um._eltern, inhalt)
        pruefe("3b der Kasten fängt die Maus", um._maus == true, false)
        -- Unter dem Band, und das Band unter nichts, was es verdeckt.
        wahr("3b der Kasten liegt nicht unter dem Band",
            (um:GetFrameLevel() or 99) < (T.kopfBand:GetFrameLevel() or 0))
        local oben, unten
        for _, p in ipairs(um._punkte or {}) do
            if p[1] == "TOPLEFT" then oben = p end
            if p[1] == "BOTTOMRIGHT" then unten = p end
        end
        wahr("3b der Kasten hat keine zwei Anker", oben and unten)
        if oben and unten then
            pruefe("3b oben an der Überschrift", oben[2], T.kopf)
            nah("3b links derselbe Überstand wie die Tafel", oben[4], -T.RAUS, 0.6)
            local reihe = D.rasterHalter._eltern._eltern
            pruefe("3b unten an der Werkzeugreihe", unten[2], reihe)
            nah("3b rechts derselbe Überstand", unten[4], T.RAUS, 0.6)
            nah("3b unten", unten[5], -T.UNTEN, 0.6)
            -- ZWISCHEN DEN BEIDEN KÄSTEN BLEIBT LUFT: die Tafel beginnt
            -- KOPF + 4 über dem Hauptteil, und der hängt
            -- 8 + KOPF + 4 + ABSTAND unter der Werkzeugreihe.
            local luft = (8 + T.KOPF + 4 + T.ABSTAND) - (T.KOPF + 4) - T.UNTEN
            wahr("3b die Kästen stoßen aneinander (" .. luft .. ")", luft >= 8)
        end
        -- BEIDE KÄSTEN SIND GLEICH BREIT UND STEHEN MITTIG (0.129.2).
        -- Gerechnet aus den Ankern, weil die Attrappe aus zwei Ankern
        -- keine Breite bildet: links hängen beide am Einzug der Seite
        -- (die Überschrift liegt dort, der Hauptteil an der
        -- Kopfreihe), rechts muss derselbe Einzug stehen.
        do
            local EINZUG = 10
            local hp
            for _, p in ipairs(D.haupt._punkte or {}) do
                if p[1] == "BOTTOMRIGHT" then hp = p end
            end
            wahr("3b der Hauptteil hat keinen rechten Anker", hp ~= nil)
            if hp then
                pruefe("3b der Hauptteil hängt rechts nicht an der Seite",
                    hp[2], inhalt)
                nah("3b rechts nicht derselbe Einzug wie links",
                    hp[4], -EINZUG, 0.6)
            end
            -- Die Kopfreihen reichen genauso weit: Seitenbreite minus
            -- zweimal Einzug, und die Seite ist das ganze Fach.
            local fach = F.InhaltBreite() + F.FACH_LUFT
            pruefe("3b die Seite rechnet nicht mit der Fachbreite",
                inhalt._sanaBreite, fach)
            nah("3b die Überschrift ist nicht so breit wie der Hauptteil",
                T.kopf:GetWidth(), fach - 2 * EINZUG, 0.6)
            -- und nach einem Zug am Fenster immer noch
            F.BreiteGesetzt()
            pruefe("3b nach BreiteGesetzt rechnet die Seite wieder schmal",
                inhalt._sanaBreite, F.InhaltBreite() + F.FACH_LUFT)
            -- eine ANDERE Seite bleibt, wie sie war
            F.Oeffnen("optionen")
            pruefe("3b eine andere Seite ist mitgewachsen",
                F.seiten["optionen"].inhalt._sanaBreite, F.InhaltBreite())
            F.Oeffnen("designer")
        end
        -- Der Werkzeugkasten liegt INNEN.
        local wl
        for _, p in ipairs(T.werkzeug._punkte or {}) do
            if p[1] == "TOPLEFT" then wl = p end
        end
        wahr("3b der Werkzeugkasten reicht bis an den Rand",
            wl and wl[4] > -T.RAUS + 1)
        -- Die Titelzeile: am Band, dieselbe Schrift wie "Indikator".
        local titel = T.kopfTitel
        wahr("3b kein Titel am Band", type(titel) == "table")
        if titel then
            pruefe("3b der Titel hängt nicht am Band", titel._eltern, T.kopfBand)
            pruefe("3b Titeltext", titel:GetText(), "Unitframe")
        end
        pruefe("3b die alte Überschrift steht noch da",
            T.kopf.text:IsShown() and true or false, false)
    end
end

-------------------------------------------------
-- 4. Der Werkzeugkasten
-------------------------------------------------
do
    local k = T.werkzeug
    wahr("4 kein Kasten um die Werkzeuge", type(k) == "table")
    if k then
        pruefe("4 der Kasten fängt die Maus", k._maus == true, false)
        local reihe = D.rasterHalter and D.rasterHalter._eltern
            and D.rasterHalter._eltern._eltern
        pruefe("4 der Kasten hängt nicht an der Werkzeugreihe", k._eltern, reihe)
    end
end

-------------------------------------------------
-- 5. Die nutzbare Höhe
-------------------------------------------------
do
    local seite = F.NutzHoehe and F.NutzHoehe() or 440
    local nutz = D.NutzHoehe()
    wahr("5 die nutzbare Höhe ist keine brauchbare Zahl: " .. tostring(nutz),
        type(nutz) == "number" and nutz > 100 and nutz < seite)
    -- Die Kopfreihen enden bei -_sanaY; darunter Titelzeile und Luft.
    local kopf = -(inhalt._sanaY or 0)
    nah("5 DIE TITELZEILE IST NICHT ABGERECHNET", seite - nutz - kopf,
        T.KOPF + 4 + 8 + T.ABSTAND, 0.6)
    -- Der Abstand zum Werkzeugkasten (0.104.1): die Spalten hängen um
    -- Luft, Titelzeile UND Abstand unter der letzten Kopfreihe.
    local oben
    for _, p in ipairs(D.haupt._punkte or {}) do
        if p[1] == "TOPLEFT" then oben = p end
    end
    wahr("5 INSTRUMENT: kein Ankerpunkt der Spalten", oben ~= nil)
    if oben then
        nah("5 DIE TAFEL SITZT NICHT TIEFER", -oben[5], 8 + T.KOPF + 4 + T.ABSTAND, 0.6)
        wahr("5 kein zusätzlicher Abstand", T.ABSTAND >= 8)
    end
end

-------------------------------------------------
-- 6. Der Kopf der Liste (0.104.2)
-------------------------------------------------
do
    local kopf = T.listenkopf
    wahr("6 KEIN KOPF ÜBER DER LISTE", type(kopf) == "table")
    pruefe("6 das Wort über dem Kästchen", T.listenkopfRechts
        and T.listenkopfRechts:GetText(), "Verstecken")
    -- Die Liste beginnt UNTER dem Kopf.
    local oben
    for _, p in ipairs(D.listeHalter._punkte or {}) do
        if p[1] == "TOPLEFT" then oben = p end
    end
    wahr("6 INSTRUMENT: kein Ankerpunkt der Liste", oben ~= nil)
    if oben then
        nah("6 DIE LISTE LIEGT UNTER DEM KOPF NICHT FREI", -oben[5], T.LISTENKOPF + 2, 0.6)
    end
    -- Das Kästchen sagt unter der Maus, was es tut.
    local q = io.open(WURZEL .. "/Oberflaeche/Designer.lua", "rb")
    local text = q:read("*a") q:close()
    wahr("6 das Kästchen hat keinen Hinweis unter der Maus",
        text:find('z.auge:SetScript("OnEnter"', 1, true) ~= nil
        and text:find('"In der Vorschau verstecken"', 1, true) ~= nil)
end

-------------------------------------------------
-- 7. Der rote Rand am echten Unitframe (0.105.0)
-------------------------------------------------
do
    local K = S.rahmen.knopf
    local R = D.Rand
    local function Zaehlen()
        local an, falsch = 0, 0
        for knopf in pairs(K.alle) do
            local t = knopf._sanaDesignerRand
            local zeigt = t and t[1]:IsShown() or false
            if zeigt then
                an = an + 1
                if knopf.rahmen ~= D.Vorlagenart() then falsch = falsch + 1 end
                -- Alle vier Seiten, oder keine.
                for i = 2, 4 do
                    if not t[i]:IsShown() then melde("7 dem Rand fehlt eine Seite") end
                end
            end
        end
        return an, falsch
    end
    local function Soll()
        local n = 0
        for knopf in pairs(K.alle) do
            if knopf.rahmen == D.Vorlagenart() then n = n + 1 end
        end
        return n
    end
    D.Auffrischen()
    wahr("7 INSTRUMENT: kein Knopf der gewählten Art", Soll() > 0)
    local an, falsch = Zaehlen()
    pruefe("7 NICHT JEDER KNOPF DER GEWÄHLTEN ART TRÄGT DEN RAND", an, Soll())
    pruefe("7 ein Knopf einer ANDEREN Art trägt den Rand", falsch, 0)
    -- Rot, und außerhalb des Knopfes.
    for knopf in pairs(K.alle) do
        local t = knopf._sanaDesignerRand
        if t then
            wahr("7 der Rand ist nicht rot", R.FARBE[1] > 0.9 and R.FARBE[2] < 0.3)
            local p = t[1]._punkte and t[1]._punkte[1]
            if p then pruefe("7 der Rand liegt IM Knopf", p[1], "BOTTOMLEFT") end
            break
        end
    end

    -- Das Template wechselt: der Rand wandert mit.
    local kopfReihe = inhalt._sanaBausteine[2]
    local fach = kopfReihe and kopfReihe._sanaFaecher and kopfReihe._sanaFaecher[1]
    local wahl = fach and fach._sanaBausteine and fach._sanaBausteine[1]
        and fach._sanaBausteine[1].liste
    if not KARG and wahl and type(wahl.Klicken) == "function" then
        wahl:Klicken("gruppe")
        pruefe("7 INSTRUMENT: das Template hat nicht gewechselt", D.Vorlagenart(), "gruppe")
        an, falsch = Zaehlen()
        wahr("7 INSTRUMENT: kein Gruppenknopf", Soll() > 0)
        pruefe("7 DER RAND WANDERT NICHT MIT DEM TEMPLATE", an, Soll())
        pruefe("7 nach dem Wechsel trägt ein fremder Knopf den Rand", falsch, 0)
        wahl:Klicken("spieler")
    end

    -- Die Seite schließt: der Anker verschwindet, der Rand mit.
    local anker = D.anker
    wahr("7 INSTRUMENT: der Anker hat kein OnHide", anker and anker._skripte
        and anker._skripte.OnHide ~= nil)
    anker._skripte.OnHide(anker)
    an = Zaehlen()
    pruefe("7 NACH DEM SCHLIESSEN STEHT DER RAND NOCH", an, 0)
    -- Auch ein Auffrischen bei geschlossener Seite bringt ihn nicht zurück.
    D.Auffrischen()
    pruefe("7 ein Auffrischen bei geschlossener Seite zeigt den Rand", (Zaehlen()), 0)
    anker._skripte.OnShow(anker)
    pruefe("7 nach dem Öffnen fehlt der Rand", (Zaehlen()), Soll())
end

-------------------------------------------------
-- 8. Der rote Rand auf Seiten mit Unitframe-Auswahl (0.105.1)
-------------------------------------------------
do
    local K = S.rahmen.knopf
    local function Traeger()
        local t = {}
        for knopf in pairs(K.alle) do
            local r = knopf._sanaDesignerRand
            if r and r[1]:IsShown() then t[knopf.rahmen] = (t[knopf.rahmen] or 0) + 1 end
        end
        return t
    end
    local function Zahl(art)
        local n = 0
        for knopf in pairs(K.alle) do if knopf.rahmen == art then n = n + 1 end end
        return n
    end
    local function Arten(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end

    -- Der Designer geht zu, Klickzauber geht auf.
    local anker = D.anker
    anker._skripte.OnHide(anker)
    pruefe("8 INSTRUMENT: nach dem Designer steht noch ein Rand", Arten(Traeger()), 0)
    pruefe("8 die Klickseite öffnet nicht", F.Oeffnen("klick"), true)
    local klick = F.seiten["klick"].inhalt
    local w = klick._sanaRandWaechter
    wahr("8 DIE KLICKSEITE HAT KEINEN WÄCHTER FÜR DEN RAND", type(w) == "table")
    local art = F.Rahmen()
    wahr("8 INSTRUMENT: kein Knopf der gewählten Art", Zahl(art) > 0)
    local t = Traeger()
    pruefe("8 AUF DER KLICKSEITE FEHLT DER RAND", t[art], Zahl(art))
    pruefe("8 auf der Klickseite trägt eine fremde Art den Rand", Arten(t), 1)

    -- Die Auswahl wechselt: der Rand wandert.
    local andere
    for _, r in ipairs(F.RahmenListe()) do
        if r ~= art and Zahl(r) > 0 then andere = r break end
    end
    wahr("8 INSTRUMENT: keine zweite Art mit Knöpfen", andere ~= nil)
    local liste
    for _, b in ipairs(klick._sanaBausteine or {}) do
        if type(b) == "table" and b.liste and type(b.liste.Klicken) == "function" then
            liste = b.liste break
        end
    end
    if not KARG and liste and andere then
        liste:Klicken(andere)
        pruefe("8 INSTRUMENT: die Auswahl hat nicht gewechselt", F.Rahmen(), andere)
        t = Traeger()
        pruefe("8 DER RAND WANDERT NICHT MIT DER AUSWAHL", t[andere], Zahl(andere))
        pruefe("8 der alte Rand bleibt stehen", t[art], nil)
        liste:Klicken(art)
    end

    -- Seitenwechsel in der UNGÜNSTIGEN Reihenfolge: erst zeigt sich
    -- der Designer, dann versteckt sich die Klickseite. Der Rand des
    -- Designers muss stehen bleiben.
    anker._skripte.OnShow(anker)
    w._skripte.OnHide(w)
    t = Traeger()
    pruefe("8 DIE ALTE SEITE LÖSCHT DEN RAND DER NEUEN", t[D.Vorlagenart()],
        Zahl(D.Vorlagenart()))
    -- Alles zu: nichts mehr.
    anker._skripte.OnHide(anker)
    pruefe("8 alles zu und der Rand steht noch", Arten(Traeger()), 0)
    -- Und wieder auf.
    w._skripte.OnShow(w)
    pruefe("8 nach dem Wiederöffnen fehlt der Rand", Traeger()[F.Rahmen()], Zahl(F.Rahmen()))
    w._skripte.OnHide(w)
end

print("---- tafel_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler > 0 and 1 or 0)
