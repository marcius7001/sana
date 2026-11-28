--[==[
Trockenlauf 0.168.31: das Klick-Erbe, das das Preset verloren hat.

Gemeldet: "das Vererben der Klickzauber von Gruppe auf Begleiter
scheint nicht zu funktionieren". Gemessen am Client: die Knöpfe von
"gruppenbegleiter" trugen auf Links "target", die der Gruppe ein
Makro. In den gespeicherten Einstellungen: Merker "klickGelegt", aber
keine Vererbung -- der Abdruck eines Presets bis 0.168.30.

  1. Eine Datenbank wie die gemeldete: nach dem Laden erben
     Begleiter, Tanks und das eigene Fenster von der Gruppe, und die
     Begleiterknöpfe tragen die Belegung der Gruppe.
  2. Wer sich eine eigene Belegung gebaut hat, behält sie.
  3. Ein Fenster, das Sana nicht von sich aus erben lässt, bleibt.
  4. Einmal: wer das Erbe danach löst, bekommt es nicht zurück.
  5. Ohne die Merker (das Fenster war nie eingerichtet): nichts.
  6. Das mitgelieferte Preset, frisch geladen: die drei erben.
  7. Ein selbst geschriebenes Preset behält die Vererbung und
     verliert die Belegung.
]==]
local WURZEL = os.getenv("SANA") or ".."
local TOC = os.getenv("TOC") or "Sana.toc"
local KARG = os.getenv("KARG") == "1"
local fehler = 0
local function melde(t) print("FEHLER: " .. t) fehler = fehler + 1 end
local function pruefe(t, ist, soll)
    if ist ~= soll then melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll)) end
end
local function wahr(t, ist) if not ist then melde(t) end end

local function Vorgabe()
    return {gefuellt = true, liste = {
        {taste = 1, vorsatz = "", art = "ziel"},
        {taste = 2, vorsatz = "", art = "menue"}}}
end
local function Gruppenliste()
    return {gefuellt = true, liste = {
        {taste = 1, vorsatz = "", art = "text", text = "/cast [@mouseover] Heilung"},
        {taste = 2, vorsatz = "", art = "menue"},
        {taste = 1, vorsatz = "shift-", art = "ziel"}}}
end

-- Eine Sitzung über gespeicherten Daten. db == nil: eine frische.
local function Sitzung(db, prof, zusatz)
    local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")
    local welt = {print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
        name = "Nolaf", reich = "Thrall", klasse = "PRIEST", kraftTyp = 0,
        kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
        verbunden = true, rolle = "HEALER",
        vorhanden = {player = true, party1 = true, party2 = true, party3 = true,
            party4 = true, partypet2 = true, partypet4 = true}}
    for k, v in pairs(zusatz or {}) do welt[k] = v end
    local S, u = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)
    if db then u._G.SanaDB = db end
    if prof then u._G.SanaProfile = prof end
    local function Feuern(e, ...)
        local liste = {}
        for i, f in ipairs(welt.rahmen or {}) do liste[i] = f end
        for _, f in ipairs(liste) do
            if f._ereignisse and f._ereignisse[e] and f._skripte and f._skripte.OnEvent then
                local ok, wie = pcall(f._skripte.OnEvent, f, e, ...)
                if not ok then melde(e .. " wirft: " .. tostring(wie)) end
            end
        end
    end
    Feuern("ADDON_LOADED", "Sana")
    Feuern("PLAYER_LOGIN")
    Feuern("PLAYER_ENTERING_WORLD", true, false)
    Feuern("GROUP_ROSTER_UPDATE")
    S.kern.kampf.Nachholen()
    return S, u, Feuern, welt
end

-- Die gemeldete Lage: Merker gesetzt, Erbtabellen leer, Vorgabezeilen.
local function Gemeldet()
    return {
        gruppenbegleiter = {an = true, inGruppe = true, imRaid = true, klickGelegt = true},
        gruppentanks = {an = true, inGruppe = true, imRaid = true, erbeGelegt = true},
        rahmen = {
            gruppe = {erbt = {}, klick = Gruppenliste()},
            gruppenbegleiter = {erbt = {}, klick = Vorgabe()},
            gruppentanks = {erbt = {aussehen = "gruppe", vorlage = "gruppe"}, klick = Vorgabe()},
            eigen1 = {erbt = {}, klick = Vorgabe()},
            begleiter = {erbt = {aussehen = "gruppe", vorlage = "gruppe"}, klick = Vorgabe()},
            fokus = {klick = Vorgabe()},
        },
    }
end

local function Typ1(S, rahmen)
    for k in pairs(S.rahmen.knopf.alle) do
        if k.rahmen == rahmen then return k:GetAttribute("type1"), k:GetAttribute("macrotext1") end
    end
    return "kein Knopf"
end

