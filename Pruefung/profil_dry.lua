--[==[
Trockenlauf 0.32.0: Profile samt Import und Export (Kern/Profil.lua).

DIE SCHAERFSTE BEHAUPTUNG dieses Laufs steht in Abschnitt 3: eine
Kopie teilt mit ihrer Vorlage KEINE Tabelle. Gemessen wird das nicht
am Inhalt -- der ist nach dem Kopieren naturgemaess gleich --, sondern
an der IDENTITAET und daran, dass eine Änderung am einen das andere
in Ruhe lässt. Derselbe Fund wie beim Vervielfaeltigen der Rahmen in
0.8.0: eine Zuweisung gäbe zwei Profile auf EINER Tabelle, und das
wäre schlimmer als gar keine Profile.

DIE ZWEITSCHAERFSTE steht in Abschnitt 1: nach dem Tausch steht jedes
Profil GENAU EINMAL in der Datei. Ein Lauf, der nur prüft, dass das
gewuenschte Profil in SanaDB liegt, uebersaehe die Verdopplung -- und
die fällt erst auf, wenn ein Spieler eine Änderung verliert.

Umgebungsvariablen: TOC, KARG, LAUT.
]==]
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
local function laeuft(t, fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then melde(t .. " wirft: " .. tostring(err)) end
    return ok
end

local DATEIEN = Stube.AusToc(WURZEL, TOC)

local function NeueWelt(zusatz)
    local w = {
        print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
        name = "Nolaf", reich = "Thrall", klasse = "PRIEST", kraftTyp = 0,
        kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
        verbunden = true, rolle = "HEALER",
        zauberBekannt = {}, zauberImBuch = {},
    }
    for k, v in pairs(zusatz or {}) do w[k] = v end
    local SN, uN = Stube.Laden(WURZEL, DATEIEN, w)
    return SN, w, uN
end

-- Der Ablauf des Spiels: erst das Profil, dann der Speicher. Genau so
-- steht es in Sana.lua (PLAYER_LOGIN), und ein Lauf, der es anders
-- herum macht, prüft eine Reihenfolge, die es nicht gibt.
local function Anmelden(S, u)
    S.kern.profil.Laden()
    S.kern.speicher.Laden()
end

local S, welt, u = NeueWelt()
local P = S.kern.profil

wahr("0 Kern/Profil.lua nicht geladen", type(P) == "table")
if type(P) ~= "table" then
    print("---- profil_dry: " .. fehler .. " Fehler")
    os.exit(1)
end

-------------------------------------------------
-- 0. Die Vorgaben, gegen die FRISCHE Datenbank
-------------------------------------------------
do
    pruefe("0 der Standardname", P.STANDARD, "Standard")
    wahr("0 P.FORMAT ist keine Zahl", type(P.FORMAT) == "number")
    Anmelden(S, u)
    pruefe("0 frisch ist nicht Standard aktiv", P.Aktiv(), "Standard")
    pruefe("0 die zweite SavedVariable fehlt", type(u._G.SanaProfile),
        "table")
    -- UND SIE IST NICHT SanaDB. Zwei Namen auf derselben Tabelle
    -- wären der Fehler, den dieser ganze Entwurf vermeidet.
    wahr("0 SanaProfile und SanaDB sind dieselbe Tabelle",
        u._G.SanaProfile ~= u._G.SanaDB)
    pruefe("0 der eigene Charakter ist nicht lesbar", P.Charakter(),
        "Nolaf - Thrall")
end

-------------------------------------------------
-- 1. Der Tausch beim Laden
--
-- Das aktive Profil liegt in SanaDB, die anderen in profile. Will der
-- Charakter ein anderes, wandert SanaDB weg und das gewuenschte
-- herein -- und danach steht jedes GENAU EINMAL da.
-------------------------------------------------
do
    local S1, w1, u1 = NeueWelt()
    Anmelden(S1, u1)
    local P1 = S1.kern.profil

    -- Eine Marke in die aktiven Einstellungen, um sie wiederzufinden.
    u1._G.SanaDB._marke = "standard"
    wahr("1 Neu(Raid)", (P1.Neu("Raid")))
    u1._G.SanaProfile.profile["Raid"]._marke = "raid"

    pruefe("1 Wechseln gibt nicht wahr", (P1.Wechseln("Raid")), true)
    -- SOFORT GETAUSCHT (0.147.0): der Wechsel braucht kein /reload
    -- mehr. Bis 0.146 stand hier das Gegenteil. Der Vergleich gegen
    -- ein echtes Neuladen steht in profilwechsel_dry.lua.
    pruefe("1 der Wechsel hat nicht sofort getauscht", u1._G.SanaDB._marke,
        "raid")
    pruefe("1 das aktive Profil hat sich nicht sofort geändert", P1.Aktiv(),
        "Raid")

    -- Ein zweites Anmelden in derselben Welt ändert daran nichts.
    P1.Laden()
    pruefe("1 nach dem Laden ist Raid nicht aktiv", P1.Aktiv(), "Raid")
    pruefe("1 SanaDB trägt nicht die Raid-Einstellungen",
        u1._G.SanaDB._marke, "raid")
    -- JEDES PROFIL GENAU EINMAL: Raid ist jetzt in SanaDB, also darf
    -- es in profile NICHT mehr stehen -- und Standard muss dort sein.
    pruefe("1 Raid steht doppelt (SanaDB und profile)",
        u1._G.SanaProfile.profile["Raid"], nil)
    wahr("1 Standard wurde beim Tausch nicht weggelegt",
        type(u1._G.SanaProfile.profile["Standard"]) == "table")
    pruefe("1 das weggelegte Standard trägt die falschen Daten",
        u1._G.SanaProfile.profile["Standard"]._marke, "standard")

    -- Und wieder zurück.
    P1.Wechseln("Standard")
    P1.Laden()
    pruefe("1 zurück: Standard ist nicht aktiv", P1.Aktiv(), "Standard")
    pruefe("1 zurück: SanaDB trägt die falschen Daten",
        u1._G.SanaDB._marke, "standard")
    pruefe("1 zurück: Standard steht doppelt",
        u1._G.SanaProfile.profile["Standard"], nil)

    -- EIN GELOESCHTES PROFIL schiebt die Einstellungen nicht weg.
    --
    -- GEMESSEN WIRD AUS "Raid" HERAUS und nicht aus Standard: fällt
    -- der Rückfall faelschlich auf STANDARD statt auf das, was
    -- dasteht, ist das aus Standard heraus nicht zu sehen -- beide
    -- Zweige geben dasselbe. Die Gegenprobe W03 blieb genau deshalb
    -- stumm.
    P1.Wechseln("Raid")
    P1.Laden()
    pruefe("1 Vorbedingung: Raid ist nicht aktiv", P1.Aktiv(), "Raid")
    u1._G.SanaProfile.charaktere["Nolaf - Thrall"] = "GibtsNicht"
    P1.Laden()
    pruefe("1 ein unbekanntes Wunschprofil hat getauscht",
        u1._G.SanaDB._marke, "raid")
    pruefe("1 ein unbekanntes Wunschprofil hat die Aktivmarke verstellt",
        P1.Aktiv(), "Raid")
    -- UND ES HAT NICHTS VERDOPPELT.
    pruefe("1 der Rückfall hat Raid weggelegt",
        u1._G.SanaProfile.profile["Raid"], nil)
end

-------------------------------------------------
-- 2. Die Namensliste
-------------------------------------------------
do
    local S2, w2, u2 = NeueWelt()
    Anmelden(S2, u2)
    local P2 = S2.kern.profil
    P2.Neu("zuletzt")
    P2.Neu("Anfang")
    P2.Neu("Mitte")
    local namen = P2.Namen()
    pruefe("2 Standard steht nicht zuerst", namen[1], "Standard")
    pruefe("2 der Rest ist nicht alphabetisch",
        table.concat(namen, ","), "Standard,Anfang,Mitte,zuletzt")
    -- KEIN NAME DOPPELT, auch nicht das aktive.
    local gesehen, doppelt = {}, 0
    for _, n in ipairs(namen) do
        if gesehen[n] then doppelt = doppelt + 1 end
        gesehen[n] = true
    end
    pruefe("2 ein Name steht doppelt in der Liste", doppelt, 0)
end

-------------------------------------------------
-- 3. Neu und Kopie -- DIE SCHAERFSTE BEHAUPTUNG
--
-- Eine Zuweisung gäbe zwei Profile auf EINER Tabelle. Am Inhalt ist
-- das nicht zu sehen: der ist nach dem Kopieren gleich. Gemessen wird
-- darum an der Identität UND an der Wirkung einer Änderung.
-------------------------------------------------
do
    local S3, w3, u3 = NeueWelt()
    Anmelden(S3, u3)
    local P3 = S3.kern.profil
    local db3 = u3._G.SanaProfile

    u3._G.SanaDB.deckkraft.dauer = 0.6
    wahr("3 Kopie von Standard", (P3.Neu("Kopie", "Standard")))
    local kopie = db3.profile["Kopie"]
    wahr("3 die Kopie fehlt", type(kopie) == "table")

    if type(kopie) == "table" then
        pruefe("3 die Kopie hat den Wert nicht übernommen",
            kopie.deckkraft and kopie.deckkraft.dauer, 0.6)
        -- IDENTITAET, nicht Inhalt.
        wahr("3 die Kopie IST die Vorlage (eine Tabelle, zwei Namen)",
            kopie ~= u3._G.SanaDB)
        wahr("3 der Abschnitt deckkraft ist dieselbe Tabelle",
            kopie.deckkraft ~= u3._G.SanaDB.deckkraft)
        -- UND DIE WIRKUNG: eine Änderung am einen lässt das andere
        -- in Ruhe. Ohne diese zwei Zeilen wäre "sind verschiedene
        -- Tabellen" auch wahr, wenn nur die oberste Ebene kopiert
        -- wäre und alles darunter geteilt.
        u3._G.SanaDB.deckkraft.dauer = 0.1
        pruefe("3 die Kopie ändert sich mit",
            kopie.deckkraft and kopie.deckkraft.dauer, 0.6)
        kopie.deckkraft.dauer = 0.9
        pruefe("3 das Original ändert sich mit",
            u3._G.SanaDB.deckkraft.dauer, 0.1)
    end

    -- EIN LEERES PROFIL ist leer und nicht etwa eine Kopie.
    wahr("3 Neu ohne Vorlage", (P3.Neu("Leer")))
    local leer = db3.profile["Leer"]
    pruefe("3 ein neues Profil ohne Vorlage ist nicht leer",
        next(leer or {}), nil)

    -- Namen, die nicht gehen.
    pruefe("3 ein leerer Name wird angenommen", (P3.Neu("")), false)
    pruefe("3 nur Leerzeichen werden angenommen", (P3.Neu("   ")), false)
    pruefe("3 ein zu langer Name wird angenommen",
        (P3.Neu(string.rep("x", P3.NAME_MAX + 1))), false)
    pruefe("3 ein vorhandener Name wird angenommen", (P3.Neu("Leer")), false)
    pruefe("3 eine unbekannte Vorlage wird angenommen",
        (P3.Neu("Noch1", "GibtsNicht")), false)
    -- Leerzeichen am Rand werden abgeschnitten und nicht abgewiesen.
    local ok3, name3 = P3.Neu("  Rand  ")
    pruefe("3 ein Name mit Raendern wird abgewiesen", ok3, true)
    pruefe("3 die Ränder werden nicht abgeschnitten", name3, "Rand")
end

-------------------------------------------------
-- 4. Löschen
-------------------------------------------------
do
    local S4, w4, u4 = NeueWelt()
    Anmelden(S4, u4)
    local P4 = S4.kern.profil
    P4.Neu("Weg")
    u4._G.SanaProfile.charaktere["Fremder - Thrall"] = "Weg"

    pruefe("4 Standard lässt sich löschen", (P4.Loeschen("Standard")), false)
    -- DAS AKTIVE PROFIL, UND ZWAR EINES, DAS NICHT STANDARD IST: sonst
    -- fängt der Standard-Riegel den Fall mit, und der eigene Riegel
    -- für das Aktive ist ungeprueft. Die Gegenprobe W07 blieb genau
    -- deshalb stumm.
    P4.Neu("Aktiv")
    P4.Wechseln("Aktiv")
    P4.Laden()
    pruefe("4 Vorbedingung: Aktiv ist nicht aktiv", P4.Aktiv(), "Aktiv")
    local ok4, grund4 = P4.Loeschen("Aktiv")
    pruefe("4 das aktive Profil lässt sich löschen", ok4, false)
    pruefe("4 das aktive Profil ist weg", P4.Aktiv(), "Aktiv")
    -- UND DIE BEGRUENDUNG IST DIE RICHTIGE. Das aktive Profil liegt
    -- in SanaDB und nicht in profile -- der nächste Riegel ("gibt es
    -- nicht") fängt den Fall also ohnehin, und ohne diese Zeile wäre
    -- der eigene Riegel toter Code (Regel 13). Er ist es NICHT: er
    -- sagt dem Nutzer, was wirklich los ist, statt zu behaupten, sein
    -- gerade benutztes Profil gebe es nicht. Die Gegenprobe W07 blieb
    -- genau deshalb stumm.
    wahr("4 die Begründung sagt nicht, dass es das AKTIVE ist: "
        .. tostring(grund4),
        type(grund4) == "string" and grund4:find("aktiv", 1, true) ~= nil)
    pruefe("4 ein unbekanntes Profil lässt sich löschen",
        (P4.Loeschen("GibtsNicht")), false)
    pruefe("4 Löschen gibt nicht wahr", (P4.Loeschen("Weg")), true)
    pruefe("4 das Profil steht noch da",
        u4._G.SanaProfile.profile["Weg"], nil)
    -- UND DIE ZUORDNUNG GEHT MIT. Ein Charakter, der auf ein
    -- geloeschtes Profil zeigt, faende beim nächsten Laden nichts.
    pruefe("4 die Zuordnung des Charakters blieb stehen",
        u4._G.SanaProfile.charaktere["Fremder - Thrall"], nil)
end

-------------------------------------------------
-- 5. Wechseln
-------------------------------------------------
do
    local S5, w5, u5 = NeueWelt()
    Anmelden(S5, u5)
    local P5 = S5.kern.profil
    P5.Neu("Zweit")
    pruefe("5 ein unbekanntes Profil lässt sich wählen",
        (P5.Wechseln("GibtsNicht")), false)
    local ok5, grund5 = P5.Wechseln("Zweit")
    pruefe("5 Wechseln gibt nicht wahr", ok5, true)
    pruefe("5 Wechseln sagt nicht, dass es sofort wirkt", grund5, "sofort")
    pruefe("5 Zweit ist nicht aktiv", P5.Aktiv(), "Zweit")
    pruefe("5 der Charakter wurde nicht vermerkt",
        u5._G.SanaProfile.charaktere["Nolaf - Thrall"], "Zweit")
    -- Das aktive noch einmal zu wählen ist kein Fehler.
    pruefe("5 das aktive Profil lässt sich nicht wählen",
        (P5.Wechseln(P5.Aktiv())), true)
end

-------------------------------------------------
-- 6. Export und Import -- der Rundlauf
-------------------------------------------------
do
    local S6, w6, u6 = NeueWelt()
    Anmelden(S6, u6)
    local P6 = S6.kern.profil

    pruefe("6 P.Kann() ist falsch, obwohl die Attrappe alles hat",
        P6.Kann(), true)

    -- STUFE UND METHODE (0.32.1). Gemessen wird, WAS übergeben wird,
    -- und nicht, wie kurz die Kette wird -- die Attrappe verdichtet
    -- nicht wirklich, und eine Behauptung über die Laenge wäre dort
    -- eine Behauptung über die Attrappe.
    --
    -- NACHGESCHLAGEN UND NICHT HINGESCHRIEBEN: gemessen gegen
    -- u.Enum.CompressionLevel.OptimizeForSize. Eine 2 an dieser Stelle
    -- pruefte gegen sich selbst.
    pruefe("6 P.Stufe() ist nicht OptimizeForSize", P6.Stufe(),
        u6.Enum.CompressionLevel.OptimizeForSize)
    pruefe("6 P.Methode() ist nicht Deflate", P6.Methode(),
        u6.Enum.CompressionMethod.Deflate)

    u6._G.SanaDB.deckkraft.dauer = 0.35
    local kette, grund = P6.Exportieren()
    wahr("6 kein Export: " .. tostring(grund), type(kette) == "string")

    if type(kette) == "string" then
        wahr("6 die Kette ist leer", #kette > 0)
        -- EINFUEGBAR HEISST: nur Zeichen, die eine Zwischenablage und
        -- ein Eingabefeld heil lassen. Ein roher Deflate-Strom tut das
        -- NICHT -- darum überhaupt Base64.
        wahr("6 die Kette trägt Zeichen außerhalb von Base64",
            kette:find("[^A-Za-z0-9+/=]") == nil)

        -- UND SIE KOMMEN WIRKLICH AN. P.Stufe() oben sagt nur, was
        -- die Funktion liefert -- ob der Export sie auch uebergibt,
        -- steht in der Mitschrift der Attrappe.
        pruefe("6 die Stufe kam nicht bei CompressString an",
            w6.verdichtet and w6.verdichtet.stufe,
            u6.Enum.CompressionLevel.OptimizeForSize)
        pruefe("6 die Methode kam nicht bei CompressString an",
            w6.verdichtet and w6.verdichtet.methode,
            u6.Enum.CompressionMethod.Deflate)

        local name = P6.Einfuegen(kette)
        wahr("6 der Import gab keinen Namen", type(name) == "string")
        -- DIESELBE METHODE BEIM ENTPACKEN. Die Doku nennt für
        -- DecompressString keinen Vorgabewert und verlangt zugleich
        -- dieselbe Methode wie beim Verdichten -- eine Kette, die mit
        -- Deflate gepackt und ohne Angabe entpackt wird, hängt an
        -- einer Vorgabe, die nirgends zugesagt ist.
        pruefe("6 die Methode kam nicht bei DecompressString an",
            w6.entpackt and w6.entpackt.methode,
            u6.Enum.CompressionMethod.Deflate)
        if type(name) == "string" then
            local daten = u6._G.SanaProfile.profile[name]
            wahr("6 der Import legte keine Daten ab", type(daten) == "table")
            pruefe("6 der Wert kam nicht durch den Rundlauf",
                daten and daten.deckkraft and daten.deckkraft.dauer, 0.35)
            -- TIEFER NACHSEHEN: eine Serialisierung, die nur die
            -- oberste Ebene mitnimmt, liesse die Zeile darüber grün.
            wahr("6 die Rahmentabelle kam nicht mit",
                daten and type(daten.rahmen) == "table"
                and type(daten.rahmen.gruppe) == "table")
            -- UND ES IST EINE EIGENE TABELLE, nicht die aktive.
            wahr("6 der Import zeigt auf die aktiven Einstellungen",
                daten ~= u6._G.SanaDB)
        end

        -- NIE IN DAS AKTIVE PROFIL. Der Import legt an, er wechselt
        -- nicht, und er ueberschreibt nichts.
        pruefe("6 der Import hat das aktive Profil gewechselt",
            P6.Aktiv(), "Standard")
        pruefe("6 der Import hat die aktiven Einstellungen angefasst",
            u6._G.SanaDB.deckkraft.dauer, 0.35)

        -- Zweimal dieselbe Kette gibt ZWEI Profile, nicht einen Fehler.
        local zweit = P6.Einfuegen(kette)
        wahr("6 der zweite Import gab keinen Namen", type(zweit) == "string")
        wahr("6 der zweite Import nahm denselben Namen",
            zweit ~= nil and zweit ~= P6.Aktiv())
    end

    -- Ein benanntes Profil behält seinen Namen beim Export.
    P6.Neu("Reise")
    local k2 = P6.Exportieren("Reise")
    wahr("6 kein Export eines nicht aktiven Profils", type(k2) == "string")
    if type(k2) == "string" then
        local n2 = P6.Einfuegen(k2)
        wahr("6 der Name ging beim Rundlauf verloren",
            type(n2) == "string" and n2:find("Reise", 1, true) ~= nil)
    end
    pruefe("6 ein unbekanntes Profil lässt sich ausgeben",
        (P6.Exportieren("GibtsNicht")), nil)
end

-------------------------------------------------
-- 7. Was der Import NICHT annimmt
--
-- Hier kommt Fremdes herein. Jede dieser Zeilen steht für eine
-- Kette, die ein Mitspieler schicken könnte.
-------------------------------------------------
do
    local S7, w7, u7 = NeueWelt()
    Anmelden(S7, u7)
    local P7 = S7.kern.profil
    local vorher = 0
    for _ in pairs(u7._G.SanaProfile.profile) do vorher = vorher + 1 end

    for _, fall in ipairs({
        {nil, "nichts"},
        {"", "leer"},
        {"   ", "nur Leerzeichen"},
        {"keine gültige Kette!!!", "Sonderzeichen"},
        {"QUJD", "gueltiges Base64, aber kein Paket"},
        {42, "eine Zahl"},
        {{}, "eine Tabelle"},
    }) do
        local name, grund = P7.Einfuegen(fall[1])
        pruefe("7 angenommen: " .. fall[2], name, nil)
        wahr("7 ohne Begründung abgewiesen: " .. fall[2],
            type(grund) == "string" and grund ~= "")
    end

    -- UND NICHTS DAVON HAT ETWAS ANGELEGT.
    local nachher = 0
    for _ in pairs(u7._G.SanaProfile.profile) do nachher = nachher + 1 end
    pruefe("7 ein abgewiesener Import hat etwas angelegt", nachher, vorher)

    -- KAPUTTES CBOR, das bis DeserializeCBOR DURCHKOMMT. Die Fälle
    -- oben scheitern alle vorher -- an Base64 oder am Verdichten --
    -- und liessen den Riegel um DeserializeCBOR ungeprueft (W13).
    -- Hier ist die Hülle in Ordnung und nur der Inhalt Unsinn.
    do
        local E0 = u7.C_EncodingUtil
        local kaputt = E0.EncodeBase64("Zdas ist kein CBOR")
        local name, grund = P7.Einfuegen(kaputt)
        pruefe("7 kaputtes CBOR wird angenommen", name, nil)
        wahr("7 kaputtes CBOR ohne Begründung",
            type(grund) == "string" and grund ~= "")
        -- Und ein Paket, das gar keine Tabelle ist.
        local keineTabelle = E0.EncodeBase64(
            E0.CompressString(E0.SerializeCBOR("nur ein Text")))
        pruefe("7 ein Paket, das keine Tabelle ist, wird angenommen",
            (P7.Einfuegen(keineTabelle)), nil)
    end

    -- Eine Kette aus einer NEUEREN Fassung wird begründet abgewiesen
    -- und nicht halb gelesen.
    local E = u7.C_EncodingUtil
    local roh = E.SerializeCBOR({format = P7.FORMAT + 1, daten = {}})
    local kette = E.EncodeBase64(E.CompressString(roh))
    local name, grund = P7.Einfuegen(kette)
    pruefe("7 eine neuere Fassung wird angenommen", name, nil)
    wahr("7 die neuere Fassung wird nicht als solche benannt",
        type(grund) == "string" and grund:find("neuer", 1, true) ~= nil)

    -- Ein Paket OHNE Daten ebenso.
    local roh2 = E.SerializeCBOR({format = 1, name = "Leer"})
    local kette2 = E.EncodeBase64(E.CompressString(roh2))
    pruefe("7 ein Paket ohne Einstellungen wird angenommen",
        (P7.Einfuegen(kette2)), nil)
end

-------------------------------------------------
-- 8. Clients, die C_EncodingUtil nicht (ganz) haben
--
-- Zu jedem Rückfall gehört ein Schalter, der ihn erreichbar macht.
-- Hier sind es zwei: der ganze Namensraum fehlt, oder EINE Funktion
-- daraus. Ein Client mit SerializeCBOR, aber ohne CompressString
-- bliebe sonst auf halbem Weg stehen.
-------------------------------------------------
do
    local S8 = NeueWelt({ohneEncoding = true})
    local P8 = S8.kern.profil
    pruefe("8 ohne C_EncodingUtil meldet Kann() wahr", P8.Kann(), false)
    pruefe("8 ohne C_EncodingUtil kommt eine Kette", (P8.Exportieren()), nil)
    pruefe("8 ohne C_EncodingUtil nimmt der Import an",
        (P8.Einfuegen("QUJD")), nil)

    -- JEDE EINZELNE Funktion. Ohne diese Schleife wäre "Kann()
    -- prüft alle" eine Zusage ohne Deckung.
    for _, name in ipairs({"SerializeCBOR", "DeserializeCBOR",
                           "CompressString", "DecompressString",
                           "EncodeBase64", "DecodeBase64"}) do
        local S8b = NeueWelt({ohneEncodingMethode = {[name] = true}})
        pruefe("8 ohne " .. name .. " meldet Kann() wahr",
            S8b.kern.profil.Kann(), false)
    end

    -- OHNE DIE AUFZAEHLUNG: nil statt einer erfundenen Zahl, und der
    -- Export läuft trotzdem -- dann greifen die Vorgaben von
    -- C_EncodingUtil. Ohne diesen Schalter wäre der Riegel in
    -- Methode()/Stufe() toter Code.
    do
        local S8d, w8d, u8d = NeueWelt({ohneKompressionEnum = true})
        Anmelden(S8d, u8d)
        local P8d = S8d.kern.profil
        pruefe("8 ohne Enum.CompressionLevel kommt eine Zahl",
            P8d.Stufe(), nil)
        pruefe("8 ohne Enum.CompressionMethod kommt eine Zahl",
            P8d.Methode(), nil)
        wahr("8 ohne die Aufzählung kein Export",
            type(P8d.Exportieren()) == "string")
    end

    -- MayReturnNothing: CompressString IST da, gibt aber nichts.
    local S8c, w8c, u8c = NeueWelt({verdichtetNicht = true})
    Anmelden(S8c, u8c)
    local P8c = S8c.kern.profil
    pruefe("8 mit verdichtetNicht meldet Kann() falsch", P8c.Kann(), true)
    local kette, grund = P8c.Exportieren()
    pruefe("8 eine Kette trotz leerem Verdichten", kette, nil)
    -- DER GRUND MUSS DER RICHTIGE SEIN. Wer MayReturnNothing nicht
    -- fängt, scheitert erst einen Schritt später -- das Ergebnis
    -- ist dasselbe nil, die Begründung aber eine andere, und der
    -- Riegel wäre ungeprueft. Die Gegenprobe W10 blieb genau deshalb
    -- stumm.
    wahr("8 der Grund nennt nicht das Verdichten: " .. tostring(grund),
        type(grund) == "string" and grund:find("verdicht", 1, true) ~= nil)
end

-------------------------------------------------
-- 9. Ein unlesbarer eigener Name
--
-- UnitName trägt SecretWhenUnitIdentityRestricted. Ohne Schlüssel
-- gibt es keine Zuordnung -- und dann darf Laden NICHT auf Standard
-- zurueckfallen, denn das wäre ein stiller Wechsel.
-------------------------------------------------
do
    local S9, w9, u9 = NeueWelt()
    Anmelden(S9, u9)
    local P9 = S9.kern.profil
    P9.Neu("Geheim")
    P9.Wechseln("Geheim")
    P9.Laden()
    pruefe("9 Vorbedingung: Geheim ist nicht aktiv", P9.Aktiv(), "Geheim")

    w9.identitaetGeheim = true
    pruefe("9 ein geheimer Name wird gelesen", P9.Charakter(), nil)
    -- KEIN WURF und KEIN WECHSEL.
    laeuft("9 Laden mit geheimem Namen", P9.Laden)
    pruefe("9 ein geheimer Name hat das Profil gewechselt",
        P9.Aktiv(), "Geheim")
    pruefe("9 Wechseln geht trotz unlesbarem Namen",
        (P9.Wechseln("Standard")), false)
    laeuft("9 Bericht mit geheimem Namen", P9.Bericht)
    w9.identitaetGeheim = nil
end

-------------------------------------------------
-- 10. Der Bericht
-------------------------------------------------
do
    local S10, w10, u10 = NeueWelt()
    Anmelden(S10, u10)
    local P10 = S10.kern.profil
    P10.Neu("Zweit")
    u10._G.SanaProfile.charaktere["Fremder - Thrall"] = "Zweit"
    local ok, zeilen = pcall(P10.Bericht)
    wahr("10 der Bericht wirft", ok)
    if ok then
        local text = table.concat(zeilen, "\n")
        wahr("10 der Bericht nennt das aktive Profil nicht",
            text:find("Standard", 1, true) ~= nil)
        wahr("10 der Bericht nennt das zweite Profil nicht",
            text:find("Zweit", 1, true) ~= nil)
        wahr("10 der Bericht nennt den Nutzer nicht",
            text:find("Fremder", 1, true) ~= nil)
        wahr("10 der Bericht sagt nicht, ob der Client es kann",
            text:find("C_EncodingUtil", 1, true) ~= nil)
    end
    -- UND DER WEG AUS DEM CHAT, wie bei "vererbung seite".
    do
        local F10 = S10.oberflaeche and S10.oberflaeche.fenster
        laeuft("10 /sana profile", u10.SlashCmdList["SANA"], "profile")
        if F10 then
            pcall(F10.Oeffnen, "aggro")
            laeuft("10 /sana profile seite", u10.SlashCmdList["SANA"],
                "profile seite")
            pruefe("10 \"profile seite\" oeffnet die Seite nicht",
                F10.Jetzt(), "profile")
        end
        if LAUT then for _, z in ipairs(zeilen) do print("   | " .. z) end end
    end
end

-------------------------------------------------
-- 11. Die Attrappe selbst -- erst das Instrument belegen
--
-- Alles oben hängt daran, dass C_EncodingUtil der Attrappe wirklich
-- umkehrbar ist und dort wirft, wo das Spiel wirft. Ein Rundlauf über
-- eine Attrappe, die bloss durchreicht, bewiese nichts.
-------------------------------------------------
do
    local E = u.C_EncodingUtil
    wahr("11 die Attrappe hat kein C_EncodingUtil", type(E) == "table")
    if type(E) == "table" then
        local probe = {a = 1, b = "zwei", c = {d = true, e = false},
                       [1] = "eins"}
        local roh = E.SerializeCBOR(probe)
        wahr("11 SerializeCBOR gab keinen Text", type(roh) == "string")
        local zurueck = E.DeserializeCBOR(roh)
        wahr("11 DeserializeCBOR gab keine Tabelle", type(zurueck) == "table")
        if type(zurueck) == "table" then
            pruefe("11 Zahl kam nicht durch", zurueck.a, 1)
            pruefe("11 Text kam nicht durch", zurueck.b, "zwei")
            pruefe("11 true kam nicht durch", zurueck.c and zurueck.c.d, true)
            pruefe("11 false kam nicht durch -- als nil verloren",
                zurueck.c and zurueck.c.e, false)
            pruefe("11 ein Zahlschluessel kam nicht durch", zurueck[1], "eins")
        end

        -- SIE WIRFT, WO DAS SPIEL WIRFT: Zyklus und 100 Ebenen.
        local zyklus = {}
        zyklus.selbst = zyklus
        wahr("11 ein Zyklus wirft nicht",
            not pcall(E.SerializeCBOR, zyklus))
        -- ... und mit ignoreSerializationErrors eben nicht.
        wahr("11 ignoreSerializationErrors wirft trotzdem",
            pcall(E.SerializeCBOR, zyklus, {ignoreSerializationErrors = true}))
        local tief = {}
        local spitze = tief
        for _ = 1, 120 do spitze.t = {} spitze = spitze.t end
        wahr("11 120 Ebenen werfen nicht", not pcall(E.SerializeCBOR, tief))

        -- Base64 hin und zurück, auch mit Fuellzeichen.
        for _, text in ipairs({"a", "ab", "abc", "abcd", "Hallo Welt!"}) do
            local kodiert = E.EncodeBase64(text)
            wahr("11 Base64 von \"" .. text .. "\" traegt fremde Zeichen",
                kodiert:find("[^A-Za-z0-9+/=]") == nil)
            pruefe("11 Base64 ist nicht umkehrbar: " .. text,
                E.DecodeBase64(kodiert), text)
        end
        pruefe("11 DecodeBase64 nimmt Unsinn an", E.DecodeBase64("!!!"), nil)
        pruefe("11 DecompressString nimmt Unverdichtetes an",
            E.DecompressString("abc"), nil)
    end
end

-------------------------------------------------
-- 12. DIE SEITE
--
-- Alles oben prüft das Modul. Ein Lauf, der nur P.Exportieren ruft,
-- prüft die Oberfläche nicht -- und eine Seite, die nur Knöpfe
-- zeigt, die nichts tun, ist genau der Zustand, aus dem 0.31.0
-- entstanden ist.
--
-- GEDRUECKT WIRD WIRKLICH. Ein Knopf, der nur gezählt wird, ist kein
-- geprueften Knopf.
-------------------------------------------------
do
    local S12, w12, u12 = NeueWelt()
    Anmelden(S12, u12)
    local P12 = S12.kern.profil
    local F12 = S12.oberflaeche and S12.oberflaeche.fenster
    wahr("12 das Fenster ist nicht geladen", type(F12) == "table")

    if type(F12) == "table" then
        laeuft("12 Fenster öffnen", F12.Umschalten, true)
        pruefe("12 die Seite profile öffnet nicht",
            F12.Oeffnen("profile"), true)
        local seite = F12.seiten and F12.seiten["profile"]
        wahr("12 die Seite profile ist nicht gebaut",
            seite ~= nil and seite.gebaut and seite.inhalt ~= nil)

        if seite and seite.inhalt then
            local function Knopf(text)
                local t = Stube.Bausteine(seite.inhalt, "knopf", text)
                return t[1] and t[1].knopf or nil
            end
            local function Druecken(text)
                local k = Knopf(text)
                if not k or not k._skripte or not k._skripte.OnClick then
                    melde("12 kein bedienbarer Knopf \"" .. text .. "\"")
                    return false
                end
                return laeuft("12 Knopf \"" .. text .. "\"",
                    k._skripte.OnClick, k)
            end

            -- DAS NAMENSFELD. Ohne es können die Knöpfe nichts
            -- anlegen -- und ein Lauf, der nur die Knöpfe drueckt,
            -- bekäme lauter "leerer Name" und sähe grün aus.
            --
            -- BEIDE FELDER SIND F.Kette, auch das für den Namen: in
            -- der kargen Welt fällt F.Feld auf einen Durchschaltknopf
            -- zurück, und ein Profilname ist nicht durchzuschalten.
            -- Unterschieden werden sie an der Marke.
            local namensfeld, kettenfeld = nil, nil
            for _, b in ipairs(Stube.Bausteine(seite.inhalt, "kasten")) do
                if b.Markieren then
                    if b.marke then namensfeld = namensfeld or b
                    else kettenfeld = kettenfeld or b end
                end
            end
            wahr("12 kein Namensfeld auf der Seite", namensfeld ~= nil)
            local function NamenTippen(text)
                if not namensfeld then return false end
                namensfeld.Setzen(text)
                return namensfeld.Text() == text
            end

            wahr("12 der Name liess sich nicht tippen", NamenTippen("Raid"))
            Druecken("Neu")
            wahr("12 der Knopf \"Neu\" hat kein Profil angelegt",
                P12.Vorhanden("Raid"))

            wahr("12 der Name liess sich nicht tippen", NamenTippen("Abzug"))
            Druecken("Kopie")
            wahr("12 der Knopf \"Kopie\" hat kein Profil angelegt",
                P12.Vorhanden("Abzug"))
            -- UND ES IST WIRKLICH EINE KOPIE, keine leere Tabelle.
            local abzug = u12._G.SanaProfile.profile["Abzug"]
            wahr("12 die Kopie der Seite ist leer",
                type(abzug) == "table" and type(abzug.rahmen) == "table")

            -- GELÖSCHT WIRD, WAS DIE AUSWAHLLISTE ZEIGT (0.148.0), nicht
            -- mehr, was im Namensfeld steht.
            local wahl = Stube.Bausteine(seite.inhalt, "liste",
                "Profil für Löschen und Export")
            local wahlListe = wahl[1] and wahl[1].liste
            wahr("12 keine Auswahlliste auf der Seite", type(wahlListe) == "table")
            if type(wahlListe) == "table" and wahlListe.Klicken then
                wahr("12 Raid ist nicht zu wählen", wahlListe:Klicken("Raid"))
            end
            Druecken("Löschen")
            pruefe("12 der Knopf \"Loeschen\" hat nichts geloescht",
                u12._G.SanaProfile.profile["Raid"], nil)

            -- EXPORT UND IMPORT UEBER DIE KNOEPFE.
            local lang = kettenfeld
            wahr("12 kein Kettenfeld auf der Seite", lang ~= nil)
            wahr("12 Namens- und Kettenfeld sind dasselbe",
                lang ~= nil and lang ~= namensfeld)
            -- DIE GRENZE IST AUFGEHOBEN. Mit der Vorgabe des Templates
            -- (250) schnitte das Feld jede Kette ab -- und das fällt
            -- erst auf, wenn ein Mitspieler sie nicht einfuegen kann.
            pruefe("12 das Kettenfeld hat eine Laengengrenze",
                lang and lang.kasten and lang.kasten._maxZeichen, 0)

            Druecken("Exportieren")
            local kette = lang and lang.Text() or ""
            wahr("12 der Knopf \"ausgeben\" hat keine Kette gelegt",
                type(kette) == "string" and #kette > 100)
            -- UND SIE IST MARKIERT, sonst muss der Nutzer sie von Hand
            -- auswaehlen -- ein Addon kann die Zwischenablage nicht
            -- beschreiben, nur markieren.
            wahr("12 die Kette wurde nicht markiert",
                lang and lang.kasten and lang.kasten._markiert == true)

            -- UND BEI JEDEM HINEINKLICKEN NEU (0.32.1). Wer einmal
            -- woanders hinklickt, verliert die Markierung -- ohne das
            -- müsste er sie von Hand ziehen. So macht es der eigene
            -- Vorgänger (ImportExport.lua:169-173).
            local eb = lang and lang.kasten
            if eb and eb._skripte then
                eb._markiert = false
                if eb._skripte.OnEditFocusGained then
                    eb._skripte.OnEditFocusGained(eb)
                end
                pruefe("12 Hineinklicken markiert nicht neu",
                    eb._markiert, true)
                eb._markiert = false
                if eb._skripte.OnMouseUp then
                    eb._skripte.OnMouseUp(eb)
                end
                pruefe("12 ein Mausklick markiert nicht neu",
                    eb._markiert, true)

                -- SOBALD DER NUTZER TIPPT, hoert das auf: ab da ist es
                -- SEINE Kette. Ohne diese Zeilen wäre ein eingefuegter
                -- Text beim nächsten Klick wieder markiert, und das
                -- nächste Zeichen loeschte ihn.
                if eb._skripte.OnTextChanged then
                    eb._skripte.OnTextChanged(eb, true)
                end
                eb._markiert = false
                if eb._skripte.OnEditFocusGained then
                    eb._skripte.OnEditFocusGained(eb)
                end
                pruefe("12 nach eigener Eingabe wird weiter markiert",
                    eb._markiert, false)

                -- Und ein SetText aus dem Code markiert auch nicht --
                -- sonst wäre jedes Auffrischen der Seite eine
                -- Markierung.
                --
                -- ERST DEN ZUSTAND HERSTELLEN: nach der Zeile darüber
                -- steht die Markierbarkeit ohnehin auf falsch, und die
                -- Behauptung praefte sich selbst. Die Gegenprobe X10
                -- blieb genau deshalb stumm.
                lang.Markieren()
                pruefe("12 Vorbedingung: nach Markieren ist es markierbar",
                    lang._markierbar, true)
                lang.Setzen("abc")
                pruefe("12 Setzen nimmt die Markierbarkeit nicht zurück",
                    lang._markierbar, false)
                eb._markiert = false
                if eb._skripte.OnEditFocusGained then
                    eb._skripte.OnEditFocusGained(eb)
                end
                pruefe("12 ein SetText aus dem Code markiert",
                    eb._markiert, false)
            end

            -- Das Feld trägt nach den Proben oben "abc" -- für den
            -- Import muss die Kette wieder hinein.
            if lang then lang.Setzen(kette) end
            local vorher = {}
            for n in pairs(u12._G.SanaProfile.profile) do vorher[n] = true end
            Druecken("Importieren")
            local neu = nil
            for n in pairs(u12._G.SanaProfile.profile) do
                if not vorher[n] then neu = n end
            end
            wahr("12 der Knopf \"uebernehmen\" hat kein Profil angelegt",
                neu ~= nil)
            if neu then
                wahr("12 das eingefuegte Profil ist leer",
                    type(u12._G.SanaProfile.profile[neu].rahmen) == "table")
            end
        end
    end
end

-------------------------------------------------
-- 13. DAS PRESET (0.81.0)
--
-- Verlangt: "mein aktuelles Profil, das auch nicht durch ein Reset
-- oder Löschen der SavedVariables gelöscht [wird], es soll als
-- Initialprofil mitgeliefert werden" -- damit neue Anwender "erstmal
-- das Preset laden, um etwas Brauchbares an der Hand zu haben".
--
--   a) es ist mitgeliefert -- auch in einer Welt OHNE jede Datenbank;
--   b) Laden legt ein NEUES Profil an, wählt es für diesen Charakter
--      und fasst das aktive nicht an;
--   c) zweimal geladen sind zwei Profile, die sich nichts teilen;
--   d) was nicht hineingehört, ist nicht drin;
--   e) nach dem nächsten Anmelden TRAEGT das Addon damit -- der ganze
--      Weg über PLAYER_LOGIN, nicht nur der Tausch;
--   f) fehlt oder stolpert die Datei, gibt es eine Meldung und keinen
--      Fehler, und die Seite zeigt den Knopf nicht;
--   g) der Knopf auf der Seite tut dasselbe.
-------------------------------------------------
do
    local S13, w13, u13 = NeueWelt()
    Anmelden(S13, u13)
    local P13 = S13.kern.profil

    -- a)
    local info = P13.Preset and P13.Preset() or nil
    wahr("13a kein Preset mitgeliefert", type(info) == "table")
    if info then
        pruefe("13a der Name", info.name, "Preset")
        wahr("13a kein Stand", type(info.stand) == "string"
            and info.stand:match("^%d%d%d%d%-%d%d%-%d%d$") ~= nil)
    end
    -- DIE DATEI SAGT, DASS SIE ERZEUGT IST -- wer sie von Hand
    -- ändert, verliert es beim nächsten Lauf des Werkzeugs.
    do
        local f = io.open(WURZEL .. "/Kern/Preset.lua")
        local kopf = f and f:read(600) or ""
        if f then f:close() end
        wahr("13a Kern/Preset.lua nennt ihr Werkzeug nicht",
            kopf:find("Werkzeug-preset.lua", 1, true) ~= nil)
    end

    -- b)
    u13._G.SanaDB._marke = "meins"
    -- IM KAMPF (0.147.0). Seit der Wechsel sofort wirkt, läge das
    -- Preset nach PresetLaden schon in SanaDB -- aufgefüllt mit den
    -- Vorgaben. Dieser Abschnitt will sehen, was das Preset SELBST
    -- trägt; im Kampf wird nur gemerkt, und es liegt unberührt in
    -- profile. Den Wechsel selbst prüft profilwechsel_dry.lua.
    w13.kampf = true
    local name, grund = P13.PresetLaden()
    pruefe("13b PresetLaden gibt nicht den Namen", name, "Preset")
    pruefe("13b PresetLaden nennt einen Grund, obwohl es ging", grund, nil)
    local pr = u13._G.SanaProfile.profile["Preset"]
    wahr("13b das Profil Preset ist nicht angelegt", type(pr) == "table")
    pruefe("13b dieser Charakter ist nicht auf das Preset gestellt",
        u13._G.SanaProfile.charaktere["Nolaf - Thrall"], "Preset")
    pruefe("13b DAS AKTIVE PROFIL WURDE ANGEFASST", u13._G.SanaDB._marke, "meins")
    pruefe("13b der Wechsel hat sofort getauscht", P13.Aktiv(), "Standard")

    if type(pr) == "table" then
        -- d) Was drin sein muss ...
        for _, k in ipairs({"vorlagen", "rahmen", "gruppe", "charaktere"}) do
            wahr("13d im Preset fehlt " .. k, type(pr[k]) == "table")
        end
        local arten = 0
        for _, v in pairs(pr.vorlagen or {}) do
            if type(v) == "table" and type(v.indikatoren) == "table"
                and #v.indikatoren > 0 then arten = arten + 1 end
        end
        wahr("13d das Preset trägt keine Indikatoren -- dann ist es"
            .. " nichts Brauchbares", arten >= 1)
        -- ... und was nicht: Rechner und Charakter.
        for _, k in ipairs({"skala", "fenster", "minimap", "designer",
                            "schriften"}) do
            pruefe("13d im Preset steht " .. k, pr[k], nil)
        end
        for r, t in pairs(pr.rahmen or {}) do
            pruefe("13d im Preset steht die Klickbelegung von " .. tostring(r),
                type(t) == "table" and t.klick or nil, nil)
        end
        -- DIE KLICK-VERERBUNG STEHT DRIN (0.168.31), und zwar für
        -- genau die Fenster, denen Sana sie von sich aus legt. Bis
        -- 0.168.30 fehlte sie, die Merker "klickGelegt" und
        -- "erbeGelegt" aber standen da -- wer das Preset lud, hatte
        -- Begleiter und Tanks ohne die Belegung der Gruppe.
        for _, r in ipairs({"gruppenbegleiter", "gruppentanks", "eigen1"}) do
            local t = pr.rahmen and pr.rahmen[r]
            if type(t) == "table" then
                pruefe("13d im Preset erbt " .. r .. " den Klick nicht von der Gruppe",
                    type(t.erbt) == "table" and t.erbt.klick or nil, "gruppe")
            end
        end
        wahr("13d das Preset kennt gruppenbegleiter nicht -- nichts geprüft",
            type(pr.rahmen) == "table" and type(pr.rahmen.gruppenbegleiter) == "table")
        pruefe("13d im Preset steht die Zauberwahl der Reichweite",
            type(pr.reichweite) == "table" and pr.reichweite.zauber or nil, nil)

        -- c) Noch einmal: ein ZWEITES Profil, und nichts geteilt.
        local name2 = P13.PresetLaden()
        pruefe("13c das zweite Laden heißt nicht Preset (2)", name2, "Preset (2)")
        local pr2 = u13._G.SanaProfile.profile["Preset (2)"]
        wahr("13c das zweite Profil fehlt", type(pr2) == "table")
        pruefe("13c das erste wurde beim zweiten Laden ersetzt",
            u13._G.SanaProfile.profile["Preset"], pr)
        if type(pr2) == "table" then
            pruefe("13c zwei geladene Presets sind EINE Tabelle", pr == pr2, false)
            pruefe("13c zwei geladene Presets teilen die Vorlagen",
                pr.vorlagen == pr2.vorlagen, false)
            local a = pr.vorlagen.gruppe and pr.vorlagen.gruppe.indikatoren
            local b = pr2.vorlagen.gruppe and pr2.vorlagen.gruppe.indikatoren
            wahr("13c keine Gruppenvorlage zum Vergleichen",
                type(a) == "table" and type(b) == "table" and a[1] and b[1])
            if type(a) == "table" and type(b) == "table" and a[1] and b[1] then
                pruefe("13c zwei geladene Presets teilen einen Indikator",
                    a[1] == b[1], false)
                local vorher = b[1].x
                a[1].x = 4711
                pruefe("13c eine Änderung am einen schlägt auf das andere durch",
                    b[1].x, vorher)
            end
        end
    end

    -- e) DAS NAECHSTE ANMELDEN, in einer frischen Welt mit genau
    --    diesen zwei SavedVariables: der ganze Weg über PLAYER_LOGIN.
    do
        local SN, wN, uN = NeueWelt()
        -- Ein frisches Laden statt der Tabellen von oben: 13c hat
        -- darin herumgeschrieben.
        local SQ, wQ, uQ = NeueWelt()
        Anmelden(SQ, uQ)
        -- Im Kampf, wie oben: getauscht wird dann beim ANMELDEN, und
        -- genau das ist dieser Abschnitt.
        wQ.kampf = true
        wahr("13e Preset nicht zu laden", SQ.kern.profil.PresetLaden() ~= nil)
        uN._G.SanaProfile = uQ._G.SanaProfile
        uN._G.SanaDB = uQ._G.SanaDB
        local indikatorenSoll = #(uQ._G.SanaProfile.profile["Preset"]
            .vorlagen.gruppe.indikatoren)
        for _, f in ipairs(wN.rahmen or {}) do
            if f._ereignisse and f._skripte and f._skripte.OnEvent then
                for _, e in ipairs({"PLAYER_LOGIN", "PLAYER_ENTERING_WORLD"}) do
                    if f._ereignisse[e] then
                        laeuft("13e " .. e .. " mit dem Preset",
                            f._skripte.OnEvent, f, e)
                    end
                end
            end
        end
        pruefe("13e nach dem Anmelden ist das Preset nicht aktiv",
            SN.kern.profil.Aktiv(), "Preset")
        local db = uN._G.SanaDB
        wahr("13e SanaDB trägt nicht das Preset",
            type(db) == "table" and type(db.vorlagen) == "table")
        -- Die Vorgaben haben aufgefüllt, was das Preset weglässt.
        wahr("13e skala wurde nicht aufgefüllt", type(db.skala) == "table")
        wahr("13e fenster wurde nicht aufgefüllt", type(db.fenster) == "table")
        -- Und die Vorlage ist die des Presets, nicht die Vorgabe.
        local VN = SN.kern.vorlage
        pruefe("13e die Gruppenvorlage ist nicht die des Presets",
            #VN.Indikatoren("gruppe"), indikatorenSoll)
        -- Das alte Profil liegt weggelegt da.
        wahr("13e das bisherige Profil ist weg",
            type(uN._G.SanaProfile.profile["Standard"]) == "table")
        -- Und der Designer baut damit.
        local FN = SN.oberflaeche and SN.oberflaeche.fenster
        if type(FN) == "table" then
            laeuft("13e Fenster öffnen", FN.Umschalten, true)
            pruefe("13e der Designer öffnet mit dem Preset nicht",
                FN.Oeffnen("designer"), true)
        end
    end

    -- g) DER KNOPF AUF DER SEITE.
    do
        local S13g, w13g, u13g = NeueWelt()
        Anmelden(S13g, u13g)
        local Fg = S13g.oberflaeche and S13g.oberflaeche.fenster
        if type(Fg) == "table" then
            laeuft("13g Fenster öffnen", Fg.Umschalten, true)
            Fg.Oeffnen("profile")
            local seite = Fg.seiten["profile"]
            local t = seite and seite.inhalt
                and Stube.Bausteine(seite.inhalt, "knopf", "Preset laden") or {}
            wahr("13g kein Knopf \"Preset laden\" auf der Seite", t[1] ~= nil)
            if t[1] and t[1].knopf and t[1].knopf._skripte then
                laeuft("13g Knopf \"Preset laden\"",
                    t[1].knopf._skripte.OnClick, t[1].knopf)
                -- Sofort aktiv (0.147.0): es liegt in SanaDB, nicht
                -- mehr in profile, und das bisherige ist weggelegt.
                pruefe("13g der Knopf hat das Preset nicht aktiviert",
                    S13g.kern.profil.Aktiv(), "Preset")
                wahr("13g das bisherige Profil ist weg",
                    type(u13g._G.SanaProfile.profile["Standard"]) == "table")
                pruefe("13g der Knopf hat nicht gewechselt",
                    u13g._G.SanaProfile.charaktere["Nolaf - Thrall"], "Preset")
            end
        end
    end

    -- f) OHNE PRESET, und mit einem, das stolpert.
    do
        local Sf, wf, uf = NeueWelt()
        Anmelden(Sf, uf)
        local Pf = Sf.kern.profil
        local echt = Sf.kern.preset
        Sf.kern.preset = nil
        pruefe("13f ohne Datei gibt es ein Preset", Pf.Preset(), nil)
        local n, g = Pf.PresetLaden()
        pruefe("13f ohne Datei wird etwas geladen", n, nil)
        wahr("13f ohne Datei kein Grund", type(g) == "string" and g ~= "")
        local Ff = Sf.oberflaeche and Sf.oberflaeche.fenster
        if type(Ff) == "table" then
            laeuft("13f Fenster öffnen", Ff.Umschalten, true)
            Ff.Oeffnen("profile")
            local seite = Ff.seiten["profile"]
            local t = seite and seite.inhalt
                and Stube.Bausteine(seite.inhalt, "knopf", "Preset laden") or {}
            pruefe("13f ohne Preset steht der Knopf trotzdem da", #t, 0)
        end
        Sf.kern.preset = {name = "Preset", stand = "2026-01-01",
            Daten = function() error("kaputt") end}
        local n2, g2 = nil, nil
        laeuft("13f ein stolperndes Preset wirft", function()
            n2, g2 = Pf.PresetLaden()
        end)
        pruefe("13f ein stolperndes Preset wird geladen", n2, nil)
        wahr("13f ein stolperndes Preset nennt keinen Grund",
            type(g2) == "string" and g2 ~= "")
        pruefe("13f ein stolperndes Preset hat ein Profil angelegt",
            uf._G.SanaProfile.profile["Preset"], nil)
        Sf.kern.preset = {name = "Preset", Daten = function() return "x" end}
        pruefe("13f ein Preset ohne Tabelle wird geladen",
            (Pf.PresetLaden()), nil)
        Sf.kern.preset = echt
    end
end

-------------------------------------------------
-- 14  DAS PRESET NEU SCHREIBEN (0.84.0)
--
-- Verlangt: "einen Schalter als Text-Option, um das Preset neu zu
-- schreiben" -- /sana preset schreiben.
--
--   a) ohne den Befehl gilt das mitgelieferte;
--   b) der Befehl legt das AKTIVE Profil kontoweit ab -- ohne das, was
--      zum Rechner oder zum Charakter gehoert;
--   c) als KOPIE: was danach am Profil geaendert wird, aendert das
--      Preset nicht;
--   d) "Preset laden" nimmt von da an das eigene, wieder als Kopie;
--   e) verwerfen bringt das mitgelieferte zurueck;
--   f) das Werkzeug baut die mitgelieferte Datei aus GENAU diesem
--      Eintrag, und beide nennen dieselben Teile.
-------------------------------------------------
do
    local gesagt = {}
    local S14, w14, u14 = NeueWelt({print = function(...)
        local t = {}
        for i = 1, select("#", ...) do t[#t + 1] = tostring((select(i, ...))) end
        gesagt[#gesagt + 1] = table.concat(t, " ")
    end})
    Anmelden(S14, u14)
    local P14 = S14.kern.profil
    local befehl = u14.SlashCmdList["SANA"]
    local function Gesagt(teil)
        for _, z in ipairs(gesagt) do
            if z:find(teil, 1, true) then return true end
        end
        return false
    end
    local function Werkzeug(inhalt)
        local pfad = os.tmpname()
        local f = assert(io.open(pfad, "w"))
        f:write(inhalt)
        f:close()
        local h = io.popen("lua5.1 " .. WURZEL .. "/Werkzeug-preset.lua " .. pfad .. " 2>/dev/null")
        local aus = h:read("*a")
        h:close()
        os.remove(pfad)
        return aus
    end

    -- a)
    pruefe("14a ohne Befehl gilt schon ein eigenes", P14.Preset().eigen, nil)
    pruefe("14a verwerfen ohne eigenes", P14.PresetVerwerfen(), false)
    laeuft("14a /sana preset", befehl, "preset")
    wahr("14a /sana preset nennt das mitgelieferte nicht", Gesagt("mitgeliefert"))
    wahr("14a /sana preset nennt den Schalter nicht", Gesagt("preset schreiben"))

    -- b)
    local db = u14._G.SanaDB
    db.deckkraft = type(db.deckkraft) == "table" and db.deckkraft or {}
    db.deckkraft._marke = "neu"
    db.reichweite = type(db.reichweite) == "table" and db.reichweite or {}
    db.reichweite.zauber = {PRIEST = 17}
    local einRahmen
    for k, r in pairs(db.rahmen or {}) do
        if type(r) == "table" then
            einRahmen = k
            r.klick = {{taste = "1", art = "spell", wert = "Heilung"}}
            r.erbt = type(r.erbt) == "table" and r.erbt or {}
            r.erbt.klick = "spieler"
        end
    end
    wahr("14b die Welt hat keinen Rahmen -- nichts geprueft", einRahmen ~= nil)
    gesagt = {}
    laeuft("14b /sana preset schreiben", befehl, "preset schreiben")
    wahr("14b der Befehl sagt nichts", Gesagt("neu geschrieben"))
    wahr("14b der Befehl verschweigt, dass die Datei bleibt", Gesagt("Dateien nicht schreiben"))
    local e = u14._G.SanaProfile.preset
    wahr("14b nichts abgelegt", type(e) == "table" and type(e.daten) == "table")
    if type(e) == "table" and type(e.daten) == "table" then
        pruefe("14b der neue Stand fehlt", e.daten.deckkraft and e.daten.deckkraft._marke, "neu")
        wahr("14b kein Stand", type(e.stand) == "string" and e.stand ~= "")
        for _, k in ipairs({"skala", "fenster", "minimap", "designer", "schriften"}) do
            pruefe("14b im Preset steht " .. k, e.daten[k], nil)
        end
        for k, r in pairs(e.daten.rahmen or {}) do
            pruefe("14b Klickbelegung von " .. tostring(k), r.klick, nil)
            -- Die Vererbung bleibt (0.168.31): wer von wem erbt, ist
            -- Aufbau und nennt keinen Zauber.
            pruefe("14b die Klick-Vererbung fehlt bei " .. tostring(k),
                r.erbt and r.erbt.klick, "spieler")
        end
        pruefe("14b die Zauberwahl der Reichweite", e.daten.reichweite.zauber, nil)
        -- DAS AKTIVE PROFIL BLEIBT GANZ.
        wahr("14b dem aktiven Profil fehlt jetzt die Klickbelegung",
            type(db.rahmen[einRahmen].klick) == "table")
        pruefe("14b dem aktiven Profil fehlt die Zauberwahl", db.reichweite.zauber.PRIEST, 17)
        pruefe("14b es gilt nicht als eigenes", P14.Preset().eigen, true)

        -- c)
        db.deckkraft._marke = "spaeter"
        pruefe("14c das Preset haengt am Profil", e.daten.deckkraft._marke, "neu")
        wahr("14c dieselbe Tabelle", e.daten.rahmen ~= db.rahmen)

        -- d)
        local name = P14.PresetLaden()
        -- Sofort aktiv (0.147.0): das geladene liegt in SanaDB.
        local geladen = name and P14.Roh(name)
        wahr("14d nicht geladen", type(geladen) == "table")
        if type(geladen) == "table" then
            pruefe("14d geladen ist nicht das eigene", geladen.deckkraft._marke, "neu")
            geladen.deckkraft._marke = "zerlegt"
            pruefe("14d das geladene Profil aendert das Preset", e.daten.deckkraft._marke, "neu")
        end
    end

    -- e)
    gesagt = {}
    laeuft("14e /sana preset verwerfen", befehl, "preset verwerfen")
    pruefe("14e der Eintrag steht noch", u14._G.SanaProfile.preset, nil)
    wahr("14e es gilt gar keines mehr", P14.Preset() ~= nil)
    pruefe("14e es gilt noch das eigene", P14.Preset() and P14.Preset().eigen, nil)
    wahr("14e der Befehl sagt nichts", Gesagt("mitgelieferte"))

    -- f) Das Werkzeug: aus einer Datei mit diesem Eintrag.
    local aus = Werkzeug('SanaDB = {deckkraft = {_marke = "beim Abmelden"}}\n'
        .. 'SanaProfile = {preset = {stand = "2026-11-11 20:30", daten = {deckkraft = {_marke = "neu"}, rahmen = {a = {klick = {1}}}}}}\n')
    wahr("14f das Werkzeug nimmt nicht den geschriebenen Stand",
        aus:find('_marke = "neu"', 1, true) ~= nil)
    wahr("14f das Werkzeug nimmt, was beim Abmelden aktiv war",
        aus:find("beim Abmelden", 1, true) == nil)
    wahr("14f das Werkzeug traegt den Stand nicht",
        aus:find('stand = "2026-11-11 20:30"', 1, true) ~= nil)
    wahr("14f das Werkzeug laesst die Klickbelegung drin", aus:find("klick", 1, true) == nil)
    wahr("14f was das Werkzeug baut, ist kein Lua", loadstring(aus) ~= nil)
    -- Ohne den Eintrag: wie bisher aus SanaDB.
    local aus2 = Werkzeug('SanaDB = {deckkraft = {_marke = "beim Abmelden"}}\nSanaProfile = {}\n')
    wahr("14f ohne Eintrag nimmt das Werkzeug SanaDB nicht",
        aus2:find("beim Abmelden", 1, true) ~= nil)
    -- DIESELBEN TEILE an beiden Stellen.
    local wf = assert(io.open(WURZEL .. "/Werkzeug-preset.lua"))
    local wt = wf:read("*a")
    wf:close()
    local liste = wt:match("local OBEN = (%b{})") or ""
    local teile = {}
    for wort in liste:gmatch('"(%a+)"') do teile[#teile + 1] = wort end
    pruefe("14f Werkzeug und Spiel nennen verschiedene Teile",
        table.concat(teile, ","), table.concat(P14.PRESET_TEILE, ","))
end

-------------------------------------------------
-- 15. JEDER CHARAKTER HAT SEIN EIGENES EINSTELLUNGSPROFIL (0.91.0)
--
-- Verlangt: "wir sollten auch noch charakterbezogene
-- Unitframe-Profile einrichten".
--
--   a) Der erste Charakter des Kontos behält "Standard".
--   b) Ein NEUER Charakter bekommt ein eigenes Profil -- als KOPIE
--      dessen, was dasteht (das Aussehen kommt mit), und was er dann
--      ändert, trifft den ersten nicht.
--   c) DIE LAGE AUS DEM FELD: vier Charaktere stehen alle auf
--      "Standard". Jeder bekommt seine Kopie, keiner verliert etwas.
--   d) Bewusst geteilt bleibt geteilt.
--   e) Nichts entsteht doppelt; die Kopie teilt keine Tabelle.
--   f) Wer sein Profil gelöscht bekommt, bekommt wieder ein eigenes.
-------------------------------------------------
do
    local function Profilzahl(u)
        local n = 0
        for _ in pairs(u._G.SanaProfile.profile) do n = n + 1 end
        return n
    end
    local function Neuanmelden(S, w, name)
        w.name = name
        S.kern.profil.Laden()
        S.kern.speicher.Laden()
    end

    -- a) und b)
    local S15, w15, u15 = NeueWelt()
    w15.name = "Erster"
    Anmelden(S15, u15)
    local P15 = S15.kern.profil
    pruefe("15a der erste Charakter behält nicht Standard", P15.Aktiv(), "Standard")
    u15._G.SanaDB._marke = "aussehen"
    u15._G.SanaDB.deckkraft.grund = 0.7

    Neuanmelden(S15, w15, "Zweiter")
    pruefe("15b der neue Charakter hat kein eigenes Profil", P15.Aktiv(), "Zweiter")
    pruefe("15b das Aussehen ist nicht mitgekommen", u15._G.SanaDB._marke, "aussehen")
    pruefe("15b eine Einstellung ist nicht mitgekommen",
        u15._G.SanaDB.deckkraft.grund, 0.7)
    wahr("15b Standard ist beim Tausch nicht weggelegt",
        type(u15._G.SanaProfile.profile["Standard"]) == "table")
    wahr("15e die Kopie teilt eine Tabelle mit Standard",
        u15._G.SanaDB.deckkraft ~= u15._G.SanaProfile.profile["Standard"].deckkraft)
    -- Was der Zweite ändert, ist seins.
    u15._G.SanaDB._marke = "zweiter"
    u15._G.SanaDB.deckkraft.grund = 0.4
    Neuanmelden(S15, w15, "Erster")
    pruefe("15b der erste Charakter steht nicht mehr auf Standard", P15.Aktiv(), "Standard")
    pruefe("15b DER ERSTE SIEHT DIE ÄNDERUNG DES ZWEITEN", u15._G.SanaDB._marke, "aussehen")
    pruefe("15b die Einstellung des Ersten ist verändert", u15._G.SanaDB.deckkraft.grund, 0.7)
    Neuanmelden(S15, w15, "Zweiter")
    pruefe("15b der Zweite hat seine Änderung verloren", u15._G.SanaDB._marke, "zweiter")

    -- e)
    local zahl = Profilzahl(u15)
    for _ = 1, 3 do
        Neuanmelden(S15, w15, "Erster")
        Neuanmelden(S15, w15, "Zweiter")
    end
    pruefe("15e beim Anmelden entstehen immer neue Profile", Profilzahl(u15), zahl)

    -- d) Bewusst geteilt.
    wahr("15d Wechseln auf Standard", (P15.Wechseln("Standard")))
    Neuanmelden(S15, w15, "Zweiter")
    pruefe("15d die bewusste Wahl wird wieder getrennt", P15.Aktiv(), "Standard")
    pruefe("15d geteilt sieht der Zweite nicht das Profil des Ersten",
        u15._G.SanaDB._marke, "aussehen")

    -- f) Gelöscht: wieder ein eigenes.
    wahr("15f Löschen des eigenen (jetzt unbenutzten) Profils",
        (P15.Loeschen("Zweiter")))
    u15._G.SanaProfile.charaktere["Zweiter - Thrall"] = nil
    u15._G.SanaProfile.eigen["Zweiter - Thrall"] = nil
    Neuanmelden(S15, w15, "Zweiter")
    pruefe("15f nach dem Löschen kein eigenes Profil", P15.Aktiv(), "Zweiter")

    -- a) NOCH EINMAL, MIT EINER DATENBANK, DIE SCHON ETWAS TRÄGT: wer
    -- Sana schon benutzt und noch nie eine Zuordnung hatte, behält
    -- "Standard" -- und bekommt keine Kopie mit seinem Namen daneben.
    -- Ohne vorhandene Daten ist der Unterschied nicht zu sehen (es
    -- gäbe nichts zu kopieren).
    do
        local S17, w17, u17 = NeueWelt({globale = {SanaDB = {_marke = "schon da"}}})
        w17.name = "Altnutzer"
        Anmelden(S17, u17)
        pruefe("15a ein Bestandsnutzer steht nicht auf Standard",
            S17.kern.profil.Aktiv(), "Standard")
        pruefe("15a seine Daten sind weg", u17._G.SanaDB._marke, "schon da")
        pruefe("15a neben Standard ist eine Kopie entstanden", Profilzahl(u17), 0)
    end

    -- c) DIE LAGE AUS DEM FELD.
    local S16, w16, u16 = NeueWelt()
    w16.name = "Alda"
    Anmelden(S16, u16)
    local P16 = S16.kern.profil
    u16._G.SanaDB._marke = "gemeinsam"
    local pr = u16._G.SanaProfile
    pr.charaktere = {["Alda - Thrall"] = "Standard", ["Bero - Thrall"] = "Standard",
                     ["Cuno - Thrall"] = "Standard", ["Dara - Thrall"] = "Standard"}
    pr.eigen = nil
    local gesehen = {}
    for _, name in ipairs({"Bero", "Alda", "Cuno", "Dara"}) do
        Neuanmelden(S16, w16, name)
        local aktiv = P16.Aktiv()
        wahr("15c " .. name .. " teilt sein Profil noch (" .. aktiv .. ")",
            gesehen[aktiv] == nil)
        gesehen[aktiv] = name
        pruefe("15c " .. name .. " hat beim Trennen seine Einstellungen verloren",
            u16._G.SanaDB._marke, "gemeinsam")
        u16._G.SanaDB._eigen = name
    end
    for _, name in ipairs({"Bero", "Alda", "Cuno", "Dara"}) do
        Neuanmelden(S16, w16, name)
        pruefe("15c " .. name .. " sieht die Änderung eines anderen",
            u16._G.SanaDB._eigen, name)
    end
    local aufStandard = 0
    for _, p in pairs(pr.charaktere) do
        if p == "Standard" then aufStandard = aufStandard + 1 end
    end
    pruefe("15c auf Standard stehen", aufStandard, 1)
    pruefe("15c Bero heißt nicht nach sich", pr.charaktere["Bero - Thrall"], "Bero")
    -- JEDES PROFIL STEHT GENAU EINMAL in der Datei: das aktive in
    -- SanaDB, die anderen in profile.
    pruefe("15c das aktive Profil steht doppelt", pr.profile[P16.Aktiv()], nil)
    pruefe("15c Zahl der weggelegten Profile", Profilzahl(u16), 3)

    wahr("15 der Bericht nennt die Regel nicht",
        table.concat(P16.Bericht(), "\n"):find("eigenes Profil", 1, true) ~= nil)
