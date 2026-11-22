--[[
bufftracker_dry: der Bufftracker aus 0.96.0, mit Knöpfen seit 0.97.0.

Verlangt: "ein Bufftracker für die Gruppe, der überwacht, dass die Long
Buffs verteilt wurden" -- selbst ausgewählt aus den gelernten
Dauerbuffs, als eigene Liste, im Kampf ausgeblendet.

  1. Geladen, in beiden TOC, mit Seite und Befehl; die Vorgabe.
  2. Woraus man wählt: die Namen der gelernten Dauerbuffs, je einmal.
  3. Wem fehlt was -- nach dem NAMEN, jeder Rang genügt.
  4. Wer nicht zählt: nicht da, nicht verbunden, tot, außer Sicht.
  5. Unlesbare Auren: keine Aussage statt "fehlt".
  6. Das Fenster: gezeigt mit einer Zeile je Buff, weg wenn alle haben.
  7. Im Kampf: keine Prüfung, und das Fenster ist SOFORT weg.
  8. Im Schlachtzug zählen raid1..n.
  9. Aus und abwählen.
 10. Viele Namen: abgeschnitten mit "+ n".
 11. Der Anstoß sammelt: mehrere Ereignisse, EINE Prüfung nach dem Takt.
 12. Ein Knopf je Buff: Zauber, Ziel, Symbol; in Reichweite zuerst;
     im Kampf wird nichts angefasst.
 13. Die Größe: skaliert das Fenster, die Lage bleibt, Grenzen, Kampf.
 14. Für wen: Rollen und Klassen je Buff; eines genügt; unlesbar zählt
     nicht; ohne Bedingung für alle; mit dem Buff geht die Bedingung.
 16. Die Liste gehört dem CHARAKTER: Startwert aus dem Profil, danach
     getrennt; zwei Charaktere im selben Profil stören sich nicht;
     Größe und Lage bleiben im Profil.
 17. Nur ich selbst: nur "player" wird geprüft, auch im Schlachtzug;
     Rollen gelten zusätzlich; "Alle" räumt es.
 15. Der Druide nach der Form, die er JETZT trägt: Kraft, Formaura;
     nichts wird gemerkt, die Form geht vor der Rolle.

WAS DIE ATTRAPPE NICHT KANN: wissen, ob die Auren eines
Gruppenmitglieds außerhalb des Kampfes auf diesem Client wirklich alle
lesbar sind, und wie das Fenster aussieht. Und sie ZAUBERT NICHT: geprüft sind die
Attribute, die Blizzards Behandler liest, nicht der Zauber selbst.
]]
local WURZEL = os.getenv("SANA") or ".."
local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")
local TOC = os.getenv("TOC") or "Sana.toc"
local KARG = os.getenv("KARG") == "1"
local DATEIEN = Stube.AusToc(WURZEL, TOC)

local fehler = 0
local function melde(t) print("FEHLER: " .. t) fehler = fehler + 1 end
local function pruefe(t, ist, soll)
    if ist ~= soll then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
    end
end
local function wahr(t, ist) if not ist then melde(t) end end

local MAL1, MAL2, AUSDAUER, HOT = 1126, 5232, 1243, 774
local welt = {print = function() end, gruppe = 3, leben = 70, lebenMax = 100,
    name = "Alda", klasse = "DRUID", kraftTyp = 0, kraftToken = "MANA",
    zeiger = {0, 0}, keineVorlagen = KARG, verbunden = true, rolle = "HEALER",
    zauberName = {[MAL1] = "Mal der Wildnis", [MAL2] = "Mal der Wildnis",
                  [AUSDAUER] = "Machtwort: Seelenstärke", [HOT] = "Verjüngung"}}
local S, u = Stube.Laden(WURZEL, DATEIEN, welt)

-- Je Einheit ein Name und ein Zustand -- die Stube gibt für alle
-- dasselbe, ein Bufftracker braucht verschiedene.
local NAME = {player = "Alda", party1 = "Bero", party2 = "Cuno",
              raid1 = "Alda", raid2 = "Bero", raid3 = "Cuno"}
local lage = {weg = {}, getrennt = {}, tot = {}}
u.UnitName = function(e) return NAME[e] end
u.UnitExists = function(e) return NAME[e] ~= nil and not lage.weg[e] end
u.UnitIsConnected = function(e) return not lage.getrennt[e] end
u.UnitIsDeadOrGhost = function(e) return lage.tot[e] and true or false end

local function Feuern(ereignis, ...)
    for _, f in ipairs(welt.rahmen or {}) do
        if f._ereignisse and f._ereignisse[ereignis] and f._skripte
            and f._skripte.OnEvent then
            local ok, err = pcall(f._skripte.OnEvent, f, ereignis, ...)
            if not ok then melde("OnEvent " .. ereignis .. " wirft: " .. tostring(err)) end
        end
    end
end
Feuern("PLAYER_LOGIN")

local B = S.module.bufftracker
local AU = S.module.auren

-------------------------------------------------
-- 1. Geladen
-------------------------------------------------
wahr("1 kein Modul", type(B) == "table")
for _, toc in ipairs({"Sana.toc", "Sana_Camelot.toc"}) do
    local f = io.open(WURZEL .. "/" .. toc, "rb")
    local t = f and f:read("*a") or ""
    if f then f:close() end
    wahr("1 Module\\Bufftracker.lua steht nicht in " .. toc,
        t:find("Module\\Bufftracker.lua", 1, true) ~= nil)
