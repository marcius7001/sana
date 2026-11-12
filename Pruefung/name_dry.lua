--[==[
Trockenlauf 0.41.0: Vor- und Nachname (W.Name).

DIE SCHAERFSTE BEHAUPTUNG steht in Abschnitt 2: der zusammengesetzte
Name trägt DEN TRENNER DES CLIENTS. Die Attrappe stellt dafür mit
Absicht ein auffaelliges Zeichen ("~") statt eines Leerzeichens -- im
Spiel kommt der Trenner aus
Constants.CharacterNameSeparatorConsts.CHARACTERNAME_SURNAME_SEPARATOR,
und dessen Wert steht in KEINEM der beiden Quellbaeume. Findet der Lauf
das Zeichen wieder, hat Sana den Client gefragt; stuende im Code ein
hingeschriebenes Leerzeichen, wäre die Zeile rot.

DIE ZWEITSCHAERFSTE steht in Abschnitt 3: auf einem Client OHNE
Nachnamen darf der zweite Rückgabewert NICHT angehängt werden -- dort
ist es der Realm, und "Nolaf-Onyxia" auf jedem Rahmen wäre genau der
Fehler, den die Vorgabe "Code anderer Plattformversionen nicht einfach
übernehmen" verhindern soll.

Umgebungsvariablen: TOC, KARG.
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

-------------------------------------------------
-- 1. Ohne zweiten Wert bleibt alles, wie es war
--
-- Der Instrumentbeleg für alles Weitere: trägt UnitName nur einen
-- Wert, kommt genau der heraus. Ohne diese Zeile könnte Abschnitt 2
-- nichts unterscheiden.
-------------------------------------------------
do
    local S, w, u = NeueWelt()
    local W = S.kern.werte
    wahr("1 W.Name fehlt", type(W.Name) == "function")
    pruefe("1 ohne zweiten Wert nicht der Vorname", W.Name("player"), "Nolaf")
    pruefe("1 der Client meldet faelschlich Nachnamen",
        S.kern.kann.nachnamen, false)
end

-------------------------------------------------
-- 2. FOREVER: Vorname UND Nachname, mit DEM TRENNER DES CLIENTS
-------------------------------------------------
do
    local S, w, u = NeueWelt({nameZweit = "Sturmklinge", nachnamen = true})
    local W = S.kern.werte
    local SEP = u._G.Constants.CharacterNameSeparatorConsts
        .CHARACTERNAME_SURNAME_SEPARATOR

    pruefe("2 der Client meldet keine Nachnamen", S.kern.kann.nachnamen, true)
    pruefe("2 der Nachname fehlt", W.Name("player"),
        "Nolaf" .. SEP .. "Sturmklinge")

    -- UND ZWAR UEBER DEN CLIENT GEFUEGT. Stuende in Sana ein
    -- hingeschriebenes Leerzeichen, käme "Nolaf Sturmklinge" heraus
    -- und diese Zeile wäre rot. Der Trenner der Attrappe ist mit
    -- Absicht kein Leerzeichen.
    wahr("2 der Trenner des Clients steht nicht im Namen",
        W.Name("player"):find(SEP, 1, true) ~= nil)
    wahr("2 Sana hat ein Leerzeichen hingeschrieben statt zu fragen",
        W.Name("player"):find(" ", 1, true) == nil)

    -- Und der Namensindikator zeigt ihn auch WIRKLICH an -- nicht nur
    -- W.Name gibt ihn her.
    local G = S.rahmen.gruppe
    G.Aufbauen()
    local knopf = G.knoepfe and G.knoepfe[1]
    wahr("2 kein Knopf", type(knopf) == "table")
    if type(knopf) == "table" then
        S.rahmen.knopf.Auffrischen(knopf, "name")
        local region = nil
        for _, e in ipairs(knopf.teile.indikatoren or {}) do
            if e.eintrag and e.eintrag.quelle == "name" then
                region = e.teil and e.teil.region
            end
        end
        wahr("2 kein Namensindikator", region ~= nil)
        if region then
            pruefe("2 der Rahmen zeigt den Nachnamen nicht", region._text,
                "Nolaf" .. SEP .. "Sturmklinge")
        end
    end
end

-------------------------------------------------
-- 3. MIDNIGHT: der zweite Wert ist der REALM und bleibt weg
--
-- Dieselbe Welt, nur mit der Mainline-Fassung des Namensbauers. Hängte
-- Sana den zweiten Wert blind an, stuende hier "Nolaf-Onyxia".
-------------------------------------------------
do
    local S, w, u = NeueWelt({nameZweit = "Onyxia", nachnamen = false})
    local W = S.kern.werte
    pruefe("3 der Realm wird angehängt", W.Name("player"), "Nolaf")
    pruefe("3 der Client meldet faelschlich Nachnamen",
        S.kern.kann.nachnamen, false)
end

-------------------------------------------------
-- 4. EIN CLIENT OHNE NameUtil
--
-- Kein erfundener Fall: im Midnight-Quellbaum (120005) fehlt
-- NameUtil.lua vollständig, es steht nicht einmal in der TOC von
-- Blizzard_FrameXMLUtil. Dann bleibt es beim ersten Wert.
-------------------------------------------------
do
    local S, w, u = NeueWelt({nameZweit = "Sturmklinge", nachnamen = true,
        ohneNameUtil = true})
    local W = S.kern.werte
    pruefe("4 ohne NameUtil fehlt der Rückfall", W.Name("player"), "Nolaf")
    pruefe("4 ohne NameUtil meldet der Client Nachnamen",
        S.kern.kann.nachnamen, false)
    -- Und es WIRFT nicht -- ein Addon, das an einer fehlenden
    -- FrameXML-Tabelle stirbt, ist auf dem nächsten Client kaputt.
    local ok = pcall(W.Name, "player")
    pruefe("4 W.Name wirft ohne NameUtil", ok, true)
end

-------------------------------------------------
-- 5. EIN GEHEIMER NAME wird ROH durchgereicht
--
-- Die Hausregel von Kern/Werte.lua: lieber eine Anzeige, die
-- stehenbleibt, als eine, die im Kampf leer fällt. Und kein Vergleich
-- auf einem Geheimwert -- der wirft.
-------------------------------------------------
do
    local S, w, u = NeueWelt({nameZweit = "Sturmklinge", nachnamen = true})
    local W = S.kern.werte
    w.name = "GEHEIM"
    local ok, raus = pcall(W.Name, "player")
    pruefe("5 W.Name wirft auf einem geheimen Namen", ok, true)
    pruefe("5 der geheime Name wird nicht durchgereicht", raus, "GEHEIM")
    w.name = "Nolaf"
end

-------------------------------------------------
-- 6. DER BEISPIELWERT DES DESIGNERS wächst mit
--
-- Die Regel steht in Rahmen/Indikator.lua: die Beispielwerte müssen
-- in der Breite dem echten Inhalt entsprechen, sonst schätzt man im
-- Designer die Größe falsch ein. Auf einem Client mit Nachnamen ist
-- "Nolaf" dafür zu kurz.
-------------------------------------------------
do
    local S1 = NeueWelt()
    local kurz = S1.rahmen.indikator.Beispiel("name")
    local S2, w2, u2 = NeueWelt({nameZweit = "Sturmklinge", nachnamen = true})
    local lang = S2.rahmen.indikator.Beispiel("name")
    local SEP = u2._G.Constants.CharacterNameSeparatorConsts
        .CHARACTERNAME_SURNAME_SEPARATOR

    pruefe("6 ohne Nachnamen ist das Beispiel nicht der Vorname", kurz,
        "Nolaf")
    wahr("6 mit Nachnamen wächst das Beispiel nicht", #lang > #kurz)
    wahr("6 das Beispiel trägt den Trenner des Clients nicht",
        lang:find(SEP, 1, true) ~= nil)
    wahr("6 im Beispiel steht ein hingeschriebenes Leerzeichen",
        lang:find(" ", 1, true) == nil)
end

print("---- name_dry: " .. (fehler == 0 and "alles gut"
    or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
