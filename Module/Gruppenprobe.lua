--[[
Gruppenprobe: die Gruppenvorschau lebt (0.98.0).

Verlangt: "ich hätte gern eine Gruppenvorschau, die eine lebendige
Gruppe simuliert, mit Buffs, lebenden Lebensbalken, Fluch, Gift, Tot."

WORAUF SIE STEHT
---------------------------------------------------------------------
Auf der Gruppenvorschau aus 0.33.0 (Rahmen/Gruppe.lua): die füllt den
Block mit Knöpfen auf, die alle auf "player" stehen. Das sind ECHTE
Gruppenknöpfe -- Maße, Anordnung, Indikatoren, alles wie im
Schlachtzug. Nur zeigen sie vierzigmal denselben Charakter bei vollem
Leben.

Die Gruppenprobe baut darum KEINE eigenen Knöpfe. Sie gibt jedem
aufgefüllten Knopf einen erfundenen Zustand (Name, Klasse, Leben,
tot, Fluch oder Gift, Buffs) und zeichnet ihn über das, was die Module
für "player" gezeichnet haben. Die ECHTEN Mitglieder vorn -- auch der
eigene Charakter -- bleiben, wie sie sind.

WAS SIE ÜBERSCHREIBT, UND WOMIT
---------------------------------------------------------------------
  * Lebensbalken: Wert 0 bis 100, über denselben Balken und dieselbe
    Glättung. Die Farbe folgt der Einstellung: Verlauf nach dem
    erfundenen Leben (Lebensbalken.VerlaufFarbe), Klassenfarbe nach der
    erfundenen Klasse.
  * Text der Quelle "name": der erfundene Name; "leben": Prozent.
  * Quelle "status": als Text "Tot", sonst sichtbar oder unsichtbar --
    genau das, was Module/Zustand am echten Knopf tut.
  * Auren: die Behälter des Knopfes sind AUS (sie zeigten die echten
    Auren des Spielers). An ihrer Stelle liegt je Aurenindikator das
    Vorschauraster des Designers (I.Anlegen/I.Stellen -- dieselbe
    Lage, dieselbe Größe, auch senkrecht), gefüllt mit Symbolen:
    Dauerbuffs aus den gelernten, Buffs mit Heilzaubern, Debuffs und
    der Platz "entfernbar" mit Fluch oder Gift in Sanas Dispelbild.

WAS SIE NICHT IST
---------------------------------------------------------------------
Keine Aura geht durch einen Behälter: keine Laufzeit, kein Wischer,
kein Stapel, kein "Rahmen einfärben". Das Raster zeigt höchstens so
viele Symbole wie der Designer (drei je Indikator). Reichweite, Aggro,
Mana und Heilvorschau bleiben die des eigenen Charakters. Sie zeigt,
WIE ES AUSSIEHT -- nicht, ob ein Filter im Ernstfall greift.

NUR AUSSERHALB DES KAMPFES, und mit Kampfbeginn ist sie aus: die
Aurenbehälter hängen am geschützten Knopf und lassen sich im Kampf
nicht schalten. PLAYER_REGEN_DISABLED kommt, bevor die Sperre greift.

SIE WIRD NICHT GESPEICHERT -- wie die Gruppenvorschau selbst.

DIE REIHENFOLGE ZÄHLT: dieses Modul meldet sich als LETZTES am Knopf
an (in beiden TOC nach allen anderen Modulen). Frischt ein Ereignis
einen Knopf auf, zeichnen erst die anderen für "player" und danach
dieses darüber. Was nicht über K.Auffrischen läuft, holt der Takt
nach einer halben Sekunde ein.
]]
local _, S = ...

local W = S.kern.werte
local Kampf = S.kern.kampf
local K = S.rahmen.knopf
local I = S.rahmen.indikator

local M = {}
S.module.gruppenprobe = M

