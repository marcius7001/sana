--[[
sprache_dry: Deutsch oder Englisch.

Verlangt (0.83.0): "jetzt noch eine englische Sprachvariante, die
Sprache soll automatisch über den Client oder manuell über den
Profilbereich umgestellt werden".

  1. Die Wahl: der Client entscheidet, die gespeicherte Wahl gewinnt,
     und was gilt, wird beim Anmelden festgelegt.
  2. Ein deutscher Client: nichts aendert sich.
  3. Ein englischer Client: JEDE Seite, jede Lasche, jeder
     Katalogeintrag im Designer, jedes Menue -- und kein Text von Sana
     bleibt deutsch.
  4. Stichproben: was dann dasteht.
  5. Die Muster fuer zusammengesetzte Texte.
  6. Was kein Text von Sana ist, kommt unveraendert durch.
  7. Die Auswahl auf der Seite "Profile".
]]
local WURZEL = os.getenv("SANA") or ".."
local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")
local KARG = os.getenv("KARG") == "1"
local DATEIEN = Stube.AusToc(WURZEL, "Sana.toc")

local fehler = 0
local function melde(t) fehler = fehler + 1 print("FEHLER: " .. t) end
local function pruefe(t, ist, soll)
    if ist ~= soll then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
    end
end
local function wahr(t, ist) if not ist then melde(t) end end

-- Steht irgendwo auf der Seite ein Text, der ALLE diese Stuecke
-- enthaelt? Durch die Bausteine, ihre Faecher und ihre Teile.
local function StehtDa(inhalt, ...)
    local stuecke = {...}
    local gefunden = false
    local function Passt(t)
        if type(t) ~= "string" then return false end
        for _, s in ipairs(stuecke) do
            if not t:find(s, 1, true) then return false end
        end
        return true
    end
    local function Geh(fach, tiefe)
        if type(fach) ~= "table" or tiefe > 10 then return end
        for _, b in ipairs(fach._sanaBausteine or {}) do
            if Passt(b._text) then gefunden = true end
            for _, teil in pairs(b) do
                if type(teil) == "table" and Passt(teil._text) then
                    gefunden = true
                end
            end
            for _, f in ipairs(b._sanaFaecher or {}) do Geh(f, tiefe + 1) end
        end
    end
    Geh(inhalt, 0)
    return gefunden
end

local function Welt(locale, profil)
    local w = {print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
        name = "Nolaf", klasse = "PRIEST", kraftTyp = 0, kraftToken = "MANA",
        zeiger = {0, 0}, keineVorlagen = KARG, globale = {}}
    if locale then w.globale.GetLocale = function() return locale end end
    if profil then w.globale.SanaProfile = profil end
    local S, u = Stube.Laden(WURZEL, DATEIEN, w)
    return S, u, w
end
local function Anmelden(S, w)
    for _, f in ipairs(w.rahmen or {}) do
        if f._ereignisse and f._skripte and f._skripte.OnEvent then
            for _, e in ipairs({"PLAYER_LOGIN", "PLAYER_ENTERING_WORLD"}) do
                if f._ereignisse[e] then
                    local ok, err = pcall(f._skripte.OnEvent, f, e)
                    if not ok then melde("Anmelden wirft: " .. tostring(err)) end
                end
            end
        end
    end
end

