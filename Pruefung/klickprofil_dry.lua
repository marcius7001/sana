--[==[
Trockenlauf 0.38.0: Klickprofile (Kern/Klickprofil.lua).

DIE SCHAERFSTE BEHAUPTUNG steht in Abschnitt 4: ein Wechsel ändert
die ATTRIBUTE AM KNOPF, und zwar sofort. Gemessen wird nicht, dass
eine andere Tabelle in SanaDB hängt -- das wäre Buchfuehrung --,
sondern was der Spieler nach dem Wechsel klickt. Ohne diese
Behauptung könnte das ganze Modul sauber umhaengen und der Knopf
träge weiter die alte Belegung.

DIE ZWEITSCHAERFSTE steht in Abschnitt 1: die Tabelle des aktiven
Profils ist DIESELBE wie die in SanaDB, nicht eine gleiche. Daran
hängt, dass jedes Sp.Setzen im Profil landet. Gemessen wird an der
IDENTITAET und an der Wirkung: eine Zeile, die über den gewöhnlichen
Weg dazukommt, muss im Profil stehen. Und davor steht der
Instrumentbeleg -- bei einem ANDEREN Profil müssen die Tabellen
VERSCHIEDEN sein, sonst prüft die Identitaetsfrage nichts.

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

-- WIE VIELE ZEILEN EIN ABSCHNITT TRAEGT, OHNE ZU WERFEN. Ein
-- #t["liste"] auf einer Tabelle, die eine Mutation leer gelassen hat,
-- bricht den Lauf ab -- und damit verschwinden alle Behauptungen, die
-- danach noch kämen. Die Gegenprobe M01 hat genau das gezeigt.
local function Zeilen(t)
    if type(t) ~= "table" then return -1 end
    local l = t["liste"]
    if type(l) ~= "table" then return -1 end
    return #l
end

local DATEIEN = Stube.AusToc(WURZEL, TOC)

local function NeueWelt(zusatz)
    local w = {
        print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
        name = "Nolaf", reich = "Thrall", klasse = "PRIEST", kraftTyp = 0,
        kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
        verbunden = true, rolle = "HEALER",
        zauberBekannt = {}, zauberImBuch = {},
        zauber = {[61295] = "Flutwelle", [2061] = "Blitzheilung"},
    }
    for k, v in pairs(zusatz or {}) do w[k] = v end
    local SN, uN = Stube.Laden(WURZEL, DATEIEN, w)
    return SN, w, uN
end

-- Der Ablauf des Spiels: Einstellungsprofil, Klickprofil, Speicher.
-- Genau so steht es in Sana.lua (PLAYER_LOGIN); ein Lauf in anderer
-- Reihenfolge prüft eine Reihenfolge, die es nicht gibt.
local function Anmelden(S)
    S.kern.profil.Laden()
    S.kern.klickprofil.Laden()
    S.kern.speicher.Laden()
end

local S, welt, u = NeueWelt()
local Kl = S.kern.klickprofil

wahr("0 Kern/Klickprofil.lua nicht geladen", type(Kl) == "table")
if type(Kl) ~= "table" then
    print("---- klickprofil_dry: " .. fehler .. " Fehler")
    os.exit(1)
end

local RAHMEN = S.kern.speicher.RAHMEN

-------------------------------------------------
-- 0. Die frische Datenbank
-------------------------------------------------
do
    pruefe("0 der Standardname", Kl.STANDARD, "Standard")
    Anmelden(S)
    pruefe("0 frisch ist nicht Standard aktiv", Kl.Aktiv(), "Standard")
    wahr("0 SanaProfile.klick fehlt", type(u._G.SanaProfile.klick) == "table")
    -- NEBEN den Einstellungsprofilen und NICHT in ihnen: ein
    -- Klickprofil, das unter profile[] stuende, wäre ein
    -- Einstellungsprofil mit falschem Namen.
    wahr("0 klick liegt unter profile",
        u._G.SanaProfile.profile["klick"] == nil)
    pruefe("0 der eigene Charakter ist nicht eingetragen",
        u._G.SanaProfile.klick.charaktere["Nolaf - Thrall"], "Standard")
end

-------------------------------------------------
-- 1. DIE TEILUNG -- eine Tabelle, zwei Sichten
-------------------------------------------------
do
    local S1, w1, u1 = NeueWelt()
    Anmelden(S1)
    local K1, Sp1, Z1 = S1.kern.klickprofil, S1.kern.speicher, S1.klick
    local std = u1._G.SanaProfile.klick.profile["Standard"]
    wahr("1 Standard steht nicht im Speicher", type(std) == "table")

    -- ALLE SECHS RAHMEN, nicht nur der erste: ein Modul, das nur
    -- "gruppe" einhaengt, fällt erst auf, wenn jemand den
    -- Zielrahmen belegt.
    local geteilt = 0
    for _, r in ipairs(RAHMEN) do
        if std[r] == u1._G.SanaDB["rahmen"][r]["klick"] then
            geteilt = geteilt + 1
        end
    end
    pruefe("1 nicht jeder Rahmen ist geteilt", geteilt, #RAHMEN)

    -- DER INSTRUMENTBELEG. Waeren alle Tabellen ohnehin dieselbe,
    -- könnte die Frage oben nie Nein sagen. Ein ZWEITES Profil muss
    -- also verschiedene Tabellen haben.
    wahr("1 Neu(Zweit)", (K1.Neu("Zweit")))
    local zweit = u1._G.SanaProfile.klick.profile["Zweit"]
    wahr("1 Zweit steht nicht im Speicher", type(zweit) == "table")
    local gleich = 0
    for _, r in ipairs(RAHMEN) do
        if zweit[r] == u1._G.SanaDB["rahmen"][r]["klick"] then
            gleich = gleich + 1
        end
    end
    pruefe("1 das zweite Profil hängt auch in SanaDB", gleich, 0)

    -- UND DIE WIRKUNG: eine Zeile auf dem GEWOEHNLICHEN Weg landet im
    -- Profil. Das ist die Frage, um die es geht -- nicht die
    -- Identität an sich.
    local vorher = #Z1.Liste("gruppe")
    wahr("1 Hinzufügen", (Z1.Hinzufuegen("gruppe",
        {taste = 3, vorsatz = "", art = "fokus"})))
    pruefe("1 die Zeile steht nicht im Klickprofil",
        Zeilen(std["gruppe"]), vorher + 1)
    pruefe("1 die Zeile steht im zweiten Profil",
        Zeilen(zweit["gruppe"]), 2)
end

-------------------------------------------------
-- 2. DIE WANDERUNG -- was dasteht, IST Standard
--
-- Eine Datenbank aus 0.37.0 kennt keine Klickprofile. Ihre Belegung
-- muss nach dem Umbau unverändert gelten -- und zwar durch
-- UEBERNAHME der Tabellen, nicht durch Kopie: eine Kopie liesse die
-- Oberfläche in das eine und das Profil in das andere schreiben.
-------------------------------------------------
do
    local S2, w2, u2 = NeueWelt()
    -- Eine Datenbank von vorher, von Hand gestellt: drei Zeilen und
    -- der Merker, damit die Vorgabezeilen nicht dazukommen.
    u2._G.SanaDB = {rahmen = {gruppe = {klick = {gefuellt = true, liste = {
        {taste = 1, vorsatz = "", art = "ziel"},
        {taste = 2, vorsatz = "", art = "menue"},
        {taste = 1, vorsatz = "shift-", art = "zauber", zauber = 61295},
    }}}}}
    local alt = u2._G.SanaDB["rahmen"]["gruppe"]["klick"]
    Anmelden(S2)
    local K2 = S2.kern.klickprofil
    local std = u2._G.SanaProfile.klick.profile["Standard"]
    pruefe("2 nach der Wanderung nicht Standard aktiv", K2.Aktiv(), "Standard")
    pruefe("2 die alte Belegung ist nicht übernommen", std["gruppe"], alt)
    pruefe("2 die Zeilen sind nicht mehr drei", Zeilen(alt), 3)
    -- UND SIE IST NOCH DIE IN SanaDB: die Wanderung darf nicht
    -- umhaengen, sondern nur benennen.
    pruefe("2 SanaDB zeigt nach der Wanderung woanders hin",
        u2._G.SanaDB["rahmen"]["gruppe"]["klick"], alt)
    -- Die anderen fünf Rahmen hatten gar keinen Abschnitt: die
    -- bekommen ihre Vorgabezeilen auf dem gewöhnlichen Weg (Sp.Laden
    -- läuft NACH Kl.Laden).
    pruefe("2 ein frischer Rahmen hat keine Vorgabezeilen",
        Zeilen(std["ziel"]), 2)
end

-------------------------------------------------
-- 3. Neu und Kopie
--
-- OHNE VORLAGE IST NICHT LEER: eine Belegung ohne Zeilen hiesse, dass
-- ein Klick auf den Rahmen nicht einmal den Charakter wählt.
--
-- MIT VORLAGE: keine geteilte Tabelle. Derselbe Fund wie bei P.Neu --
-- gemessen an der Identität UND an der Wirkung einer Änderung.
-------------------------------------------------
do
    local S3, w3, u3 = NeueWelt()
    Anmelden(S3)
    local K3 = S3.kern.klickprofil
    local db3 = u3._G.SanaProfile.klick

    wahr("3 Neu(Frisch)", (K3.Neu("Frisch")))
    local frisch = db3.profile["Frisch"]
    pruefe("3 ein neues Profil hat keine Vorgabezeilen",
        Zeilen(frisch["gruppe"]), 2)
    pruefe("3 der Merker fehlt", frisch["gruppe"]["gefuellt"], true)
    local fehlende = 0
    for _, r in ipairs(RAHMEN) do
        if type(frisch[r]) ~= "table" then fehlende = fehlende + 1 end
    end
    pruefe("3 nicht jeder Rahmen hat einen Abschnitt", fehlende, 0)

    -- Eine Marke in den Standard, um die Kopie wiederzufinden.
    S3.klick.Liste("gruppe")[1]["taste"] = 4
    wahr("3 Neu(Kopie, Standard)", (K3.Neu("Kopie", "Standard")))
    local kopie = db3.profile["Kopie"]
    -- OHNE ZU WERFEN, aus demselben Grund wie bei Zeilen(): eine
    -- Mutation darf eine FEHLER-Zeile kosten und nicht den Lauf.
    local function Taste(p, r, i)
        local k = (type(p) == "table") and p[r] or nil
        local l = (type(k) == "table") and k["liste"] or nil
        local z = (type(l) == "table") and l[i] or nil
        return (type(z) == "table") and z["taste"] or nil
    end
    pruefe("3 die Kopie trägt die Marke nicht", Taste(kopie, "gruppe", 1), 4)
    -- IDENTITAET: keine der drei Ebenen darf geteilt sein.
    wahr("3 Kopie und Vorlage teilen den Rahmenabschnitt",
        kopie["gruppe"] ~= u3._G.SanaDB["rahmen"]["gruppe"]["klick"])
    local kl = (type(kopie["gruppe"]) == "table") and kopie["gruppe"]["liste"]
        or nil
    wahr("3 Kopie und Vorlage teilen die Liste",
        kl ~= S3.klick.Liste("gruppe"))
    wahr("3 Kopie und Vorlage teilen die ZEILE",
        (type(kl) == "table" and kl[1] or nil) ~= S3.klick.Liste("gruppe")[1])
    -- WIRKUNG: eine Änderung am Original lässt die Kopie in Ruhe.
    S3.klick.Liste("gruppe")[1]["taste"] = 5
    pruefe("3 die Änderung am Original wirkt in die Kopie",
        Taste(kopie, "gruppe", 1), 4)

    -- Namen: Standard zuerst, der Rest alphabetisch, keiner doppelt.
    local namen = K3.Namen()
    pruefe("3 Standard steht nicht zuerst", namen[1], "Standard")
    pruefe("3 der Rest ist nicht alphabetisch",
        table.concat(namen, ","), "Standard,Frisch,Kopie")
    pruefe("3 ein Name ohne Vorlage geht durch", (K3.Neu("Kopie")), false)
    pruefe("3 ein leerer Name geht durch", (K3.Neu("   ")), false)
    pruefe("3 eine unbekannte Vorlage geht durch",
        (K3.Neu("Noch", "GibtsNicht")), false)
end

-------------------------------------------------
-- 4. DER WECHSEL WIRKT AM KNOPF -- SOFORT
--
-- Hier steht, warum das Modul überhaupt existiert. Gemessen am
-- Attribut und nicht an der Tabelle: ein Wechsel, der nur umhaengt,
-- wäre ein Wechsel, den der Spieler erst nach /reload merkt -- und
-- genau das sollte er nicht mehr müssen.
-------------------------------------------------
do
    local S4, w4, u4 = NeueWelt()
    Anmelden(S4)
    local K4, Z4, G4 = S4.kern.klickprofil, S4.klick, S4.rahmen.gruppe
    G4.Aufbauen()
    local knopf = G4.knoepfe[1]
    wahr("4 kein Knopf gebaut", type(knopf) == "table")
    if type(knopf) == "table" then
        -- INSTRUMENTBELEG: die Vorgabe steht am Knopf, sonst könnte
        -- die Frage danach nichts unterscheiden.
        pruefe("4 Linksklick wählt nicht", knopf:GetAttribute("type1"),
            "target")

        wahr("4 Neu(Fokus)", (K4.Neu("Fokus")))
        local fokus = u4._G.SanaProfile.klick.profile["Fokus"]
        fokus["gruppe"]["liste"] = {{taste = 1, vorsatz = "", art = "fokus"}}

        local ok, grund = K4.Wechseln("Fokus")
        pruefe("4 Wechseln gibt nicht wahr", ok, true)
        pruefe("4 der Wechsel verweist auf /reload", grund, "sofort")
        pruefe("4 nicht Fokus aktiv", K4.Aktiv(), "Fokus")
        pruefe("4 der Knopf trägt die neue Belegung nicht",
            knopf:GetAttribute("type1"), "focus")
        -- UND DIE ALTE IST WEG, nicht bloss überschrieben: Setzen
        -- löscht die Schlüssel des letzten Durchgangs.
        pruefe("4 der Rechtsklick der alten Belegung steht noch",
            knopf:GetAttribute("type2"), nil)

        -- Zurück, und der alte Stand muss unverändert dastehen.
        wahr("4 zurück", (K4.Wechseln("Standard")))
        pruefe("4 zurück: der Knopf wählt nicht",
            knopf:GetAttribute("type1"), "target")
        pruefe("4 zurück: das Menü fehlt",
            knopf:GetAttribute("type2"), "togglemenu")

        -- Und die Liste der Seite zeigt jetzt die des Profils.
        pruefe("4 Z.Liste zeigt nicht auf das aktive Profil",
            #Z4.Liste("gruppe"), 2)
    end
end

-------------------------------------------------
-- 5. Im Kampf aufgeschoben
--
-- SetAttribute ist im Kampf verboten. Der Wechsel darf darum nicht
-- scheitern, sondern muss vorgemerkt werden -- dasselbe Verhalten wie
-- bei jeder anderen Einstellung in Sana.
-------------------------------------------------
do
    local S5, w5, u5 = NeueWelt()
    Anmelden(S5)
    local K5, G5 = S5.kern.klickprofil, S5.rahmen.gruppe
    G5.Aufbauen()
    local knopf = G5.knoepfe[1]
    wahr("5 Neu(Kampf)", (K5.Neu("Kampf")))
    u5._G.SanaProfile.klick.profile["Kampf"]["gruppe"]["liste"] =
        {{taste = 1, vorsatz = "", art = "helfen"}}

    w5.kampf = true
    local vorher = knopf:GetAttribute("type1")
    pruefe("5 Wechseln scheitert im Kampf", (K5.Wechseln("Kampf")), true)
    pruefe("5 im Kampf schon gesetzt", knopf:GetAttribute("type1"), vorher)
    -- Die Oberfläche zeigt schon das neue Profil: der Nutzer hat es
    -- gewählt, und ein Wähler, der zurueckspringt, wäre schlimmer.
    pruefe("5 das Profil hat nicht gewechselt", K5.Aktiv(), "Kampf")

    w5.kampf = false
    local nachgeholt = false
    for _, f in ipairs(w5.rahmen) do
        if f._ereignisse and f._ereignisse["PLAYER_REGEN_ENABLED"]
            and f._skripte and f._skripte["OnEvent"]
        then
            f._skripte["OnEvent"](f, "PLAYER_REGEN_ENABLED")
            nachgeholt = true
        end
    end
    wahr("5 niemand hoert auf PLAYER_REGEN_ENABLED", nachgeholt)
    pruefe("5 nach dem Kampf nicht gesetzt",
        knopf:GetAttribute("type1"), "assist")
end

-------------------------------------------------
-- 6. Je Charakter, und das über das Anmelden hinweg
-------------------------------------------------
do
    local S6, w6, u6 = NeueWelt()
    Anmelden(S6)
    local K6 = S6.kern.klickprofil
    wahr("6 Neu(Heiler)", (K6.Neu("Heiler")))
    u6._G.SanaProfile.klick.profile["Heiler"]["gruppe"]["liste"] =
        {{taste = 1, vorsatz = "", art = "fokus"}}
    wahr("6 Wechseln(Heiler)", (K6.Wechseln("Heiler")))

    -- Derselbe Charakter meldet sich neu an: er bekommt sein Profil.
    K6.Laden()
    pruefe("6 nach dem Anmelden nicht Heiler", K6.Aktiv(), "Heiler")
    pruefe("6 die Belegung ist nicht die von Heiler",
        #S6.klick.Liste("gruppe"), 1)

    -- EIN ANDERER CHARAKTER am selben Account: der hat nichts
    -- gewählt -- und bekommt SEIT 0.90.2 SEIN EIGENES Profil, frisch
    -- mit den Vorgabezeilen. Bis 0.90.1 fiel er auf "Standard" und
    -- schrieb damit in die Belegung der anderen (Abschnitt 11).
    w6.name = "Zweiter"
    K6.Laden()
    pruefe("6 der andere Charakter bekommt kein eigenes Profil",
        K6.Aktiv(), "Zweiter")
    pruefe("6 der andere Charakter sieht die fremde Belegung",
        #S6.klick.Liste("gruppe"), 2)
    pruefe("6 der erste Charakter hat seine Wahl verloren",
        u6._G.SanaProfile.klick.charaktere["Nolaf - Thrall"], "Heiler")

    -- Und zurück: jeder bei seinem.
    w6.name = "Nolaf"
    K6.Laden()
    pruefe("6 der erste Charakter bekommt nicht Heiler",
        K6.Aktiv(), "Heiler")

    -- Ein geloeschtes Profil: ein FRISCHES EIGENES (0.90.2), nicht
    -- "Standard" -- dort stuende er wieder bei allen anderen.
    u6._G.SanaProfile.klick.charaktere["Nolaf - Thrall"] = "GibtsNicht"
    K6.Laden()
    pruefe("6 ein geloeschtes Profil führt nicht auf ein eigenes",
        K6.Aktiv(), "Nolaf")
    pruefe("6 das frische eigene hat keine Vorgabezeilen",
        #S6.klick.Liste("gruppe"), 2)
end

-------------------------------------------------
-- 7. Löschen
-------------------------------------------------
do
    local S7, w7, u7 = NeueWelt()
    Anmelden(S7)
    local K7 = S7.kern.klickprofil
    pruefe("7 Standard lässt sich löschen", (K7.Loeschen("Standard")), false)
    wahr("7 Neu(Weg)", (K7.Neu("Weg")))
    u7._G.SanaProfile.klick.charaktere["Fremder - Thrall"] = "Weg"
    wahr("7 Wechseln(Weg)", (K7.Wechseln("Weg")))
    pruefe("7 das aktive lässt sich löschen", (K7.Loeschen("Weg")), false)
    wahr("7 zurück auf Standard", (K7.Wechseln("Standard")))
    pruefe("7 Löschen(Weg) misslingt", (K7.Loeschen("Weg")), true)
    pruefe("7 Weg steht noch im Speicher",
        u7._G.SanaProfile.klick.profile["Weg"], nil)
    pruefe("7 der fremde Charakter hängt noch an Weg",
        u7._G.SanaProfile.klick.charaktere["Fremder - Thrall"], nil)
    pruefe("7 ein unbekannter Name lässt sich löschen",
        (K7.Loeschen("GibtsNicht")), false)
end

-------------------------------------------------
-- 8. DAS KLICKPROFIL GEWINNT gegen das Einstellungsprofil
--
-- Ein Einstellungsprofil trägt in seinen Rahmenabschnitten weiter
-- einen "klick"-Teil -- es ist dieselbe Datenbank. Beim Anmelden legt
-- Kl.Laden die Tabellen des Klickprofils darüber. Wer also ein
-- fremdes Einstellungsprofil einfuegt, behält die eigenen Tasten.
-- Ohne diese Behauptung wäre der Satz auf der Seite eine Vermutung.
-------------------------------------------------
do
    local S8, w8, u8 = NeueWelt()
    Anmelden(S8)
    local P8, K8 = S8.kern.profil, S8.kern.klickprofil
    -- Ein zweites Einstellungsprofil mit einer FREMDEN Belegung.
    wahr("8 P.Neu(Fremd)", (P8.Neu("Fremd")))
    u8._G.SanaProfile.profile["Fremd"]["rahmen"] = {gruppe = {klick =
        {gefuellt = true, liste = {{taste = 1, vorsatz = "", art = "helfen"}}}}}
    -- Die eigene Belegung ist die des Klickprofils Standard.
    pruefe("8 die eigene Belegung ist nicht die Vorgabe",
        #S8.klick.Liste("gruppe"), 2)

    wahr("8 P.Wechseln(Fremd)", (P8.Wechseln("Fremd")))
    Anmelden(S8)
    pruefe("8 das Einstellungsprofil ist nicht gewechselt",
        P8.Aktiv(), "Fremd")
    -- UND DIE TASTEN SIND DIE EIGENEN GEBLIEBEN.
    pruefe("8 die fremde Belegung hat sich durchgesetzt",
        #S8.klick.Liste("gruppe"), 2)
    pruefe("8 das Klickprofil hat gewechselt", K8.Aktiv(), "Standard")
    -- Und die Teilung steht auch nach dem Wechsel des
    -- Einstellungsprofils: ohne sie schriebe die Oberfläche jetzt in
    -- eine Tabelle, die beim nächsten Anmelden weggeworfen wird.
    local std = u8._G.SanaProfile.klick.profile["Standard"]
    pruefe("8 die Teilung ist nach dem Profilwechsel gebrochen",
        std["gruppe"], u8._G.SanaDB["rahmen"]["gruppe"]["klick"])
end

-------------------------------------------------
-- 9. Die Oberfläche: zwei Laschen auf der Seite "Profile"
-------------------------------------------------
do
    local S9, w9, u9 = NeueWelt()
    Anmelden(S9)
    local F = S9.oberflaeche and S9.oberflaeche.fenster
    wahr("9 das Fenster ist nicht geladen", type(F) == "table")
    if type(F) == "table" then
        local liste = F.Laschenliste("profile")
        pruefe("9 die Profilseite hat nicht drei Laschen", #liste, 3)  -- drei seit 0.149.0: "Nach Ort"
        pruefe("9 die erste Lasche ist nicht die Einstellungen",
            liste[1] and liste[1].schluessel, "einstellungen")
        pruefe("9 die zweite Lasche ist nicht die Klickzauber",
            liste[2] and liste[2].schluessel, "klick")

        pruefe("9 profile öffnet nicht", F.Oeffnen("profile"), true)
        pruefe("9 die Klicklasche lässt sich nicht wählen",
            F.LascheWaehlen("profile", "klick"), true)
        local fach = F.LascheInhalt("profile", "klick")
        wahr("9 die Klicklasche hat kein Fach", type(fach) == "table")

        -- GENAU EIN FACH SICHTBAR. Die Fächer liegen übereinander;
        -- stünden beide offen, sähe der Nutzer zwei Laschen
        -- uebereinandergedruckt, und die Hoehenmessung sähe davon
        -- nichts.
        local seite = F.seiten["profile"]
        local faecher = seite and seite.inhalt
            and seite.inhalt._sanaLaschenFaecher or nil
        wahr("9 keine Laschenfaecher auf profile", type(faecher) == "table")
        local offen, welche = 0, nil
        for schluessel, e in pairs(faecher or {}) do
            local halter = (type(e) == "table") and e.halter or nil
            if halter and halter:IsShown() then
                offen = offen + 1
                welche = schluessel
            end
        end
        pruefe("9 nicht genau ein Fach offen", offen, 1)
        pruefe("9 das falsche Fach ist offen", welche, "klick")

        -- UND IN DEM FACH STEHT EIN WAEHLER, der wirklich wechselt.
        -- Gemessen über die Oberfläche: eine Prüfung, die Kl
        -- unmittelbar ruft, prüft die Seite nicht.
        local function Sammeln(inhalt, feld, treffer)
            for _, b in ipairs(inhalt._sanaBausteine or {}) do
                if b[feld] then treffer[#treffer + 1] = b end
                for _, f in ipairs(b._sanaFaecher or {}) do
                    Sammeln(f, feld, treffer)
                end
            end
            return treffer
        end
        local K9 = S9.kern.klickprofil
        wahr("9 Neu(ViaSeite)", (K9.Neu("ViaSeite")))
        F.Alles(fach)
        local listen = Sammeln(fach, "liste", {})
        pruefe("9 kein Wähler in der Klicklasche", #listen, 1)
        local w = listen[1] and listen[1].liste or nil
        if type(w) == "table" and type(w.Klicken) == "function" then
            w:Klicken("ViaSeite")
            pruefe("9 der Wähler wechselt das Profil nicht",
                K9.Aktiv(), "ViaSeite")
        else
            -- In der kargen Welt gibt es kein Menü; dann steht der
            -- Wähler als Durchschaltknopf da. Dass er DA ist, ist
            -- die Behauptung -- sein Weg ist in bedienteile_dry
            -- gemessen.
            wahr("9 der Wähler trägt keinen Knopf",
                type(w) == "table")
        end

        -- Die Klickseite nennt das aktive Profil in der Überschrift.
        pruefe("9 klick öffnet nicht", F.Oeffnen("klick"), true)
        local kSeite = F.seiten["klick"]
        local texte = {}
        local function Texte(inhalt)
            for _, b in ipairs(inhalt._sanaBausteine or {}) do
                if b.text and type(b.text._text) == "string" then
                    texte[#texte + 1] = b.text._text
                end
                for _, f in ipairs(b._sanaFaecher or {}) do Texte(f) end
            end
        end
        if kSeite and kSeite.inhalt then Texte(kSeite.inhalt) end
        local gefunden = false
        for _, t in ipairs(texte) do
            if t:find("Belegung", 1, true) and t:find("ViaSeite", 1, true) then
                gefunden = true
            end
        end
        wahr("9 die Klickseite nennt das aktive Klickprofil nicht",
            gefunden)
    end
end

-------------------------------------------------
-- 10. DIE REIHENFOLGE DES ANMELDENS, gemessen und nicht abgeschrieben
--
-- Alle Abschnitte oben rufen die drei Laden-Funktionen SELBST auf --
-- sie prüfen damit die Reihenfolge, die DIESE DATEI wählt, und
-- nicht die, die Sana.lua wählt. Ein Vertauschen in Sana.lua wäre
-- in allen neun Abschnitten still geblieben (Regel 15).
--
-- Hier wird darum PLAYER_LOGIN GEFEUERT und nichts von Hand gerufen.
-- Woran man die Reihenfolge SIEHT: ein Rahmen, der in der alten
-- Datenbank keinen klick-Abschnitt hatte, bekommt seine zwei
-- Vorgabezeilen von Sp.Laden -- aber nur, wenn Kl.Laden seine
-- Tabellen VORHER eingehaengt hat. Läuft Kl.Laden danach, hängt es
-- leere Tabellen ein, die niemand mehr auffuellt, und ein Klick auf
-- den Zielrahmen wählt nicht einmal den Charakter.
-------------------------------------------------
do
    local S10, w10, u10 = NeueWelt()
    u10._G.SanaDB = {rahmen = {gruppe = {klick = {gefuellt = true, liste = {
        {taste = 1, vorsatz = "", art = "ziel"},
        {taste = 2, vorsatz = "", art = "menue"},
        {taste = 1, vorsatz = "shift-", art = "zauber", zauber = 61295},
    }}}}}
    local alt = u10._G.SanaDB["rahmen"]["gruppe"]["klick"]

    local gefeuert = false
    for _, f in ipairs(w10.rahmen or {}) do
        if f._ereignisse and f._ereignisse["PLAYER_LOGIN"]
            and f._skripte and f._skripte["OnEvent"]
        then
            pcall(f._skripte["OnEvent"], f, "PLAYER_LOGIN")
            gefeuert = true
        end
    end
    wahr("10 niemand hoert auf PLAYER_LOGIN", gefeuert)

    local K10 = S10.kern.klickprofil
    local std = u10._G.SanaProfile and u10._G.SanaProfile.klick
        and u10._G.SanaProfile.klick.profile["Standard"] or nil
    wahr("10 nach PLAYER_LOGIN gibt es kein Standard-Klickprofil",
        type(std) == "table")
    if type(std) == "table" then
        pruefe("10 Kl.Laden ist beim Anmelden nicht gelaufen",
            K10.Aktiv(), "Standard")
        pruefe("10 die alte Belegung ist nicht übernommen",
            std["gruppe"], alt)
        pruefe("10 die alten Zeilen sind nicht mehr drei",
            Zeilen(std["gruppe"]), 3)
        -- DIE REIHENFOLGEFRAGE:
        pruefe("10 Kl.Laden lief NACH Sp.Laden -- der frische Rahmen"
            .. " hat keine Vorgabezeilen",
            Zeilen(std["ziel"]), 2)
        -- Und die Teilung steht nach einem echten Anmelden.
        local geteilt = 0
        for _, r in ipairs(RAHMEN) do
            if std[r] == u10._G.SanaDB["rahmen"][r]["klick"] then
                geteilt = geteilt + 1
            end
        end
        pruefe("10 nach dem Anmelden ist nicht jeder Rahmen geteilt",
            geteilt, #RAHMEN)
    end
end

-------------------------------------------------
-- 10b. UND DAS IST DIE STELLE, AN DER DIE REIHENFOLGE WIRKLICH HAENGT
--
-- Abschnitt 10 war zu schwach, und die Gegenprobe hat es gezeigt:
-- M10 (Kl.Laden NACH Sp.Laden) blieb STUMM. Der Grund ist, dass bei
-- einer frischen oder wandernden Datenbank beide Reihenfolgen
-- dasselbe ergeben -- läuft Sp.Laden zuerst, füllt es SanaDBs
-- eigene Tabellen, und Ernten() nimmt danach eben diese.
--
-- SICHTBAR WIRD DER UNTERSCHIED BEI EINEM PROFIL, DAS NICHT STANDARD
-- IST und dessen Tabelle für einen Rahmen LEER ist. Das ist kein
-- erfundener Fall: genau so sieht ein Profil aus, wenn Sana später
-- einen siebten Rahmen bekommt -- Legen legt dafür eine leere
-- Tabelle an, und die Vorgabezeilen muss ihr noch jemand geben.
--
--   richtige Reihenfolge: Legen hängt die leere Tabelle ein,
--                         Sp.Laden füllt SIE -> zwei Zeilen
--   falsche Reihenfolge:  Sp.Laden füllt die Tabelle, die gleich
--                         weggeworfen wird -> null Zeilen, und ein
--                         Klick auf diesen Rahmen tut nichts
-------------------------------------------------
do
    local S10b, w10b, u10b = NeueWelt()
    Anmelden(S10b)
    local K10b = S10b.kern.klickprofil
    wahr("10b Neu(Heiler)", (K10b.Neu("Heiler")))
    wahr("10b Wechseln(Heiler)", (K10b.Wechseln("Heiler")))
    local heiler = u10b._G.SanaProfile.klick.profile["Heiler"]
    wahr("10b Heiler steht nicht im Speicher", type(heiler) == "table")
    if type(heiler) == "table" then
        -- Der Rahmen, den es im Profil noch nicht gibt.
        heiler["ziel"] = {}
        -- Und SanaDB trägt für ihn eine vollständige Belegung --
        -- die muss beim Anmelden weggeworfen und die leere gefüllt
        -- werden, nicht umgekehrt.
        pruefe("10b SanaDB hat für ziel keine Belegung",
            Zeilen(u10b._G.SanaDB["rahmen"]["ziel"]["klick"]), 2)

        local gefeuert = false
        for _, f in ipairs(w10b.rahmen or {}) do
            if f._ereignisse and f._ereignisse["PLAYER_LOGIN"]
                and f._skripte and f._skripte["OnEvent"]
            then
                pcall(f._skripte["OnEvent"], f, "PLAYER_LOGIN")
                gefeuert = true
            end
        end
        wahr("10b niemand hoert auf PLAYER_LOGIN", gefeuert)

        pruefe("10b nicht Heiler aktiv", K10b.Aktiv(), "Heiler")
        pruefe("10b Kl.Laden lief NACH Sp.Laden -- der leere Rahmen des"
            .. " Profils hat keine Vorgabezeilen",
            Zeilen(heiler["ziel"]), 2)
        pruefe("10b die Belegung des Profils gilt nicht",
            u10b._G.SanaDB["rahmen"]["ziel"]["klick"], heiler["ziel"])
    end
end

-------------------------------------------------
-- 11. JEDER CHARAKTER HAT SEIN EIGENES KLICKPROFIL (0.90.2)
--
-- Gemeldet: "ich habe mir einen neuen Charakter erstellt und
-- Click-casting-Zuweisungen erstellt (ist ein Priester), dieses Profil
-- hat die des anderen Charakters überschrieben -- das
-- Click-casting-Profil muss immer charakterbezogen sein".
--
--   a) DER FALL SELBST: ein Druide belegt, dann meldet sich ein neuer
--      Priester an und belegt -- der Druide hat seine Belegung noch.
--   b) DIE LAGE AUS DEM FELD: vier Charaktere stehen alle auf
--      "Standard" (so hat es 0.90.1 hinterlassen). Jeder bekommt beim
--      Anmelden eine eigene Kopie; keiner verliert etwas, und danach
--      trifft keiner mehr den anderen.
--   c) Der erste Charakter eines Kontos behält "Standard" samt Inhalt.
--   d) Derselbe Name auf zwei Realms: zwei Profile.
--   e) Bewusst geteilt bleibt geteilt -- die Wahl auf der Seite gilt
--      über das Anmelden hinweg.
--   f) Einmal geregelt, wird beim nächsten Anmelden nichts neu angelegt.
-------------------------------------------------
do
    local function Zeile(taste, zauber)
        return {["taste"] = taste, ["vorsatz"] = "", ["art"] = "zauber", ["zauber"] = zauber}
    end
    local function Zauber(S)
        local t = {}
        for _, z in ipairs(S.klick.Liste("gruppe")) do
            if z.art == "zauber" then t[#t + 1] = tostring(z.zauber) end
        end
        table.sort(t)
        return table.concat(t, ",")
    end
    local function Profilzahl(u)
        local n = 0
        for _ in pairs(u._G.SanaProfile.klick.profile) do n = n + 1 end
        return n
    end

    -- a) und c)
    local S11, w11, u11 = NeueWelt()
    w11.name = "Druide"
    Anmelden(S11)
    local K11 = S11.kern.klickprofil
    pruefe("11c der erste Charakter behält nicht Standard", K11.Aktiv(), "Standard")
    S11.klick.Hinzufuegen("gruppe", Zeile(3, 8936))
    S11.klick.Hinzufuegen("gruppe", Zeile(4, 774))
    local druide = Zauber(S11)
    pruefe("11a der Druide hat seine zwei Zauber nicht", druide, "774,8936")

    w11.name = "Priester"
    K11.Laden()
    wahr("11a der Priester steht auf dem Profil des Druiden", K11.Aktiv() ~= "Standard")
    pruefe("11a der Priester heißt nicht nach sich", K11.Aktiv(), "Priester")
    pruefe("11a der neue Charakter sieht die Zauber des Druiden", Zauber(S11), "")
    pruefe("11a der neue Charakter hat keine Vorgabezeilen", #S11.klick.Liste("gruppe"), 2)
    S11.klick.Hinzufuegen("gruppe", Zeile(3, 2050))
    pruefe("11a der Priester hat seinen Zauber nicht", Zauber(S11), "2050")

    w11.name = "Druide"
    K11.Laden()
    pruefe("11a DER DRUIDE HAT SEINE BELEGUNG VERLOREN", Zauber(S11), druide)
    pruefe("11a der Druide steht nicht mehr auf seinem Profil", K11.Aktiv(), "Standard")
    w11.name = "Priester"
    K11.Laden()
    pruefe("11a der Priester hat seine Belegung verloren", Zauber(S11), "2050")

    -- f)
    local vorher = Profilzahl(u11)
    for _ = 1, 3 do
        w11.name = "Druide" K11.Laden()
        w11.name = "Priester" K11.Laden()
    end
    pruefe("11f beim Anmelden entstehen immer neue Profile", Profilzahl(u11), vorher)

    -- e) Bewusst geteilt.
    w11.name = "Priester"
    K11.Laden()
    wahr("11e Wechseln auf das Profil des Druiden", (K11.Wechseln("Standard")))
    K11.Laden()
    pruefe("11e die bewusste Wahl wird beim Anmelden wieder getrennt", K11.Aktiv(), "Standard")
    pruefe("11e geteilt sieht der Priester die Belegung des Druiden nicht", Zauber(S11), druide)
    pruefe("11e dabei ist ein Profil dazugekommen", Profilzahl(u11), vorher)

    -- b) DIE LAGE AUS DEM FELD.
    local S12, w12, u12 = NeueWelt()
    w12.name = "Alda"
    Anmelden(S12)
    local K12 = S12.kern.klickprofil
    S12.klick.Hinzufuegen("gruppe", Zeile(3, 5188))
    local kl = u12._G.SanaProfile.klick
    -- So hat es 0.90.1 hinterlassen: alle auf Standard, niemand geregelt.
    kl.charaktere = {["Alda - Thrall"] = "Standard", ["Bero - Thrall"] = "Standard",
                     ["Cuno - Thrall"] = "Standard", ["Dara - Thrall"] = "Standard"}
    kl.eigen = nil
    local gemeinsam = Zauber(S12)
    local gesehen = {}
    for _, name in ipairs({"Bero", "Alda", "Cuno", "Dara"}) do
        w12.name = name
        K12.Laden()
        local aktiv = K12.Aktiv()
        wahr("11b " .. name .. " teilt sein Profil noch (" .. aktiv .. ")",
            gesehen[aktiv] == nil)
        gesehen[aktiv] = name
        pruefe("11b " .. name .. " hat beim Trennen seine Belegung verloren",
            Zauber(S12), gemeinsam)
        -- Was er jetzt ändert, ist seins.
        S12.klick.Hinzufuegen("gruppe", Zeile(5, 1000 + #name))
    end
    for _, name in ipairs({"Bero", "Alda", "Cuno", "Dara"}) do
        w12.name = name
        K12.Laden()
        pruefe("11b " .. name .. " sieht die Änderung eines anderen",
            Zauber(S12), tostring(1000 + #name) .. "," .. gemeinsam)
    end
    -- Genau EINER ist auf "Standard" geblieben (der letzte, der dann
    -- allein darauf stand), die anderen heißen nach sich.
    local aufStandard = 0
    for c, p in pairs(kl.charaktere) do
        if p == "Standard" then aufStandard = aufStandard + 1 end
    end
    pruefe("11b auf Standard stehen", aufStandard, 1)
    pruefe("11b Bero heißt nicht nach sich", kl.charaktere["Bero - Thrall"], "Bero")

    -- d) Derselbe Name auf zwei Realms.
    local S13, w13, u13 = NeueWelt()
    w13.name = "Erster"
    Anmelden(S13)
    local K13 = S13.kern.klickprofil
    w13.name, w13.reich = "Nolaf", "Thrall"
    K13.Laden()
    pruefe("11d Nolaf auf Thrall", K13.Aktiv(), "Nolaf")
    S13.klick.Hinzufuegen("gruppe", Zeile(3, 111))
    w13.reich = "Aegwynn"
    K13.Laden()
    pruefe("11d derselbe Name auf einem zweiten Realm teilt das Profil",
        K13.Aktiv(), "Nolaf - Aegwynn")
    pruefe("11d und sieht die Belegung des ersten", Zauber(S13), "")
    w13.reich = "Thrall"
    K13.Laden()
    pruefe("11d der erste Nolaf hat seine Belegung verloren", Zauber(S13), "111")

    -- Der Bericht sagt es.
    local text = table.concat(K13.Bericht(), "\n")
    wahr("11 der Bericht nennt die Regel nicht",
        text:find("eigenes Profil", 1, true) ~= nil)
end

print("---- klickprofil_dry: " .. (fehler == 0 and "alles gut"
    or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