-- DER TAKT IST EIN ZEHNTEL (0.111.2), nicht mehr ein halbes. Gemeldet:
-- "die Simulation der Lebensbalken wirkt so ruckartig, das sieht mit
-- echten Werten smoother aus". Drei Ursachen, alle hier:
--
--   1. Alle Balken sprangen IM SELBEN AUGENBLICK, zweimal je Sekunde.
--      Jetzt hat jedes Mitglied seine eigenen Zeiten (hiebAb, tickAb,
--      heilAb), zufällig versetzt -- wie Treffer in einem Kampf.
--   2. Ein Schritt nahm bis zu 28 und gab bis zu 24 zugleich. Jetzt
--      kommen viele kleine Hiebe, selten ein grosser, und Heilung als
--      Ticks über Zeit plus gelegentlich eine direkte.
--   3. SetMinMaxValues lief bei JEDEM Strich mit. Im leichten Strich
--      (nur das Leben hat sich bewegt) wird nur noch der Wert gesetzt,
--      damit die Glättung des Balkens (L.GLATT) ungestört ausläuft.
--
-- Der feinere Takt zeichnet NICHT mehr: Texte und Auren werden nur
-- neu gelegt, wenn sich der Zustand ändert (tot, Fluch, Zahl der HoTs).
local TAKT = 0.1
local MINDESTENS = 5        -- so groß wird die Vorschau, wenn sie aus war
local WAS_NEU = {groesse = true, indikatoren = true}

-- Erfundene Namen. Keiner davon steht in einem anderen Addon.
local NAMEN = {"Alda", "Bero", "Cuno", "Dara", "Edda", "Falk", "Gesa",
    "Hauke", "Imke", "Jost", "Kira", "Lars", "Mila", "Nils", "Oda", "Piet",
    "Runa", "Sven", "Tessa", "Udo", "Vera", "Wim", "Yara", "Zeno", "Arne",
    "Britt", "Cord", "Dana", "Enno", "Frida", "Gero", "Heike", "Ivo",
    "Jule", "Knut", "Lene", "Malte", "Nora", "Ole", "Paula"}
local KLASSEN = {"WARRIOR", "PRIEST", "DRUID", "MAGE", "ROGUE", "PALADIN",
    "HUNTER", "SHAMAN", "WARLOCK"}

-- Kennungen nur für das SYMBOL (C_Spell.GetSpellTexture). Kennt der
-- Client eine nicht, bleibt das Kästchen grau wie im Designer.
local BILD_HOT = {774, 139, 8936}           -- Verjüngung, Erneuerung, Nachwachsen
local BILD_DAUER = {1126, 1243, 1459}       -- Mal der Wildnis, Seelenstärke, Arkane Intelligenz
-- ALLE VIER ARTEN (0.111.2). Verlangt: "Flüche, Krankheiten, Gifte
-- sollten auch mit simuliert werden" -- bis dahin gab es nur Fluch und
-- Gift, und die Krankheit fehlte. Magie ist dazugekommen, weil sie die
-- vierte Art ist, die das Dispelbild kennt.
-- Fluch der Schwäche, Tödliches Gift, Verschlingende Seuche, Frostnova.
local BILD_ART = {Curse = 702, Poison = 2818, Disease = 2944, Magic = 122}
M.ARTEN = {"Curse", "Poison", "Disease", "Magic"}

-- Der Zufall, austauschbar: der Trockenlauf setzt hier eine Folge ein.
M.Zufall = math.random
local function Zahl(a, b) return M.Zufall(a, b) end
local function Wurf(p) return M.Zufall() < p end

local function T(text)
    local L = S.kern.sprache
    if type(L) == "table" and type(L.T) == "function" then return L.T(text) end
    return text
end

local laeuft = false
local alle = {}             -- [knopf] = schein

function M.Laeuft() return laeuft end
function M.Schein(knopf) return alle[knopf] end