-------------------------------------------------
-- 1. Die Wahl
-------------------------------------------------
do
    local FAELLE = {
        -- Client, gespeichert, erwartet
        {"deDE", nil, "de"}, {"enUS", nil, "en"}, {"enGB", nil, "en"},
        -- Seit 0.141.0 mit eigener Tabelle; Spanien und Lateinamerika
        -- teilen eine. Was keine hat, bleibt englisch.
        {"frFR", nil, "fr"}, {"ruRU", nil, "ru"}, {"esES", nil, "es"},
        {"esMX", nil, "es"}, {"itIT", nil, "en"}, {"koKR", nil, "en"},
        {"deDE", "fr", "fr"}, {"frFR", "ru", "ru"}, {"ruRU", "de", "de"},
        -- Ein Client OHNE GetLocale gilt als deutsch: der Quelltext
        -- ist es.
        {nil, nil, "de"},
        -- DIE GESPEICHERTE WAHL GEWINNT, in beide Richtungen.
        {"deDE", "en", "en"}, {"enUS", "de", "de"},
        {"enUS", "auto", "en"}, {"deDE", "unsinn", "de"},
    }
    for _, fall in ipairs(FAELLE) do
        local profil = fall[2] and {sprache = fall[2]} or nil
        local S, u, w = Welt(fall[1], profil)
        local L = S.kern.sprache
        local name = "1 Client " .. tostring(fall[1]) .. ", gespeichert "
            .. tostring(fall[2])
        wahr(name .. ": kein Sprachmodul", type(L) == "table")
        if type(L) == "table" then
            Anmelden(S, w)
            pruefe(name, L.Jetzt(), fall[3])
        end
    end

    -- FESTGELEGT BEIM ANMELDEN: eine neue Wahl aendert, was nach dem
    -- /reload gilt -- nicht, was jetzt gezeigt wird. Ein halb
    -- gebautes Fenster stuende sonst in zwei Sprachen da.
    local S, u, w = Welt("deDE", nil)
    local L = S.kern.sprache
    Anmelden(S, w)
    pruefe("1 Wahl ohne Eintrag", L.Wahl(), "auto")
    pruefe("1 Setzen nimmt en nicht", L.Setzen("en"), true)
    pruefe("1 die Wahl ist nicht gespeichert", u._G.SanaProfile.sprache, "en")
    pruefe("1 die Sprache wechselt MITTEN im Betrieb", L.Jetzt(), "de")
    pruefe("1 Gewollt nennt nicht die neue", L.Gewollt(), "en")
    pruefe("1 T uebersetzt schon vor dem /reload", L.T("Gruppe"), "Gruppe")
    -- "auto" wird als KEIN Eintrag gespeichert.
    pruefe("1 Setzen nimmt auto nicht", L.Setzen("auto"), true)
    pruefe("1 auto steht als Wert in der Datenbank",
        u._G.SanaProfile.sprache, nil)
    pruefe("1 Unsinn wird angenommen", L.Setzen("klingonisch"), false)
    pruefe("1 Unsinn hat die Wahl veraendert", L.Wahl(), "auto")
    -- DIE WAHL GEHOERT DEM KONTO, nicht dem Profil.
    L.Setzen("en")
    pruefe("1 die Sprache steht im Profil statt im Konto",
        u._G.SanaDB.sprache, nil)
end