-- 1. Die gemeldete Datenbank.
do
    local db = Gemeldet()
    local S, u = Sitzung(db)
    local Sp, Z = S.kern.speicher, S.klick
    pruefe("1 Sp.db ist nicht die gestellte Datenbank", Sp.db, db)
    for _, r in ipairs({"gruppenbegleiter", "gruppentanks", "eigen1"}) do
        pruefe("1 " .. r .. " erbt den Klick nicht", Sp.ErbtVon(r, "klick"), "gruppe")
    end
    pruefe("1 die Begleiter lesen nicht die Liste der Gruppe",
        Z.Liste("gruppenbegleiter"), Z.Liste("gruppe"))
    wahr("1 keine Begleiterknöpfe -- nichts geprüft",
        type(S.rahmen.gruppenbegleiter.knoepfe) == "table" and #S.rahmen.gruppenbegleiter.knoepfe > 0)
    local typ, text = Typ1(S, "gruppenbegleiter")
    pruefe("1 Links auf einem Begleiterknopf", typ, "macro")
    pruefe("1 der Makrotext auf einem Begleiterknopf", text, "/cast [@mouseover] Heilung")
    pruefe("1 der Merker", db.klickErbeGeheilt, true)

    -- 3. Der einzelne Begleiter und der Fokus bleiben, wie sie sind.
    pruefe("3 der einzelne Begleiter erbt jetzt den Klick", Sp.ErbtVon("begleiter", "klick"), nil)
    pruefe("3 der Fokus erbt jetzt den Klick", Sp.ErbtVon("fokus", "klick"), nil)
    pruefe("3 der einzelne Begleiter verlor sein übriges Erbe",
        Sp.ErbtVon("begleiter", "aussehen"), "gruppe")
    pruefe("3 die Gruppe erbt von jemandem", Sp.ErbtVon("gruppe", "klick"), nil)

    -- 4. Einmal.
    Sp.Erben("gruppenbegleiter", "klick", nil)
    local S2 = Sitzung(db)
    pruefe("4 das gelöste Erbe kam beim nächsten Laden zurück",
        S2.kern.speicher.ErbtVon("gruppenbegleiter", "klick"), nil)
    pruefe("4 das nicht gelöste Erbe ging verloren",
        S2.kern.speicher.ErbtVon("gruppentanks", "klick"), "gruppe")
end

-- 2. Eine eigene Belegung bleibt.
do
    local db = Gemeldet()
    db.rahmen.gruppenbegleiter.klick.liste[3] = {taste = 3, vorsatz = "", art = "ziel"}
    db.rahmen.gruppentanks.klick.liste[1].art = "menue"
    db.rahmen.eigen1.klick.liste[2] = nil
    local S = Sitzung(db)
    local Sp = S.kern.speicher
    pruefe("2 eine dritte Zeile, und doch geerbt", Sp.ErbtVon("gruppenbegleiter", "klick"), nil)
    pruefe("2 eine geänderte Zeile, und doch geerbt", Sp.ErbtVon("gruppentanks", "klick"), nil)
    pruefe("2 eine Zeile weniger, und doch geerbt", Sp.ErbtVon("eigen1", "klick"), nil)
    pruefe("2 die eigene Belegung ging verloren", #S.klick.Liste("gruppenbegleiter"), 3)
end

-- 5. Ohne die Merker.
do
    local db = Gemeldet()
    db.gruppenbegleiter.klickGelegt = nil
    db.gruppentanks.erbeGelegt = nil
    db.gruppenbegleiter.an, db.gruppentanks.an = false, false
    local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")
    local S = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), {print = function() end})
    pruefe("5 ohne Merker geheilt: Begleiter",
        (S.kern.speicher.KlickErbeHeilen(db)), 1)   -- nur eigen1
    pruefe("5 ohne Merker erbt gruppenbegleiter", db.rahmen.gruppenbegleiter.erbt.klick, nil)
    pruefe("5 ohne Merker erbt gruppentanks", db.rahmen.gruppentanks.erbt.klick, nil)
    -- Eine Datenbank ohne Gruppe oder ohne Rahmen: nichts, kein Fehler.
    pruefe("5 eine leere Datenbank", (S.kern.speicher.KlickErbeHeilen({})), 0)
    pruefe("5 nichts", (S.kern.speicher.KlickErbeHeilen(nil)), 0)
end

-- 6. Das mitgelieferte Preset, frisch geladen.
do
    local S, u, Feuern = Sitzung()
    local P = S.kern.profil
    local name = P.PresetLaden()
    wahr("6 das Preset war nicht zu laden", type(name) == "string")
    local prof = u._G.SanaProfile
    local daten = (prof.inDB == name) and u._G.SanaDB
        or (type(prof.profile) == "table" and prof.profile[name]) or nil
    wahr("6 das geladene Preset ist nicht zu finden", type(daten) == "table"
        and type(daten.rahmen) == "table")
    if type(daten) == "table" and type(daten.rahmen) == "table" then
        for _, r in ipairs({"gruppenbegleiter", "gruppentanks", "eigen1"}) do
            local t = daten.rahmen[r]
            pruefe("6 im geladenen Preset erbt " .. r .. " den Klick nicht",
                type(t) == "table" and type(t.erbt) == "table" and t.erbt.klick or nil, "gruppe")
        end
    end
end

-- 7. Ein selbst geschriebenes Preset.
do
    local db = Gemeldet()
    local S, u = Sitzung(db)
    local stand = S.kern.profil.PresetSchreiben()
    wahr("7 nichts geschrieben", type(stand) == "string")
    local e = u._G.SanaProfile.preset
    local r = type(e) == "table" and type(e.daten) == "table"
        and e.daten.rahmen and e.daten.rahmen.gruppenbegleiter or nil
    wahr("7 das Preset kennt gruppenbegleiter nicht", type(r) == "table")
    if type(r) == "table" then
        pruefe("7 die Vererbung fehlt im geschriebenen Preset",
            type(r.erbt) == "table" and r.erbt.klick or nil, "gruppe")
        pruefe("7 die Belegung steht im geschriebenen Preset", r.klick, nil)
    end
end

print("---- klickerbe_dry: " .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
