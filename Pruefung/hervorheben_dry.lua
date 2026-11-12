--[==[
Trockenlauf 0.71.0: die Quelle "mouseover" (Module/Hervorheben.lua).

DIE SCHAERFSTE BEHAUPTUNG steht in Abschnitt 3: der Haken haengt per
HookScript und NICHT per SetScript. Der Einheitenknopf erbt
SecureHandlerEnterLeaveTemplate, dessen OnEnter ein XML-Skript ist --
ein SetScript ersetzte es, und damit fielen die Bindungen fuer Mausrad
und Tastatur als Klickzauber aus. Der eigene Vorgänger schreibt sich genau
das als Kommentar hinter die Zeile.

DIE ZWEITSCHAERFSTE steht in Abschnitt 4: zwei Knoepfe mit DEMSELBEN
Charakter, und nur der unter der Maus leuchtet. Haenge die Quelle am
Einheiten-Token statt am Knopf, leuchteten beide -- ein Gruppenknopf
und ein Zielknopf zeigen dieselbe Einheit.

DIE DRITTE steht in Abschnitt 5: kein Show und kein Hide, nur
Deckkraft. Ein Hide() auf einem Teil eines geschuetzten Knopfes ist der
Fehler, der in 0.70.1 behoben wurde.

Umgebungsvariablen: TOC, KARG, LAUT.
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

local DATEIEN = Stube.AusToc(WURZEL, TOC)

local welt = {
    print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
    name = "Nolaf", reich = "Thrall", klasse = "PRIEST", kraftTyp = 0,
    kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
    verbunden = true, rolle = "HEALER",
}
local S, u = Stube.Laden(WURZEL, DATEIEN, welt)

-- DEN ANMELDEWEG DES SPIELS GEHEN, wie Pruefung/designer_dry.lua
-- (Zeile 55-81). Module melden ihre Quellen beim LADEN an; erst
-- PLAYER_LOGIN zieht sie in V.FELDER nach (Sana.lua:53-55), und erst
-- danach taugt ein Katalogeintrag. Ohne das prueft der Lauf eine Lage,
-- die es im Spiel nicht gibt -- und zwar fuer JEDEN Eintrag, nicht nur
-- fuer den neuen.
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
local M = S.module and S.module.hervorheben
local I = S.rahmen.indikator
local K = S.rahmen.knopf

wahr("0 Module/Hervorheben.lua nicht geladen", type(M) == "table")
if type(M) ~= "table" then
    print("---- hervorheben_dry: " .. fehler .. " Fehler")
    os.exit(1)
end

-------------------------------------------------
-- 1. DIE QUELLE IST ANGEMELDET -- UND TRAEGT DIE RICHTIGEN ARTEN
-------------------------------------------------
do
    pruefe("1 die Quelle heisst nicht mouseover", M.NAME, "mouseover")
    wahr("1 I.QuelleTraegt fehlt", type(I.QuelleTraegt) == "function")
    if type(I.QuelleTraegt) == "function" then
        -- WAS SIE TRAGEN MUSS.
        for _, art in ipairs({"rahmen", "kasten"}) do
            wahr("1 die Quelle traegt die Art " .. art .. " nicht",
                I.QuelleTraegt("mouseover", art))
        end
        -- UND WAS NICHT: eine Hervorhebung ist keine Schrift. Ohne
        -- diese Zeile waere "traegt alles" von "traegt das Richtige"
        -- nicht zu unterscheiden.
        for _, art in ipairs({"text", "symbol", "auren", "heilvorschau"}) do
            pruefe("1 die Quelle traegt die Art " .. art .. " doch",
                I.QuelleTraegt("mouseover", art) and true or false, false)
        end
        -- "flaeche" ist KEINE Art (I.ARTEN kennt sie nicht), sondern
        -- eine Ebene. Der Katalogeintrag legt dafuer einen Kasten.
        local istArt = false
        for _, a in ipairs(I.ARTEN) do if a == "flaeche" then istArt = true end end
        pruefe("1 \"flaeche\" ist doch eine Art geworden", istArt, false)
    end
end

-------------------------------------------------
-- 2. DER KATALOG BIETET SIE AN
--
-- GEPRUEFT WERDEN DIE VORAUSSETZUNGEN, NICHT KatalogTaugt SELBST.
--
-- KatalogTaugt liest V ueber eine Modulvariable, die der Designer erst
-- in Aufbauen() setzt -- also beim ersten OEFFNEN der Seite
-- (Oberflaeche/Designer.lua:4688). Ohne aufgebaute Oberflaeche gibt es
-- fuer JEDEN Eintrag false zurueck, auch fuer die alten; dieser Lauf
-- maesse dann nichts. Dass KatalogTaugt seine drei Bedingungen
-- wirklich liest, prueft Pruefung/voll_dry.lua Abschnitt 9 mit
-- aufgebauter Oberflaeche ("taugt == #KATALOG").
--
-- HIER stehen die drei Bedingungen selbst: der Eintrag ist da, seine
-- Art und seine Quelle sind in V.FELDER erlaubt, und die Quelle traegt
-- die Art.
-------------------------------------------------
do
    local D = S.oberflaeche and S.oberflaeche.designer
    local V = S.kern.vorlage
    wahr("2 Oberflaeche/Designer fehlt", type(D) == "table")

    local function Erlaubt(feldname, wert)
        for _, f in ipairs(V.FELDER) do
            if f.name == feldname then
                for _, w in ipairs(f.werte or {}) do
                    if w == wert then return true end
                end
                return false
            end
        end
        return false
    end

    -- INSTRUMENTBELEG: eine Quelle, die es NICHT gibt, ist auch nicht
    -- erlaubt. Ohne ihn koennte Erlaubt() blind wahr geben.
    pruefe("2 eine erfundene Quelle gilt als erlaubt",
        Erlaubt("quelle", "gibtesnicht"), false)
    wahr("2 die Quelle mouseover steht nicht in V.FELDER",
        Erlaubt("quelle", "mouseover"))

    if type(D) == "table" and type(D.KATALOG) == "table" then
        local gesucht = {["Mouseover (Rand)"] = false,
                         ["Mouseover (Fläche)"] = false}
        for _, e in ipairs(D.KATALOG) do
            local v = e.vorgabe
            if gesucht[e.name] == false and type(v) == "table" then
                gesucht[e.name] = true
                pruefe("2 \"" .. e.name .. "\" hat die falsche Quelle",
                    v.quelle, "mouseover")
                wahr("2 \"" .. e.name .. "\": die Art " .. tostring(v.art)
                    .. " ist nicht erlaubt", Erlaubt("art", v.art))
                wahr("2 \"" .. e.name .. "\": die Quelle traegt die Art "
                    .. tostring(v.art) .. " nicht",
                    I.QuelleTraegt(v.quelle, v.art))
                -- KEINE WERKSVORGABE: eine neue Ebene darf in einer
                -- bestehenden Vorlage nicht von selbst auftauchen.
                pruefe("2 \"" .. e.name .. "\" hat eine Werksvorgabe",
                    v.werksvorgabe, nil)
            end
        end
        for name, da in pairs(gesucht) do
            wahr("2 der Katalog bietet \"" .. name .. "\" nicht an", da)
        end
    end
end

-------------------------------------------------
-- 3. DER HAKEN HAENGT -- UND ERSETZT NICHTS
--
-- Hier steht, warum diese Datei vorsichtig ist.
-------------------------------------------------
do
    local G = S.rahmen.gruppe
    G.Aufbauen()
    local knopf = G.knoepfe and G.knoepfe[1]
    wahr("3 kein Knopf gebaut", type(knopf) == "table")
    if type(knopf) == "table" then
        local sk = knopf._skripte or {}
        -- DIE HAKEN SIND DA. Die Stube legt einen HookScript unter
        -- <name>_haken ab, ein SetScript unter <name>.
        wahr("3 kein OnEnter-Haken am Knopf",
            type(sk["OnEnter_haken"]) == "function")
        wahr("3 kein OnLeave-Haken am Knopf",
            type(sk["OnLeave_haken"]) == "function")

        -- UND SANA HAT KEIN OnEnter GESETZT. Das ist die Behauptung,
        -- um die es geht: SetScript ersetzte das XML-Skript der
        -- Vorlage SecureHandlerEnterLeaveTemplate, und damit fiele der
        -- _onenter-Schnipsel aus -- also Mausrad und Tastatur als
        -- Klickzauber.
        pruefe("3 SANA HAT OnEnter MIT SetScript GESETZT --"
            .. " das toetet die Bindungen fuer Rad und Tastatur",
            sk["OnEnter"], nil)
        pruefe("3 SANA HAT OnLeave MIT SetScript GESETZT",
            sk["OnLeave"], nil)

        -- UND NUR EINMAL. HookScript haengt AN, es ersetzt nicht --
        -- zweimal angehaengt hiesse zwei Rufe je Mausbewegung, und das
        -- faellt im Spiel nie auf. Gemessen am Rueckgabewert: der
        -- zweite Versuch muss abgelehnt werden.
        local Anlegen = nil
        for _, m in ipairs(K.module or {}) do
            if m.name == "hervorheben" then Anlegen = m.anlegen end
        end
        wahr("3 das Modul hervorheben ist nicht angemeldet",
            type(Anlegen) == "function")
        if type(Anlegen) == "function" then
            pruefe("3 DER HAKEN WIRD EIN ZWEITES MAL GEHAENGT",
                Anlegen(knopf), false)
        end
    end
end

-------------------------------------------------
-- 3b. I.Stellen MERKT DEN KNOPF AM TEIL
--
-- Ohne das findet die Quelle ihren Knopf nicht, und ein Teil ohne
-- Knopf gilt als "nicht unter der Maus" -- die Hervorhebung bliebe
-- immer aus. Gemessen an I.Stellen und nicht an einem von Hand
-- gesetzten teil.knopf: sonst prueft der Lauf seine eigene Vorbereitung.
-------------------------------------------------
do
    local G = S.rahmen.gruppe
    G.Aufbauen()
    local knopf = G.knoepfe and G.knoepfe[1]
    if type(knopf) == "table" then
        local region = Stube.Attrappe("Frame", "SanaProbeStellen")
        local teil = {region = region, art = "rahmen"}
        pruefe("3b der Teil kennt vor I.Stellen schon einen Knopf",
            teil.knopf, nil)
        I.Stellen(teil, {art = "rahmen", quelle = "mouseover",
            anker = "TOPLEFT", x = 0, y = 0, breite = 0, hoehe = 0}, knopf)
        pruefe("3b I.Stellen MERKT DEN KNOPF NICHT --"
            .. " die Hervorhebung findet ihn nie", teil.knopf, knopf)

        -- UND NICHT JEDEN BEZUG: in der Designer-Vorschau ist es der
        -- Vorschaurahmen, und der hat keinen zustand. Ein teil.knopf,
        -- der dorthin zeigt, waere eine Zusage, die nicht gilt.
        local teil2 = {region = Stube.Attrappe("Frame", "SanaProbeStellen2"),
                       art = "rahmen"}
        local keinKnopf = Stube.Attrappe("Frame", "SanaKeinKnopf")
        I.Stellen(teil2, {art = "rahmen", quelle = "mouseover",
            anker = "TOPLEFT", x = 0, y = 0, breite = 0, hoehe = 0}, keinKnopf)
        pruefe("3b ein Rahmen ohne zustand gilt als Knopf",
            teil2.knopf, nil)
    end
end

-------------------------------------------------
-- 4. NUR DER KNOPF UNTER DER MAUS
-------------------------------------------------
do
    local G = S.rahmen.gruppe
    G.Aufbauen()
    local a, b = G.knoepfe[1], G.knoepfe[2]
    wahr("4 keine zwei Knoepfe", type(a) == "table" and type(b) == "table")
    if type(a) == "table" and type(b) == "table" then
        -- INSTRUMENTBELEG: beide tragen denselben Charakter. Ohne das
        -- koennte die Frage danach nichts unterscheiden -- zwei
        -- Knoepfe mit verschiedenen Einheiten leuchten ohnehin
        -- verschieden.
        K.Charakter(b, a.zustand.charakter)
        pruefe("4 die zwei Knoepfe tragen nicht denselben Charakter",
            b.zustand.charakter, a.zustand.charakter)

        local function Betreten(k, an)
            local fn = k._skripte and k._skripte[an and "OnEnter_haken"
                or "OnLeave_haken"]
            if type(fn) == "function" then fn(k) return true end
            return false
        end

        wahr("4 der OnEnter-Haken laeuft nicht", Betreten(a, true))
        pruefe("4 der Merker steht nicht am betretenen Knopf",
            a.zustand.mouseover, true)
        pruefe("4 DER ZWEITE KNOPF IST AUCH MARKIERT --"
            .. " die Quelle haengt am Charakter statt am Knopf",
            b.zustand.mouseover, nil)

        wahr("4 der OnLeave-Haken laeuft nicht", Betreten(a, false))
        pruefe("4 der Merker bleibt nach dem Verlassen stehen",
            a.zustand.mouseover, false)
    end
end

-------------------------------------------------
-- 5. DIE FUELLUNG: DECKKRAFT, KEIN Show/Hide
-------------------------------------------------
do
    local quelle = nil
    for _, q in ipairs(I.QUELLEN or {}) do
        if q == "mouseover" then quelle = q end
    end
    wahr("5 mouseover steht nicht in I.QUELLEN", quelle ~= nil)

    -- Ein Teil von Hand, damit die Fuellung ohne die ganze Oberflaeche
    -- zu messen ist.
    local region = Stube.Attrappe("Frame", "SanaProbeRegion")
    local gesetzt = {}
    region.SetAlpha = function(self, a) gesetzt[#gesetzt + 1] = a end
    -- DER WAECHTER GILT NUR WAEHREND DES FUELLENS. I.Loesen versteckt
    -- die Region mit Absicht -- der Teil geht in den Vorrat -- und
    -- waere sonst ein Fehlalarm.
    local wacht = true
    region.Hide = function()
        if wacht then
            melde("5 DIE FUELLUNG RUFT Hide() --"
                .. " auf einem Teil eines geschuetzten Knopfes")
        end
    end
    region.Show = function()
        if wacht then melde("5 DIE FUELLUNG RUFT Show()") end
    end
    local knopf = {zustand = {mouseover = false}}
    local teil = {region = region, art = "rahmen", knopf = knopf}
    local eintrag = {art = "rahmen", quelle = "mouseover",
                     farbe = {1, 1, 1, 0.6}}

    local f = I.QuelleFuellen and I.QuelleFuellen("mouseover") or nil
    if type(f) ~= "function" then
        -- Ohne einen Weg an die Fuellfunktion ueber I.Fuellen gehen.
        I.Fuellen(teil, eintrag, "raid1", "gruppe")
    else
        f(teil, eintrag, "raid1", "gruppe")
    end
    pruefe("5 ohne Maus ist die Deckkraft nicht 0", gesetzt[#gesetzt], 0)

    knopf.zustand.mouseover = true
    I.Fuellen(teil, eintrag, "raid1", "gruppe")
    pruefe("5 mit Maus ist die Deckkraft nicht 1", gesetzt[#gesetzt], 1)

    -- EIN TEIL OHNE KNOPF IST DIE VORSCHAU, UND DIE ZEIGT (0.71.2).
    --
    -- Bis dahin stand hier das Gegenteil, und die Begruendung dazu
    -- ("kein Knopf darf nicht immer sichtbar heissen, sonst
    -- leuchtete jeder Rahmen dauerhaft") hat den Fehler gedeckt, den
    -- der Nutzer dann gemeldet hat: im Designer war die Hervorhebung
    -- UNSICHTBAR, und mit ihr jede Einstellung daran.
    --
    -- Die Sorge traegt nicht: I.Stellen setzt teil.knopf, sobald der
    -- Bezug eine zustand-Tabelle hat, und laeuft bei jedem Auffrischen
    -- VOR Fuellen. "Kein Knopf" gibt es am echten Knopf nicht --
    -- Abschnitt 4 misst das mit zwei echten Knoepfen.
    knopf.zustand.mouseover = false
    local ohne = {region = region, art = "rahmen"}
    I.Fuellen(ohne, eintrag, "raid1", "gruppe")
    pruefe("5 EIN TEIL OHNE KNOPF ZEIGT NICHT", gesetzt[#gesetzt], 1)

    -- UND DER CHARAKTER ENTSCHEIDET NICHT MIT. Mit Knopf und ohne
    -- Maus bleibt es aus, auch wenn gar kein Charakter kommt -- sonst
    -- waere die alte Bedingung (charakter == nil) nur umbenannt.
    I.Fuellen(teil, eintrag, nil, "gruppe")
    pruefe("5 OHNE CHARAKTER, ABER MIT KNOPF UND OHNE MAUS: ZEIGT",
        gesetzt[#gesetzt], 0)

    -- UND DAS LOESEN NIMMT SIE ZURUECK. Ein Teil geht in den Vorrat
    -- und kaeme sonst unsichtbar wieder.
    wacht = false
    local n = #gesetzt
    I.Loesen(teil)
    wahr("5 I.Loesen setzt die Deckkraft nicht zurueck",
        #gesetzt > n and gesetzt[#gesetzt] == 1)
end

-------------------------------------------------
-- 6. ABSCHALTEN RAEUMT DEN MERKER
--
-- Sonst kaeme ein Knopf beim naechsten Beitritt hervorgehoben zurueck,
-- ohne dass eine Maus darauf steht.
-------------------------------------------------
do
    local G = S.rahmen.gruppe
    G.Aufbauen()
    local knopf = G.knoepfe[1]
    if type(knopf) == "table" then
        local fn = knopf._skripte and knopf._skripte["OnEnter_haken"]
        if type(fn) == "function" then fn(knopf) end
        pruefe("6 der Merker steht nicht", knopf.zustand.mouseover, true)
        K.Charakter(knopf, nil)
        pruefe("6 DER MERKER BLEIBT NACH DEM ABSCHALTEN STEHEN",
            knopf.zustand.mouseover, false)
    end
end

-------------------------------------------------
-- 7. DIE HERVORHEBUNG RUNDET MIT (0.71.1)
--
-- Gemeldet war: "das hervorheben funktioniert ueberschreibt aber die
-- runden Ecken, im Moment des hervorhebns wird alles ohne rundung
-- angezeigt".
--
-- ZWEI URSACHEN, eine je Katalogeintrag:
--
-- "Mouseover (Rand)" war ein "rahmen". Die Art legt vier GERADE
-- Kantentexturen an (BauRahmen) und kann grundsaetzlich nicht runden --
-- an einem Knopf mit Radius 4 stehen die Enden ueber die Rundung
-- hinaus, und zu sehen ist ein scharfkantiges Rechteck.
--
-- "Hervorheben (Flaeche)" war ein Kasten OHNE kastenRadius. Ohne
-- Radius und ohne Rand gibt KastenForm nichts zurueck, und dann
-- bekommt die Flaeche die Rueckfallmaske mit KASTEN_RADIUS = 2 --
-- zwei gegen die vier des Knopfes, also auch ueberstehende Ecken.
--
-- Abschnitt 7c ist der GEGENBEWEIS zur ersten Ursache: er zeigt an
-- derselben Maschine, dass ein "rahmen" keine Form bekommt. Ohne ihn
-- waere "kasten ist richtig" eine Behauptung ueber den neuen Eintrag
-- und keine ueber die Art.
-------------------------------------------------
do
    -- 7a DER KATALOG SELBST, am Quelltext gelesen. Der Katalog braucht
    -- eine aufgebaute Oberflaeche; die beiden Vorgaben stehen aber als
    -- Text in der Datei, und genau dort ist der Fehler entstanden.
    local pfad = WURZEL .. "/Oberflaeche/Designer.lua"
    local h = io.open(pfad, "r")
    wahr("7a Oberflaeche/Designer.lua nicht lesbar", h ~= nil)
    if h then
        local text = h:read("*a")
        h:close()
        local gesehen = 0
        for _, kennung in ipairs({"mouseoverrand", "mouseoverflaeche"}) do
            -- Den Eintrag ab seiner Kennung bis zum Ende der Vorgabe
            -- schneiden: "}}," steht genau am Schluss eines Eintrags.
            local von = text:find('kennung = "' .. kennung .. '"', 1, true)
            wahr("7a Eintrag " .. kennung .. " steht nicht im Katalog",
                von ~= nil)
            if von then
                gesehen = gesehen + 1
                local bis = text:find("}},", von, true) or #text
                local block = text:sub(von, bis)
                wahr("7a " .. kennung .. " IST KEIN kasten"
                    .. " -- vier gerade Kanten runden nicht",
                    block:find('art = "kasten"', 1, true) ~= nil)
                wahr("7a " .. kennung .. " IST EIN rahmen",
                    block:find('art = "rahmen"', 1, true) == nil)
                wahr("7a " .. kennung .. " TRAEGT KEINEN kastenRadius"
                    .. " -- dann greift die Rueckfallmaske mit 2",
                    block:find("kastenRadius", 1, true) ~= nil)
            end
        end
        -- INSTRUMENTBELEG: ohne ihn meldet der Abschnitt "alles gut",
        -- wenn das Schneiden daneben greift und nichts geprueft wurde.
        pruefe("7a NICHT BEIDE EINTRAEGE GEPRUEFT", gesehen, 2)
    end

    -- 7b UND DIE FELDER WIRKEN AUCH. Ein Kasten mit Radius und Rand
    -- bekommt einen Rundrahmen; ohne ihn traegt die einfache Textur
    -- die Farbe und bleibt scharfkantig.
    local A = S.kern.aussehen
    if type(A) == "table" and type(A.KannRunden) == "function"
        and A.KannRunden() then
        local bezug = u.CreateFrame("Frame")
        bezug:SetSize(120, 40)
        local halter = u.CreateFrame("Frame", nil, bezug)

        local rand = {art = "kasten", quelle = "mouseover",
            anker = "TOPLEFT", x = 0, y = 0, breite = 0, hoehe = 0,
            farbe = {1, 1, 1, 0}, kastenRadius = 4, randAn = true,
            randDicke = 1, randFarbe = {1, 1, 1, 0.8}}
        local t1 = I.Anlegen(halter, rand)
        I.Stellen(t1, rand, bezug)
        wahr("7b DER RAND BEKOMMT KEINE RUNDE FORM", t1.form ~= nil)

        local flaeche = {art = "kasten", quelle = "mouseover",
            ebene = "flaeche", anker = "TOPLEFT", x = 0, y = 0,
            breite = 0, hoehe = 0, farbe = {1, 1, 1, 0.18},
            kastenRadius = 4}
        local t2 = I.Anlegen(halter, flaeche)
        I.Stellen(t2, flaeche, bezug)
        wahr("7b DIE FLAECHE BEKOMMT KEINE RUNDE FORM", t2.form ~= nil)

        -- UND DIE KEHRSEITE: ein Kasten OHNE Radius und OHNE Rand
        -- bekommt KEINE Form. Ohne diese Behauptung waere "die Form
        -- ist da" allein damit zu erfuellen, dass KastenForm immer
        -- eine baut -- dann truege jeder scharfkantige Kasten im
        -- ganzen Addon einen Rundrahmen, und 7b saehe es nicht.
        local scharf = {art = "kasten", anker = "TOPLEFT", x = 0, y = 0,
            breite = 20, hoehe = 6, farbe = {0, 0, 0, 0.8}}
        local t0 = I.Anlegen(halter, scharf)
        I.Stellen(t0, scharf, bezug)
        wahr("7b EIN KASTEN OHNE RADIUS UND OHNE RAND BEKOMMT EINE FORM",
            t0.form == nil)

        -- 7c DER GEGENBEWEIS: dieselbe Maschine, Art "rahmen" mit
        -- Radius und Rand im Eintrag -- und trotzdem keine Form,
        -- sondern vier Kanten. Das ist der Grund, warum der Eintrag
        -- UMGESTELLT und nicht nur um ein Feld ergaenzt wurde.
        local alt = {art = "rahmen", quelle = "mouseover",
            anker = "TOPLEFT", x = 0, y = 0, breite = 0, hoehe = 0,
            farbe = {1, 1, 1, 0.6}, kastenRadius = 4, randAn = true}
        local t3 = I.Anlegen(halter, alt)
        I.Stellen(t3, alt, bezug)
        wahr("7c ein rahmen hat keine vier Kanten", t3.kanten ~= nil)
        wahr("7c EIN rahmen BEKOMMT EINE FORM"
            .. " -- dann ist die Begruendung im Katalog falsch",
            t3.form == nil)
        -- UND DAS IST KEINE MESSUNG, SONDERN EINE FOLGE DES AUFBAUS:
        -- KastenForm steht allein im kasten-Zweig von I.Stellen, ein
        -- rahmen kommt dort nie vorbei. Die zwei Zeilen darueber
        -- werden also auch wahr bleiben, wenn jemand KastenForm
        -- kaputtmacht -- gemessen wird das in 7d, am Quelltext.
    else
        -- Sichtbar machen, dass 7b/7c NICHT gelaufen sind. Ein stumm
        -- uebersprungener Block ist in 0.70.0 schon einmal als
        -- "alles gut" durchgegangen.
        print("---- hervorheben_dry: 7b/7c uebersprungen (kein Runden)")
    end
end

-- 7d WARUM DIE ART NICHT ZU RETTEN WAR, am Quelltext belegt. Der
-- rahmen-Zweig von I.Stellen kennt keine Form und keine Maske:
-- er legt vier Kantentexturen und sonst nichts. Wer das aendert,
-- aendert die Begruendung im Katalog mit -- und bekommt hier
-- einen Fehler, der ihn daran erinnert.
do
    local h = io.open(WURZEL .. "/Rahmen/Indikator.lua", "r")
    wahr("7d Rahmen/Indikator.lua nicht lesbar", h ~= nil)
    if h then
        local text = h:read("*a")
        h:close()
        local von = text:find('elseif art == "rahmen" then', 1, true)
        wahr("7d der rahmen-Zweig ist nicht zu finden", von ~= nil)
        if von then
            local bis = text:find('elseif art == ', von + 20, true)
                or #text
            local zweig = text:sub(von, bis)
            wahr("7d DER rahmen-ZWEIG RUFT KastenForm"
                .. " -- dann kann die Art doch runden"
                .. " und der Katalogeintrag waere falsch",
                zweig:find("KastenForm", 1, true) == nil)
            wahr("7d DER rahmen-ZWEIG HAENGT EINE MASKE AN",
                zweig:find("Maske", 1, true) == nil)
            -- UND ER LEGT WIRKLICH KANTEN: ohne diese Zeile koennte
            -- der Zweig leer sein und die zwei Behauptungen darueber
            -- waeren wahr, ohne etwas zu bedeuten.
            wahr("7d der rahmen-Zweig legt keine Kanten an",
                zweig:find("KantenStellen", 1, true) ~= nil)
        end
    end
end

-------------------------------------------------
-- 8. DER ECHTE WEG DER DESIGNER-VORSCHAU (0.71.2)
--
-- DIESER ABSCHNITT IST DER, DER GEFEHLT HAT. Abschnitt 5 prueft die
-- Fuellung von Hand, mit charakter = nil -- und genau DIESE Lage gibt
-- es in der Vorschau nicht: I.Vorschau ruft I.Fuellen mit
-- I.VorschauCharakter(rahmen), also mit "player". Der Lauf war gruen,
-- und der Nutzer sah im Designer trotzdem nichts.
--
-- Die Lehre, zum wiederholten Mal: EINE NACHGEBAUTE LAGE IST KEINE
-- MESSUNG. Wer den echten Einstieg hat (hier I.Vorschau), nimmt ihn.
-------------------------------------------------
do
    local A = S.kern.aussehen
    local bezug = u.CreateFrame("Frame")
    bezug:SetSize(120, 40)
    local halter = u.CreateFrame("Frame", nil, bezug)

    local eintrag = {art = "kasten", quelle = "mouseover",
        ebene = "flaeche", anker = "TOPLEFT", x = 0, y = 0,
        breite = 0, hoehe = 0, farbe = {1, 1, 1, 0.18},
        kastenRadius = 5, randAn = true, randDicke = 1,
        randFarbe = {0, 0, 0, 1}}

    -- INSTRUMENTBELEG ZUERST: die Vorschau fuellt MIT Charakter.
    -- Darauf ruht die ganze Aussage dieses Abschnitts -- fuellte
    -- I.Vorschau mit nil, pruefte er die alte Lage unter neuem Namen
    -- und waere gruen, ohne etwas zu wissen.
    --
    -- AM QUELLTEXT UND NICHT AN I.VorschauCharakter: die Funktion
    -- gibt immer einen Charakter, gemessen werden muss der RUF in
    -- I.Vorschau. Eine erste Fassung fragte die Funktion und hat die
    -- Mutation "die Vorschau nimmt keinen Charakter mehr" glatt
    -- durchgelassen -- die Gegenprobe hat es gezeigt.
    wahr("8 I.VorschauCharakter fehlt",
        type(I.VorschauCharakter) == "function"
            and I.VorschauCharakter("gruppe") ~= nil)
    do
        local h = io.open(WURZEL .. "/Rahmen/Indikator.lua", "r")
        wahr("8 Rahmen/Indikator.lua nicht lesbar", h ~= nil)
        if h then
            local text = h:read("*a")
            h:close()
            wahr("8 I.VORSCHAU FUELLT NICHT MEHR MIT CHARAKTER"
                .. " -- dann misst dieser Abschnitt die falsche Lage",
                text:find("I.Fuellen(teil, eintrag,"
                    .. " I.VorschauCharakter(rahmen), rahmen)",
                    1, true) ~= nil)
        end
    end

    local teil = I.Vorschau(halter, eintrag, bezug, "gruppe")
    wahr("8 I.Vorschau gibt keinen Teil", type(teil) == "table")
    if type(teil) == "table" then
        -- DAS IST DIE BEHAUPTUNG: im Designer ist die Hervorhebung
        -- ZU SEHEN. Sonst sind Farbe, Rand und Eckradius dort nicht
        -- einzustellen -- man dreht an einem unsichtbaren Ding.
        pruefe("8 DIE HERVORHEBUNG IST IN DER VORSCHAU UNSICHTBAR"
            .. " -- dann wirkt dort keine Einstellung sichtbar",
            teil.region and teil.region._alpha, 1)

        -- UND DER EINGESTELLTE RADIUS KOMMT AN. Der Nutzer hat den
        -- Regler gemeldet; dass die Zahl ankommt, gehoert mitgeprueft.
        if type(A) == "table" and type(A.KannRunden) == "function"
            and A.KannRunden() then
            wahr("8 die Vorschau baut keine runde Form",
                teil.form ~= nil)
            pruefe("8 DER EINGESTELLTE ECKRADIUS KOMMT NICHT AN",
                teil.form and teil.form.radius, 5)

            -- UND ER FOLGT DEM REGLER. Ein Wert, der nur beim
            -- ersten Stellen ankommt, sieht genauso aus.
            eintrag.kastenRadius = 12
            I.Stellen(teil, eintrag, bezug)
            pruefe("8 DER ECKRADIUS FOLGT DEM REGLER NICHT",
                teil.form and teil.form.radius, 12)
        end
    end
end

if fehler == 0 then print("---- hervorheben_dry: alles gut")
else print("---- hervorheben_dry: " .. fehler .. " Fehler") end
os.exit(fehler > 0 and 1 or 0)
