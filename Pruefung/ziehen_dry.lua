--[[
ziehen_dry: das Fenster grösser und kleiner ziehen -- auf JEDER Seite.

Gemeldet mit Film (0.90.1): auf der Seite "Klickzauber" blieben beim
Ziehen die Knopfreihe und der Hinweis unter der Liste stehen; kleiner
gezogen hingen sie unter dem Fenster heraus, grösser gezogen lief die
Liste über sie hinweg. Verlangt: "bitte komplett prüfen, nicht dass an
anderer Stelle ein ähnliches Verhalten auftritt".

DIE ATTRAPPE RECHNET EINEN PUNKT EINMAL, beim SetPoint. Was danach am
Bezug wächst, sieht sie nicht -- genau der Fehler wäre in ihr also
unsichtbar. Darum rechnet dieser Lauf die Lage SELBST nach, aus den
gemerkten Ankern und den Höhen von JETZT, so wie es die Engine tut.

Für JEDE Seite und JEDE Lasche, bei vier Fensterhöhen (Vorgabe,
gross, klein, wieder Vorgabe):

  1. Was auf der Seite gestapelt ist, liegt nach dem Ziehen GENAU DORT,
     wo es läge, wäre das Fenster gleich in dieser Höhe gebaut worden.
     Das ist die eine Behauptung, die jede Form dieses Fehlers trifft.
  2. Nichts Sichtbares liegt unter einem Rollfach, das mit dem Fenster
     wächst, und ragt zugleich in es hinein.
  3. Nichts Sichtbares ragt unten aus der Seite.
]]
local WURZEL = os.getenv("SANA") or ".."
local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")
local TOC = os.getenv("TOC") or "Sana.toc"
local KARG = os.getenv("KARG") == "1"
local LAUT = os.getenv("LAUT") == "1"
local DATEIEN = Stube.AusToc(WURZEL, TOC)

local fehler = 0
local function melde(t) print("FEHLER: " .. t) fehler = fehler + 1 end
local function wahr(t, ist) if not ist then melde(t) end end

local function Welt(hoehe, breite)
    local w = {print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
        name = "Nolaf", klasse = "PRIEST", kraftTyp = 0, kraftToken = "MANA",
        zeiger = {0, 0}, keineVorlagen = KARG, verbunden = true, rolle = "HEALER",
        zauber = {[2060] = "Große Heilung", [2061] = "Blitzheilung"},
        untertitel = {[2060] = "Rang 7"},
        zauberBekannt = {[2060] = true, [2061] = true},
        zauberImBuch = {[2060] = true, [2061] = true}}
    local S, u = Stube.Laden(WURZEL, DATEIEN, w)
    for _, e in ipairs({"PLAYER_LOGIN", "PLAYER_ENTERING_WORLD"}) do
        for _, f in ipairs(w.rahmen or {}) do
            if f._ereignisse and f._ereignisse[e] and f._skripte and f._skripte.OnEvent then
                pcall(f._skripte.OnEvent, f, e)
            end
        end
    end
    -- Ein paar Klickzeilen, damit die Liste wirklich etwas trägt.
    local Z = S.klick
    for i = 1, 6 do
        Z.Hinzufuegen("gruppe", {taste = i, vorsatz = "", art = "zauber", zauber = 2060})
    end
    local F = S.oberflaeche.fenster
    F.Zeigen()
    if breite then
        F.rahmen:SetWidth(breite)
        F.BreiteGesetzt()
    end
    if hoehe then
        F.rahmen:SetHeight(hoehe)
        F.HoeheGesetzt()
    end
    return S, u, w, F
end

-- DIE LAGE, NACHGERECHNET. oben(f) ist der Abstand der Oberkante von
-- der Oberkante der Seite (negativ nach unten), aus dem LETZTEN Punkt
-- und der Höhe, die der Bezug JETZT hat.
local OBEN = {TOPLEFT = 0, TOP = 0, TOPRIGHT = 0, LEFT = 0.5, CENTER = 0.5,
              RIGHT = 0.5, BOTTOMLEFT = 1, BOTTOM = 1, BOTTOMRIGHT = 1}