-------------------------------------------------
-- 2. Ein deutscher Client: nichts aendert sich
-------------------------------------------------
do
    local S, u, w = Welt("deDE", nil)
    Anmelden(S, w)
    local L, F = S.kern.sprache, S.oberflaeche.fenster
    pruefe("2 T aendert einen deutschen Text", L.T("Gruppe"), "Gruppe")
    F.Umschalten(true)
    pruefe("2 der Seitentitel", F.seiten["rahmen"].titel, "Unitframes")
    F.Oeffnen("profile")
    wahr("2 kein Knopf \"Preset laden\"",
        #Stube.Bausteine(F.seiten["profile"].inhalt, "knopf", "Preset laden") >= 1)
end

-------------------------------------------------
-- 3. bis 6. Ein englischer Client
-------------------------------------------------
local S, u, w = Welt("enUS", nil)
local L = S.kern.sprache
L.merken = true
Anmelden(S, w)
pruefe("3 der englische Client ist nicht englisch", L.Jetzt(), "en")
local F, D, V = S.oberflaeche.fenster, S.oberflaeche.designer, S.kern.vorlage

F.Umschalten(true)
for _, k in ipairs(F.Seiten()) do
    wahr("3 Seite " .. k .. " oeffnet nicht", F.Oeffnen(k))
    for _, l in ipairs(F.Laschenliste(k) or {}) do
        F.LascheWaehlen(k, l.schluessel)
    end
end
F.Oeffnen("designer")
local angelegt = 0
for _, e in ipairs(D.KATALOG) do
    local neu = D.AusKatalog(e.name)
    if neu then
        angelegt = angelegt + 1
        D.Waehlen(neu)
        D.Auffrischen()
        for _, l in pairs(D.aurenLaschen or {}) do
            if type(l) == "table" and l._skripte and l._skripte.OnClick then
                l._skripte.OnClick(l)
                D.Auffrischen()
            end
        end
    end
end
-- Wenig angelegt hiesse: die Schleife hat fast nichts gezeigt, und
-- "nichts bleibt deutsch" waere eine Aussage ueber fast nichts.
wahr("3 nur " .. angelegt .. " Katalogeintraege angelegt -- dann misst"
    .. " dieser Abschnitt den Designer nicht", angelegt >= 20)
-- Jedes Menue aufbauen: seine Eintraege werden erst dabei sichtbar.
local menues = 0
local function Geh(r, tiefe)
    if type(r) ~= "table" or tiefe > 14 then return end
    if type(r.sanaMenue) == "function" and type(r.Aufbau) == "function" then
        menues = menues + 1
        pcall(r.Aufbau, r)
    end
    for _, c in ipairs(r._kinder or {}) do Geh(c, tiefe + 1) end
end
for _, f in ipairs(w.rahmen or {}) do Geh(f, 0) end
if not KARG then
    wahr("3 kein Menue aufgebaut", menues >= 10)
end

-- WAS DEUTSCH BLEIBEN DARF: was kein Text von Sana ist.
local function Daten(text)
    -- Zahlen, Zeichen, Schriftnamen, Texturpfade
    if not text:find("%a%a") then return true end
    if text:find("^GameFont") or text:find("^Interface\\") then return true end
    -- Kennungen der Indikatoren (der Nutzer benennt sie): ein Wort,
    -- auch mit Ziffer am Ende
    if text:find("^%a[%w]*$") and (V.Finden("spieler", text:lower())
        or text:find("%d$") or text == text:lower()
        or text == "portraitKlasse") then
        return true
    end
    -- Der Fenstertitel: Name und Fassung des Addons
    if text:find("^" .. S.NAME .. " ") then return true end
    -- Profilnamen und die Probe der Schriftwahl
    if text:find("^Standard") or text:find("^Nolaf") then return true end
    -- Die Zeilen des Berichtsblocks auf der Seite "Reichweite": ein
    -- Diagnosebericht, die bleiben in der Sprache des Codes.
    if text:find("^  %a+: ") or text:find("^Alpha außerhalb:")
        or text:find("^Anzeige: ") or text:find("^Klasse: ") then
        return true
    end
    return false
end
do
    local liste = {}
    for text in pairs(L.fehlt) do
        if not Daten(text) then liste[#liste + 1] = text end
    end
    table.sort(liste)
    for _, text in ipairs(liste) do
        melde("3 BLEIBT DEUTSCH: " .. (text:gsub("\n", "\\n")))
    end
end

-------------------------------------------------
-- 4. Stichproben
-------------------------------------------------
pruefe("4 der Seitentitel bleibt im Code deutsch (uebersetzt wird beim"
    .. " Zeigen)", F.seiten["rahmen"].titel, "Unitframes")
pruefe("4 Unitframes", L.T("Unitframes"), "Unit Frames")
pruefe("4 Gesundheitsleiste", L.T("Gesundheitsleiste"), "Health Bar")
pruefe("4 Bannbare Debuffs", L.T("Bannbare Debuffs"), "Dispellable Debuffs")
pruefe("4 Offline", L.T("Offline"), "Offline")
pruefe("4 Tot", L.T("Tot"), "Dead")
pruefe("4 Trinkt", L.T("Trinkt"), "Drinking")
do
    F.Oeffnen("profile")
    local inhalt = F.seiten["profile"].inhalt
    wahr("4 kein Knopf \"Load Preset\" auf der Seite",
        #Stube.Bausteine(inhalt, "knopf", "Load Preset") >= 1)
    pruefe("4 der Knopf heisst noch deutsch",
        #Stube.Bausteine(inhalt, "knopf", "Preset laden"), 0)
end
-- DIE UEBERSCHRIFT DER SPRACHWAHL BLEIBT ZWEISPRACHIG, auch im
-- Englischen -- und die Sprachen heissen, wie sie sich selbst nennen.
do
    -- Seit 0.154.0 auf der Seite "Einstellungen".
    F.Oeffnen("optionen")
    local inhalt = F.seiten["optionen"].inhalt
    wahr("4 die Ueberschrift der Sprachwahl ist uebersetzt worden",
        StehtDa(inhalt, "Sprache / Language"))
    pruefe("4 Deutsch wird uebersetzt", L.T("Deutsch"), "Deutsch")
    pruefe("4 English wird uebersetzt", L.T("English"), "English")
end
-- DAS STATUSWORT AUF DEM UNITFRAME: der Code vergleicht es deutsch
-- (StatusWort), gezeigt wird es englisch -- uebersetzt wird in
-- Module/Zustand beim Setzen des Textes, nicht in der Oberflaeche.
do
    local Z = S.module.zustand
    wahr("4 Module/Zustand fehlt", type(Z) == "table")
    local region = {SetFormattedText = function(self, muster, wert)
        self.gezeigt = wert
    end}
    local teil = {art = "text", region = region}
    if type(Z) == "table" and type(Z.roh) == "table"
        and type(Z.roh.Setzen) == "function" then
        Z.roh.Setzen(teil, "Tot")
        pruefe("4 das Statuswort auf dem Unitframe bleibt deutsch",
            region.gezeigt, "Dead")
        Z.roh.Setzen(teil, "Meine Heilerin")
        pruefe("4 ein Name auf dem Unitframe wird veraendert",
            region.gezeigt, "Meine Heilerin")
    else
        melde("4 Z.roh.Setzen ist nicht zu erreichen -- das Statuswort"
            .. " ist ungemessen")
    end
end

-------------------------------------------------
-- 5. Die Muster
-------------------------------------------------
local MUSTER = {
    {"10 Mitglieder", "10 members"},
    {"Empfohlen: 0.64", "Recommended: 0.64"},
    {"Belegung -- 2 Zeilen  |cff66ccff[Standard]|r",
        "Bindings -- 2 rows  |cff66ccff[Standard]|r"},
    {"Was Gruppe übernimmt", "What Group inherits"},
    {"Breite |cff808080(Vorgabe)|r", "Width |cff808080(default)|r"},
    {"Spieler  140 x 46", "Player  140 x 46"},
    {"   |cffffd100(geerbt von Spieler)|r", "   |cffffd100(inherited from Player)|r"},
    {"Geht nicht: gibt es schon", "Not possible: already exists"},
    {"Geht nicht: länger als 40 Zeichen", "Not possible: longer than 40 characters"},
    {"Angelegt: Mein Profil", "Created: Mein Profil"},
    {"Kopiert nach: Zwei", "Copied to: Zwei"},
    {"Gelöscht: Zwei", "Deleted: Zwei"},
    {"Kein Preset: kein Preset mitgeliefert", "No preset: no preset shipped"},
    {"Preset geladen als Profil \"Preset\"."
        .. " Das bisherige Profil bleibt erhalten.",
        "Preset loaded as profile \"Preset\"."
        .. " Your previous profile is kept."},
    {"Profil \"Zwei\": sofort", "Profile \"Zwei\": immediately"},
    {"Profil \"Zwei\": nach dem Kampf", "Profile \"Zwei\": after combat"},
    {"Eingefügt als Profil \"Zwei\" -- oben wählen.",
        "Imported as profile \"Zwei\" -- choose it above."},
    {"Das mitgelieferte Anfangsprofil (Stand 2026-11-11). Wird als neues"
        .. " Profil angelegt.",
        "The shipped starter profile (as of 2026-11-11). It is created as a"
        .. " new profile."},
    {"Außerhalb steht ein Unitframe auf 0.45 statt 1,00.",
        "Out of range a unit frame is at 0.45 instead of 1.00."},
    -- Eine Farbe um einen bekannten Text, etwa die gruene Meldung.
    {"|cff66ff66Die Sprache wechselt nach /reload.|r",
        "|cff66ff66The language changes after /reload.|r"},
    {"|cff66ff66Gelöscht: Zwei|r", "|cff66ff66Deleted: Zwei|r"},
}
for _, m in ipairs(MUSTER) do
    pruefe("5 " .. m[1], L.T(m[1]), m[2])
end

-------------------------------------------------
-- 6. Was kein Text von Sana ist
-------------------------------------------------
pruefe("6 ein Profilname wird veraendert", L.T("Meine Heilerin"), "Meine Heilerin")
pruefe("6 eine Zahl wird veraendert", L.T(42), 42)
pruefe("6 nil wird veraendert", L.T(nil), nil)
pruefe("6 der leere Text wird veraendert", L.T(""), "")
-- EIN GEHEIMER TEXT ist kein Schluessel: als Index wuerfe er im Spiel.
do
    local GEHEIM = "geheimer Name"
    w.geheimtabellen = w.geheimtabellen or {}
    local ok, ergebnis = pcall(L.T, GEHEIM)
    wahr("6 ein unbekannter Text wirft", ok)
    pruefe("6 ein unbekannter Text wird veraendert", ergebnis, GEHEIM)
end
-- EIN MUSTER, DAS STOLPERT, laesst den Text stehen und wirft nicht.
do
    L.Muster("en", {{"^Stolper (.*)$", function() error("kaputt") end}})
    local ok, ergebnis = pcall(L.T, "Stolper hier")
    wahr("6 ein stolperndes Muster wirft", ok)
    pruefe("6 ein stolperndes Muster veraendert den Text", ergebnis, "Stolper hier")
end
-- ZWEIMAL UEBERSETZT ist einmal uebersetzt (der Knopf und seine eigene
-- Schrift bekommen denselben Text nacheinander).
pruefe("6 zweimal uebersetzt", L.T(L.T("Gruppe")), "Group")

-------------------------------------------------
-- 7. Die Auswahl auf der Seite "Profile"
-------------------------------------------------
do
    local S7, u7, w7 = Welt("deDE", nil)
    Anmelden(S7, w7)
    local F7, L7 = S7.oberflaeche.fenster, S7.kern.sprache
    F7.Umschalten(true)
    -- SEIT 0.154.0 AUF DER SEITE "EINSTELLUNGEN", ganz oben. Gemeldet:
    -- "die Sprachauswahl gehört ja eher in die Einstellungen als zu
    -- Profile".
    F7.Oeffnen("profile")
    pruefe("7 die Sprachwahl steht noch auf der Seite Profile",
        #Stube.Bausteine(F7.seiten["profile"].inhalt, "liste", "Sprache"), 0)
    F7.Oeffnen("optionen")
    local inhalt = F7.seiten["optionen"].inhalt
    local t = Stube.Bausteine(inhalt, "liste", "Sprache")
    pruefe("7 genau eine Sprachwahl auf der Seite Einstellungen", #t, 1)
    wahr("7 keine Auswahl \"Sprache\" auf der Seite", t[1] ~= nil)
    -- DIE UEBERSCHRIFT STEHT IN BEIDEN SPRACHEN DA: wer das Fenster in
    -- der falschen Sprache vor sich hat, muss sie finden.
    wahr("7 keine Ueberschrift \"Sprache / Language\"",
        StehtDa(inhalt, "Sprache / Language"))
    local liste = t[1] and t[1].liste
    if liste and type(liste.Klicken) == "function"
        and (liste._erzeuger or liste.sanaMenue) then
        -- Drei Eintraege: automatisch, und jede Sprache unter ihrem
        -- eigenen Namen.
        local werte = {}
        for _, e in ipairs(liste:Aufbau()) do
            if e.art == "eintrag" then werte[e.wert] = e.text end
        end
        pruefe("7 Eintrag auto", werte["auto"], "Automatisch (Client)")
        pruefe("7 Eintrag de", werte["de"], "Deutsch")
        pruefe("7 Eintrag en", werte["en"], "English")
        -- Jede Sprache, wie sie SICH nennt (0.141.0).
        pruefe("7 Eintrag fr", werte["fr"], "Français")
        pruefe("7 Eintrag es", werte["es"], "Español")
        pruefe("7 Eintrag ru", werte["ru"], "Русский")
        pruefe("7 der Klick wird nicht angenommen", liste:Klicken("en"), true)
        pruefe("7 der Klick hat nicht gespeichert",
            u7._G.SanaProfile.sprache, "en")
        -- SOFORT, seit 0.140.0 (bis dahin: nach /reload).
        pruefe("7 die Sprache wechselt nicht sofort", L7.Jetzt(), "en")
        wahr("7 die Seite verlangt für die Sprache noch einen /reload",
            not StehtDa(inhalt, "Sprache", "/reload")
            and not StehtDa(inhalt, "language", "/reload"))
        -- Der Knopf steht auf der Seite "Profile" -- die Sprachwahl
        -- wechselt ALLE gebauten Seiten, nicht nur die eigene.
        local profilseite = F7.seiten["profile"].inhalt
        wahr("7 der Knopf heisst noch deutsch",
            #Stube.Bausteine(profilseite, "knopf", "Load Preset") >= 1
            and #Stube.Bausteine(profilseite, "knopf", "Preset laden") == 0)
        -- Zurueck auf automatisch: kein Eintrag mehr, und wieder deutsch.
        liste:Klicken("auto")
        pruefe("7 auto bleibt als Wert stehen", u7._G.SanaProfile.sprache, nil)
        pruefe("7 auto auf deutschem Client ist nicht deutsch", L7.Jetzt(), "de")
        wahr("7 der Knopf heisst nicht wieder deutsch",
            #Stube.Bausteine(profilseite, "knopf", "Preset laden") >= 1)
    end
end

----------------------------------------------------------------------
-- 8  DIE SCHREIBWEISE, WIE SIE EIN ENGLISCHER CLIENT HAT (0.89.0)
--
--    0.83.1 schrieb die festen Begriffe zusammen oder mit Bindestrich
--    ("Unitframes", "Click-casting", "Edit-mode"). Das war gegen ein
--    Bild entschieden, auf dem "Unit frames" in der Leiste stand -- und
--    was dort stoerte, war das kleine zweite Wort. Verlangt ist jetzt:
--    "die Begriffe fuer englische Muttersprachler anpassen". Also wie
--    Blizzards enUS-Client schreibt:
--
--      * die Begriffe GETRENNT (Unit Frames, Click Casting, Edit Mode,
--        Ready Check, Health Bar, Cast Bar, Heal Absorb);
--      * kurze Beschriftungen in TITLE CASE, Saetze normal;
--      * amerikanische Schreibung (color, center, gray, catalog).
----------------------------------------------------------------------
do
    local ALT = {
        "unitframe", "healthbar", "castbar", "click-casting", "click-profile",
        "click-binding", "edit-mode", "ready-check", "heal-absorb",
        -- britisch
        "colour", "centre", "grey", "channelling", "catalogue",
    }
    local wurzel = os.getenv("SANA") or ".."
    local d = assert(io.open(wurzel .. "/Sprache/Englisch.lua", "r"))
    local gesehen, kurz = 0, 0
    for zeile in d:lines() do
        -- Nur die ENGLISCHE Seite: hinter "] = ", oder eine Ersatzzeile
        -- der Muster (die deutschen Musterzeilen beginnen mit {"^).
        local en = zeile:match('%] = (".*)$')
        local eintrag = en ~= nil
        if not en and zeile:match("^%s+[\"%.r]") then en = zeile end
        if en then
            gesehen = gesehen + 1
            local klein = en:lower()
            for _, g in ipairs(ALT) do
                if klein:find(g, 1, true) then
                    melde("8 alte Schreibweise (" .. g .. "): " .. en:sub(1, 70))
                end
            end
            -- Die Farbmarken duerfen dabei nicht gross geworden sein:
            -- "|C..." und "|R" kennt der Client nicht.
            wahr("8 eine Farbmarke ist gross geschrieben: " .. en:sub(1, 60),
                not en:find("|C%x%x%x%x%x%x%x%x") and not en:find("|R"))
            -- TITLE CASE fuer kurze Beschriftungen: zwei bis vier
            -- Woerter, gross begonnen, kein Satz. Dann ist auch das
            -- LETZTE Wort gross -- genau das fehlte bei "Unit frames".
            if eintrag then
                local text = en:match('^"(.*)",$') or ""
                local kern = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
                local woerter = {}
                for w in kern:gmatch("%a[%a']*") do woerter[#woerter + 1] = w end
                -- Ein Text mit Zeichen jenseits von ASCII zerfällt an
                -- ihnen in "Wörter" (Français -> Fran, ais): der Name
                -- einer Sprache ist keine englische Beschriftung.
                if #woerter >= 2 and #woerter <= 4 and kern:match("^%u")
                    and not kern:find("[\128-\255]")
                    and not kern:find("[%.!?:]") and not kern:find("%-%-")
                    and not kern:find(" /", 1, true) and not kern:find("\\", 1, true) then
                    kurz = kurz + 1
                    local letztes = woerter[#woerter]
                    wahr("8 kein Title Case: " .. text, letztes:match("^%u") ~= nil)
                end
            end
        end
    end
    d:close()
    wahr("8 die Pruefung hat nichts gelesen", gesehen > 400)
    wahr("8 keine kurzen Beschriftungen gefunden", kurz > 100)
    -- Die drei aus der Leiste, wie sie jetzt heissen.
    local S8, _, w8 = Welt("enUS", nil)
    Anmelden(S8, w8)
    local L8 = S8.kern.sprache
    pruefe("8 Unitframes", L8.T("Unitframes"), "Unit Frames")
    pruefe("8 Klickzauber", L8.T("Klickzauber"), "Click Casting")
    pruefe("8 Bearbeitungsmodus", L8.T("Bearbeitungsmodus"), "Edit Mode")
    pruefe("8 Gesundheitsleiste", L8.T("Gesundheitsleiste"), "Health Bar")
    pruefe("8 Farbe amerikanisch", L8.T("Farbe des Akzentrands"), "Accent Border Color")
    -- Ein Satz bleibt ein Satz.
    wahr("8 ein Satz steht in Title Case",
        L8.T("Die Sprache wechselt nach /reload."):find("The language changes", 1, true) ~= nil)
end

----------------------------------------------------------------------
-- 9  WECHSELN OHNE /reload (0.140.0)
--
--    Verlangt: "bekommt den Sprachwechsel auch ohne reload hin".
--
--    JEDE Schrift und JEDER Knopf der Welt wird mitgeschrieben (die
--    Attrappenfabrik ist umwickelt), nicht nur, was sich beim Fenster
--    angemeldet hat -- gesucht ist ja gerade, was sich NICHT meldet.
--
--    a) deutsch -> englisch: kein gezeigter Text, für den es eine
--       Uebersetzung gibt, steht noch deutsch da.
--    b) englisch -> deutsch: jede Schrift zeigt wieder, was sie vor
--       dem Wechsel zeigte.
--    c) Derselbe Wert noch einmal: kein Hoerer laeuft.
----------------------------------------------------------------------
do
    local alle = {}
    local echt = Stube.Attrappe
    Stube.Attrappe = function(art, name)
        local o = echt(art, name)
        alle[#alle + 1] = o
        return o
    end
    local S9, u9, w9 = Welt("deDE", nil)
    Anmelden(S9, w9)
    local L9, F9, D9 = S9.kern.sprache, S9.oberflaeche.fenster,
        S9.oberflaeche.designer
    wahr("9 kein L.Wechseln", type(L9.Wechseln) == "function")
    F9.Umschalten(true)
    for _, k in ipairs(F9.Seiten()) do
        F9.Oeffnen(k)
        for _, l in ipairs(F9.Laschenliste(k) or {}) do
            F9.LascheWaehlen(k, l.schluessel)
        end
    end
    F9.Oeffnen("designer")
    F9.Oeffnen("profile")
    Stube.Attrappe = echt

    local function Texte()
        local t = {}
        for _, o in ipairs(alle) do
            if type(o._text) == "string" and o._text ~= "" then t[o] = o._text end
        end
        return t
    end
    local vor = Texte()
    local zahl = 0
    for _ in pairs(vor) do zahl = zahl + 1 end
    wahr("9 nur " .. zahl .. " Texte mitgeschrieben -- der Abschnitt misst nichts",
        zahl >= 300)

    -- a)
    local gerufen = 0
    L9.BeiWechsel(function() gerufen = gerufen + 1 end)
    local ok, anders = L9.Wechseln("en")
    pruefe("9a Wechseln nimmt nicht an", ok, true)
    pruefe("9a Wechseln meldet keinen Wechsel", anders, true)
    pruefe("9a die Sprache", L9.Jetzt(), "en")
    pruefe("9a der Hoerer lief nicht genau einmal", gerufen, 1)
    local rest = {}
    for o, text in pairs(Texte()) do
        -- Steht der Text als deutscher Schluessel in der Tabelle, und
        -- heisst er englisch anders, dann ist er nicht uebersetzt.
        if L9.T(text) ~= text and not rest[text] then
            rest[text] = true
            rest[#rest + 1] = text
        end
    end
    table.sort(rest)
    for _, text in ipairs(rest) do
        melde("9a NACH DEM WECHSEL NOCH DEUTSCH: " .. (text:gsub("\n", "\\n")))
    end

    -- c)
    ok, anders = L9.Wechseln("en")
    pruefe("9c derselbe Wert: kein Wechsel", anders, false)
    pruefe("9c derselbe Wert: der Hoerer lief", gerufen, 1)
    pruefe("9c Unsinn wird angenommen", (L9.Wechseln("klingonisch")), false)

    -- b)
    -- Zurueck auf "auto" -- so stand die Wahl vorher, und die Liste
    -- zeigt die Wahl.
    L9.Wechseln("auto")
    pruefe("9b zurueck", L9.Jetzt(), "de")
    local nach = Texte()
    local falsch = {}
    for o, text in pairs(vor) do
        if nach[o] ~= text and not falsch[text] then
            falsch[text] = true
            falsch[#falsch + 1] = text .. "  ->  " .. tostring(nach[o])
        end
    end
    table.sort(falsch)
    for _, text in ipairs(falsch) do
        melde("9b NACH DEM ZURUECKWECHSELN ANDERS: " .. (text:gsub("\n", "\\n")))
    end
end

----------------------------------------------------------------------
-- 10  FRANZOESISCH, SPANISCH, RUSSISCH (0.141.0)
--
--    a) Auf dem Client jeder Sprache jede Seite, jede Lasche und der
--       Designer geoeffnet: kein Text von Sana fehlt in ihrer Tabelle.
--    b) Stichproben: die festen Begriffe heissen, wie Blizzards Client
--       sie nennt.
--    c) Was in einer Sprache FEHLT, erscheint englisch, nicht deutsch.
--    d) Die Tabellen sind vollstaendig: so viele Eintraege wie die
--       englische.
----------------------------------------------------------------------
do
    local FAELLE = {
        {"frFR", "fr", {["Ziel"] = "Cible", ["Schließen"] = "Fermer"}},
        {"esES", "es", {["Ziel"] = "Objetivo", ["Schließen"] = "Cerrar"}},
        {"ruRU", "ru", {["Ziel"] = "Цель", ["Schließen"] = "Закрыть"}},
    }
    for _, fall in ipairs(FAELLE) do
        local S10, u10, w10 = Welt(fall[1], nil)
        local L10 = S10.kern.sprache
        L10.merken = true
        Anmelden(S10, w10)
        local wo = "10 " .. fall[2] .. ": "
        pruefe(wo .. "die Sprache", L10.Jetzt(), fall[2])
        local F10, D10 = S10.oberflaeche.fenster, S10.oberflaeche.designer
        F10.Umschalten(true)
        for _, k in ipairs(F10.Seiten()) do
            F10.Oeffnen(k)
            for _, l in ipairs(F10.Laschenliste(k) or {}) do
                F10.LascheWaehlen(k, l.schluessel)
            end
        end
        F10.Oeffnen("designer")
        for _, e in ipairs(D10.KATALOG) do
            local neu = D10.AusKatalog(e.name)
            if neu then
                D10.Waehlen(neu)
                D10.Auffrischen()
            end
        end
        local function Geh(r, tiefe)
            if type(r) ~= "table" or tiefe > 14 then return end
            if type(r.sanaMenue) == "function" and type(r.Aufbau) == "function" then
                pcall(r.Aufbau, r)
            end
            for _, c in ipairs(r._kinder or {}) do Geh(c, tiefe + 1) end
        end
        for _, f in ipairs(w10.rahmen or {}) do Geh(f, 0) end
        -- a)
        local liste = {}
        for text in pairs(L10.fehlt) do
            if not Daten(text) then liste[#liste + 1] = text end
        end
        table.sort(liste)
        for i, text in ipairs(liste) do
            if i <= 40 then
                melde(wo .. "FEHLT IN DER TABELLE: " .. (text:gsub("\n", "\\n")))
            end
        end
        if #liste > 40 then melde(wo .. "... und " .. (#liste - 40) .. " weitere") end
        -- b)
        for de, soll in pairs(fall[3]) do
            pruefe(wo .. de, L10.T(de), soll)
        end
        -- Jede Sprache nennt sich selbst, in jeder Sprache gleich.
        pruefe(wo .. "Deutsch wird uebersetzt", L10.T("Deutsch"), "Deutsch")
        -- c) Ein Text, den nur die englische Tabelle kennt.
        L10.Lade("en", {["Nur englisch bekannt"] = "Known in English only"})
        pruefe(wo .. "was fehlt, erscheint nicht englisch",
            L10.T("Nur englisch bekannt"), "Known in English only")
        pruefe(wo .. "was ueberall fehlt, bleibt nicht, wie es ist",
            L10.T("Gibt es nirgends 4711"), "Gibt es nirgends 4711")
    end
    -- d) Gleich viele Eintraege: gezaehlt in den erzeugten Dateien.
    local function Zahl(datei)
        local f = assert(io.open(WURZEL .. "/Sprache/" .. datei, "rb"))
        local s = f:read("*a"); f:close()
        local kopf = s:match("L%.Lade%(.-\n(.-)\n}%)") or ""
        local n = 0
        for _ in kopf:gmatch("\n?    %[\"") do n = n + 1 end
        return n
    end
    local en = Zahl("Englisch.lua")
    wahr("10d die englische Tabelle ist nicht zu zaehlen", en > 800)
    for _, datei in ipairs({"Franzoesisch.lua", "Spanisch.lua", "Russisch.lua"}) do
        pruefe("10d Eintraege in " .. datei, Zahl(datei), en)
    end
end

print("---- sprache_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