end

-------------------------------------------------
-- 16. DIE AUSWAHLLISTE FÜR LÖSCHEN UND EXPORT (0.148.0)
--     Gemeldet mit Bild (0.147.1): "das Löschen von Profilen scheint
--     nicht zu funktionieren" -- der Knopf löschte, was im Namensfeld
--     stand, und das war leer. Dann verlangt: "dann bitte diese Liste
--     auch als Auswahlliste für die Auswahl der zu löschenden oder
--     exportierenden Profile".
-------------------------------------------------
do
    local S16, w16, u16 = NeueWelt()
    Anmelden(S16, u16)
    local P16 = S16.kern.profil
    local F16 = S16.oberflaeche and S16.oberflaeche.fenster
    if type(F16) == "table" and not KARG then
        F16.Umschalten(true)
        F16.Oeffnen("profile")
        local inhalt = F16.seiten["profile"].inhalt
        local function Knopf(text)
            local t = Stube.Bausteine(inhalt, "knopf", text)
            return t[1] and t[1].knopf
        end
        -- Alles, was die Seite an Text zeigt.
        local function Text()
            local z = {}
            local function Lauf(b)
                for _, st in ipairs(b._sanaBausteine or {}) do
                    for _, feld in pairs(st) do
                        if type(feld) == "table" and type(feld._text) == "string" then
                            z[#z + 1] = feld._text
                        end
                    end
                    for _, fach in ipairs(st._sanaFaecher or {}) do Lauf(fach) end
                end
            end
            Lauf(inhalt)
            return table.concat(z, "\n")
        end
        local weg, aus = Knopf("Löschen"), Knopf("Exportieren")
        local wahl = Stube.Bausteine(inhalt, "liste", "Profil für Löschen und Export")
        local liste = wahl[1] and wahl[1].liste
        wahr("16 kein Knopf Löschen", type(weg) == "table")
        wahr("16 kein Knopf Exportieren", type(aus) == "table")
        wahr("16 keine Auswahlliste", type(liste) == "table")
        pruefe("16 genau eine Auswahlliste", #wahl, 1)
        -- Löschen, Exportieren und Importieren stehen in EINER Reihe zu dritt.
        pruefe("16 Neu und Kopie stehen noch da",
            (Knopf("Neu") and Knopf("Kopie des aktiven")) and true or false, true)
        if type(weg) == "table" and type(liste) == "table" and liste.Klicken then
            -- a) Am Anfang steht die Auswahl auf dem aktiven: Löschen
            --    sagt, was zu tun ist -- und löscht nichts.
            weg._skripte.OnClick(weg)
            pruefe("16a das aktive wurde gelöscht", P16.Aktiv(), "Standard")
            wahr("16a die alte Meldung \"gibt es nicht\" steht da",
                Text():find("gibt es nicht", 1, true) == nil)
            -- b) Wählen und löschen. Das Namensfeld spielt keine Rolle.
            P16.Neu("Raid"); P16.Neu("Alt"); P16.Neu("Preset (2)")
            F16.Alles(inhalt)
            wahr("16b Raid ist nicht zu wählen", liste:Klicken("Raid"))
            pruefe("16b das Wählen hat gewechselt", P16.Aktiv(), "Standard")
            weg._skripte.OnClick(weg)
            pruefe("16b Raid nicht gelöscht", P16.Vorhanden("Raid"), false)
            wahr("16b keine Meldung", Text():find("Gelöscht: Raid", 1, true) ~= nil)
            pruefe("16b Alt wurde mitgelöscht", P16.Vorhanden("Alt"), true)
            -- c) Danach steht die Auswahl wieder auf dem aktiven: ein
            --    zweiter Druck löscht NICHT das nächste Profil.
            weg._skripte.OnClick(weg)
            pruefe("16c ein zweiter Druck hat weitergelöscht",
                P16.Vorhanden("Alt") and P16.Vorhanden("Preset (2)"), true)
            -- d) Ein Name mit Klammer ist wählbar.
            wahr("16d \"Preset (2)\" ist nicht zu wählen", liste:Klicken("Preset (2)"))
            weg._skripte.OnClick(weg)
            pruefe("16d \"Preset (2)\" nicht gelöscht", P16.Vorhanden("Preset (2)"), false)
            -- e) Das aktive, ausdrücklich gewählt: mit dem Hinweis.
            P16.Wechseln("Alt")
            liste:Klicken("Alt")
            weg._skripte.OnClick(weg)
            pruefe("16e das aktive wurde gelöscht", P16.Aktiv(), "Alt")
            wahr("16e kein Hinweis beim aktiven",
                Text():find("erst oben ein anderes wählen", 1, true) ~= nil)
            -- f) Standard bleibt.
            liste:Klicken("Standard")
            weg._skripte.OnClick(weg)
            wahr("16f Standard wurde gelöscht", P16.Vorhanden("Standard"))
            wahr("16f keine Meldung zu Standard",
                Text():find("Standard bleibt", 1, true) ~= nil)
            -- g) EXPORTIERT WIRD DAS GEWÄHLTE, nicht das aktive.
            if P16.Kann() and type(aus) == "table" then
                u16._G.SanaProfile.profile["Standard"]._marke = "ausStandard"
                u16._G.SanaDB._marke = "ausAlt"
                liste:Klicken("Standard")
                aus._skripte.OnClick(aus)
                local feld
                for _, b in ipairs(Stube.Bausteine(inhalt, "kasten")) do
                    if b.Markieren and not b.marke then feld = feld or b end
                end
                local kette = feld and feld.Text() or ""
                wahr("16g keine Kette", type(kette) == "string" and #kette > 50)
                local neu = P16.Einfuegen(kette)
                wahr("16g die Kette ist nicht einzufügen", type(neu) == "string")
                if type(neu) == "string" then
                    pruefe("16g exportiert wurde nicht das Gewählte",
                        P16.Roh(neu)._marke, "ausStandard")
                end
                wahr("16g die Meldung nennt das Profil nicht",
                    Text():find("Profil \"Standard\": Kette steht unten", 1, true) ~= nil)
            end
        end
    end
end

-------------------------------------------------
-- 17. DIE KETTE STEHT IN EINEM GRÖSSEREN FELD (0.148.1)
--     Verlangt: "den Profilexport/-Import kann doch sicherlich eine
--     größere Textbox sein".
-------------------------------------------------
do
    local S17, w17, u17 = NeueWelt()
    Anmelden(S17, u17)
    local F17 = S17.oberflaeche and S17.oberflaeche.fenster
    if type(F17) == "table" then
        F17.Umschalten(true)
        F17.Oeffnen("profile")
        local inhalt = F17.seiten["profile"].inhalt
        local namensfeld, feld
        for _, b in ipairs(Stube.Bausteine(inhalt, "kasten")) do
            if b.Markieren then
                if b.marke then namensfeld = namensfeld or b else feld = feld or b end
            end
        end
        wahr("17 kein Kettenfeld", type(feld) == "table")
        if type(feld) == "table" then
            pruefe("17 Zeilen", feld.zeilen, 6)
            wahr("17 kein Rollrahmen", type(feld.rollfeld) == "table")
            pruefe("17 Art des Rollrahmens", feld.rollfeld and feld.rollfeld._art, "ScrollFrame")
            pruefe("17 die EditBox hängt nicht im Rollrahmen",
                feld.kasten._eltern, feld.rollfeld)
            -- Höhe: sechs Zeilen zu 12, acht Luft im Feld, vier darunter.
            local hoch = 6 * F17.KETTE_ZEILENHOEHE + 8
            wahr("17 der Rollrahmen ist nicht " .. hoch .. " hoch: "
                .. tostring(feld.rollfeld:GetHeight()),
                math.abs(feld.rollfeld:GetHeight() - hoch) < 1)
            wahr("17 der Baustein ist nicht höher als eine Zeile: "
                .. tostring(feld:GetHeight()), feld:GetHeight() > hoch)
            -- Das Namensfeld bleibt einzeilig.
            pruefe("17 das Namensfeld ist mehrzeilig", namensfeld and namensfeld.zeilen, 1)
            pruefe("17 das Namensfeld hat einen Rollrahmen",
                namensfeld and namensfeld.rollfeld, nil)
            -- ROLLEN: geklemmt zwischen 0 und dem Rollbereich.
            local rf = feld.rollfeld
            local stand, weit = 0, 100
            rf.GetVerticalScroll = function() return stand end
            rf.GetVerticalScrollRange = function() return weit end
            rf.SetVerticalScroll = function(_, v) stand = v end
            local rad = rf._skripte.OnMouseWheel
            wahr("17 kein Mausrad", type(rad) == "function")
            if rad then
                rad(rf, 1)
                pruefe("17 über den Anfang hinaus gerollt", stand, 0)
                rad(rf, -1)
                pruefe("17 ein Schritt nach unten", stand, 2 * F17.KETTE_ZEILENHOEHE)
                for _ = 1, 20 do rad(rf, -1) end
                pruefe("17 über das Ende hinaus gerollt", stand, weit)
            end
            -- DER CURSOR BLEIBT IM BILD.
            local cursor = feld.kasten._skripte.OnCursorChanged
            wahr("17 kein OnCursorChanged", type(cursor) == "function")
            if cursor then
                stand = 50
                cursor(feld.kasten, 0, -10, 2, 12)   -- Zeile bei 10..22: darüber
                pruefe("17 der Cursor oben zieht nicht nach", stand, 10)
                cursor(feld.kasten, 0, -150, 2, 12)  -- Zeile bei 150..162: darunter
                pruefe("17 der Cursor unten zieht nicht nach", stand, math.min(weit, 162 - hoch))
                local vorher = stand
                cursor(feld.kasten, 0, -(vorher + 20), 2, 12)   -- im Bild
                pruefe("17 ein Cursor im Bild rollt", stand, vorher)
            end
            -- Ein neuer Text fängt oben an.
            stand = 40
            feld.Setzen("abc")
            pruefe("17 Setzen rollt nicht nach oben", stand, 0)
            pruefe("17 Setzen schreibt nicht", feld.Text(), "abc")
            -- Ein Klick in die leere Fläche setzt den Cursor ins Feld.
            wahr("17 kein Klick auf die Fläche", type(rf._skripte.OnMouseDown) == "function")
            -- Und ein Umbruch in der Kette schadet dem Import nicht.
            local P17 = S17.kern.profil
            if P17.Kann() then
                local kette = P17.Exportieren()
                local halb = math.floor(#kette / 2)
                local neu = P17.Einfuegen(kette:sub(1, halb) .. "\n" .. kette:sub(halb + 1))
                wahr("17 eine umbrochene Kette ist nicht einzufügen", type(neu) == "string")
            end
        end
    end
end

print("---- profil_dry: " .. (fehler == 0 and "alles gut"
    or (fehler .. " Fehler")))
os.exit(fehler > 0 and 1 or 0)
