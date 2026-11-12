--[==[
Trockenlauf 0.68.0: Rad und Tastatur als Klickzauber
(Klick/Klickzauber.lua, Rahmen/Knopf.xml).

DIE SCHAERFSTE BEHAUPTUNG steht in Abschnitt 3: nach dem _onenter
TRAEGT DER KNOPF DIE BINDUNG, und nach dem _onleave ist sie weg.
Gemessen wird nicht, dass ein Schnipsel am Knopf steht -- das waere
Buchfuehrung, und genau die Buchfuehrung war der Fehler von 0.66.1 --
sondern was nach dem Ereignis wirklich gebunden ist.

DIE ZWEITSCHAERFSTE steht in Abschnitt 2: eine echte Maustaste geht
WEITER UEBER DEN PRAEFIX ("shift-type3") und bekommt KEINE Bindung,
Rad und Tastatur gehen ueber den SUFFIX ("type-shiftSCROLLUP"). Zwei
Wege, eine Weiche -- und ohne diese Behauptung koennte die Weiche
stillschweigend beide auf denselben Weg schicken, womit die
Maustasten aufhoerten zu wirken.

DIE DRITTE steht in Abschnitt 5: ohne Schnipsel wird NICHTS gesetzt.
Auf Forever nimmt SecureHandlerExecute einen Schnipsel klaglos an und
tut nichts; eine Einstellung, die dort stehen bleibt, waere eine
Einstellung, die nie ausloest.

WAS DIESER LAUF NICHT BEWEISEN KANN: dass Blizzard den Klick, der mit
dem virtuellen Knopfnamen ankommt, auf dem SUFFIX-Attribut findet
(SecureButton_GetModifiedAttribute stellt den Praefix aus dem
Tastenzustand voran). Der Rueckfall der dreiteiligen
GetAttribute-Form ist nicht dokumentiert; die Belege stehen im
Kommentar in Klick/Klickzauber.lua an der Weiche. Die Stube bildet
GetModifiedAttribute nicht nach -- eine Attrappe, die eine
undokumentierte Rueckfallkette erfindet, wuerde pruefen, was sie
selbst behauptet.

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

local function Anmelden(S)
    S.kern.profil.Laden()
    S.kern.klickprofil.Laden()
    S.kern.speicher.Laden()
end

-- Ein Knopf mit einer Belegung, die GENAU aus den uebergebenen Zeilen
-- besteht. Ueber die Liste des Profils gesetzt, nicht ueber
-- Z.Hinzufuegen: die Vorgabezeilen wuerden sonst mitzaehlen und jede
-- Behauptung ueber "genau dieses Attribut" verwaessern.
local function Knopf(zeilen, zusatz)
    local S, w, u = NeueWelt(zusatz)
    Anmelden(S)
    local db = u._G.SanaDB["rahmen"]["gruppe"]["klick"]
    db["gefuellt"] = true
    db["liste"] = zeilen
    local G = S.rahmen.gruppe
    G.Aufbauen()
    S.klick.AlleAnwenden()
    return G.knoepfe[1], S, u
end

local S0 = NeueWelt()
wahr("0 Klick/Klickzauber.lua nicht geladen", type(S0.klick) == "table")
if type(S0.klick) ~= "table" then
    print("---- bindung_dry: " .. fehler .. " Fehler")
    os.exit(1)
end
local Z0 = S0.klick

-- KANN DIESE WELT SCHNIPSEL? (0.70.0)
--
-- In der KARGEN Welt (KARG=1) gibt es SecureHandlerBaseTemplate nicht,
-- und CreateFrame WIRFT dann -- genau wie im Spiel ("Couldn't find
-- inherited node"). K.schnipsel ist dort also zu Recht false, und Sana
-- darf nichts binden.
--
-- DIE ABSCHNITTE 3, 4 UND 4b GELTEN DORT NICHT. Sie werden aber nicht
-- stumm uebersprungen -- das waere die Falle "eine Behauptung, die gar
-- nicht gestellt wird, ist gruen". Stattdessen steht in jedem das
-- GEGENTEIL: ohne Schnipsel ist nichts gesetzt und nichts gebunden.
--
-- GEFUNDEN HAT DAS DER WELTENLAUF, und zwar vier Fassungen zu spaet:
-- er war seit 0.68.0 nicht mehr gefahren. Die Auslieferung verlangt
-- ihn, und das Ueberspringen hat genau den Fall verdeckt, fuer den
-- K.schnipsel ueberhaupt gebaut wurde.
local MIT_SCHNIPSEL = S0.kern.kann.schnipsel and true or false

-------------------------------------------------
-- 0. DAS DATENMODELL
--
-- Sieben Tasten, und die zwei Radrichtungen sind Zeichenketten. Eine
-- Zahl waere eine Klicktaste, und dann wuerde die Weiche in Setzen()
-- sie auf den Praefixweg schicken.
-------------------------------------------------
do
    pruefe("0 nicht sieben Tasten", #Z0.TASTEN, 7)
    pruefe("0 SCROLLUP ist keine Taste", Z0.IstTaste("SCROLLUP"), true)
    pruefe("0 SCROLLDOWN ist keine Taste", Z0.IstTaste("SCROLLDOWN"), true)
    -- EINE BELIEBIGE TASTE gilt auch, ohne in der Liste zu stehen --
    -- das war verlangt ("sowie jede beliebige Taste").
    pruefe("0 F ist keine Taste", Z0.IstTaste("F"), true)
    pruefe("0 NUMPAD1 ist keine Taste", Z0.IstTaste("NUMPAD1"), true)
    -- UND DIE GRENZEN: eine leere Zeichenkette ist keine Taste, sonst
    -- waere eine halbfertige Zeile eine gueltige Belegung.
    pruefe("0 die leere Taste gilt", Z0.IstTaste(""), false)
    pruefe("0 nil gilt als Taste", Z0.IstTaste(nil), false)
    pruefe("0 eine Tabelle gilt als Taste", Z0.IstTaste({}), false)

    pruefe("0 Tastenart(3)", Z0.Tastenart(3), "maus")
    pruefe("0 Tastenart(SCROLLUP)", Z0.Tastenart("SCROLLUP"), "rad")
    pruefe("0 Tastenart(F)", Z0.Tastenart("F"), "tastatur")

    -- DER VIRTUELLE NAME: der Vorsatz OHNE Bindestriche davor. Mit
    -- Bindestrich waere es "shift-SCROLLUP", und ein ":" oder "-" im
    -- Namen bricht RestrictedFrames.lua:553.
    pruefe("0 VirtuellerName(shift-, SCROLLUP)",
        Z0.VirtuellerName("shift-", "SCROLLUP"), "shiftSCROLLUP")
    pruefe("0 VirtuellerName(alt-ctrl-shift-, F)",
        Z0.VirtuellerName("alt-ctrl-shift-", "F"), "altctrlshiftF")
    pruefe("0 VirtuellerName(ohne Vorsatz)",
        Z0.VirtuellerName("", "SCROLLDOWN"), "SCROLLDOWN")

    -- DER ANZEIGETEXT, seit 0.69.0. Er ersetzt zwei Auswahllisten,
    -- also ist er das EINZIGE, was dem Nutzer sagt, was belegt ist --
    -- eine ungedeckte Anzeige waere hier schlimmer als sonst. Zwei
    -- Gegenproben ("der Vorsatz faellt aus dem Text", "eine unbelegte
    -- Zeile zeigt keinen Text") liefen ohne diesen Block still durch.
    pruefe("0 Belegungstext mit Vorsatz",
        Z0.Belegungstext("shift-", 1), "Umsch + Links")
    pruefe("0 Belegungstext mit Vorsatz und Rad",
        Z0.Belegungstext("alt-ctrl-", "SCROLLUP"), "Alt+Strg + Rad hoch")
    -- OHNE VORSATZ STEHT NUR DIE TASTE DA: "ohne + Links" waere kein
    -- Satz, und VORSAETZE.text sagt fuer "" eben "ohne".
    pruefe("0 Belegungstext ohne Vorsatz",
        Z0.Belegungstext("", 3), "Mitte")
    -- EINE FREIE TASTE NENNT SICH SELBST -- sie steht in keiner Liste.
    pruefe("0 Belegungstext einer freien Taste",
        Z0.Belegungstext("shift-", "NUMPAD1"), "Umsch + NUMPAD1")
    -- UND EINE UNBELEGTE ZEILE SAGT ES. Ein leerer Knopf waere nicht
    -- zu verstehen und im Designer nicht anzufassen.
    pruefe("0 Belegungstext ohne Taste",
        Z0.Belegungstext("", nil), "nicht belegt")
    pruefe("0 Belegungstext mit leerer Taste",
        Z0.Belegungstext("shift-", ""), "nicht belegt")

    -- DIE BINDUNGSZEICHENKETTE: gross, mit Bindestrichen, und das Rad
    -- heisst dort MOUSEWHEELUP -- nicht SCROLLUP.
    pruefe("0 Bindung(shift-, SCROLLUP)",
        Z0.Bindung("shift-", "SCROLLUP"), "SHIFT-MOUSEWHEELUP")
    pruefe("0 Bindung(, SCROLLDOWN)",
        Z0.Bindung("", "SCROLLDOWN"), "MOUSEWHEELDOWN")
    pruefe("0 Bindung(alt-ctrl-shift-, F)",
        Z0.Bindung("alt-ctrl-shift-", "F"), "ALT-CTRL-SHIFT-F")
end

-------------------------------------------------
-- 1. DER SCHNIPSEL
--
-- Gemessen am TEXT, weil der Text das ist, was der Client ausfuehrt.
-------------------------------------------------
do
    local s = Z0.Schnipsel({{taste = "SCROLLUP", vorsatz = "shift-",
        art = "zauber", zauber = 61295}})
    wahr("1 der Schnipsel bindet nicht SHIFT-MOUSEWHEELUP",
        s:find('SetBindingClick(true, "SHIFT-MOUSEWHEELUP", self, "shiftSCROLLUP")',
            1, true) ~= nil)

    -- EINE MAUSTASTE GEHOERT NICHT IN DEN SCHNIPSEL: sie kommt ohne
    -- Bindung an. Eine Bindung darauf wuerde den gewoehnlichen Klick
    -- umlenken.
    pruefe("1 eine Maustaste steht im Schnipsel",
        Z0.Schnipsel({{taste = 1, vorsatz = "", art = "ziel"}}), "")

    -- ZWEI ZEILEN AUF DERSELBEN TASTE GEBEN EINE BINDUNG. Zweimal
    -- dieselbe Bindung zu setzen waere nicht falsch, aber der
    -- Schnipsel ist der Text, den der Client parst.
    local z = Z0.Schnipsel({
        {taste = "SCROLLUP", vorsatz = "", art = "ziel"},
        {taste = "SCROLLUP", vorsatz = "", art = "fokus"},
    })
    local n = 0
    for _ in z:gmatch("SetBindingClick") do n = n + 1 end
    pruefe("1 zwei Zeilen geben nicht eine Bindung", n, 1)

    -- UND ZWEI VERSCHIEDENE VORSAETZE GEBEN ZWEI. Sonst koennte die
    -- Entdopplung ueber die Taste allein gehen und den Vorsatz
    -- verschlucken.
    local z2 = Z0.Schnipsel({
        {taste = "SCROLLUP", vorsatz = "", art = "ziel"},
        {taste = "SCROLLUP", vorsatz = "shift-", art = "fokus"},
    })
    local n2 = 0
    for _ in z2:gmatch("SetBindingClick") do n2 = n2 + 1 end
    pruefe("1 zwei Vorsaetze geben nicht zwei Bindungen", n2, 2)

    -- DAS ENTKOMMEN. Eine Taste mit Anfuehrungszeichen zerbricht ein
    -- Lua-Literal -- und dann ist der ganze Schnipsel kein Lua mehr
    -- und BINDET NICHTS, auch nicht die anderen Zeilen. Der eigene
    -- Vorgänger hat dafuer zwei Sonderzweige;
    -- %q erledigt beide und alles weitere.
    for _, taste in ipairs({'"', "\\", "'"}) do
        local sx = Z0.Schnipsel({{taste = taste, vorsatz = "", art = "ziel"}})
        wahr("1 Schnipsel mit Taste " .. taste .. " ist kein Lua",
            loadstring("local self = nil\n" .. sx) ~= nil)
    end
end

-------------------------------------------------
-- 2. DIE WEICHE AM ATTRIBUTNAMEN
-------------------------------------------------
do
    local k = Knopf({
        {taste = 3, vorsatz = "shift-", art = "fokus"},
        {taste = "SCROLLUP", vorsatz = "shift-", art = "ziel"},
        {taste = "F", vorsatz = "", art = "menue"},
    })
    wahr("2 kein Knopf gebaut", type(k) == "table")
    if type(k) == "table" then
        -- Die Maustaste: Vorsatz als PRAEFIX.
        pruefe("2 die Maustaste steht nicht auf shift-type3",
            k:GetAttribute("shift-type3"), "focus")
        pruefe("2 die Maustaste steht auch im Suffix",
            k:GetAttribute("type-shift3"), nil)

        -- Das Rad: alles in den SUFFIX.
        -- "ziel" AUF DEM RAD IST SEIT 0.90.3 EIN MAKRO: Blizzards
        -- Handler laesst "target" nur auf dem blossen Linksklick durch
        -- (Abschnitt 12). Der NAME des Attributs ist, worum es hier
        -- geht -- und der ist derselbe.
        pruefe("2 das Rad steht nicht auf type-shiftSCROLLUP",
            k:GetAttribute("type-shiftSCROLLUP"), "macro")
        pruefe("2 das Rad steht auch im Praefix",
            k:GetAttribute("shift-typeSCROLLUP"), nil)

        -- Die Tastatur ebenso.
        pruefe("2 die Taste F steht nicht auf type-F",
            k:GetAttribute("type-F"), "togglemenu")

        -- UND DER MAKROTEXT EINER MAUSTASTE GEHT DEN PRAEFIXWEG. Ohne
        -- diese Behauptung bliebe die Weiche in Dazu() ungedeckt: eine
        -- Gegenprobe, die sie auf den Suffixweg zwang, lief hier still
        -- durch, weil nur "type" gemessen wurde -- und ein Typ, dessen
        -- Makrotext woanders liegt, wirkt nichts.
        local km = Knopf({
            {taste = 2, vorsatz = "alt-", art = "zauber", zauber = 2061},
        })
        pruefe("2 der Zauber steht nicht auf alt-type2",
            km:GetAttribute("alt-type2"), "macro")
        wahr("2 der Makrotext fehlt auf alt-macrotext2",
            type(km:GetAttribute("alt-macrotext2")) == "string")
        pruefe("2 der Makrotext der Maustaste steht im Suffix",
            km:GetAttribute("macrotext-alt2"), nil)

        -- UND DER MAKROTEXT GEHT DENSELBEN WEG. Ein Typ im Suffix und
        -- ein Makrotext im Praefix hiesse: der Typ findet nichts.
        local k2 = Knopf({
            {taste = "SCROLLDOWN", vorsatz = "ctrl-", art = "zauber",
                zauber = 61295},
        })
        pruefe("2 der Zauber steht nicht auf type-ctrlSCROLLDOWN",
            k2:GetAttribute("type-ctrlSCROLLDOWN"), "macro")
        wahr("2 der Makrotext fehlt auf macrotext-ctrlSCROLLDOWN",
            type(k2:GetAttribute("macrotext-ctrlSCROLLDOWN")) == "string")
        wahr("2 der Makrotext nennt den Zauber nicht",
            (k2:GetAttribute("macrotext-ctrlSCROLLDOWN") or ""):find(
                "Flutwelle", 1, true) ~= nil)
    end
end

-------------------------------------------------
-- 3. DAS EREIGNIS BINDET -- UND LOEST WIEDER
--
-- Hier steht, warum das Ganze existiert.
-------------------------------------------------
do
    local k = Knopf({{taste = "SCROLLUP", vorsatz = "shift-", art = "ziel"}})
    if type(k) == "table" and not MIT_SCHNIPSEL then
        -- OHNE SCHNIPSEL: kein Horcher, also auch kein Ereignis, das
        -- binden koennte. Das ist die Behauptung fuer die karge Welt.
        pruefe("3 ohne Schnipsel steht doch ein _onenter am Knopf",
            k:GetAttribute("_onenter"), nil)
        k:EinfachesEreignis("_onenter")
        pruefe("3 ohne Schnipsel wurde doch etwas gebunden",
            next(k._bindungen or {}), nil)
    elseif type(k) == "table" then
        -- INSTRUMENTBELEG: vor dem Ereignis ist nichts gebunden.
        -- Sonst koennte die Frage danach nichts unterscheiden.
        pruefe("3 vor dem _onenter ist schon etwas gebunden",
            k._bindungen, nil)

        k:EinfachesEreignis("_onenter")
        local b = k._bindungen or {}
        wahr("3 nach dem _onenter fehlt SHIFT-MOUSEWHEELUP",
            type(b["SHIFT-MOUSEWHEELUP"]) == "table")
        if type(b["SHIFT-MOUSEWHEELUP"]) == "table" then
            pruefe("3 die Bindung zeigt auf den falschen Knopfnamen",
                b["SHIFT-MOUSEWHEELUP"].knopf, "shiftSCROLLUP")
            -- VORRANG: ohne ihn schlaegt eine Spielbindung auf dem
            -- Rad (unmodifiziert ist es der Kamerazoom) die eigene.
            pruefe("3 die Bindung hat keinen Vorrang",
                b["SHIFT-MOUSEWHEELUP"].vorrang, true)
            pruefe("3 die Bindung zeigt nicht auf den Knopf selbst",
                b["SHIFT-MOUSEWHEELUP"].ziel, k:GetName())
        end

        k:EinfachesEreignis("_onleave")
        pruefe("3 nach dem _onleave ist die Bindung noch da",
            next(k._bindungen or {}), nil)

        -- UND KEIN _onhide (0.70.1). Das ist der Riegel gegen einen
        -- Fehler, der schon einmal da war.
        --
        -- Von 0.68.0 bis 0.70.0 trug der Knopf ein _onhide, und
        -- Rahmen/Gruppe ruft bei jedem Gruppenzuwachs knopf:Hide() aus
        -- gewoehnlichem Addon-Lua. Der Schnipsel lief damit aus einem
        -- UNSICHEREN Aufrufstapel ("Cannot call restricted closure
        -- from insecure code", RestrictedExecution.lua:469-472), und
        -- die Forbidden-Propagierung machte es dauerhaft: die
        -- Klickzauber waren bis zum naechsten /reload tot.
        --
        -- GEMESSEN AM ATTRIBUT und nicht am Ereignis: das Ereignis
        -- gaebe es ohne die Vorlage ohnehin nicht, und genau DAS
        -- Attribut darf nicht zurueckkommen.
        pruefe("3 DER KNOPF TRAEGT WIEDER EIN _onhide --"
            .. " ein Hide() aus Lua macht die Klickzauber tot",
            k:GetAttribute("_onhide"), nil)
        pruefe("3 der Knopf traegt ein _onshow",
            k:GetAttribute("_onshow"), nil)
        -- Und die zwei, die bleiben duerfen, sind noch da: sie loest
        -- die Engine bei einer Mausbewegung aus.
        wahr("3 der _onenter fehlt",
            type(k:GetAttribute("_onenter")) == "string")
        wahr("3 der _onleave fehlt",
            type(k:GetAttribute("_onleave")) == "string")

        k:EinfachesEreignis("_onenter")
        wahr("3 der zweite _onenter bindet nicht",
            next(k._bindungen or {}) ~= nil)
        k:EinfachesEreignis("_onleave")
        pruefe("3 nach dem zweiten _onleave ist die Bindung noch da",
            next(k._bindungen or {}), nil)
    end
end

-------------------------------------------------
-- 4. EINE AENDERUNG WIRKT -- UND RAEUMT DIE ALTE AUF
--
-- Die Vorratsfalle in ihrer Klick-Gestalt: ein Attribut, das beim
-- Anwenden nicht weggenommen wird, bleibt am Knopf stehen und wirkt
-- weiter.
-------------------------------------------------
do
    local k, S, u = Knopf({{taste = "SCROLLUP", vorsatz = "", art = "ziel"}})
    if type(k) == "table" and not MIT_SCHNIPSEL then
        -- OHNE SCHNIPSEL bleibt das ATTRIBUT stehen -- die Zeile
        -- gehoert dem Nutzer und kommt auf einem anderen Client
        -- zurueck --, aber der Schnipsel wird nie gesetzt.
        pruefe("4 ohne Schnipsel fehlt das Radattribut",
            k:GetAttribute("type-SCROLLUP"), "macro")
        pruefe("4 ohne Schnipsel steht doch ein Schnipsel am Knopf",
            k:GetAttribute("schnipsel"), nil)
    elseif type(k) == "table" then
        pruefe("4 das Rad waehlt nicht", k:GetAttribute("type-SCROLLUP"),
            "macro")
        local db = u._G.SanaDB["rahmen"]["gruppe"]["klick"]
        db["liste"] = {{taste = "SCROLLDOWN", vorsatz = "", art = "fokus"}}
        S.klick.AlleAnwenden()
        pruefe("4 das alte Radattribut steht noch da",
            k:GetAttribute("type-SCROLLUP"), nil)
        pruefe("4 das neue Radattribut fehlt",
            k:GetAttribute("type-SCROLLDOWN"), "focus")
        -- UND DER SCHNIPSEL IST MITGEWANDERT. Er ist ein Attribut wie
        -- die anderen -- ein Schnipsel, der die alte Bindung behielte,
        -- liesse das Rad hoch weiter zielen, obwohl kein Attribut mehr
        -- dasteht: der Klick kaeme an und faende nichts.
        local s = k:GetAttribute("schnipsel") or ""
        wahr("4 der Schnipsel bindet noch MOUSEWHEELUP",
            s:find("MOUSEWHEELUP", 1, true) == nil)
        wahr("4 der Schnipsel bindet nicht MOUSEWHEELDOWN",
            s:find("MOUSEWHEELDOWN", 1, true) ~= nil)

        -- UND NACH DEM EREIGNIS STEHT NUR DIE NEUE BINDUNG DA.
        k:EinfachesEreignis("_onenter")
        local b = k._bindungen or {}
        pruefe("4 die alte Bindung steht noch", b["MOUSEWHEELUP"], nil)
        wahr("4 die neue Bindung fehlt", type(b["MOUSEWHEELDOWN"]) == "table")
    end
end

-------------------------------------------------
-- 4b. ZWEI _onenter OHNE _onleave DAZWISCHEN
--
-- Das ClearBindings IM _onenter, fuer sich allein gemessen. Oben in 4
-- war das Feld vorher leer, also konnte dort nichts uebrigbleiben --
-- eine Gegenprobe, die das ClearBindings aus dem _onenter nahm, lief
-- still durch. Hier wird erst gebunden, DANN die Belegung gewechselt
-- und wieder betreten, ohne dass der Knopf verlassen wurde. Im Spiel
-- ist das der Knopf, der unter der Maus neu aufgebaut wird.
-------------------------------------------------
do
    local k, S, u = Knopf({{taste = "SCROLLUP", vorsatz = "", art = "ziel"}})
    if type(k) == "table" and not MIT_SCHNIPSEL then
        k:EinfachesEreignis("_onenter")
        pruefe("4b ohne Schnipsel bindet der _onenter doch",
            next(k._bindungen or {}), nil)
    elseif type(k) == "table" then
        k:EinfachesEreignis("_onenter")
        wahr("4b der erste _onenter bindet MOUSEWHEELUP nicht",
            type((k._bindungen or {})["MOUSEWHEELUP"]) == "table")

        local db = u._G.SanaDB["rahmen"]["gruppe"]["klick"]
        db["liste"] = {{taste = "SCROLLDOWN", vorsatz = "", art = "fokus"}}
        S.klick.AlleAnwenden()

        -- KEIN _onleave. Der zweite _onenter muss selbst loesen.
        k:EinfachesEreignis("_onenter")
        local b = k._bindungen or {}
        pruefe("4b MOUSEWHEELUP ist nach dem zweiten _onenter noch da",
            b["MOUSEWHEELUP"], nil)
        wahr("4b MOUSEWHEELDOWN fehlt nach dem zweiten _onenter",
            type(b["MOUSEWHEELDOWN"]) == "table")
    end
end

-------------------------------------------------
-- 5. OHNE SCHNIPSEL WIRD NICHTS GESETZT
--
-- Der Forever-Fall. Gemessen in einer Welt ohne
-- SecureHandlerExecute -- genau wie der eigene Vorgänger es misst
-- und danach Rad und Tastatur abschaltet.
-------------------------------------------------
do
    local SO = NeueWelt({ohneSchnipsel = true})
    pruefe("5 K.schnipsel ist ohne SecureHandlerExecute wahr",
        SO.kern.kann.schnipsel, false)

    local k = Knopf({{taste = "SCROLLUP", vorsatz = "", art = "ziel"}},
        {ohneSchnipsel = true})
    if type(k) == "table" then
        -- KEIN SCHNIPSEL und KEINE HORCHER. Ein Schnipsel, der dort
        -- stehen blieb, waere eine Einstellung, die nie ausloest.
        pruefe("5 der Schnipsel steht trotzdem am Knopf",
            k:GetAttribute("schnipsel"), nil)
        pruefe("5 der _onenter steht trotzdem am Knopf",
            k:GetAttribute("_onenter"), nil)
        pruefe("5 der _onhide steht trotzdem am Knopf",
            k:GetAttribute("_onhide"), nil)
        -- DAS ATTRIBUT STEHT GLEICHWOHL DA. Das ist kein Versehen:
        -- die Zeile bleibt in der Datenbank, und wer auf einem
        -- Client mit Schnipseln dieselbe Datenbank laedt, bekommt
        -- seine Belegung zurueck. Weggenommen wird nur die Bindung,
        -- die nichts tut.
        pruefe("5 das Radattribut fehlt", k:GetAttribute("type-SCROLLUP"),
            "macro")
    end

    -- UND DER INSTRUMENTBELEG: mit Schnipseln steht alles da. Ohne
    -- ihn koennte die Messung oben an einem ganz anderen Fehler
    -- haengen -- einem Knopf, der nie gebaut wurde.
    -- NUR IN EINER WELT, DIE SCHNIPSEL KANN. In der kargen gibt es
    -- SecureHandlerBaseTemplate nicht, und dann ist dieser Beleg
    -- dieselbe Aussage wie die Messung darueber -- also keiner.
    if MIT_SCHNIPSEL then
        local km = Knopf({{taste = "SCROLLUP", vorsatz = "", art = "ziel"}})
        if type(km) == "table" then
            wahr("5 mit Schnipseln fehlt der Schnipsel",
                type(km:GetAttribute("schnipsel")) == "string")
            wahr("5 mit Schnipseln fehlt der _onenter",
                type(km:GetAttribute("_onenter")) == "string")
        end
    else
        -- UND IN DER KARGEN WELT der umgekehrte Beleg: K.schnipsel ist
        -- false, WEIL CreateFrame mit der fehlenden Vorlage wirft --
        -- nicht, weil die Messung gar nicht lief.
        pruefe("5 in der kargen Welt ist K.schnipsel doch wahr",
            S0.kern.kann.schnipsel, false)
    end
end

-------------------------------------------------
-- 6. DIE VORLAGE ERBT DIE ZWEI HANDLER-VORLAGEN
--
-- Gemessen an der XML, weil die XML der Ort ist, an dem es stehen
-- muss: in Lua gesetzt waere es im Kampf zu spaet, wenn ein Knopf neu
-- auftaucht.
-------------------------------------------------
do
    local f = io.open(WURZEL .. "/Rahmen/Knopf.xml", "rb")
    local xml = f and f:read("*a") or ""
    if f then f:close() end
    wahr("6 Knopf.xml ist nicht lesbar", #xml > 0)

    -- GEMESSEN WIRD IM <Button>-TAG UND IM <OnLoad>-TAG, nicht in der
    -- Datei: der Kommentar darueber nennt dieselben Namen, und eine
    -- Suche ueber die ganze Datei fand sie dort. Zwei Gegenproben --
    -- "erbt die Handler nicht mehr" und "das OnLoad ersetzt das
    -- geerbte" -- liefen darum still durch, obwohl die Vorlage kaputt
    -- war. Ein Riegel, der im Kommentar fuendig wird, prueft den
    -- Kommentar.
    local tag = xml:match('<Button[^>]*>') or ""
    wahr("6 der Button-Tag ist nicht zu finden", #tag > 0)
    wahr("6 SecureUnitButtonTemplate wird nicht geerbt",
        tag:find("SecureUnitButtonTemplate", 1, true) ~= nil)
    wahr("6 SecureHandlerEnterLeaveTemplate wird nicht geerbt",
        tag:find("SecureHandlerEnterLeaveTemplate", 1, true) ~= nil)
    -- UND ShowHide NICHT (0.70.1): damit knopf:Hide() aus Addon-Lua
    -- keinen Schnipsel mehr ausloest. Siehe Abschnitt 3.
    pruefe("6 DIE VORLAGE ERBT WIEDER SecureHandlerShowHideTemplate --"
        .. " der Gruppenzuwachs macht die Klickzauber tot",
        tag:find("SecureHandlerShowHideTemplate", 1, true), nil)

    -- UND DAS prepend. Ohne es ERSETZT Sanas OnLoad das geerbte
    -- SecureHandler_OnLoad, und dann fehlen dem Knopf Execute und
    -- SetFrameRef -- ein Fehler, der erst beim ersten Mausrad-Zauber
    -- auffaellt.
    local onload = xml:match('<OnLoad[^>]*>') or ""
    wahr("6 der OnLoad-Tag ist nicht zu finden", #onload > 0)
    wahr("6 das OnLoad erbt nicht per prepend",
        onload:find('inherit="prepend"', 1, true) ~= nil)
end

-------------------------------------------------
-- 7. DER ERFASSUNGSKNOPF OHNE BLIZZARDS BINDUNGSHELFER
--
-- F.Tastenfang fragt IsKeyPressIgnoredForBinding, um eine reine
-- Zusatztaste nicht als Belegung anzunehmen. Die Funktion liegt in
-- Blizzard_SharedXML und ist immer geladen -- der Zweig "es gibt sie
-- nicht" ist also Vorsicht. Vorsicht, die nichts prueft, ist toter
-- Code; hier wird sie geprueft.
--
-- WAS DANN GILT: der Fang nimmt die Zusatztaste an. Das ist nicht
-- schoen und besser als ein Fehler -- und es steht hier, damit es eine
-- Aussage ist und keine Ueberraschung.
--
-- Der Knopf wird DIREKT gebaut, nicht ueber die Klickseite: gemessen
-- wird der Baustein, und die Seite steht in voll_dry.
-------------------------------------------------
do
    local SB, wB = NeueWelt({ohneBindingUtil = true})
    Anmelden(SB)
    local F = SB.oberflaeche and SB.oberflaeche.fenster
    wahr("7 Oberflaeche/Fenster fehlt", type(F) == "table")
    wahr("7 F.Tastenfang fehlt", type(F) == "table"
        and type(F.Tastenfang) == "function")
    if type(F) == "table" and type(F.Tastenfang) == "function" then
        local zeile = {taste = 1, vorsatz = ""}
        local eltern = SB.rahmen.gruppe.rahmen or SB.rahmen.gruppe
        local fang = F.Tastenfang(eltern,
            function() return zeile.vorsatz, zeile.taste end,
            function(v, t) zeile.vorsatz, zeile.taste = v, t end)
        wahr("7 kein Fangknopf gebaut", type(fang) == "table")
        local k = fang and fang.knopf
        wahr("7 der Fangknopf hat keinen Knopf", type(k) == "table")
        if type(k) == "table" and k._skripte then
            -- INSTRUMENTBELEG: die Funktion ist wirklich weg. Ohne ihn
            -- koennte dieser Abschnitt dieselbe Welt wie Abschnitt 0
            -- messen und nichts unterscheiden.
            pruefe("7 IsKeyPressIgnoredForBinding ist doch da",
                type(wB and wB._G and wB._G.IsKeyPressIgnoredForBinding),
                "nil")

            k:Mausklick("LeftButton")
            pruefe("7 der Klick startet die Erfassung nicht",
                fang.Fangt(), true)
            -- OHNE DEN HELFER WIRD DIE ZUSATZTASTE ANGENOMMEN -- und
            -- vor allem: es WIRFT NICHT.
            --
            -- UEBER fang.Taste UND NICHT UEBER DEN HORCHER: gemessen
            -- wird hier die Weiche in der Eingabe, nicht der Weg
            -- dorthin. Dass der Horcher sie findet, steht in voll_dry.
            fang.Taste("LSHIFT")
            pruefe("7 ohne den Helfer bleibt die Erfassung offen",
                fang.Fangt(), false)
            pruefe("7 ohne den Helfer kam die Zusatztaste nicht an",
                zeile.taste, "LSHIFT")

            -- UND ESCAPE BRICHT WEITER AB: das prueft Sana selbst und
            -- nicht Blizzards Liste.
            k:Mausklick("LeftButton")
            fang.Taste("ESCAPE")
            pruefe("7 ESCAPE beendet die Erfassung nicht",
                fang.Fangt(), false)
            pruefe("7 ESCAPE hat die Belegung geaendert", zeile.taste,
                "LSHIFT")
        end
    end
end

-------------------------------------------------
-- 12. "CHARAKTER WAEHLEN" UND "MENUE" AUF EINER ANDEREN TASTE (0.90.3)
--
-- Gemeldet mit Bild: "Umsch + Links" auf "Charakter wählen" -- und der
-- Klick tut nichts. Blizzards Handler laesst "target" und "togglemenu"
-- nur durch, wo SEINE Klickbindungen eine Interaktion fuehren: Links
-- und Rechts ohne Zusatztaste (SecureTemplates.lua:866-872).
--
-- DIE STUBE FUEHRT BLIZZARDS HANDLER NICHT AUS. Gemessen wird darum,
-- WAS am Knopf steht: auf jeder anderen Taste ein Makro, das Blizzard
-- nicht aufhaelt -- und auf dem blossen Linksklick weiter "target".
-------------------------------------------------
do
    local S12 = NeueWelt()
    Anmelden(S12)
    local Z12 = S12.klick
    local ZIEL = "/target [@mouseover]"
    pruefe("12 das Zielmakro", Z12.ZIEL_MAKRO, ZIEL)

    -- Deuten, Fall fuer Fall.
    local FAELLE = {
        -- Taste, Vorsatz, Typ, Makrotext
        {1, "", "target", nil},                 -- der blosse Linksklick bleibt
        {1, "shift-", "macro", ZIEL},           -- DER GEMELDETE FALL
        {1, "ctrl-", "macro", ZIEL},
        {1, "alt-ctrl-shift-", "macro", ZIEL},
        {2, "", "macro", ZIEL},
        {3, "", "macro", ZIEL},
        {"SCROLLUP", "", "macro", ZIEL},
        {"F", "", "macro", ZIEL},
    }
    for _, f in ipairs(FAELLE) do
        local d = Z12.Deuten({taste = f[1], vorsatz = f[2], art = "ziel"})
        local name = "12 ziel auf " .. f[2] .. tostring(f[1])
        wahr(name .. ": nicht gedeutet", type(d) == "table")
        if type(d) == "table" then
            pruefe(name .. ": der Typ", d.typ, f[3])
            pruefe(name .. ": der Makrotext", d.makrotext, f[4])
        end
    end
    -- Das Menue: bleibt togglemenu -- und sagt, wo es nichts tut.
    local m1 = Z12.Deuten({taste = 2, vorsatz = "", art = "menue"})
    local m2 = Z12.Deuten({taste = 2, vorsatz = "shift-", art = "menue"})
    pruefe("12 menue auf Rechts", m1 and m1.typ, "togglemenu")
    pruefe("12 menue auf Rechts gilt als wirkungslos", m1 and m1.wirktNicht, nil)
    pruefe("12 menue auf Umsch+Rechts", m2 and m2.typ, "togglemenu")
    pruefe("12 menue auf Umsch+Rechts gilt nicht als wirkungslos", m2 and m2.wirktNicht, true)
    pruefe("12 keine Warnung zum Menue auf Umsch+Rechts",
        type(Z12.Zeilenwarnung({taste = 2, vorsatz = "shift-", art = "menue"})), "string")
    pruefe("12 eine Warnung zum Menue auf Rechts",
        Z12.Zeilenwarnung({taste = 2, vorsatz = "", art = "menue"}), nil)
    pruefe("12 eine Warnung zum Ziel auf Umsch+Links",
        Z12.Zeilenwarnung({taste = 1, vorsatz = "shift-", art = "ziel"}), nil)
    -- Fokus und Unterstuetzen haelt Blizzard nicht auf: unveraendert.
    pruefe("12 fokus auf Umsch+Links",
        Z12.Deuten({taste = 1, vorsatz = "shift-", art = "fokus"}).typ, "focus")
    pruefe("12 helfen auf Umsch+Links",
        Z12.Deuten({taste = 1, vorsatz = "shift-", art = "helfen"}).typ, "assist")

    -- AM KNOPF: die Belegung aus dem Bild.
    local k, Sk = Knopf({
        {taste = 1, vorsatz = "", art = "ziel"},
        {taste = 1, vorsatz = "shift-", art = "ziel"},
        {taste = 2, vorsatz = "shift-", art = "menue"},
    })
    if type(k) == "table" then
        pruefe("12 am Knopf: Links", k:GetAttribute("type1"), "target")
        pruefe("12 am Knopf: Links traegt einen Makrotext", k:GetAttribute("macrotext1"), nil)
        pruefe("12 am Knopf: Umsch+Links ist kein Makro", k:GetAttribute("shift-type1"), "macro")
        pruefe("12 am Knopf: Umsch+Links ohne Zielmakro",
            k:GetAttribute("shift-macrotext1"), ZIEL)
        pruefe("12 am Knopf: Umsch+Rechts", k:GetAttribute("shift-type2"), "togglemenu")
    else
        melde("12 kein Knopf")
    end
    -- Der Bericht sagt beides.
    local ok, z = pcall(Sk.klick.Bericht, "gruppe")
    if ok and type(z) == "table" then
        local text = table.concat(z, "\n")
        wahr("12 der Bericht nennt das Makro nicht", text:find("über Makro", 1, true) ~= nil)
        wahr("12 der Bericht warnt nicht vor dem Menue", text:find("WIRKT NICHT", 1, true) ~= nil)
    else
        melde("12 der Bericht wirft")
    end
end

if fehler == 0 then print("---- bindung_dry: alles gut")
else print("---- bindung_dry: " .. fehler .. " Fehler") end
os.exit(fehler > 0 and 1 or 0)