end
pruefe("1 die Vorgabe ist nicht an", B.An(), true)
pruefe("1 ohne Auswahl ist schon etwas überwacht", #B.Gewaehlt(), 0)
wahr("1 keine Seite bufftracker", S.oberflaeche.fenster.seiten
    and S.oberflaeche.fenster.Teil("bufftracker") ~= nil)
for _, befehl in ipairs({"bufftracker", "buffs", "bufftracker seite", "buffs page"}) do
    local ok, err = pcall(u.SlashCmdList["SANA"], befehl)
    wahr("1 /sana " .. befehl .. " wirft: " .. tostring(err), ok)
end

-------------------------------------------------
-- 2. Woraus man wählt
-------------------------------------------------
welt.buffs = {
    player = {{spellId = MAL2, duration = 1800, name = "Mal der Wildnis"},
              {spellId = HOT, duration = 12, name = "Verjüngung"},
              {spellId = AUSDAUER, duration = 1800, name = "Machtwort: Seelenstärke"}},
    party1 = {{spellId = AUSDAUER, duration = 1800, name = "Machtwort: Seelenstärke"}},
    party2 = {{spellId = MAL1, duration = 1800, name = "Mal der Wildnis"}},
}
pruefe("2 vor dem Lernen ist schon etwas bekannt", #B.Bekannt(), 0)
AU.Lernen("player")
AU.Lernen("party2")
do
    local bekannt = B.Bekannt()
    -- Zwei Ränge, EIN Name -- und sortiert.
    pruefe("2 zwei Ränge geben nicht einen Namen", #bekannt, 2)
    pruefe("2 nicht sortiert", bekannt[1], "Machtwort: Seelenstärke")
    pruefe("2 Mal der Wildnis fehlt", bekannt[2], "Mal der Wildnis")
end

-------------------------------------------------
-- 3. Wem fehlt was
-------------------------------------------------
do
    local e0 = B.Pruefen()
    wahr("3 ohne Auswahl meldet die Prüfung etwas",
        type(e0) == "table" and #e0 == 0)
    pruefe("3 Mal der Wildnis lässt sich nicht wählen",
        B.Waehlen("Mal der Wildnis", true), true)
    pruefe("3 nicht gewählt", B.Gewaehlt()[1], "Mal der Wildnis")
    local e = B.Pruefen()
    wahr("3 keine Liste", type(e) == "table")
    pruefe("3 nicht genau ein Buff fehlt jemandem", #e, 1)
    if e[1] then
        pruefe("3 der falsche Buff", e[1].buff, "Mal der Wildnis")
        -- Bero hat ihn nicht; Cuno hat RANG 1 und das genügt.
        pruefe("3 nicht genau einem fehlt er", #e[1].fehlt, 1)
        pruefe("3 der Falsche", e[1].fehlt[1], "Bero")
        pruefe("3 die Zeile", B.Zeile(e[1]), "Mal der Wildnis: Bero")
    end
    -- Zwei Buffs: Seelenstärke fehlt Cuno.
    B.Waehlen("Machtwort: Seelenstärke", true)
    local e2 = B.Pruefen()
    pruefe("3 zwei Buffs, nicht zwei Zeilen", #e2, 2)
    pruefe("3 Seelenstärke fehlt nicht Cuno",
        e2[1] and e2[1].fehlt[1], "Cuno")
    B.Waehlen("Machtwort: Seelenstärke", false)
    pruefe("3 abgewählt steht noch im Profil",
        B.Eigen()["buffs"]["Machtwort: Seelenstärke"], nil)
end

-------------------------------------------------
-- 4. Wer nicht zählt
-------------------------------------------------
do
    local function Fehlt()
        local e = B.Pruefen()
        return (e[1] and #e[1].fehlt) or 0
    end
    pruefe("4 INSTRUMENT: Bero fehlt der Buff nicht", Fehlt(), 1)
    lage.getrennt.party1 = true
    pruefe("4 ein Getrennter wird gemeldet", Fehlt(), 0)
    lage.getrennt.party1 = nil
    lage.tot.party1 = true
    pruefe("4 ein Toter wird gemeldet", Fehlt(), 0)
    lage.tot.party1 = nil
    lage.weg.party1 = true
    pruefe("4 ein Fehlender wird gemeldet", Fehlt(), 0)
    lage.weg.party1 = nil
    welt.unsichtbar = {party1 = true}
    pruefe("4 einer außer Sicht wird gemeldet", Fehlt(), 0)
    welt.unsichtbar = nil
    pruefe("4 zurück wird Bero nicht wieder gemeldet", Fehlt(), 1)
end

-------------------------------------------------
-- 5. Unlesbare Auren: keine Aussage
-------------------------------------------------
do
    local echt = u.C_UnitAuras.GetAuraDataByIndex
    u.C_UnitAuras.GetAuraDataByIndex = function(einheit, i, filter)
        if einheit == "party1" and i == 1 then return {name = "GEHEIM"} end
        return echt(einheit, i, filter)
    end
    local e = B.Pruefen()
    pruefe("5 über eine unlesbare Einheit wird trotzdem geurteilt",
        (e[1] and #e[1].fehlt) or 0, 0)
    u.C_UnitAuras.GetAuraDataByIndex = echt
end

-------------------------------------------------
-- 6. Das Fenster
-------------------------------------------------
do
    pruefe("6 eine Zeile wird nicht gezeigt", B.Auffrischen(), 1)
    pruefe("6 der Zustand sagt nicht gezeigt", B.zustand.gezeigt, true)
    local f = B.Fenster()
    wahr("6 kein Fenster gebaut", type(f) == "table")
    pruefe("6 das Fenster heißt nicht nach dem Addon", f and f:GetName(), S.NAME .. "Bufftracker")
    if type(f) == "table" then
        pruefe("6 das Fenster ist versteckt", f:IsShown(), true)
        pruefe("6 die Zeile trägt nicht den Text",
            f.zeilen[1]:GetText(), "Mal der Wildnis: Bero")
        pruefe("6 die zweite Zeile ist zu sehen", f.zeilen[2]:IsShown(), false)
        -- Alle versorgt: das Fenster ist weg.
        welt.buffs.party1[2] = {spellId = MAL2, duration = 1800, name = "Mal der Wildnis"}
        pruefe("6 alle versorgt und doch eine Zeile", B.Auffrischen(), 0)
        pruefe("6 alle versorgt und das Fenster steht noch", f:IsShown(), false)
        welt.buffs.party1[2] = nil
        B.Auffrischen()
        pruefe("6 danach ist das Fenster nicht wieder da", f:IsShown(), true)
    end
end

-------------------------------------------------
-- 7. Im Kampf
-------------------------------------------------
do
    local f = B.Fenster()
    welt.kampf = true
    Feuern("PLAYER_REGEN_DISABLED")
    pruefe("7 IM KAMPF STEHT DAS FENSTER NOCH", f and f:IsShown(), false)
    pruefe("7 im Kampf wird geprüft", B.Pruefen(), nil)
    pruefe("7 im Kampf zeigt das Auffrischen etwas", B.Auffrischen(), 0)
    welt.kampf = false
    B.Auffrischen()
    pruefe("7 nach dem Kampf ist das Fenster nicht wieder da",
        f and f:IsShown(), true)
end

-------------------------------------------------
-- 7b. Ein Zug, der in den Kampf hineinreicht (0.168.6, Revision 2.8)
-------------------------------------------------
do
    local f = B.Fenster()
    wahr("7b INSTRUMENT: kein Fenster", f ~= nil and f._skripte.OnDragStart ~= nil)
    if f and f._skripte.OnDragStart then
        local gestoppt = 0
        local roh = f.StopMovingOrSizing
        rawset(f, "StopMovingOrSizing", function(s, ...)
            gestoppt = gestoppt + 1
            return roh(s, ...)
        end)
        f._skripte.OnDragStart(f)
        pruefe("7b der Zug läuft", f.sanaZieht, true)
        welt.kampf = true
        Feuern("PLAYER_REGEN_DISABLED")
        pruefe("7b bei Kampfbeginn beendet", gestoppt, 1)
        pruefe("7b der Merker ist weg", f.sanaZieht, nil)
        pruefe("7b das Loslassen im Kampf wirft", pcall(f._skripte.OnDragStop, f), true)
        pruefe("7b im Kampf nicht noch einmal gestoppt", gestoppt, 1)
        f._skripte.OnDragStart(f)
        pruefe("7b im Kampf beginnt kein Zug", f.sanaZieht, nil)
        pruefe("7b nichts Verbotenes", #Stube.verboten, 0)
        welt.kampf = false
        -- Ein gewöhnlicher Zug merkt die Lage wie immer.
        f._skripte.OnDragStart(f)
        f._skripte.OnDragStop(f)
        pruefe("7b gewöhnlicher Zug gestoppt", gestoppt, 2)
        rawset(f, "StopMovingOrSizing", nil)
        B.Auffrischen()
    end
end

-------------------------------------------------
-- 8. Im Schlachtzug
-------------------------------------------------
do
    welt.schlachtzug = true
    local e = B.Einheiten()
    pruefe("8 nicht drei Einheiten", #e, 3)
    pruefe("8 nicht raid1", e[1], "raid1")
    welt.buffs.raid1, welt.buffs.raid2, welt.buffs.raid3 =
        welt.buffs.player, welt.buffs.party1, welt.buffs.party2
    local p = B.Pruefen()
    pruefe("8 im Schlachtzug fehlt er nicht genau Bero",
        p[1] and p[1].fehlt[1], "Bero")
    welt.schlachtzug = nil
    local g = B.Einheiten()
    pruefe("8 in der Gruppe nicht player zuerst", g[1], "player")
    pruefe("8 in der Gruppe nicht party2 zuletzt", g[#g], "party2")
    welt.gruppe = 0
    pruefe("8 allein nicht genau der Spieler", #B.Einheiten(), 1)
    welt.gruppe = 3
end

-------------------------------------------------
-- 9. Aus und abwählen
-------------------------------------------------
do
    local f = B.Fenster()
    pruefe("9 lässt sich nicht ausschalten", B.Umschalten(false), false)
    pruefe("9 ausgeschaltet steht das Fenster noch", f and f:IsShown(), false)
    pruefe("9 lässt sich nicht einschalten", B.Umschalten(true), true)
    pruefe("9 eingeschaltet ist das Fenster nicht da", f and f:IsShown(), true)
    pruefe("9 ein leerer Name lässt sich wählen", B.Waehlen("", true), false)
end

-------------------------------------------------
-- 10. Viele Namen
-------------------------------------------------
do
    local e = {buff = "X", fehlt = {"a", "b", "c", "d", "e", "f", "g", "h"}}
    pruefe("10 nicht abgeschnitten", B.Zeile(e), "X: a, b, c, d, e, f + 2")
end

-------------------------------------------------
-- 12. Ein Knopf je Buff
-------------------------------------------------
do
    local alt = welt.buffs
    welt.buffs = {
        player = {{spellId = MAL2, duration = 1800, name = "Mal der Wildnis"}},
        party1 = {}, party2 = {},
    }
    B.Auffrischen()
    local f = B.Fenster()
    local k = f and f.knoepfe and f.knoepfe[1]
    if KARG then
        -- Ohne Blizzards Vorlagen kein Knopf -- aber die Liste steht.
        pruefe("12 karg: doch ein Knopf", k, nil)
        pruefe("12 karg: die Zeile fehlt", f.zeilen[1]:GetText(),
            "Mal der Wildnis: Bero, Cuno")
    else
        wahr("12 kein Knopf", type(k) == "table")
        pruefe("12 der Knopf heißt nicht nach dem Addon", k:GetName(),
            S.NAME .. "BufftrackerKnopf1")
        pruefe("12 nicht die sichere Vorlage", k._vorlage, "SecureActionButtonTemplate")
        pruefe("12 der Knopf hängt nicht am Fenster", k._eltern, f)
        pruefe("12 type ist nicht spell", k:GetAttribute("type"), "spell")
        pruefe("12 spell ist nicht der Buffname", k:GetAttribute("spell"), "Mal der Wildnis")
        pruefe("12 unit ist nicht der Erste, dem er fehlt", k:GetAttribute("unit"), "party1")
        -- 0.157.0: der Rang nach der Stufe des Charakters AM KNOPF.
        -- Die Rangwahl selbst prüft klickrang_dry; hier, dass ihr
        -- Ergebnis am Attribut ankommt und für wen gefragt wird.
        do
            local Zk = S.klick
            local merk, gefragt = Zk.RangFuerName, {}
            Zk.RangFuerName = function(name, einheit)
                gefragt[#gefragt + 1] = name .. "@" .. tostring(einheit)
                if einheit == "party1" then return name .. "(Rang 2)", "Stufe 12" end
                return nil, "höchster Rang passt"
            end
            B.Auffrischen()
            pruefe("12 der gewählte Rang steht nicht am Knopf", k:GetAttribute("spell"),
                "Mal der Wildnis(Rang 2)")
            pruefe("12 gefragt wird nicht für den Charakter am Knopf", gefragt[1],
                "Mal der Wildnis@party1")
            Zk.RangFuerName = merk
            B.Auffrischen()
            pruefe("12 ohne Rangwahl wieder der blosse Name", k:GetAttribute("spell"),
                "Mal der Wildnis")
        end
        pruefe("12 der Knopf ist versteckt", k:IsShown(), true)
        -- Das Symbol: die KLEINSTE gelernte Kennung des Namens.
        pruefe("12 das Symbol gehört nicht zur Kennung", k.symbol:GetTexture(), 900000 + MAL1)
        local klicks = table.concat(k._klicks or {}, ",")
        pruefe("12 nicht beide Flanken der linken Taste", klicks, "LeftButtonUp,LeftButtonDown")
        pruefe("12 der zweite Knopf ist zu sehen", f.knoepfe[2]:IsShown(), false)
        pruefe("12 der zweite Knopf trägt einen Zauber", f.knoepfe[2]:GetAttribute("spell"), nil)
        pruefe("12 die Höhe: Kopf, eine Reihe, zwei Ränder", f:GetHeight(), 16 + 20 + 12)

        -- Bero ist gemessen zu weit weg: Cuno zuerst, in Liste UND Knopf.
        welt.inReichweite = {party1 = {["Mal der Wildnis"] = false}}
        B.Auffrischen()
        pruefe("12 zu weit weg und doch das Ziel", k:GetAttribute("unit"), "party2")
        pruefe("12 die Liste führt nicht den Erreichbaren zuerst",
            f.zeilen[1]:GetText(), "Mal der Wildnis: Cuno, Bero")
        -- Keine Aussage (nil) heißt NICHT zu weit.
        welt.inReichweite = nil
        B.Auffrischen()
        pruefe("12 ohne Messung nicht der Erste der Gruppe", k:GetAttribute("unit"), "party1")

        -- Bero ist versorgt: der Knopf zeigt auf den Nächsten.
        welt.buffs.party1 = {{spellId = MAL2, duration = 1800, name = "Mal der Wildnis"}}
        B.Auffrischen()
        pruefe("12 der Knopf rückt nicht weiter", k:GetAttribute("unit"), "party2")

        -- IM KAMPF WIRD NICHTS ANGEFASST. Das Ereignis kommt vor der
        -- Sperre; danach wirft hier jeder gesperrte Aufruf.
        Feuern("PLAYER_REGEN_DISABLED")
        pruefe("12 bei Kampfbeginn steht das Fenster noch", f:IsShown(), false)
        welt.kampf = true
        local angefasst = {}
        local GESPERRT = {"Show", "Hide", "SetSize", "SetPoint", "ClearAllPoints", "SetAttribute"}
        local echt = {}
        for _, r in ipairs({f, f.knoepfe[1], f.knoepfe[2]}) do
            echt[r] = {}
            for _, m in ipairs(GESPERRT) do
                echt[r][m] = r[m]
                r[m] = function(...) angefasst[#angefasst + 1] = m return echt[r][m](...) end
            end
        end
        B.Auffrischen()
        B.Umschalten(false)
        B.Umschalten(true)
        B.Waehlen("Machtwort: Seelenstärke", true)
        B.Waehlen("Machtwort: Seelenstärke", false)
        Feuern("UNIT_AURA", "party2")
        for _, r in ipairs(welt.rahmen or {}) do
            local s = r._skripte and r._skripte.OnUpdate
            if s and not r._ereignisse then pcall(s, r, 1) end
        end
        pruefe("12 IM KAMPF AM GESCHÜTZTEN FENSTER GERÜHRT: "
            .. table.concat(angefasst, ","), #angefasst, 0)
        for r, t in pairs(echt) do for m, fn in pairs(t) do r[m] = fn end end
        welt.kampf = false
        Feuern("PLAYER_REGEN_ENABLED")
        B.Auffrischen()
        pruefe("12 nach dem Kampf ist der Knopf nicht wieder da", k:IsShown(), true)

        -- Alle versorgt: Knopf weg und ohne Zauber.
        welt.buffs.party2 = welt.buffs.party1
        B.Auffrischen()
        pruefe("12 alle versorgt und der Knopf steht noch", k:IsShown(), false)
        pruefe("12 alle versorgt und der Knopf trägt noch den Zauber",
            k:GetAttribute("spell"), nil)
        pruefe("12 alle versorgt und der Knopf trägt noch ein Ziel",
            k:GetAttribute("unit"), nil)
    end
    welt.buffs, welt.inReichweite = alt, nil
    B.Auffrischen()
end

-------------------------------------------------
-- 13. Die Größe
-------------------------------------------------
do
    local f = B.Fenster()
    local t = B.Einstellung()
    pruefe("13 die Vorgabe ist nicht 1", B.Groesse(), 1)
    t["x"], t["y"] = 100, 160
    pruefe("13 lässt sich nicht stellen", B.GroesseStellen(2), true)
    pruefe("13 steht nicht im Profil", t["groesse"], 2)
    pruefe("13 das Fenster ist nicht skaliert", f:GetScale(), 2)
    -- Die Lage bleibt: der Versatz zählt in der Skala des Fensters.
    local p = f._punkte and f._punkte[#f._punkte] or {}
    local vx, vy = p[4], p[5]
    if vx == nil then _, _, _, vx, vy = f:GetPoint(1) end
    pruefe("13 DAS FENSTER WANDERT MIT DER GRÖSSE (x)", vx, 50)
    pruefe("13 das Fenster wandert mit der Größe (y)", vy, 80)
    -- Ziehen bei Größe 2: gemerkt wird in Einheiten von UIParent.
    f.GetCenter = function() return 300, 200 end
    u.UIParent.GetCenter = function() return 500, 350 end
    -- Erst anfangen, dann loslassen (0.168.6: nur ein begonnener Zug endet).
    f._skripte.OnDragStart(f)
    f._skripte.OnDragStop(f)
    pruefe("13 nach dem Ziehen die falsche Lage (x)", t["x"], 100)
    pruefe("13 nach dem Ziehen die falsche Lage (y)", t["y"], 50)
    f.GetCenter = nil
    -- Grenzen.
    B.GroesseStellen(99)
    pruefe("13 nach oben nicht begrenzt", B.Groesse(), B.GROESSE_MAX)
    B.GroesseStellen(0)
    pruefe("13 nach unten nicht begrenzt", B.Groesse(), B.GROESSE_MIN)
    pruefe("13 Unsinn lässt sich stellen", B.GroesseStellen("x"), false)
    -- Im Kampf: vorgemerkt, nicht gestellt; danach nachgeholt.
    B.GroesseStellen(1)
    welt.kampf = true
    B.GroesseStellen(1.5)
    pruefe("13 IM KAMPF AM GESCHÜTZTEN FENSTER SKALIERT", f:GetScale(), 1)
    welt.kampf = false
    S.kern.kampf.Nachholen()
    pruefe("13 nach dem Kampf nicht nachgeholt", f:GetScale(), 1.5)
    B.GroesseStellen(1)
    t["x"], t["y"] = 0, 160
    -- Der Regler steht auf der Seite.
    local q = io.open(WURZEL .. "/Oberflaeche/Modulseiten.lua", "rb")
    local text = q:read("*a") q:close()
    wahr("13 kein Regler auf der Seite",
        text:find('F.Regler(inhalt, "Größe von Schrift und Symbolen"', 1, true) ~= nil)
end

-------------------------------------------------
-- 14. Für wen
-------------------------------------------------
do
    local alt, altRollen = welt.buffs, welt.rollen
    local DORNEN = "Mal der Wildnis"       -- der Name ist gleich; die Regel zählt
    welt.buffs = {player = {}, party1 = {}, party2 = {}}
    welt.klassen = {player = "DRUID", party1 = "WARRIOR", party2 = "MAGE"}
    welt.rollen = {player = "HEALER", party1 = "DAMAGER", party2 = "TANK"}
    local function Fehlt()
        local e = B.Pruefen()
        for _, x in ipairs(e or {}) do
            if x.buff == DORNEN then return table.concat(x.fehlt, ",") end
        end
        return ""
    end
    local t = B.Eigen()
    t["fuer"] = nil                         -- ein Profil von vor 0.99.0
    pruefe("14 ohne Bedingung nicht für alle", Fehlt(), "Alda,Bero,Cuno")
    local k, r = B.Fuer(DORNEN)
    pruefe("14 ohne Bedingung doch Klassen", #k + #r, 0)

    -- Nur Krieger.
    pruefe("14 lässt sich nicht stellen", B.FuerStellen(DORNEN, "klasse", "WARRIOR"), true)
    pruefe("14 NUR KRIEGER UND DOCH ANDERE", Fehlt(), "Bero")
    -- Dazu Tank: EINES GENÜGT -- der Magier-Tank kommt hinzu.
    B.FuerStellen(DORNEN, "rolle", "TANK")
    pruefe("14 KRIEGER ODER TANK: der Tank fehlt in der Liste", Fehlt(), "Bero,Cuno")
    -- Nur Tank.
    B.FuerStellen(DORNEN, "klasse", "WARRIOR")      -- schaltet um: aus
    pruefe("14 nur Tank", Fehlt(), "Cuno")
    k, r = B.Fuer(DORNEN)
    pruefe("14 die Klasse steht noch", #k, 0)
    pruefe("14 die Rolle fehlt", r[1], "TANK")
    -- Unlesbar zählt nicht.
    welt.rollenGeheim = {party2 = true}
    pruefe("14 EINE UNLESBARE ROLLE ZÄHLT ALS TREFFER", Fehlt(), "")
    welt.rollenGeheim = nil
    -- Alles aus: wieder für alle, und der Eintrag ist weg.
    B.FuerStellen(DORNEN, "rolle", "TANK")
    pruefe("14 alles abgewählt und nicht wieder für alle", Fehlt(), "Alda,Bero,Cuno")
    pruefe("14 der leere Eintrag bleibt im Profil", t["fuer"][DORNEN], nil)
    -- Unsinn.
    pruefe("14 unbekannte Art lässt sich stellen", B.FuerStellen(DORNEN, "gilde", "X"), false)
    pruefe("14 leerer Buff lässt sich stellen", B.FuerStellen("", "rolle", "TANK"), false)
    -- Mit dem Buff geht die Bedingung.
    B.FuerStellen(DORNEN, "rolle", "TANK", true)
    B.Waehlen(DORNEN, false)
    pruefe("14 DIE BEDINGUNG ÜBERLEBT DAS ABWÄHLEN", t["fuer"][DORNEN], nil)
    B.Waehlen(DORNEN, true)
    pruefe("14 neu gewählt und nicht für alle", Fehlt(), "Alda,Bero,Cuno")
    -- Leeren (0.99.2): alle Bedingungen weg, wieder für alle.
    B.FuerStellen(DORNEN, "klasse", "WARRIOR", true)
    pruefe("14 lässt sich nicht leeren", B.FuerLeeren(DORNEN), true)
    pruefe("14 GELEERT UND NICHT FÜR ALLE", Fehlt(), "Alda,Bero,Cuno")
    pruefe("14 geleert und der Eintrag bleibt", t["fuer"][DORNEN], nil)
    -- Der Bericht nennt die Bedingung.
    B.FuerStellen(DORNEN, "klasse", "ROGUE", true)
    local gefunden = false
    for _, z in ipairs(B.Bericht()) do
        if z:find("nur für " .. DORNEN, 1, true) and z:find("ROGUE", 1, true) then gefunden = true end
    end
    wahr("14 der Bericht nennt die Bedingung nicht", gefunden)
    B.FuerStellen(DORNEN, "klasse", "ROGUE", false)
    -- Die Klassenliste: nie leer, und ein Name zu jedem Zeichen.
    wahr("14 keine Klassen zur Auswahl", #B.Klassen() >= 9)
    wahr("14 kein Klassenname", type(B.KlassenName("WARRIOR")) == "string")
    welt.buffs, welt.klassen, welt.rollen = alt, nil, altRollen
    B.Auffrischen()
end

-------------------------------------------------
-- 15. Der Druide nach Form
-------------------------------------------------
do
    local alt, altRollen = welt.buffs, welt.rollen
    local BUFF = "Mal der Wildnis"
    local altNamen = welt.zauberName
    welt.zauberName = setmetatable({[24858] = "Mondkingestalt", [768] = "Katzengestalt"},
        {__index = altNamen})
    welt.buffs = {player = {}, party1 = {}, party2 = {}}
    welt.klassen = {player = "PRIEST", party1 = "DRUID", party2 = "DRUID"}
    welt.rollen = {player = "HEALER", party1 = "DAMAGER", party2 = "DAMAGER"}
    local function Fehlt()
        for _, x in ipairs(B.Pruefen() or {}) do
            if x.buff == BUFF then return table.concat(x.fehlt, ",") end
        end
        return ""
    end
    pruefe("15 es gibt noch ein Gedächtnis für Formen", B.gesehen, nil)

    -- Die Auswahl führt die vier Arten hinter dem Druiden.
    local liste = table.concat(B.Klassen(), " ")
    wahr("15 die vier Arten stehen nicht hinter dem Druiden",
        liste:find("DRUID DRUID:CAT DRUID:BEAR DRUID:OWL DRUID:HEAL", 1, true) ~= nil)
    wahr("15 der Name nennt die Form nicht",
        B.KlassenName("DRUID:CAT"):find("(Katze)", 1, true) ~= nil)

    B.FuerStellen(BUFF, "klasse", "DRUID:CAT", true)
    -- Keiner in Form, keiner gesehen: unbekannt zählt nicht.
    pruefe("15 EIN UNBEKANNTER DRUIDE ZÄHLT ALS KATZE", Fehlt(), "")
    -- Bero steht in Katzengestalt (Energie).
    welt.kraftTypen = {party1 = {3, "ENERGY"}}
    pruefe("15 die Katze wird nicht erkannt", Fehlt(), "Bero")
    -- Er verlässt die Form: SOFORT keine Katze mehr (0.103.1). Genau
    -- der gemeldete Fall -- die Anzeige blieb stehen.
    welt.kraftTypen = nil
    pruefe("15 AUS DER FORM UND DOCH NOCH KATZE", Fehlt(), "")
    -- Cuno trägt die Mondkin-Aura: keine Katze, aber Eule.
    welt.kraftTypen = {party1 = {3, "ENERGY"}}
    welt.buffs.party2 = {{spellId = 24858, duration = 0, name = "Mondkingestalt"}}
    pruefe("15 die Eule zählt als Katze", Fehlt(), "Bero")
    B.FuerStellen(BUFF, "klasse", "DRUID:CAT", false)
    B.FuerStellen(BUFF, "klasse", "DRUID:OWL", true)
    pruefe("15 die Eule wird an der Aura nicht erkannt", Fehlt(), "Cuno")
    welt.kraftTypen = nil
    -- Die ROLLE Tank macht keinen Bären: es zählt die Form.
    welt.rollen.party1 = "TANK"
    B.FuerStellen(BUFF, "klasse", "DRUID:OWL", false)
    B.FuerStellen(BUFF, "klasse", "DRUID:BEAR", true)
    pruefe("15 DIE ROLLE TANK MACHT OHNE FORM EINEN BÄREN", Fehlt(), "")
    welt.kraftTypen = {party1 = {1, "RAGE"}}
    pruefe("15 der Bär wird an der Wut nicht erkannt", Fehlt(), "Bero")
    -- Die Form geht vor der Rolle: ein Heiler in Bärengestalt ist Bär.
    welt.rollen.party1 = "HEALER"
    pruefe("15 DIE ROLLE HEILER VERDECKT DIE FORM", Fehlt(), "Bero")
    welt.kraftTypen = nil
    pruefe("15 der Heiler ohne Form zählt als Bär", Fehlt(), "")
    B.FuerStellen(BUFF, "klasse", "DRUID:BEAR", false)
    B.FuerStellen(BUFF, "klasse", "DRUID:HEAL", true)
    pruefe("15 die Rolle Heiler macht keinen Heiler", Fehlt(), "Bero")
    -- ... aber nicht, solange er als Katze läuft.
    welt.kraftTypen = {party1 = {3, "ENERGY"}}
    pruefe("15 ein Heiler in Katzengestalt zählt als Heiler", Fehlt(), "")
    welt.kraftTypen = nil
    -- "Druide" allein meint jeden Druiden, nicht den Priester.
    B.FuerStellen(BUFF, "klasse", "DRUID:HEAL", false)
    B.FuerStellen(BUFF, "klasse", "DRUID", true)
    pruefe("15 Druide allein meint nicht jeden Druiden", Fehlt(), "Bero,Cuno")
    B.FuerStellen(BUFF, "klasse", "DRUID", false)

    welt.buffs, welt.klassen, welt.rollen, welt.zauberName = alt, nil, altRollen, altNamen
    B.Auffrischen()
end

-------------------------------------------------
-- 16. Die Liste gehört dem Charakter (0.107.0)
-------------------------------------------------
do
    local P = S.kern.profil
    local ich = P.Charakter()
    wahr("16 INSTRUMENT: kein Charakterschlüssel", type(ich) == "string")
    local konto = u.SanaProfile["bufftracker"]
    wahr("16 KEINE ABLAGE JE CHARAKTER", type(konto) == "table" and type(konto[ich]) == "table")
    pruefe("16 Eigen() ist nicht die Ablage des Charakters", B.Eigen(), konto[ich])
    wahr("16 DIE LISTE LIEGT NOCH IM PROFIL", B.Eigen() ~= B.Einstellung())

    local vorher = table.concat(B.Gewaehlt(), "|")
    local profil = B.Einstellung()
    -- Im Profil liegt eine Liste von vor dem Update: der STARTWERT.
    local altBuffs, altFuer = profil["buffs"], profil["fuer"]
    profil["buffs"] = {["Saat"] = true}
    profil["fuer"] = {["Saat"] = {klassen = {WARRIOR = true}}}
    local profilVorher = {"Saat"}

    -- Wählen schreibt beim Charakter, nicht im Profil.
    B.Waehlen("Nur Alda", true)
    pruefe("16 nicht beim Charakter gespeichert", konto[ich]["buffs"]["Nur Alda"], true)
    pruefe("16 DAS WÄHLEN SCHREIBT INS PROFIL", profil["buffs"]["Nur Alda"], nil)
    B.FuerStellen("Nur Alda", "rolle", "TANK", true)
    pruefe("16 die Bedingung liegt nicht beim Charakter",
        konto[ich]["fuer"]["Nur Alda"]["rollen"]["TANK"], true)
    wahr("16 die Bedingung liegt im Profil",
        not (profil["fuer"] and profil["fuer"]["Nur Alda"]))

    -- EIN ZWEITER CHARAKTER im selben Profil: Startwert aus dem
    -- PROFIL (nicht von Alda), und danach getrennt.
    -- Derselbe Name auf einem anderen Realm ist ein anderer Charakter.
    local altReich = welt.reich
    welt.reich = "Anderswo"
    local zwei = P.Charakter()
    wahr("16 INSTRUMENT: der Schlüssel wechselt nicht mit dem Realm", zwei ~= ich)
    pruefe("16 der Zweite hat schon eine Ablage", konto[zwei], nil)
    local start = table.concat(B.Gewaehlt(), "|")
    pruefe("16 DER ZWEITE STARTET NICHT MIT DER LISTE DES PROFILS",
        start, table.concat(profilVorher, "|"))
    wahr("16 der Zweite sieht den Buff des Ersten", not start:find("Nur Alda", 1, true))
    local zk = B.Fuer("Saat")
    pruefe("16 DIE BEDINGUNG DES PROFILS KOMMT NICHT MIT", zk[1], "WARRIOR")
    wahr("16 die Bedingung ist dieselbe Tabelle wie im Profil",
        konto[zwei]["fuer"]["Saat"] ~= profil["fuer"]["Saat"])
    B.Waehlen("Nur Zweitina", true)
    pruefe("16 der Zweite speichert nicht bei sich", konto[zwei]["buffs"]["Nur Zweitina"], true)
    -- Eine KOPIE, nicht dieselbe Tabelle wie im Profil.
    wahr("16 DER STARTWERT IST DIESELBE TABELLE WIE IM PROFIL",
        konto[zwei]["buffs"] ~= profil["buffs"])
    pruefe("16 der Zweite schreibt ins Profil", profil["buffs"]["Nur Zweitina"], nil)
    welt.reich = altReich
    pruefe("16 DER ERSTE SIEHT DEN BUFF DES ZWEITEN", konto[ich]["buffs"]["Nur Zweitina"], nil)
    wahr("16 der Erste hat seinen Buff verloren",
        table.concat(B.Gewaehlt(), "|"):find("Nur Alda", 1, true) ~= nil)

    -- Größe und Lage bleiben im PROFIL.
    B.GroesseStellen(1.25)
    pruefe("16 die Größe liegt nicht im Profil", profil["groesse"], 1.25)
    pruefe("16 die Größe liegt beim Charakter", konto[ich]["groesse"], nil)
    B.GroesseStellen(1)

    -- Ohne lesbaren Namen: die Liste des Profils, kein Fehler.
    local echt = P.Charakter
    P.Charakter = function() return nil end
    local ok, t = pcall(B.Eigen)
    wahr("16 ohne Namen wirft Eigen()", ok)
    pruefe("16 OHNE NAMEN NICHT DIE LISTE DES PROFILS", t, profil)
    P.Charakter = echt

    B.Waehlen("Nur Alda", false)
    konto[zwei] = nil
    profil["buffs"], profil["fuer"] = altBuffs, altFuer
    pruefe("16 der Stand ist nicht wiederhergestellt", table.concat(B.Gewaehlt(), "|"), vorher)
    B.Auffrischen()
end

-------------------------------------------------
-- 17. Nur ich selbst (0.163.0)
-------------------------------------------------
do
    local alt = welt.buffs
    local BUFF = "Mal der Wildnis"
    welt.buffs = {player = {}, party1 = {}, party2 = {}}
    local function Eintrag()
        for _, x in ipairs(B.Pruefen() or {}) do
            if x.buff == BUFF then return x end
        end
    end
    local t = B.Eigen()
    t["fuer"] = nil
    pruefe("17 ohne Wahl schon nur ich", B.NurSelbst(BUFF), false)
    pruefe("17 ohne Wahl nicht alle", table.concat(Eintrag().fehlt, ","), "Alda,Bero,Cuno")
    pruefe("17 lässt sich nicht stellen", B.SelbstStellen(BUFF), true)
    pruefe("17 nicht gesetzt", B.NurSelbst(BUFF), true)
    local e = Eintrag()
    pruefe("17 NUR ICH: die anderen stehen noch da", table.concat(e.fehlt, ","), "Alda")
    pruefe("17 der Knopf zielt nicht auf player", e.einheiten[1], "player")
    -- Habe ich ihn, fehlt er niemandem -- auch wenn die anderen ihn nicht haben.
    welt.buffs.player = {{spellId = MAL1, duration = 1800, name = BUFF}}
    pruefe("17 ich habe ihn, und doch fehlt er", Eintrag(), nil)
    welt.buffs.player = {}
    -- Im Schlachtzug gibt es "player" nicht in der Liste: trotzdem ich, einmal.
    welt.schlachtzug = true
    welt.buffs = {player = {}, raid1 = {}, raid2 = {}, raid3 = {}}
    e = Eintrag()
    pruefe("17 Schlachtzug: nicht genau ich", e and table.concat(e.fehlt, ","), "Alda")
    pruefe("17 Schlachtzug: Knopf nicht auf player", e and e.einheiten[1], "player")
    welt.schlachtzug = nil
    welt.buffs = {player = {}, party1 = {}, party2 = {}}
    -- Bin ich tot, fehlt er nicht.
    lage.tot.player = true
    pruefe("17 tot und doch gemeldet", Eintrag(), nil)
    lage.tot.player = nil
    -- Rollen gelten zusätzlich: ich bin Heiler, verlangt ist Tank.
    B.FuerStellen(BUFF, "rolle", "TANK", true)
    pruefe("17 Rolle passt nicht und doch gemeldet", Eintrag(), nil)
    B.FuerStellen(BUFF, "rolle", "TANK", false)
    pruefe("17 die Rolle abwählen nahm 'nur ich' mit", B.NurSelbst(BUFF), true)
    -- Der Bericht nennt es.
    wahr("17 der Bericht nennt es nicht",
        table.concat(B.Bericht(), "\n"):find("nur ich selbst: " .. BUFF, 1, true) ~= nil)
    -- Umschalten räumt den Eintrag.
    B.SelbstStellen(BUFF)
    pruefe("17 nicht abgewählt", B.NurSelbst(BUFF), false)
    pruefe("17 der leere Eintrag bleibt", t["fuer"][BUFF], nil)
    -- "Alle" räumt auch das.
    B.SelbstStellen(BUFF, true)
    B.FuerLeeren(BUFF)
    pruefe("17 Leeren liess 'nur ich' stehen", B.NurSelbst(BUFF), false)
    pruefe("17 leerer Buff lässt sich stellen", B.SelbstStellen(""), false)
    -- Die Seite bietet es an.
    local fq = io.open(WURZEL .. "/Oberflaeche/Modulseiten.lua", "rb")
    local q = fq:read("*a") fq:close()
    wahr("17 die Seite ruft SelbstStellen nicht", q:find("B.SelbstStellen", 1, true) ~= nil)
    welt.buffs = alt
    B.Auffrischen()
end

-------------------------------------------------
-- 11. Der Anstoß sammelt
-------------------------------------------------
do
    local f = B.Fenster()
    welt.buffs.party1[2] = {spellId = MAL2, duration = 1800, name = "Mal der Wildnis"}
    welt.aurenGelesen = 0
    Feuern("UNIT_AURA", "party1")
    Feuern("UNIT_AURA", "party1")
    Feuern("GROUP_ROSTER_UPDATE")
    -- Noch nichts geschehen: das Fenster steht, bis der Takt läuft.
    pruefe("11 der Anstoß hat sofort aufgefrischt", f and f:IsShown(), true)
    local takt = nil
    for _, r in ipairs(welt.rahmen or {}) do
        if r._skripte and r._skripte.OnUpdate and not r._ereignisse then
            -- Der Taktgeber des Moduls: der einzige Rahmen, dessen
            -- OnUpdate nach dem Anstoß das Fenster verändert.
            takt = takt or r
        end
    end
    local gelaufen = false
    for _, r in ipairs(welt.rahmen or {}) do
        local s = r._skripte and r._skripte.OnUpdate
        if s and f and f:IsShown() then
            pcall(s, r, 0.2)
            if not f:IsShown() then melde("11 nach 0,2 s schon aufgefrischt") end
            pcall(s, r, 0.4)
            if not f:IsShown() then gelaufen = true end
        end
    end
    wahr("11 der Takt hat nicht aufgefrischt", gelaufen)
end

print("---- bufftracker_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler > 0 and 1 or 0)
