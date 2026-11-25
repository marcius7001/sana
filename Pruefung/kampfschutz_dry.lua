--[==[
Trockenlauf 0.168.4: IM KAMPF DARF NICHTS VERBOTENES GESCHEHEN.

Die Attrappe wirft seit 0.168.4, wenn im Kampf eine geschützte Methode
auf einem geschützten Rahmen läuft (Stube.GESCHUETZT, Blizzards Liste),
und schreibt es in Stube.verboten -- auch wenn ein pcall im Addon den
Wurf verschluckt. Dieser Lauf geht im Kampf durch alles, was ein
Nutzer oder der Client dann anstoßen kann, und verlangt: die Liste
bleibt leer, nichts wirft, und nach dem Kampf ist nachgeholt.

Die Revision von 0.168.1 fand: kein Aurenlauf, kein Aggro-, Lebens-,
Heilvorschau- oder Ressourcenlauf setzte je Kampf.
]==]
local WURZEL = os.getenv("SANA") or ".."
local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")
local TOC = os.getenv("TOC") or "Sana.toc"
local KARG = os.getenv("KARG") == "1"
local fehler = 0
local function melde(t) print("FEHLER: " .. t) fehler = fehler + 1 end
local function pruefe(t, ist, soll)
    if ist ~= soll then melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll)) end
end
local function wahr(t, ist) if not ist then melde(t) end end

local welt = {
    print = function() end, gruppe = 5, leben = 70, lebenMax = 100, kraft = 40,
    name = "Nolaf", reich = "Thrall", klasse = "PRIEST", kraftTyp = 0,
    kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
    verbunden = true, rolle = "HEALER", zauberBekannt = {}, zauberImBuch = {},
}
local S, u = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)

-- Jeder Schritt: darf nicht werfen, darf nichts Verbotenes tun.
local schritt = "?"
local function Stand(was)
    if #Stube.verboten > 0 then
        for _, v in ipairs(Stube.verboten) do melde(was .. ": VERBOTEN " .. v) end
        Stube.verboten = {}
    end
end
local function Tu(was, fn, ...)
    schritt = was
    local ok, wie = pcall(fn, ...)
    if not ok then melde(was .. " wirft: " .. tostring(wie)) end
    Stand(was)
end
local function Feuern(e, ...)
    local liste = {}
    for i, f in ipairs(welt.rahmen or {}) do liste[i] = f end
    for _, f in ipairs(liste) do
        if f._ereignisse and f._ereignisse[e] and f._skripte and f._skripte.OnEvent then
            local ok, wie = pcall(f._skripte.OnEvent, f, e, ...)
            if not ok then melde(e .. " wirft: " .. tostring(wie)) end
        end
    end
    Stand(e)
end

Feuern("ADDON_LOADED", "Sana")
Feuern("PLAYER_LOGIN")
Feuern("PLAYER_ENTERING_WORLD", true, false)
Feuern("GROUP_ROSTER_UPDATE")
S.kern.kampf.Nachholen()
Stand("Anmelden")

-- ALLES EINSCHALTEN, VOR DEM KAMPF: ein abgeschaltetes Fenster baut im
-- Kampf nichts -- und dann fände dieser Lauf dort auch nichts.
for _, b in ipairs({"boss an", "gruppenbegleiter an", "gruppentanks an"}) do
    u.SlashCmdList["SANA"](b)
end
if S.rahmen.gruppenziel then S.rahmen.gruppenziel.Stellen("an", true) end
local eigenes = nil
if S.rahmen.eigen and S.rahmen.eigen.Neu then
    local ok, k = S.rahmen.eigen.Neu("Kampfprobe")
    eigenes = ok and k or nil
end
S.kern.kampf.Nachholen()
Stand("Einschalten")

local K, G, V = S.rahmen.knopf, S.rahmen.gruppe, S.kern.vorlage
local Kampf = S.kern.kampf
local knopf1 = G.knoepfe[1]
wahr("0 INSTRUMENT: kein Gruppenknopf", knopf1 ~= nil)
wahr("0 INSTRUMENT: der Gruppenknopf ist nicht geschützt",
    knopf1 and rawget(knopf1, "_geschuetzt") == true)