local function Oben(f, seite, tiefe)
    if f == seite then return 0 end
    tiefe = tiefe or 0
    if tiefe > 20 or type(f) ~= "table" then return nil end
    local pt = f._punkte and f._punkte[#f._punkte]
    if not pt or type(pt[2]) ~= "table" then return nil end
    local bezugOben = Oben(pt[2], seite, tiefe + 1)
    if not bezugOben then return nil end
    local bp = pt[3] or pt[1]
    if OBEN[pt[1]] == nil or OBEN[bp] == nil then return nil end
    local punkt = bezugOben - (pt[2]._hoehe or 0) * OBEN[bp] + (pt[5] or 0)
    return punkt + (f._hoehe or 0) * OBEN[pt[1]]
end

-- Was auf einer Seite liegt: JEDER Rahmen der Welt, dessen Ankerkette
-- an der Seite endet -- in jeder Tiefe, also auch, was in einem Fach
-- einer Reihe oder im Inhalt eines Rollfachs gestapelt ist. Die
-- Reihenfolge ist die des Entstehens und damit in zwei gleich
-- gebauten Welten dieselbe.
local function Gestapelt(w, seite)
    local liste = {}
    local kette = {}
    local function Erreicht(f, tiefe)
        if f == seite then return true end
        if type(f) ~= "table" or tiefe > 20 then return false end
        if kette[f] ~= nil then return kette[f] end
        local pt = f._punkte and f._punkte[#f._punkte]
        local r = (pt and type(pt[2]) == "table") and Erreicht(pt[2], tiefe + 1) or false
        kette[f] = r
        return r
    end
    for _, f in ipairs(w.rahmen or {}) do
        if f ~= seite and Erreicht(f, 0) then liste[#liste + 1] = f end
    end
    return liste
end

-- SICHTBAR IST, WAS SELBST GEZEIGT IST UND AN NICHTS VERSTECKTEM
-- HÄNGT. Die Kette der Anker steht hier für die der Eltern: ein
-- Haken hängt an seinem Halter, und ist der versteckt, sieht man
-- auch den Haken nicht.
local function Sichtbar(f, tiefe)
    tiefe = tiefe or 0
    if type(f) ~= "table" or tiefe > 20 then return true end
    if f._gezeigt == false then return false end
    local pt = f._punkte and f._punkte[#f._punkte]
    if pt and type(pt[2]) == "table" then return Sichtbar(pt[2], tiefe + 1) end
    return true
end

-- Die Lage aller gestapelten Teile einer Seite als Liste von Zeilen.
local function Abdruck(w, F, schluessel)
    local seite = F.seiten[schluessel] and F.seiten[schluessel].inhalt
    if not seite then return nil end
    local zeilen, teile = {}, Gestapelt(w, seite)
    for i, f in ipairs(teile) do
        local o = Oben(f, seite)
        -- WAS VERSTECKT IST, HAT KEINE LAGE, DIE ZÄHLT. Die rechte
        -- Spalte des Designers hängt ihre Bedienelemente beim Bauen
        -- vorläufig untereinander und legt nur die geltenden an ihren
        -- Platz -- wo ein verstecktes vorläufig hängt, sieht niemand,
        -- und es hängt an der Breite, in der gebaut wurde.
        if Sichtbar(f) then
            zeilen[i] = string.format("%s oben %s hoch %s breit %s",
                tostring(f._art), o and string.format("%.1f", o) or "?",
                string.format("%.1f", f._hoehe or 0), string.format("%.1f", f._breite or 0))
        else
            zeilen[i] = tostring(f._art) .. " (versteckt)"
        end
    end
    return zeilen, teile, seite
end

-- Jede Seite, und auf einer Laschenseite jede Lasche.
local function Ansichten(F)
    local liste = {}
    for _, k in ipairs(F.Seiten()) do
        local laschen = F.Laschenliste and F.Laschenliste(k) or nil
        if type(laschen) == "table" and #laschen > 0 then
            for _, l in ipairs(laschen) do
                liste[#liste + 1] = {k, type(l) == "table" and (l.schluessel or l[1]) or l}
            end
        else
            liste[#liste + 1] = {k}
        end
    end
    return liste
end
local function Zeige(F, ansicht)
    local ok = F.Oeffnen(ansicht[1])
    if ansicht[2] and F.LascheWaehlen then pcall(F.LascheWaehlen, ansicht[1], ansicht[2]) end
    return ok
end

-------------------------------------------------
-- Die Höhen
-------------------------------------------------
local S0, _, w0, F0 = Welt(nil)
local VORGABE = F0.rahmen:GetHeight()
wahr("0 das Fenster hat keine Höhe", type(VORGABE) == "number" and VORGABE > 300)
-- KLEINER ALS DIE VORGABE GEHT NICHT (0.90.1, MIN_INHALT): der dritte
-- Wert verlangt es trotzdem -- das Fenster muss ihn KLEMMEN, und was
-- dann dasteht, muss wieder stimmen.
local HOEHEN = {VORGABE, VORGABE + 260, VORGABE - 140, VORGABE + 90, VORGABE,
                VORGABE + 120, VORGABE}
-- UND DIE BREITE DAZU, in denselben Schritten: der Film zieht an der
-- Ecke, also an beidem zugleich. 0 heißt "Vorgabe".
local BREITE0 = F0.rahmen:GetWidth()
local BREITEN = {0, 0, 0, 0, 0, 220, -400}
local ansichten = Ansichten(F0)
wahr("0 keine Seiten gefunden", #ansichten >= 7)

-- DIE GEZOGENE WELT: einmal gebaut, JEDE Seite einmal geöffnet (dann
-- ist jede gebaut und hängt an ihren Punkten), und danach gezogen.
for _, a in ipairs(ansichten) do Zeige(F0, a) end

-- NEU LEGEN OHNE ANLASS BEWEGT NICHTS. Das ist die Behauptung, dass
-- F.Neustapeln dieselbe Rechnung ist wie das Bauen: jede Seite ist
-- gebaut, niemand hat gezogen -- also darf kein Stapel wandern.
do
    local vorher = {}
    for _, a in ipairs(ansichten) do
        Zeige(F0, a)
        vorher[#vorher + 1] = table.concat(Abdruck(w0, F0, a[1]) or {}, "|")
    end
    wahr("0 F.Neustapeln fehlt", type(F0.Neustapeln) == "function")
    local bewegt = F0.Neustapeln and F0.Neustapeln() or -1
    if bewegt ~= 0 then
        melde("0 Neustapeln ohne Anlass bewegt " .. tostring(bewegt) .. " Stapel")
    end
    for i, a in ipairs(ansichten) do
        Zeige(F0, a)
        local jetzt = table.concat(Abdruck(w0, F0, a[1]) or {}, "|")
        if jetzt ~= vorher[i] then
            melde("0 " .. a[1] .. ": Neustapeln ohne Anlass hat die Seite verändert")
        end
    end
end

local geprueft, flexibel = 0, 0
for nr, hoehe in ipairs(HOEHEN) do
    local breite = BREITE0 + BREITEN[nr]
    F0.rahmen:SetWidth(breite)
    F0.BreiteGesetzt()
    F0.rahmen:SetHeight(hoehe)
    F0.HoeheGesetzt()
    -- DIE FRISCHE WELT: gleich in dieser Größe gebaut.
    local S1, _, w1, F1 = Welt(hoehe, breite)

    for _, a in ipairs(ansichten) do
        local name = a[1] .. (a[2] and ("/" .. tostring(a[2])) or "")
            .. " bei " .. hoehe .. "x" .. breite
        Zeige(F0, a)
        Zeige(F1, a)
        -- Auf DERSELBEN Seite gefragt: die Nutzhöhe hängt an der
        -- Kopfzeile der gezeigten Seite.
        wahr("0 " .. name .. ": die frische Welt hat nicht dieselbe Nutzhöhe",
            math.abs(F1.NutzHoehe() - F0.NutzHoehe()) < 0.01)
        local gezogen, teile0, seite0 = Abdruck(w0, F0, a[1])
        local frisch = Abdruck(w1, F1, a[1])
        wahr("1 " .. name .. ": keine Seite", gezogen ~= nil and frisch ~= nil)
        if gezogen and frisch then
            geprueft = geprueft + 1
            -- 1. GLEICH WIE FRISCH GEBAUT.
            if #gezogen ~= #frisch then
                melde("1 " .. name .. ": " .. #gezogen .. " Teile gezogen, "
                    .. #frisch .. " frisch gebaut")
            else
                for i = 1, #gezogen do
                    if gezogen[i] ~= frisch[i] then
                        melde("1 " .. name .. ": Teil " .. i .. " liegt nach dem Ziehen"
                            .. " anders als frisch gebaut -- gezogen [" .. gezogen[i]
                            .. "], frisch [" .. frisch[i] .. "]")
                    end
                end
            end
            wahr("1 " .. name .. ": nichts gestapelt -- nichts geprüft", #gezogen >= 1)

            -- 2. und 3. An der gezogenen Welt.
            local nutz = F0.NutzHoehe()
            local faecher = {}
            for _, f in ipairs(teile0) do
                -- EIN FACH, DAS MIT DEM FENSTER WAECHST, erkennt man
                -- daran, dass seine Höhe sich mit dem Fenster ändert
                -- -- gemerkt beim ersten Durchgang.
                if f.inhalt and Sichtbar(f) and f._punkte[#f._punkte][2] == seite0 then
                    faecher[#faecher + 1] = f
                end
            end
            for _, f in ipairs(teile0) do
                local o = Oben(f, seite0)
                -- 2. und 3. gelten dem, was DIREKT an der Seite hängt:
                -- was in einem Rollfach liegt, darf länger sein als
                -- die Seite -- dafür rollt es.
                local pt = f._punkte[#f._punkte]
                if o and Sichtbar(f) and pt[2] == seite0 then
                    local unten = o - (f._hoehe or 0)
                    -- 3. Nicht unter die Seite hinaus (eine Einheit
                    --    Luft für die Rundung).
                    -- DIE GRENZE IST DIE INHALTSFLAECHE: "nutzbar"
                    -- zieht davon die 12 ab, die der Stapel oben und
                    -- unten fuer sich nimmt -- und die Lage hier ist
                    -- von der Oberkante der Seite gerechnet.
                    if unten < -(nutz + 12 + 0.5) then
                        melde("3 " .. name .. ": ein " .. tostring(f._art)
                            .. " ragt unten heraus -- Unterkante "
                            .. string.format("%.1f", -unten) .. " bei "
                            .. string.format("%.1f", nutz) .. " nutzbaren")
                    end
                    -- 2. Nicht in ein Rollfach hinein, unter dem es steht.
                    for _, fach in ipairs(faecher) do
                        local fo = Oben(fach, seite0)
                        if fach ~= f and fo and not f.inhalt then
                            local fu = fo - (fach._hoehe or 0)
                            if o < fo - 0.5 and o > fu + 0.5 then
                                melde("2 " .. name .. ": ein " .. tostring(f._art)
                                    .. " liegt IM Rollfach -- Oberkante "
                                    .. string.format("%.1f", -o) .. ", das Fach reicht von "
                                    .. string.format("%.1f", -fo) .. " bis "
                                    .. string.format("%.1f", -fu))
                            end
                        end
                    end
                end
            end
            if LAUT then
                print(string.format("   %-34s %d Teile, %d Fächer", name, #gezogen, #faecher))
            end
            if #faecher > 0 then flexibel = flexibel + 1 end
        end
    end
end
wahr("0 zu wenig geprüft (" .. geprueft .. ")", geprueft >= 7 * 7)
wahr("0 keine Ansicht mit einem Rollfach gesehen -- der Lauf prüft nichts",
    flexibel >= 4)

-- EIN HINWEIS IN EINEM FACH EINER REIHE, und darunter noch etwas. Keine
-- Seite hat das heute so, dass es beim Ziehen umbricht -- aber der
-- Stapel muss es können, sonst trifft es die nächste Seite, die
-- jemand baut. Darum hier von Hand: schmaler machen, und alles
-- rückt -- der Hinweis wird höher, die REIHE mit ihm, und der
-- Trenner unter der Reihe wandert um genau diese Strecke.
do
    local S5, u5, w5, F5 = Welt(nil)
    local e = u5.CreateFrame("Frame", nil, u5.UIParent)
    e._sanaBreite = 600
    e._sanaY = -10
    F5.Ueberschrift(e, "Oben")
    local reihe = F5.Spalten(e, 2)
    local lang = string.rep("Ein langer Hinweis, der umbrechen muss. ", 6)
    local hinweis = F5.Hinweis(reihe[1], lang)
    F5.Knopf(reihe[2], "Knopf", function() end)
    local trenner = F5.Trenner(e)
    local unten = F5.Hinweis(e, "Darunter")
    local function Y(f) return f._sanaSlot and f._sanaSlot.y end
    -- ZWEI TEILE AN DERSELBEN STELLE, wie es die Laschenfächer und
    -- die Klickseite tun: der Stapelmerker wird von Hand zurückgedreht.
    local doppelt1 = F5.Trenner(e)
    e._sanaY = Y(doppelt1)
    local doppelt2 = F5.Trenner(e)
    wahr("5 die zwei Teile liegen nicht an derselben Stelle",
        Y(doppelt1) == Y(doppelt2))
    local d0 = Y(doppelt2)
    local reiheRahmen = reihe[1]._sanaReihe
    local h0, r0, t0, u0 = hinweis._hoehe, reiheRahmen._hoehe, Y(trenner), Y(unten)
    wahr("5 der Trenner hat keinen Platz im Stapel", type(t0) == "number")
    -- SCHMALER.
    e._sanaBreite = 240
    F5.BreitenNachziehen()
    F5.HoehenNachziehen()
    local dh = hinweis._hoehe - h0
    wahr("5 der Hinweis ist schmaler nicht höher geworden -- nichts geprüft", dh > 8)
    if math.abs((reiheRahmen._hoehe - r0) - dh) > 0.6 then
        melde("5 die Reihe wächst nicht mit ihrem Hinweis -- Hinweis +" .. dh
            .. ", Reihe +" .. (reiheRahmen._hoehe - r0))
    end
    if type(t0) == "number" and math.abs((t0 - Y(trenner)) - dh) > 0.6 then
        melde("5 der Trenner unter der Reihe rückt nicht -- Hinweis +" .. dh
            .. ", Trenner " .. (t0 - Y(trenner)))
    end
    if type(u0) == "number" and math.abs((u0 - Y(unten)) - dh) > 0.6 then
        melde("5 was unter dem Trenner steht, rückt nicht -- Hinweis +" .. dh
            .. ", gerückt " .. (u0 - Y(unten)))
    end
    -- Die zwei an derselben Stelle rücken BEIDE, und bleiben beieinander.
    if math.abs((d0 - Y(doppelt2)) - dh) > 0.6 or Y(doppelt1) ~= Y(doppelt2) then
        melde("5 zwei Teile an derselben Stelle rücken nicht gemeinsam -- Hinweis +"
            .. dh .. ", das erste " .. (d0 - Y(doppelt1)) .. ", das zweite "
            .. (d0 - Y(doppelt2)))
    end
    -- Der Merker des Stapels ist mitgewandert: was JETZT dazukommt,
    -- hängt richtig.
    local spaeter = F5.Trenner(e)
    local erwartet = Y(doppelt2) - 8 - 8
    if math.abs(Y(spaeter) - erwartet) > 0.6 then
        melde("5 ein später angehängtes Teil hängt falsch -- bei " .. Y(spaeter)
            .. ", erwartet " .. erwartet)
    end
    -- UND ZURÜCK: breiter gezogen steht alles wieder, wo es war.
    e._sanaBreite = 600
    F5.BreitenNachziehen()
    F5.HoehenNachziehen()
    if math.abs(Y(trenner) - t0) > 0.6 then
        melde("5 wieder breit steht der Trenner nicht, wo er war -- " .. Y(trenner)
            .. " statt " .. t0)
    end
end

-- DAS FENSTER LAESST SICH NICHT KLEINER ZIEHEN ALS SEINE SEITEN HOCH
-- SIND. Abschnitt 3 oben prüft, dass nichts herausragt -- hier steht,
-- WARUM es bei der kleinen Höhe nicht herausragt: sie wird geklemmt.
do
    F0.rahmen:SetHeight(VORGABE - 140)
    local klein = F0.HoeheGesetzt()
    F0.rahmen:SetHeight(VORGABE)
    local normal = F0.HoeheGesetzt()
    if klein ~= normal then
        melde("3 eine Höhe unter der Vorgabe wird nicht geklemmt -- Inhalt "
            .. tostring(klein) .. " statt " .. tostring(normal))
    end
    -- Und die Grenze, die der Griff bekommt, ist dieselbe.
    local grenzen = F0.rahmen._grenzen
    wahr("3 SetResizeBounds wurde nie gerufen", grenzen ~= nil)
    if grenzen then
        if grenzen[2] ~= VORGABE then
            melde("3 der Griff lässt kleiner ziehen als die Vorgabe -- Mindesthöhe "
                .. tostring(grenzen[2]) .. ", Vorgabe " .. tostring(VORGABE))
        end
    end
end

-- UND DER FALL AUS DEM FILM, ausdrücklich: auf "klick" steht die
-- Knopfreihe UNTER der Liste, bei jeder Höhe.
do
    local S2, _, w2, F2 = Welt(nil)
    F2.Oeffnen("klick")
    local seite = F2.seiten["klick"].inhalt
    for _, hoehe in ipairs({VORGABE + 260, VORGABE + 60, VORGABE}) do
        F2.rahmen:SetHeight(hoehe)
        F2.HoeheGesetzt()
        local fach, darunter = nil, 0
        for _, f in ipairs(Gestapelt(w2, seite)) do
            if f.inhalt and f.rollt ~= nil and f._punkte[#f._punkte][2] == seite then fach = f end
        end
        wahr("4 klick: kein Rollfach gefunden", fach ~= nil)
        if fach then
            local fu = Oben(fach, seite) - fach._hoehe
            for _, f in ipairs(Gestapelt(w2, seite)) do
                local o = Oben(f, seite)
                if f ~= fach and o and o <= fu + 0.5 and f._punkte[#f._punkte][2] == seite then
                    darunter = darunter + 1
                    -- Der Abstand zur Unterkante des Fachs ist bei
                    -- jeder Höhe derselbe.
                end
            end
            wahr("4 klick bei " .. hoehe .. ": unter der Liste steht nichts ("
                .. darunter .. ")", darunter >= 2)
            -- Die Liste nutzt die Höhe: sie wächst mit.
            if hoehe > VORGABE then
                -- 240 statt 300, seit 0.106.0: unter der Liste steht
                -- der Regler für das Mausrad (54 Einheiten).
                wahr("4 klick: die Liste wächst nicht mit", fach._hoehe > 240)
            end
        end
    end
    -- Der Hinweis steht nur EINMAL da.
    local n = #Stube.Bausteine(seite, "text", "Zauber: Liste oder Kennung tippen")
    if n ~= 1 then melde("4 klick: der Hinweis steht " .. n .. " mal da, erwartet 1") end
end

-------------------------------------------------
-- 5. (0.94.2) EINE REIHE IST SO HOCH WIE IHR HÖCHSTES FACH -- NICHT HÖHER
--
-- Gemeldet am Bild des Designers: "die UI sieht unaufgeräumt aus".
-- Unter Vorlage, Breite und Höhe klaffte eine Lücke: die Reihe war 91
-- hoch, ihr Inhalt 46. Breite und Höhe stehen in einer Reihe IM Fach,
-- und deren Zuwachs wurde beim ersten Neustapeln ein zweites Mal
-- gezählt. Gemessen wird darum JEDE Reihe auf JEDER Seite, vor und
-- nach einem Zug am Fenster.
-------------------------------------------------
do
    local function ReihenPruefen(wann)
        local gesehen, verschachtelt = 0, 0
        for _, f in ipairs(w0.rahmen or {}) do
            local faecher = f._sanaFaecher
            if type(faecher) == "table" and type(f._sanaHoch) == "number" then
                gesehen = gesehen + 1
                local hoechstes = 0
                for _, fach in ipairs(faecher) do
                    for _, e in ipairs(fach._sanaStapel or {}) do
                        local h = e.gelegt or e.hoehe or 0
                        local jetzt = e.element and e.element._sanaSlot
                            and e.element._sanaSlot.hoeheJetzt
                        if type(jetzt) == "function" then
                            h = jetzt() or h
                            verschachtelt = verschachtelt + 1
                        end
                        local unten = -(e.y or 0) + h
                        if unten > hoechstes then hoechstes = unten end
                    end
                end
                -- Leere Reihen und solche, deren Fächer sich selbst
                -- legen, haben nichts zu vergleichen.
                if hoechstes > 0 and f._sanaHoch - hoechstes > 2 then
                    melde("5 " .. wann .. ": eine Reihe ist " .. f._sanaHoch
                        .. " hoch, ihr höchstes Fach endet bei "
                        .. string.format("%.1f", hoechstes))
                end
            end
        end
        return gesehen, verschachtelt
    end
    for _, ansicht in ipairs(Ansichten(F0)) do Zeige(F0, ansicht) end
    local n, v = ReihenPruefen("nach dem Bauen")
    wahr("5 INSTRUMENT: keine Reihe gefunden", n >= 10)
    wahr("5 INSTRUMENT: keine Reihe in einem Fach gefunden", v >= 1)
    F0.rahmen:SetHeight(VORGABE + 200)
    if F0.HoehenNachziehen then F0.HoehenNachziehen() end
    ReihenPruefen("nach dem Ziehen")
    F0.rahmen:SetHeight(VORGABE)
    if F0.HoehenNachziehen then F0.HoehenNachziehen() end
    ReihenPruefen("nach dem Zurückziehen")
end

print("---- ziehen_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler > 0 and 1 or 0)