-------------------------------------------------
-- Der erfundene Zustand und sein Lauf
-------------------------------------------------
local function NeuerSchein(i)
    return {
        nr = i,
        name = NAMEN[(i - 1) % #NAMEN + 1],
        klasse = KLASSEN[(i - 1) % #KLASSEN + 1],
        leben = Zahl(55, 100),
        tot = false, totBis = 0,
        art = nil, artBis = 0,
        hots = Zahl(0, 2), hotBis = Zahl(3, 6),
        dauer = Zahl(2, 3),
        uhr = 0,
        -- Die eigenen Zeiten dieses Mitglieds, in Sekunden seiner Uhr:
        -- der nächste Hieb, der nächste Tick der HoTs, die nächste
        -- direkte Heilung. Versetzt, damit nicht alle zugleich zucken.
        hiebAb = Zahl(0, 20) / 10,
        tickAb = Zahl(0, 10) / 10,
        heilAb = Zahl(5, 30) / 10,
        teile = {},
    }
end
M.NeuerSchein = NeuerSchein

-- Ein Schritt von dt Sekunden. Rechnet nur, zeichnet nichts.
local function Schritt(s, dt)
    s.uhr = s.uhr + dt
    if s.tot then
        -- Wiederbelebt, mit wenig Leben.
        if s.uhr >= s.totBis then s.tot, s.leben = false, 40 end
        return
    end
    -- HIEBE: meist klein, manchmal gross, selten einer, der fast
    -- umwirft. Die Schleife holt nach, wenn dt mehrere Hiebe fasst --
    -- begrenzt, damit ein Sprung der Uhr (Takt(20) im Trockenlauf)
    -- nicht hundertmal würfelt.
    local runden = 0
    while s.uhr >= (s.hiebAb or 0) and runden < 6 do
        runden = runden + 1
        if Wurf(0.15) then
            s.leben = s.leben - Zahl(14, 26)
        elseif Wurf(0.04) then
            s.leben = s.leben - Zahl(45, 80)
        else
            s.leben = s.leben - Zahl(3, 9)
        end
        s.hiebAb = math.max(s.hiebAb or 0, s.uhr - 3) + Zahl(4, 22) / 10
    end
    -- TICKS der HoTs, einmal je Sekunde.
    runden = 0
    while s.uhr >= (s.tickAb or 0) and runden < 6 do
        runden = runden + 1
        if s.hots > 0 and s.leben > 0 and s.leben < 100 then
            s.leben = s.leben + Zahl(2, 3) * s.hots
        end
        s.tickAb = math.max(s.tickAb or 0, s.uhr - 3) + 1
    end
    -- DIREKTE HEILUNG, wenn es nötig ist -- und mit ihr ein HoT.
    if s.uhr >= (s.heilAb or 0) then
        if s.leben > 0 and s.leben < 75 then
            s.leben = s.leben + Zahl(15, 32)
            s.hots = math.min(3, s.hots + 1)
            s.hotBis = s.uhr + Zahl(4, 8)
        end
        s.heilAb = s.uhr + Zahl(10, 30) / 10
    end
    if s.hots > 0 and s.uhr >= s.hotBis then
        s.hots = s.hots - 1
        s.hotBis = s.uhr + Zahl(3, 6)
    end
    if s.leben > 100 then s.leben = 100 end
    if s.leben <= 0 then
        s.leben, s.tot, s.totBis = 0, true, s.uhr + Zahl(8, 14)
        s.art, s.hots = nil, 0
        return
    end
    if s.art then
        -- "Entfernt" nach ein paar Sekunden.
        if s.uhr >= s.artBis then s.art = nil end
    elseif Wurf(math.min(1, 0.15 * dt)) then
        -- Je Sekunde rund eins zu sieben, gleich bei welchem Takt; die
        -- Art gleichverteilt über alle vier.
        s.art = M.ARTEN[Zahl(1, #M.ARTEN)]
        s.artBis = s.uhr + Zahl(5, 10)
    end
end
M.Schritt = Schritt

-------------------------------------------------
-- Zeichnen
-------------------------------------------------
local function Klassenfarbe(klasse)
    local t = type(RAID_CLASS_COLORS) == "table" and RAID_CLASS_COLORS[klasse]
    if type(t) == "table" and type(t.r) == "number" then return t.r, t.g, t.b end
    return 1, 1, 1
end

local function Eintraege(knopf)
    local V = S.kern.vorlage
    if type(V) ~= "table" or type(V.Indikatoren) ~= "function" then return {} end
    local liste = W.Ruf(V.Indikatoren, knopf.rahmen)
    return type(liste) == "table" and liste or {}
end

local function Bild(kennung)
    local sp = C_Spell
    if type(sp) ~= "table" then return nil end
    local b = W.Ruf(sp.GetSpellTexture, kennung)
    if not W.Lesbar(b) then return nil end
    return b
end

-- Die Symbole der gelernten Dauerbuffs; hat Sana noch keine gelernt,
-- drei bekannte.
local function DauerBilder()
    local A = S.module.auren
    local karte = type(A) == "table" and type(A.DauerKarte) == "function"
        and A.DauerKarte() or nil
    local ids = {}
    if type(karte) == "table" then
        for id in pairs(karte) do
            if type(id) == "number" then ids[#ids + 1] = id end
        end
        table.sort(ids)
    end
    if #ids == 0 then ids = BILD_DAUER end
    return ids
end

local function LebenZeichnen(knopf, s, leicht)
    local L = S.module.leben
    if type(L) ~= "table" or type(L.Balken) ~= "function" then return end
    for _, e in ipairs(Eintraege(knopf)) do
        if e.art == "lebensbalken" and e.an ~= false then
            local balken = L.Balken(knopf, e.kennung)
            if type(balken) == "table" then
                -- Im leichten Strich NUR der Wert: die Grenzen stehen
                -- seit dem letzten vollen Strich, und sie neu zu
                -- setzen, während der Balken noch gleitet, ist genau
                -- das, was nicht sein soll.
                if not leicht then
                    W.Gelingt(balken.SetMinMaxValues, balken, 0, 100)
                end
                W.Gelingt(balken.SetValue, balken, s.leben, L.GLATT)
                local tex = W.Ruf(balken.GetStatusBarTexture, balken)
                if type(tex) == "table" then
                    if e.verlauf and type(L.VerlaufFarbe) == "function" then
                        W.Gelingt(tex.SetVertexColor, tex, L.VerlaufFarbe(s.leben / 100))
                    elseif e.klassenfarbe then
                        W.Gelingt(tex.SetVertexColor, tex, Klassenfarbe(s.klasse))
                    end
                end
            end
        end
    end
end

local function TexteZeichnen(knopf, s)
    local satz = knopf.teile and knopf.teile.indikatoren
    if type(satz) ~= "table" then return end
    for i = 1, #satz do
        local teil, e = satz[i].teil, satz[i].eintrag
        local region = type(teil) == "table" and teil.region
        if type(region) == "table" and type(e) == "table" then
            if e.quelle == "name" and teil.art == "text" then
                W.Gelingt(region.SetText, region, s.name)
                if e.klassenfarbe then
                    W.Gelingt(region.SetTextColor, region, Klassenfarbe(s.klasse))
                end
            elseif e.quelle == "leben" and teil.art == "text" then
                W.Gelingt(region.SetText, region, s.leben .. "%")
            elseif e.quelle == "status" then
                if teil.art == "text" then
                    W.Gelingt(region.SetText, region, s.tot and T("Tot") or "")
                else
                    W.Gelingt(region.SetAlpha, region, s.tot and 1 or 0)
                end
            end
        end
    end
end

-- Je Aurenindikator: wie viele Symbole, und welche.
local function AurenPlan(e, s)
    if e.quelle == "aurenBuffs" then
        if e.dauerbuffs == true then return s.tot and 0 or s.dauer, DauerBilder() end
        return s.hots, BILD_HOT
    elseif e.quelle == "aurenDebuffs" then
        return s.art and 1 or 0, {BILD_ART[s.art or ""]}
    elseif e.quelle == "aurenEntfernbar" then
        return s.art and 1 or 0, nil
    end
    return 0, nil
end

local function AurenBauen(knopf, s)
    local eltern = knopf.ueber or knopf.flaeche
    if type(eltern) ~= "table" then return end
    for _, e in ipairs(Eintraege(knopf)) do
        if e.art == "auren" and e.an ~= false and type(e.kennung) == "string"
            and not s.teile[e.kennung] then
            local teil = I.Anlegen(eltern, e)
            if teil then
                I.Stellen(teil, e, knopf)
                s.teile[e.kennung] = {teil = teil, eintrag = e}
            end
        end
    end
end

local function AurenLoesen(s)
    for kennung, stueck in pairs(s.teile) do
        I.Loesen(stueck.teil)
        s.teile[kennung] = nil
    end
end

local function AurenZeichnen(s)
    local A = S.module.auren
    for _, stueck in pairs(s.teile) do
        local teil, e = stueck.teil, stueck.eintrag
        local vorrat = teil.kaestchen
        if type(vorrat) == "table" then
            local n, bilder = AurenPlan(e, s)
            for i = 1, #vorrat do
                local k = vorrat[i]
                if i <= n then
                    if e.quelle == "aurenEntfernbar" then
                        if type(A) == "table" and type(A.DispelbildLegen) == "function" then
                            A.DispelbildLegen(teil, e, s.art)
                        end
                    elseif I.AurenBild(k, I.AurenUnterEintrag(e, i) or e) then
                        -- Fläche, Verlauf oder Form (0.115.0): gemalt
                        -- von derselben Stelle wie im Spiel, hier
                        -- bleibt nichts zu tun.
                    else
                        local bild = bilder and #bilder > 0
                            and Bild(bilder[(i - 1) % #bilder + 1]) or nil
                        if bild then
                            W.Gelingt(k.SetTexture, k, bild)
                            W.Gelingt(k.SetVertexColor, k, 1, 1, 1, 1)
                            W.Gelingt(k.SetTexCoord, k, 0.07, 0.93, 0.07, 0.93)
                        end
                    end
                    W.Gelingt(k.Show, k)
                else
                    W.Gelingt(k.Hide, k)
                end
                -- Der Strich des Restzeit-Balkens geht mit seinem
                -- Kästchen: ohne Buff auch keine Restzeit.
                local strich = type(teil.reststriche) == "table"
                    and teil.reststriche[i] or nil
                if strich then
                    if i <= n and e.restBalken == true then
                        W.Gelingt(strich.Show, strich)
                    else
                        W.Gelingt(strich.Hide, strich)
                    end
                end
            end
        end
        if teil.region then W.Gelingt(teil.region.Show, teil.region) end
    end
end

-- DIE FLUT (0.111.3): die Fläche oder der Verlauf in der Farbe der
-- Debuffart, die "Bannbare Debuffs" über den Knopf legt. Gemeldet:
-- "bei den bannbaren Debuffs kommt die Fläche und Verlauf nicht, die
-- Icons schon".
--
-- Im Spiel zeichnet sie Blizzards Aurenbehälter (AddDispelTypeTexture
-- in Module/Auren.lua). Den schaltet die Probe AB -- er zeigte sonst
-- die Auren des Spielers --, und damit fiel die Flut weg; nur das
-- Symbol legte die Probe selbst nach. Hier dasselbe für die Flut, mit
-- DENSELBEN Zutaten wie die Vorschau im Designer
-- (Oberflaeche/Designer.lua, FlutLegen): Datei nach Spielart, Farbe
-- der Art, Deckkraft aus flutStaerke, Oberkante aus flutHoehe.
--
-- EIN RAHMEN JE KNOPF, einmal gebaut und am Knopf gemerkt: ein Schein
-- kommt und geht mit jeder Vorschau, der Knopf bleibt.
local function FlutZeichnen(knopf, s)
    local eintrag = nil
    for _, e in ipairs(Eintraege(knopf)) do
        if e.art == "auren" and e.quelle == "aurenEntfernbar"
            and e.an ~= false and e.flut == true then
            eintrag = e
            break
        end
    end
    local D = S.module.dispelbilder
    local flaeche = knopf.flaeche
    local zeigen = eintrag ~= nil and s ~= nil and s.art ~= nil
        and not s.tot and type(D) == "table"
        and type(D.FlutDatei) == "function" and type(flaeche) == "table"
    local f = knopf._sanaProbeFlut
    if not zeigen then
        if f then f:Hide() end
        return false
    end
    local spielart = eintrag.flutArt
    if spielart ~= "flach" then spielart = "verlauf" end
    local pfad = D.FlutDatei(spielart)
    if type(pfad) ~= "string" then
        if f then f:Hide() end
        return false
    end
    if not f then
        f = CreateFrame("Frame", nil, flaeche)
        f.bild = f:CreateTexture(nil, "BACKGROUND")
        f.bild:SetAllPoints(f)
        knopf._sanaProbeFlut = f
    end
    -- Auf der Ebene des Indikators, wie im Spiel: dort hängt die Flut
    -- eine Stufe unter dem Behälter.
    local eltern = (eintrag.ebene == "flaeche") and flaeche
        or knopf.ueber or flaeche
    W.Gelingt(f.SetParent, f, eltern)
    f:ClearAllPoints()
    f:SetAllPoints(flaeche)
    W.Gelingt(f.SetFrameLevel, f,
        W.Zahl(W.Ruf(eltern.GetFrameLevel, eltern)) or 1)
    local staerke = W.Zahl(eintrag.flutStaerke) or 70
    if staerke < 0 then staerke = 0 elseif staerke > 100 then staerke = 100 end
    local r, g, b = 1, 1, 1
    if type(D.FarbeVon) == "function" then
        local rr, gg, bb = D.FarbeVon(s.art)
        if rr then r, g, b = rr, gg, bb end
    end
    f.bild:SetTexture(pfad)
    f.bild:SetVertexColor(r, g, b, staerke / 100)
    if spielart == "verlauf" and type(D.OberkanteFuer) == "function" then
        f.bild:SetTexCoord(0, 1, D.OberkanteFuer(eintrag.flutHoehe), 1)
    else
        f.bild:SetTexCoord(0, 1, 0, 1)
    end
    f.art = s.art
    f:Show()
    return true
end
M.FlutZeichnen = FlutZeichnen

local function Zeichnen(knopf, s)
    LebenZeichnen(knopf, s)
    FlutZeichnen(knopf, s)
    TexteZeichnen(knopf, s)
    AurenBauen(knopf, s)
    AurenZeichnen(s)
end

-------------------------------------------------
-- Welche Knöpfe: die aufgefüllten, und nur die
-------------------------------------------------
local function Beleben(knopf, i)
    local s = NeuerSchein(i)
    alle[knopf] = s
    knopf.schein = s
    local A = S.module.auren
    if type(A) == "table" and type(A.ScheinSchalten) == "function" then
        A.ScheinSchalten(knopf, true)
    end
    return s
end

-- still: der Knopf wird gerade abgeschaltet -- dann nicht auffrischen.
local function Entlassen(knopf, still)
    local s = alle[knopf]
    if not s then return end
    AurenLoesen(s)
    FlutZeichnen(knopf, nil)
    alle[knopf] = nil
    knopf.schein = nil
    local A = S.module.auren
    if type(A) == "table" and type(A.ScheinSchalten) == "function" then
        A.ScheinSchalten(knopf, false)
    end
    -- Alles zurück auf den echten Charakter: Balken, Farbe, Texte.
    if not still and knopf.zustand and knopf.zustand.charakter then
        W.Gelingt(K.Auffrischen, knopf)
    end
end

-- Stellt her, dass genau die aufgefüllten Knöpfe einen Schein tragen.
local function Abgleichen()
    local G = S.rahmen.gruppe
    local soll = {}
    if laeuft and type(G) == "table" and type(G.knoepfe) == "table" then
        local ab = (W.Zahl(G.Echte and G.Echte()) or 0) + 1
        local bis = W.Zahl(G.Vorschau and G.Vorschau()) or 0
        for i = ab, bis do
            local knopf = G.knoepfe[i]
            if knopf then soll[knopf] = i end
        end
    end
    -- UND DIE EIGENEN FENSTER (0.131.1): was die Vorschau dort
    -- aufgefuellt hat, lebt mit. Ein Fenster fuers Entfluchen zeigt so
    -- Fluch und Gift, ohne dass jemand verflucht sein muss.
    local Eg = S.rahmen.eigen
    if laeuft and type(Eg) == "table"
        and type(Eg.Scheinknoepfe) == "function" then
        for _, paar in ipairs(W.Ruf(Eg.Scheinknoepfe) or {}) do
            soll[paar[1]] = paar[2]
        end
    end
    for knopf in pairs(alle) do
        if not soll[knopf] then Entlassen(knopf) end
    end
    local zahl = 0
    for knopf, i in pairs(soll) do
        if not alle[knopf] then Beleben(knopf, i) end
        zahl = zahl + 1
    end
    return zahl
end

-------------------------------------------------
-- Der Takt
-------------------------------------------------
local taktgeber = CreateFrame("Frame")
local seit = 0

-- Was Texte und Auren bestimmt -- ändert es sich nicht, braucht es
-- keinen vollen Strich.
local function Zustand(s)
    return (s.tot and "t" or "l") .. tostring(s.art) .. s.hots
end

-- Ein Takt von Hand -- für den Trockenlauf und den ersten Strich:
-- zeichnet ALLES. Mit leicht (der laufende Takt) nur, was sich
-- bewegt hat.
function M.Takt(dt, leicht)
    if not laeuft then return 0 end
    local zahl = Abgleichen()
    for knopf, s in pairs(alle) do
        local leben, zustand = s.leben, Zustand(s)
        local neu = not s.gezeichnet
        Schritt(s, dt)
        if not leicht or neu or Zustand(s) ~= zustand then
            Zeichnen(knopf, s)
            s.gezeichnet = true
        elseif s.leben ~= leben then
            LebenZeichnen(knopf, s, true)
        end
    end
    return zahl
end

local function BeiUpdate(_, vergangen)
    seit = seit + (W.Zahl(vergangen) or 0)
    if seit < TAKT then return end
    -- Die WIRKLICH vergangene Zeit, nicht der Sollwert: bei niedriger
    -- Bildrate liefe die Probe sonst langsamer als die Uhr.
    local dt = seit
    seit = 0
    M.Takt(dt, true)
end

-------------------------------------------------
-- Schalten
-------------------------------------------------
-- Rückgabe: läuft sie jetzt, und wenn nicht gewollt: warum.
function M.Schalten(an)
    local will = an and true or false
    if will == laeuft then return laeuft end
    if will then
        if not Kampf.Frei() then return false, "kampf" end
        local G = S.rahmen.gruppe
        if type(G) ~= "table" or type(G.VorschauStellen) ~= "function" then
            return false, "gruppe"
        end
        -- Ohne Auffüllung gibt es niemanden zu beleben.
        if (W.Zahl(G.Vorschau()) or 0) <= (W.Zahl(G.Echte and G.Echte()) or 0) then
            G.VorschauStellen(math.max(MINDESTENS, (G.Echte and G.Echte() or 0) + 4))
        end
        laeuft = true
        seit = 0
        taktgeber:SetScript("OnUpdate", BeiUpdate)
        M.Takt(0)
        return true
    end
    laeuft = false
    taktgeber:SetScript("OnUpdate", nil)
    Abgleichen()
    return false
end

function M.Umschalten() return M.Schalten(not laeuft) end

-------------------------------------------------
-- Am Knopf angemeldet: nach den anderen Modulen darüberzeichnen
-------------------------------------------------
K.ModulAnmelden("gruppenprobe", nil,
    function(knopf, _, was)
        local s = alle[knopf]
        if not (laeuft and s) then return end
        -- Größe oder Vorlage geändert: das Raster neu stellen.
        if WAS_NEU[was] then AurenLoesen(s) end
        Zeichnen(knopf, s)
    end,
    function(knopf)
        Entlassen(knopf, true)
    end)

local lauscher = CreateFrame("Frame")
W.Gelingt(lauscher.RegisterEvent, lauscher, "PLAYER_REGEN_DISABLED")
lauscher:SetScript("OnEvent", function()
    -- Vor der Sperre: jetzt lassen sich die Behälter noch einschalten.
    if laeuft then M.Schalten(false) end
end)

function M.Bericht()
    local z = {}
    local G = S.rahmen.gruppe
    z[#z + 1] = "Gruppenprobe: " .. (laeuft and "läuft" or "aus")
        .. "   Vorschau: " .. tostring(G and G.Vorschau and G.Vorschau())
        .. "   echte Mitglieder: " .. tostring(G and G.Echte and G.Echte())
    local liste = {}
    for _, s in pairs(alle) do liste[#liste + 1] = s end
    table.sort(liste, function(a, b) return a.nr < b.nr end)
    for _, s in ipairs(liste) do
        z[#z + 1] = string.format("  %2d %-6s %-8s Leben %3d%s%s  Buffs %d+%d",
            s.nr, s.name, s.klasse, s.leben, s.tot and "  TOT" or "",
            s.art and ("  " .. s.art) or "", s.dauer, s.hots)
    end
    if not laeuft then
        z[#z + 1] = "Einschalten: /" .. tostring(S.BEFEHL) .. " gruppenprobe an"
            .. "  (nur außerhalb des Kampfes)"
    end
    return z
end