-- Die Wache selbst: sie wirft und schreibt mit.
do
    welt.kampf = true
    Stube.verbotErwartet = true         -- bestellt: die Wache selbst
    local ok = pcall(knopf1.SetSize, knopf1, 10, 10)
    Stube.verbotErwartet = nil
    pruefe("0 INSTRUMENT: SetSize im Kampf wirft nicht", ok, false)
    pruefe("0 INSTRUMENT: nichts mitgeschrieben", #Stube.verboten, 1)
    Stube.verboten = {}
    -- Ein gewöhnlicher Rahmen darf.
    local frei = u.CreateFrame("Frame")
    pruefe("0 ein ungeschützter Rahmen wirft", pcall(frei.SetSize, frei, 10, 10), true)
    -- Ein sicherer Schnipsel darf.
    if u.SecureHandlerExecute then
        pruefe("0 ein sicherer Schnipsel wirft",
            pcall(u.SecureHandlerExecute, knopf1, [[self:SetAttribute("probe", 1)]]), true)
    end
    pruefe("0 nach den erlaubten Wegen etwas mitgeschrieben", #Stube.verboten, 0)
    welt.kampf = false
    pruefe("0 außerhalb des Kampfes wirft es", pcall(knopf1.SetSize, knopf1, 100, 40), true)
end

-------------------------------------------------
-- 1. IM KAMPF: alles, was der Client anstoßen kann
-------------------------------------------------
welt.kampf = true
Feuern("PLAYER_REGEN_DISABLED")

for _, e in ipairs({"UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_POWER_UPDATE",
    "UNIT_MAXPOWER", "UNIT_AURA", "UNIT_NAME_UPDATE", "UNIT_CONNECTION",
    "UNIT_FLAGS", "UNIT_THREAT_SITUATION_UPDATE", "UNIT_HEAL_PREDICTION",
    "UNIT_ABSORB_AMOUNT_CHANGED", "UNIT_TARGET", "UNIT_PET",
    "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_PORTRAIT_UPDATE"}) do
    for _, wer in ipairs({"player", "party1", "target"}) do
        Feuern(e, wer)
    end
end
for _, e in ipairs({"PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED",
    "RAID_TARGET_UPDATE", "READY_CHECK", "READY_CHECK_FINISHED",
    "PARTY_LEADER_CHANGED", "PLAYER_ROLES_ASSIGNED", "SPELLS_CHANGED",
    "PLAYER_LEVEL_UP", "PLAYER_SPECIALIZATION_CHANGED", "UPDATE_BINDINGS",
    "ZONE_CHANGED_NEW_AREA", "PORTRAITS_UPDATED", "PLAYER_UPDATE_RESTING",
    "ROLE_CHANGED_INFORM", "LEARNED_SPELL_IN_TAB"}) do
    Feuern(e)
end

-- Die Gruppe ändert sich im Kampf: jemand kommt, jemand geht.
welt.gruppe = 3
Feuern("GROUP_ROSTER_UPDATE")
welt.gruppe = 5
Feuern("GROUP_ROSTER_UPDATE")
-- Aus der Gruppe wird ein Schlachtzug.
welt.schlachtzug, welt.gruppe = true, 12
Feuern("GROUP_ROSTER_UPDATE")
welt.schlachtzug, welt.gruppe = nil, 5
Feuern("GROUP_ROSTER_UPDATE")
Feuern("PLAYER_ENTERING_WORLD", false, false)

-------------------------------------------------
-- 2. IM KAMPF: alles, was der Nutzer anstoßen kann
-------------------------------------------------
for _, was in ipairs({"indikatoren", "groesse", "aussehen", "auren", "aggro",
    "leben", "kraft", "name"}) do
    Tu("K.AlleAuffrischen " .. was, K.AlleAuffrischen, was)
end
Tu("K.AlleAuffrischen", K.AlleAuffrischen)

local function Modul(name, tabelle, fn, ...)
    if type(tabelle) == "table" and type(tabelle[fn]) == "function" then
        Tu(name .. "." .. fn, tabelle[fn], ...)
    end
end
Modul("auren", S.module.auren, "Anwenden")
Modul("auren", S.module.auren, "Kann")
Modul("leben", S.module.leben, "Anwenden")
Modul("ressourcen", S.module.ressourcen, "Anwenden")
Modul("aggro", S.module.aggro, "Anwenden")
Modul("reichweite", S.module.reichweite, "Anwenden")
Modul("bufftracker", S.module.bufftracker, "Auffrischen")
Modul("aktionen", S.module.aktionen, "Anwenden")
Modul("deckkraft", S.kern.deckkraft, "AlleStellen", true)
Modul("skala", S.kern.skala, "Alle")
Modul("verschieben", S.kern.verschieben, "AlleStellen")
Modul("verschieben", S.kern.verschieben, "Zuruecksetzen")
Modul("verschieben", S.kern.verschieben, "Umschalten")
Modul("verschieben", S.kern.verschieben, "Umschalten")
Modul("klick", S.klick, "AlleAnwenden")
Modul("gruppe", G, "Aufbauen")
Modul("gruppe", G, "Auslegen")
Modul("charakter", S.rahmen.charakter, "Aufbauen")
Modul("charakter", S.rahmen.charakter, "Zuruecksetzen")
Modul("gruppenziel", S.rahmen.gruppenziel, "Anwenden")
Modul("begleiter", S.rahmen.gruppenbegleiter, "Aufbauen")
Modul("tanks", S.rahmen.gruppentanks, "Aufbauen")
Modul("eigen", S.rahmen.eigen, "Aufbauen")
Modul("boss", S.rahmen.boss, "Aufbauen")
-- Je Knopf einzeln: Klickbelegung, Auren, Größe.
for _, k in ipairs(G.knoepfe) do
    Modul("klick", S.klick, "Anwenden", k)
    Modul("auren", S.module.auren, "Anwenden", k)
    Tu("K.Auffrischen groesse", K.Auffrischen, k, "groesse")
    Tu("K.Auffrischen", K.Auffrischen, k)
end
Modul("knopf", K, "Groesse", knopf1, 80, 30)
-- Regler und Schalter der Fenster.
Modul("skala", S.kern.skala, "Stellen", 1.1)
Modul("skala", S.kern.skala, "Stellen", 1)
Modul("gruppe", G, "StufeSchalten", 2, true)
Modul("gruppe", G, "StufeSchalten", 2, false)
Modul("gruppe", G, "StufeAnwenden")
Modul("gruppenziel", S.rahmen.gruppenziel, "Stellen", "versatzX", 4)
Modul("gruppenziel", S.rahmen.gruppenziel, "Stellen", "an", false)
Modul("gruppenziel", S.rahmen.gruppenziel, "Stellen", "an", true)
Modul("boss", S.rahmen.boss, "Stellen", "abstand", 8)
Modul("begleiter", S.rahmen.gruppenbegleiter, "Stellen", "jeBlock", 3)
Modul("tanks", S.rahmen.gruppentanks, "Stellen", "jeBlock", 3)
Modul("charakter", S.rahmen.charakter, "BlizzAus", "spieler", true)
Modul("charakter", S.rahmen.charakter, "BlizzAus", "spieler", false)
Modul("ortsprofil", S.kern.ortsprofil, "Pruefen", true)
Modul("ortsprofil", S.kern.ortsprofil, "FensterStellen", "welt")
Modul("minimap", S.oberflaeche.minimapknopf, "Anwenden")
for _, b in ipairs({"boss aus", "boss an", "gruppenbegleiter aus", "gruppenbegleiter an",
    "gruppentanks aus", "gruppentanks an"}) do
    Tu("/sana " .. b, u.SlashCmdList["SANA"], b)
end
Modul("dispelprobe", S.module.dispelprobe, "Umschalten")
Modul("dispelprobe", S.module.dispelprobe, "Umschalten")
Modul("gruppenprobe", S.module.gruppenprobe, "Umschalten")
Modul("gruppenprobe", S.module.gruppenprobe, "Umschalten")

-- Die Vorlage ändert sich: jedes Feld der Gruppenvorlage einmal anfassen.
do
    local art = "gruppe"
    for _, e in ipairs(V.Indikatoren(art) or {}) do
        Tu("V.Setzen x an " .. tostring(e.kennung), V.Setzen, art, e.kennung, "x", (e.x or 0) + 1)
        Tu("V.Setzen an=false " .. tostring(e.kennung), V.Setzen, art, e.kennung, "an", false)
        Tu("V.Setzen an=true " .. tostring(e.kennung), V.Setzen, art, e.kennung, "an", true)
    end
    for _, a in ipairs(V.ARTEN or {}) do Tu("V.Geaendert " .. a, V.Geaendert, a) end
    -- Ein neuer Indikator jeder Art, im Kampf angelegt und wieder entfernt.
    for _, paar in ipairs({{"text", "name"}, {"symbol", "rolle"}, {"kasten", "aggro"},
        {"rahmen", "aggro"}, {"auren", "aurenBuffs"}, {"auren", "aurenDebuffs"},
        {"lebensbalken", "lebensbalken"}, {"ressourcen", "ressourcen"}}) do
        local kennung = "kampf_" .. paar[1] .. "_" .. paar[2]
        Tu("V.Hinzufuegen " .. kennung, V.Hinzufuegen, art, {kennung = kennung,
            art = paar[1], quelle = paar[2], anker = "CENTER", x = 0, y = 0,
            breite = 20, hoehe = 10, an = true})
        Tu("V.Entfernen " .. kennung, V.Entfernen, art, kennung)
    end
end

-- Die Befehle.
for _, b in ipairs({"zurueck", "frei", "frei", "skala empfohlen", "charaktere neu",
    "charaktere zurueck", "gruppenziel neu", "gruppenbegleiter neu",
    "gruppentanks neu", "boss neu", "eigen neu", "vorlagen richten",
    "dispel probe", "dispel probe", "gruppenprobe an", "gruppenprobe aus",
    "bufftracker an", "aktionen an", "minimap an", "deckkraft 0", "rang an"}) do
    Tu("/sana " .. b, u.SlashCmdList["SANA"], b)
end

-- Das Profil wechselt im Kampf: aufgeschoben, nicht getan.
do
    local P = S.kern.profil
    Tu("P.Neu", P.Neu, "KampfLeer")
    Tu("P.Wechseln", P.Wechseln, "KampfLeer")
    pruefe("2 das Profil hat im Kampf gewechselt", P.Aktiv(), "Standard")
end

-- Fenster und Designer.
do
    local F, D = S.oberflaeche.fenster, S.oberflaeche.designer
    for _, seite in ipairs(F.Seiten()) do Tu("F.Oeffnen " .. seite, F.Oeffnen, seite) end
    Tu("D.Auffrischen", D.Auffrischen)
end

wahr("2 im Kampf ist nichts vorgemerkt -- dann hat der Lauf nichts geprüft",
    next(Kampf.offen) ~= nil)
-- Die drei Funde dieses Laufs (0.168.4): vorgemerkt statt getan.
wahr("2 /sana zurueck ist im Kampf nicht vorgemerkt", Kampf.offen["verschieben:zurueck"] ~= nil)
wahr("2 charaktere zurueck ist im Kampf nicht vorgemerkt", Kampf.offen["charakter:zurueck"] ~= nil)
wahr("2 AlleStellen ist im Kampf nicht vorgemerkt", Kampf.offen["verschieben:allestellen"] ~= nil)
do
    local gesagt = {}
    local alt = u.print
    u.print = function(...) gesagt[#gesagt + 1] = table.concat({...}, " ") end
    u.SlashCmdList["SANA"]("zurueck")
    u.print = alt
    wahr("2 /sana zurueck sagt im Kampf nicht, dass es wartet: " .. tostring(gesagt[#gesagt]),
        tostring(gesagt[#gesagt]):find("nach dem Kampf", 1, true))
end

-------------------------------------------------
-- 3. NACH DEM KAMPF: nachgeholt, ohne Wurf
-------------------------------------------------
welt.kampf = false
Feuern("PLAYER_REGEN_ENABLED")
Tu("Kampf.Nachholen", Kampf.Nachholen)
pruefe("3 nach dem Kampf steht noch etwas offen", next(Kampf.offen), nil)
pruefe("3 das Profil ist nach dem Kampf nicht gewechselt", S.kern.profil.Aktiv(), "KampfLeer")
Tu("zurück ins erste Profil", S.kern.profil.Wechseln, "Standard")
Tu("K.AlleAuffrischen danach", K.AlleAuffrischen)

print("---- kampfschutz_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " FEHLER")))
os.exit(fehler > 0 and 1 or 0)
