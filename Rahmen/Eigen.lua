--[[
EIGENE FENSTER (0.130.0).

Verlangt: "ich moechte gern selber Fenster erzeugen koennen und
festlegen, welche Frames darin enthalten sind -- wenn ich zum Beispiel
mir ein zweites Fenster mit rudimentaeren Gruppenframes aufbauen
moechte, um einfaches Decurse zu betreiben". Auf Nachfrage:

  * ein Fenster zeigt Mitglieder der Gruppe oder des Schlachtzugs,
    wahlweise gefiltert (alle, Tanks, Heiler, Schadensklassen);
  * jedes hat ein EIGENES TEMPLATE im Designer;
  * die Klickbelegung ist dieselbe wie ueberall;
  * beliebig viele.

EIN EIGENES FENSTER IST EIN RAHMEN wie "gruppentanks" -- nur dass sein
Schluessel ("eigen1", "eigen2" ...) nicht im Code steht, sondern in
SanaDB["eigen"]["liste"], und sich nach dem Laden anmeldet
(Sp.RahmenAnmelden, V.ArtAnmelden). Danach kennt ihn alles, was ueber
Sp.RAHMEN und V.ARTEN laeuft: der Designer, die Seite "Vererbung", die
Seite "Unitframes", die Module.

DIE KENNUNG WIRD NIE WIEDERVERWENDET (der Zaehler faellt nicht
zurueck): ein neues Fenster erbte sonst Vorlage und Lage eines
geloeschten.

DIE KLICKBELEGUNG ERBT VON DER GRUPPE (Seite "Vererbung"), fest beim
Anlegen. Wer sie loest, bekommt eine eigene -- die dann NICHT an den
Klickprofilen haengt: Kern/Klickprofil tauscht vor dem Laden der
Datenbank und kennt die eigenen Fenster zu dem Zeitpunkt nicht.

DER TOKEN ist der des Mitglieds ("raid7"): das Fenster zeigt dieselbe
Einheit ein weiteres Mal, wie das Tankfenster.

GEORDNET, ANGELEGT UND GELOESCHT WIRD AUSSERHALB DES KAMPFES.

OHNE GRUPPE DER SPIELER SELBST (0.130.1, Haken "allein", Vorgabe an) --
wenn der Filter ihn nimmt. Dazu die Vorschau der Gruppe (G.Vorschau):
die fuellt jedes eigene Fenster mit "player" auf, damit es sich im
Designer und im Bearbeitungsmodus einrichten laesst.

IM SPIEL ZU MESSEN und hier nicht: ob UnitGroupRolesAssigned auf
Forever Rollen liefert (die Filter Heiler und Schadensklassen haengen
allein daran; Tanks nimmt zusaetzlich die Schlachtzugsrolle).
/sana fenster druckt, was dieses Modul sieht.
]]
local _, S = ...

local E = {}
S.rahmen.eigen = E

local K = S.rahmen.knopf
local P = S.kern.pixel
local Sp = S.kern.speicher
local V = S.kern.verschieben
local Kampf = S.kern.kampf
local W = S.kern.werte
local Kann = S.kern.kann

local VORSATZ = "eigen"
E.VORSATZ = VORSATZ

-- Wer in einem Fenster steht. Die Liste ist die Reihenfolge der Auswahl.
E.WER = {"alle", "tanks", "heiler", "schaden"}
local WER_DA = {}
for _, w in ipairs(E.WER) do WER_DA[w] = true end

local NAME_MAX = 24
E.NAME_MAX = NAME_MAX

-- Je Kennung: der Halter und die Knoepfe. Bleibt stehen, auch wenn das
-- Fenster geloescht wird -- Rahmen lassen sich nicht loeschen.
local bau = {}
E.bau = bau

local function Abschnitt()
    local t = (type(Sp) == "table" and type(Sp.Teil) == "function")
        and Sp.Teil("eigen") or nil
    if type(t) ~= "table" then return nil end
    if type(t["liste"]) ~= "table" then t["liste"] = {} end
    if type(t["zaehler"]) ~= "number" then t["zaehler"] = 0 end
    return t
end

function E.Liste()
    local t = Abschnitt()
    return t and t["liste"] or {}
end

function E.Finden(kennung)
    for i, e in ipairs(E.Liste()) do
        if type(e) == "table" and e["kennung"] == kennung then return e, i end
    end
    return nil
end

local function Fenstermodul()
    return S.oberflaeche and S.oberflaeche.fenster or nil
end

local function Vorlage() return S.kern.vorlage end

-------------------------------------------------
-- Anmelden: aus der Datenbank in die Rahmenlisten
--
-- MEHRFACH RUFBAR und nach jedem Sp.Laden gerufen. Was in der Liste
-- steht, wird angemeldet; was angemeldet ist und nicht mehr in der
-- Liste steht, wird abgemeldet.
-------------------------------------------------
local function EinenAnmelden(e)
    local k = e["kennung"]
    if type(k) ~= "string" or k:sub(1, #VORSATZ) ~= VORSATZ then return false end
    Sp.RahmenAnmelden(k)
    local Vorl = Vorlage()
    if type(Vorl) == "table" and type(Vorl.ArtAnmelden) == "function" then
        Vorl.ArtAnmelden(k, 100, 40)
    end
    local Z = S.klick
    if type(Z) == "table" and type(Z.ZAUBERLISTE) == "table" then
        Z.ZAUBERLISTE[k] = "freundlich"
    end
    local F = Fenstermodul()
    if type(F) == "table" and type(F.RAHMEN_NAME) == "table" then
        F.RAHMEN_NAME[k] = e["name"]
    end
    return true
end

local function EinenAbmelden(k)
    local Vorl = Vorlage()
    if type(Vorl) == "table" and type(Vorl.ArtAbmelden) == "function" then
        Vorl.ArtAbmelden(k)
    end
    Sp.RahmenAbmelden(k)
    local Z = S.klick
    if type(Z) == "table" and type(Z.ZAUBERLISTE) == "table" then
        Z.ZAUBERLISTE[k] = nil
    end
    local F = Fenstermodul()
    if type(F) == "table" and type(F.RAHMEN_NAME) == "table" then
        F.RAHMEN_NAME[k] = nil
    end
end

function E.Anmelden()
    local da = {}
    local n = 0
    for _, e in ipairs(E.Liste()) do
        if type(e) == "table" and EinenAnmelden(e) then
            da[e["kennung"]] = true
            n = n + 1
        end
    end
    if type(Sp.EIGEN) == "table" then
        local weg = {}
        for k in pairs(Sp.EIGEN) do
            if not da[k] then weg[#weg + 1] = k end
        end
        for _, k in ipairs(weg) do EinenAbmelden(k) end
    end
    return n
end

-------------------------------------------------
-- Wer steht drin
-------------------------------------------------
-- DIE SCHLACHTZUGSGRUPPEN (0.145.0). Verlangt: Filter nach
-- Schlachtzugsgruppen. Das Feld "gruppen" ist "" (alle) oder eine
-- Liste "1,2,5". Gelesen wird die Gruppe wie fuer die Titelleisten
-- (G.Untergruppe, GetRaidRosterInfo dritte Rueckgabe). NUR IM
-- SCHLACHTZUG: eine 5er-Gruppe hat keine Untergruppen. Ist die Gruppe
-- eines Mitglieds nicht lesbar, BLEIBT es stehen -- ein Heiler soll
-- niemanden verlieren, weil eine Antwort fehlt.
function E.GruppenLesen(text)
    if type(text) ~= "string" then return nil, "" end
    local da, folge = {}, {}
    for z in text:gmatch("%d") do
        local n = tonumber(z)
        if n >= 1 and n <= 8 and not da[n] then da[n] = true end
    end
    for n = 1, 8 do if da[n] then folge[#folge + 1] = tostring(n) end end
    if #folge == 0 then return nil, "" end
    return da, table.concat(folge, ",")
end

local function InGruppen(einheit, menge)
    if not menge then return true end
    local G = S.rahmen.gruppe
    if type(G) ~= "table" or type(G.Untergruppe) ~= "function" then
        return true
    end
    local g = G.Untergruppe(einheit)
    if not g then return true end
    return menge[g] == true
end

local function Passt(einheit, nummer, wer)
    if wer == "alle" or wer == nil then return true end
    if wer == "tanks" then
        local Tk = S.rahmen.gruppentanks
        if type(Tk) == "table" and type(Tk.IstTank) == "function" then
            return Tk.IstTank(einheit, nummer) and true or false
        end
    end
    local rolle = W.Ruf(UnitGroupRolesAssigned, einheit)
    -- Erst lesbar, dann vergleichen.
    if not W.Lesbar(rolle) then return false end
    if wer == "tanks" then return rolle == "TANK" end
    if wer == "heiler" then return rolle == "HEALER" end
    if wer == "schaden" then return rolle == "DAMAGER" end
    return false
end
E.Passt = Passt

function E.Gilt(e)
    if type(e) ~= "table" or e["an"] ~= true then return false end
    if IsInRaid() then return e["imRaid"] ~= false end
    if (GetNumGroupMembers() or 0) > 0 then return e["inGruppe"] ~= false end
    -- ALLEIN (0.130.1). Verlangt: "ich moechte custom windows auch solo
    -- sehen koennen". Vorgabe an -- auch fuer Fenster, die es schon gab.
    return e["allein"] ~= false
end

local function VorschauZahl()
    local G = S.rahmen.gruppe
    local v = (type(G) == "table" and type(G.Vorschau) == "function")
        and W.Zahl(G.Vorschau()) or 0
    if not v or v < 1 then return 0 end
    return v
end

function E.Einheiten(e)
    local da = {}
    if type(e) ~= "table" or e["an"] ~= true then return da, 0 end
    local wer = e["wer"]
    if E.Gilt(e) then
        local n = GetNumGroupMembers() or 0
        if IsInRaid() then
            local menge = E.GruppenLesen(e["gruppen"])
            for i = 1, n do
                if Passt("raid" .. i, i, wer)
                    and InGruppen("raid" .. i, menge) then
                    da[#da + 1] = "raid" .. i
                end
            end
        elseif n > 0 then
            if Passt("player", nil, wer) then da[#da + 1] = "player" end
            for i = 1, n - 1 do
                if Passt("party" .. i, nil, wer) then
                    da[#da + 1] = "party" .. i
                end
            end
        else
            -- Allein: der Spieler selbst, wenn der Filter ihn nimmt.
            if Passt("player", nil, wer) then da[#da + 1] = "player" end
        end
    end
    -- Die Vorschau der Gruppe fuellt auf -- auch ohne Gruppe. Dritte
    -- Rueckgabe (0.131.1): wie viele davon ECHT sind. Die Gruppenprobe
    -- belebt nur, was aufgefuellt ist.
    -- NACH ROLLEN (0.144.0): "für custom windows brauch ich auch die
    -- Heiler-Tank-DD-Sortieroption". Der Haken steht am Fenster, die
    -- Reihenfolge der Rollen ist die der Gruppe. NUR DIE ECHTEN, vor
    -- den Platzhaltern der Vorschau -- die sind alle "player". Ist
    -- eine Rolle nicht lesbar, gibt G.RollenSortiert die Liste
    -- unveraendert zurueck.
    if e["rollen"] == true then
        local G = S.rahmen.gruppe
        if type(G) == "table" and type(G.RollenSortiert) == "function" then
            da = G.RollenSortiert(da)
        end
    end
    local echte = #da
    for _ = #da + 1, VorschauZahl() do da[#da + 1] = "player" end
    return da, #da, echte
end

-- DIE AUFGEFUELLTEN KNOEPFE ALLER FENSTER, fuer Module/Gruppenprobe
-- (0.131.1). Gefragt: "sind eigene Fenster auch im belebten Testmodul
-- integriert?" -- sie waren es nicht: die Probe belebte nur die
-- Vorschauknoepfe der Gruppe, ein eigenes Fenster zeigte daneben
-- zehnmal den eigenen Charakter bei vollem Leben. Jeder Eintrag ist
-- {knopf, nummer}; die Nummer ist je Fenster verschieden, damit zwei
-- Fenster nicht dieselben erfundenen Mitglieder zeigen.
function E.Scheinknoepfe()
    local liste = {}
    for _, e in ipairs(E.Liste()) do
        local b = type(e) == "table" and bau[e["kennung"]] or nil
        if b then
            local nummer = tonumber(tostring(e["kennung"]):match("(%d+)$")) or 0
            for i = (b.echte or 0) + 1, b.vorhanden do
                local knopf = b.knoepfe[i]
                if knopf and knopf.zustand.charakter ~= nil then
                    liste[#liste + 1] = {knopf, nummer * 100 + i}
                end
            end
        end
    end
    return liste
end

-------------------------------------------------
-- Bauen und Auslegen
-------------------------------------------------
local function Masse(k)
    local Vorl = Vorlage()
    local v = (type(Vorl) == "table" and type(Vorl.Holen) == "function")
        and Vorl.Holen(k) or nil
    if type(v) == "table" and type(v.breite) == "number"
        and type(v.hoehe) == "number" then
        return v.breite, v.hoehe
    end
    return 100, 40
end
E.Masse = Masse

local function Bau(e)
    local k = e["kennung"]
    local b = bau[k]
    if b then return b end
    local nummer = tonumber(k:match("(%d+)$")) or 0
    local halter = CreateFrame("Frame", S.PRAEFIX .. "Eigen" .. nummer, UIParent)
    P.Groesse(halter, Masse(k))
    -- Rechts der Mitte, jedes weitere etwas tiefer: dort steht nichts
    -- von Sana, und zwei frische Fenster liegen nicht aufeinander.
    P.Punkt(halter, "CENTER", UIParent, "CENTER", 300,
        -((nummer - 1) % 6) * 50)
    V.Stellen(halter, e)
    b = {halter = halter, knoepfe = {}, vorhanden = 0}
    -- Der Griff merkt die Skalierung unter der KENNUNG (0.135.0), und
    -- das Fenster bekommt sie sofort: Kern/Skala stellt beim Anmelden
    -- nur, was es da schon gibt.
    -- ALS FUNKTION (0.147.0): nach einem Profilwechsel ist "eigenN"
    -- ein anderer Eintrag -- oder keiner.
    b.griff = V.Griff(halter, e["name"], function() return E.Finden(k) end, k)
    -- Der Name ist vom Nutzer: nicht uebersetzen (V.GriffText).
    if type(b.griff) == "table" then
        b.griff.sanaEigenname = true
        if type(V.GriffText) == "function" then V.GriffText(b.griff, e["name"]) end
    end
    bau[k] = b
    local Sk = S.kern.skala
    if type(Sk) == "table" and type(Sk.Anwenden) == "function" then
        W.Gelingt(Sk.Anwenden, halter, 1)
    end
    return b
end

-- Gespart wird nur auf dem Weg der Gruppenereignisse (0.168.22;
-- K.GroesseMelden) -- der Lauscher unten setzt den Merker.
local sparsam = false
local function Auslegen(e, b)
    local k = e["kennung"]
    local jeBlock = math.max(1, W.Zahl(e["jeBlock"]) or 5)
    local ax = W.Zahl(e["abstandX"]) or 3
    local ay = W.Zahl(e["abstandY"]) or 3
    local senkrecht = e["senkrecht"] ~= false
    local breite, hoehe = Masse(k)
    for i, knopf in ipairs(b.knoepfe) do
        local innen = (i - 1) % jeBlock
        local block = math.floor((i - 1) / jeBlock)
        local x, y
        if senkrecht then
            x = block * (breite + ax)
            y = -innen * (hoehe + ay)
        else
            x = innen * (breite + ax)
            y = -block * (hoehe + ay)
        end
        knopf:ClearAllPoints()
        P.Punkt(knopf, "TOPLEFT", b.halter, "TOPLEFT", x, y)
        P.Groesse(knopf, breite, hoehe)
        K.GroesseMelden(knopf, breite, hoehe, sparsam)
    end
    local gezaehlt = math.max(1, b.vorhanden)
    local imBlock = math.min(jeBlock, gezaehlt)
    local bloecke = math.ceil(gezaehlt / jeBlock)
    if senkrecht then
        P.Groesse(b.halter, bloecke * breite + (bloecke - 1) * ax,
            imBlock * hoehe + (imBlock - 1) * ay)
    else
        P.Groesse(b.halter, imBlock * breite + (imBlock - 1) * ax,
            bloecke * hoehe + (bloecke - 1) * ay)
    end
    -- Der Titel als Reiter (0.132.0) -- nur wenn jemand im Fenster
    -- steht: ein Reiter ueber nichts waere ein Schild im leeren Raum.
    V.Reiter(b.halter, e["titel"] == true and b.vorhanden > 0, e["name"])
end

local function Leeren(b)
    for i = 1, #b.knoepfe do
        if b.knoepfe[i].zustand.charakter ~= nil then
            K.Charakter(b.knoepfe[i], nil)
        end
    end
    b.vorhanden = 0
    b.echte = 0
end

local function AufbauenJetzt()
    local lebt = {}
    for _, e in ipairs(E.Liste()) do
        if type(e) == "table" and type(e["kennung"]) == "string"
            and Sp.IstRahmen(e["kennung"]) then
            local k = e["kennung"]
            lebt[k] = true
            local einheiten, zahl, echte = E.Einheiten(e)
            local b = bau[k]
            if #einheiten > 0 or b then
                b = Bau(e)
                W.Gelingt(b.halter.Show, b.halter)
                b.vorhanden = zahl
                b.echte = echte or zahl
                for i = 1, #einheiten do
                    if not b.knoepfe[i] then
                        b.knoepfe[i] = K.Anlegen(b.halter, k)
                    end
                    if b.knoepfe[i].zustand.charakter ~= einheiten[i] then
                        K.Charakter(b.knoepfe[i], einheiten[i])
                    else
                        -- Derselbe Token: noch derselbe dahinter?
                        K.Nachsehen(b.knoepfe[i])
                    end
                end
                for i = #einheiten + 1, #b.knoepfe do
                    if b.knoepfe[i].zustand.charakter ~= nil then
                        K.Charakter(b.knoepfe[i], nil)
                    end
                end
                Auslegen(e, b)
            end
        end
    end
    -- Was es nicht mehr gibt: leeren und verstecken.
    for k, b in pairs(bau) do
        if not lebt[k] then
            Leeren(b)
            W.Gelingt(b.halter.Hide, b.halter)
        end
    end
end
E.AufbauenJetzt = AufbauenJetzt

local function Aufbauen()
    -- Im Kampf wenigstens zeigen, wer da steht (0.168.21; wie
    -- Rahmen/Gruppentanks.lua, K.Nachsehen).
    if not Kampf.Frei() then
        for _, b in pairs(bau) do
            for _, knopf in ipairs(b.knoepfe or {}) do K.Nachsehen(knopf) end
        end
    end
    return Kampf.Aufschieben("eigen:aufbauen", AufbauenJetzt)
end
E.Aufbauen = Aufbauen
E.Anwenden = Aufbauen

-------------------------------------------------
-- Anlegen, Stellen, Loeschen
-------------------------------------------------
local function Tief(t)
    if type(t) ~= "table" then return t end
    local k = {}
    for s, w in pairs(t) do k[s] = Tief(w) end
    return k
end

-- Ein Name: nicht leer, nicht zu lang, kein Zeichen, das der Chat als
-- Farbcode liest.
function E.NameGueltig(name)
    if type(name) ~= "string" then return false, "kein Name" end
    local sauber = name:gsub("|", ""):gsub("^%s+", ""):gsub("%s+$", "")
    if sauber == "" then return false, "der Name ist leer" end
    if #sauber > NAME_MAX then
        return false, "der Name ist länger als " .. NAME_MAX .. " Zeichen"
    end
    return true, sauber
end

-- wie: "gruppe" kopiert Template und Aussehen der Gruppe als Anfang
-- (eine KOPIE, kein Erbe -- das Fenster soll ja anders werden);
-- "leer" faengt mit dem Namen allein an.
function E.Neu(name, wie)
    if not Kampf.Frei() then return false, "im Kampf nicht möglich" end
    local ok, sauber = E.NameGueltig(name)
    if not ok then return false, sauber end
    local t = Abschnitt()
    if not t then return false, "die Datenbank ist nicht geladen" end

    t["zaehler"] = t["zaehler"] + 1
    local k = VORSATZ .. t["zaehler"]
    local e = {
        ["kennung"] = k, ["name"] = sauber, ["an"] = true,
        ["wer"] = "alle", ["inGruppe"] = true, ["imRaid"] = true,
        ["allein"] = true,
        ["jeBlock"] = 5, ["abstandX"] = 3, ["abstandY"] = 3,
        ["senkrecht"] = true,
    }
    t["liste"][#t["liste"] + 1] = e
    EinenAnmelden(e)

    local Vorl = Vorlage()
    if wie == "gruppe" and type(Vorl) == "table"
        and type(Vorl.Holen) == "function" then
        local quelle = Vorl.Holen("gruppe")
        local db = Sp.db
        if type(quelle) == "table" and type(db) == "table"
            and type(db["vorlagen"]) == "table" then
            db["vorlagen"][k] = Tief(quelle)
            db["vorlagen"][k]["eingerichtet"] = true
        end
        local aussehen = Sp.Rahmenteil("gruppe", "aussehen")
        if type(aussehen) == "table" and type(db) == "table"
            and type(db["rahmen"]) == "table"
            and type(db["rahmen"][k]) == "table" then
            db["rahmen"][k]["aussehen"] = Tief(aussehen)
        end
    end
    if type(Sp.Erben) == "function" then
        W.Gelingt(Sp.Erben, k, "klick", "gruppe")
    end
    -- WAS HIER ENTSTEHT, IST FERTIG (0.168.7): die Vorlage eines neuen
    -- Fensters trägt den Merker "aurenGelegt". Ohne ihn hielt
    -- Module/Auren sie für eine alte Vorlage aus der Zeit vor den
    -- Auren und legte beim nächsten Laden -- und seit 0.168.7 beim
    -- Profilwechsel -- drei Vorgabe-Auren hinein: ein "leer"
    -- angelegtes Fenster blieb nicht leer. Die Kopie der
    -- Gruppenvorlage bringt den Merker ohnehin mit.
    if type(Vorl) == "table" and type(Vorl.Holen) == "function" then
        local neu = W.Ruf(Vorl.Holen, k)
        if type(neu) == "table" then neu["aurenGelegt"] = true end
    end
    if type(Vorl) == "table" and type(Vorl.Geaendert) == "function" then
        W.Gelingt(Vorl.Geaendert, k)
    end
    Aufbauen()
    return k
end

-------------------------------------------------
-- DIE BIBLIOTHEK: eigene Fenster aus anderen Profilen (0.136.0)
--
-- Gemeldet: "auf einem anderen Charakter sehe ich mein custom window
-- nicht mehr" -- jeder Charakter hat sein eigenes Profil, und ein
-- eigenes Fenster gehoert zum Profil. Gewaehlt: die Trennung bleibt,
-- aber ein Fenster laesst sich aus einem anderen Profil HOLEN.
--
-- DIE BIBLIOTHEK IST KEINE EIGENE ABLAGE. Sie ist der Blick in die
-- anderen Profile dieses Kontos: was dort an eigenen Fenstern steht,
-- steht zur Auswahl. Geholt wird eine KOPIE -- danach haengen die
-- beiden nicht mehr zusammen; wer das Fenster im einen Profil aendert
-- oder loescht, aendert das andere nicht.
--
-- KOPIERT WIRD ALLES, WAS DAS FENSTER AUSMACHT: seine Einstellungen
-- samt Lage, sein Template, sein Rahmenabschnitt (Aussehen, Erbe der
-- Klickbelegung) und seine Skalierung. Es bekommt eine NEUE Kennung
-- aus dem Zaehler DIESES Profils -- "eigen3" dort kann hier schon
-- etwas anderes sein.
-------------------------------------------------
function E.Bibliothek()
    local liste = {}
    local Pr = S.kern.profil
    if type(Pr) ~= "table" or type(Pr.Namen) ~= "function"
        or type(Pr.Roh) ~= "function" then
        return liste
    end
    local aktiv = Pr.Aktiv()
    for _, profil in ipairs(Pr.Namen()) do
        if profil ~= aktiv then
            local roh = Pr.Roh(profil)
            local eigen = type(roh) == "table" and roh["eigen"]
            local fenster = type(eigen) == "table" and eigen["liste"]
            if type(fenster) == "table" then
                for _, e in ipairs(fenster) do
                    if type(e) == "table" and type(e["kennung"]) == "string"
                        and type(e["name"]) == "string" then
                        liste[#liste + 1] = {profil = profil,
                            kennung = e["kennung"], name = e["name"],
                            wert = profil .. "\30" .. e["kennung"]}
                    end
                end
            end
        end
    end
    return liste
end

function E.Holen(profil, kennung)
    if not Kampf.Frei() then return false, "im Kampf nicht möglich" end
    local Pr = S.kern.profil
    if type(Pr) ~= "table" or type(Pr.Roh) ~= "function" then
        return false, "die Profile sind nicht geladen"
    end
    if profil == Pr.Aktiv() then
        return false, "das Fenster steht schon in diesem Profil"
    end
    local roh = Pr.Roh(profil)
    local quelle = nil
    local eigen = type(roh) == "table" and roh["eigen"]
    for _, e in ipairs(type(eigen) == "table"
        and type(eigen["liste"]) == "table" and eigen["liste"] or {}) do
        if type(e) == "table" and e["kennung"] == kennung then quelle = e end
    end
    if not quelle then return false, "das Fenster gibt es dort nicht" end
    local ok, sauber = E.NameGueltig(quelle["name"])
    if not ok then return false, sauber end

    local t = Abschnitt()
    local db = Sp.db
    if not t or type(db) ~= "table" then
        return false, "die Datenbank ist nicht geladen"
    end
    t["zaehler"] = t["zaehler"] + 1
    local k = VORSATZ .. t["zaehler"]

    local e = Tief(quelle)
    e["kennung"] = k
    e["name"] = sauber
    t["liste"][#t["liste"] + 1] = e

    -- ERST die Abschnitte hinlegen, DANN anmelden: das Anmelden fuellt
    -- auf, was fehlt, und laesst stehen, was da ist.
    if type(roh["rahmen"]) == "table" and type(roh["rahmen"][kennung]) == "table" then
        if type(db["rahmen"]) ~= "table" then db["rahmen"] = {} end
        db["rahmen"][k] = Tief(roh["rahmen"][kennung])
    end
    if type(roh["vorlagen"]) == "table"
        and type(roh["vorlagen"][kennung]) == "table" then
        if type(db["vorlagen"]) ~= "table" then db["vorlagen"] = {} end
        db["vorlagen"][k] = Tief(roh["vorlagen"][kennung])
    end
    EinenAnmelden(e)

    -- Die Skalierung liegt nicht beim Fenster, sondern in Kern/Skala.
    local Sk = S.kern.skala
    local je = type(roh["skala"]) == "table" and roh["skala"]["je"]
    local faktor = type(je) == "table" and W.Zahl(je[kennung]) or nil
    if faktor and type(Sk) == "table" and type(Sk.EigenStellen) == "function" then
        W.Gelingt(Sk.EigenStellen, k, faktor)
    end

    local Vorl = Vorlage()
    if type(Vorl) == "table" and type(Vorl.Geaendert) == "function" then
        W.Gelingt(Vorl.Geaendert, k)
    end
    Aufbauen()
    return k
end

function E.Loeschen(kennung)
    if not Kampf.Frei() then return false, "im Kampf nicht möglich" end
    local e, i = E.Finden(kennung)
    if not e then return false, "gibt es nicht" end
    -- Seine Skalierung geht mit (0.135.0): 1 loescht den Eintrag.
    local Sk = S.kern.skala
    if type(Sk) == "table" and type(Sk.EigenStellen) == "function" then
        W.Gelingt(Sk.EigenStellen, kennung, 1)
    end
    table.remove(E.Liste(), i)
    EinenAbmelden(kennung)
    -- Der Designer darf nicht auf einem Template stehenbleiben, das es
    -- nicht mehr gibt.
    local D = S.oberflaeche and S.oberflaeche.designer
    if type(D) == "table" and type(D.Vergessen) == "function" then
        W.Gelingt(D.Vergessen, kennung)
    end
    local db = Sp.db
    if type(db) == "table" then
        if type(db["rahmen"]) == "table" then db["rahmen"][kennung] = nil end
        if type(db["vorlagen"]) == "table" then db["vorlagen"][kennung] = nil end
    end
    AufbauenJetzt()
    return true
end

local ERLAUBT = {
    ["an"] = "boolean", ["inGruppe"] = "boolean", ["imRaid"] = "boolean",
    ["allein"] = "boolean", ["titel"] = "boolean", ["rollen"] = "boolean",
    ["senkrecht"] = "boolean", ["wer"] = "string", ["name"] = "string",
    ["gruppen"] = "string",
    ["jeBlock"] = "number", ["abstandX"] = "number", ["abstandY"] = "number",
}
E.ERLAUBT = ERLAUBT
local GRENZEN = {["jeBlock"] = {1, 40}, ["abstandX"] = {0, 60},
    ["abstandY"] = {0, 60}}
E.GRENZEN = GRENZEN

function E.Stellen(kennung, schluessel, wert)
    local e = E.Finden(kennung)
    if not e then return false end
    if ERLAUBT[schluessel] ~= type(wert) then return false end
    local g = GRENZEN[schluessel]
    if g and (wert < g[1] or wert > g[2]) then return false end
    if schluessel == "wer" and not WER_DA[wert] then return false end
    if schluessel == "gruppen" then
        -- Was keine Ziffer 1..8 ist, faellt heraus; nichts uebrig
        -- heisst "alle".
        local _, sauber = E.GruppenLesen(wert)
        wert = sauber
    end
    if schluessel == "name" then
        local ok, sauber = E.NameGueltig(wert)
        if not ok then return false, sauber end
        wert = sauber
        local F = Fenstermodul()
        if type(F) == "table" and type(F.RAHMEN_NAME) == "table" then
            F.RAHMEN_NAME[kennung] = wert
        end
        local b = bau[kennung]
        if b and b.griff and type(V.GriffText) == "function" then
            V.GriffText(b.griff, wert)
        end
    end
    e[schluessel] = wert
    Aufbauen()
    return true
end

-------------------------------------------------
-- Ereignisse
-------------------------------------------------
if type(Sp.NachLaden) == "function" then
    Sp.NachLaden(function() E.Anmelden() end)
end

local lauscher = CreateFrame("Frame")
E.lauscher = lauscher
local function Hoeren(name)
    if type(Kann) == "table" and type(Kann.EreignisGilt) == "function"
        and not Kann.EreignisGilt(name) then
        return false
    end
    lauscher:RegisterEvent(name)
    return true
end
Hoeren("PLAYER_ENTERING_WORLD")
Hoeren("GROUP_ROSTER_UPDATE")
Hoeren("PLAYER_ROLES_ASSIGNED")
Hoeren("ROLE_CHANGED_INFORM")
lauscher:SetScript("OnEvent", function(_, ereignis)
    -- Die Namen stehen erst zur Verfuegung, wenn die Oberflaeche
    -- geladen ist -- die Anmeldung nach Sp.Laden kann davor liegen.
    E.Anmelden()
    sparsam = (ereignis ~= "PLAYER_ENTERING_WORLD")
    Aufbauen()
    sparsam = false
end)

if S.kern.vorlage and S.kern.vorlage.Horchen then
    S.kern.vorlage.Horchen(function(art)
        if type(art) == "string" and Sp.EIGEN and Sp.EIGEN[art] then
            Aufbauen()
        end
    end)
end

-- Was dieses Modul sieht -- fuer /sana fenster.
function E.Bericht()
    local z = {}
    local liste = E.Liste()
    z[#z + 1] = "eigene Fenster: " .. #liste .. "   Vorschau: "
        .. tostring(VorschauZahl())
    for _, e in ipairs(liste) do
        local k = tostring(e["kennung"])
        local b = bau[k]
        local breite, hoehe = Masse(k)
        z[#z + 1] = "  " .. k .. " \"" .. tostring(e["name"]) .. "\""
            .. "   an: " .. tostring(e["an"] == true)
            .. "   zeigt: " .. tostring(e["wer"])
            .. "   Gruppen: " .. ((e["gruppen"] or "") ~= ""
                and tostring(e["gruppen"]) or "alle")
            .. "   allein: " .. tostring(e["allein"] ~= false)
            .. "   gilt jetzt: " .. tostring(E.Gilt(e))
            .. "   Rahmen: " .. tostring(Sp.IstRahmen(k))
        z[#z + 1] = "     Masse " .. tostring(breite) .. "x" .. tostring(hoehe)
            .. "   je Reihe: " .. tostring(e["jeBlock"])
            .. ((e["senkrecht"] ~= false) and "   senkrecht" or "   waagerecht")
            .. "   Knöpfe: " .. (b and #b.knoepfe or 0)
            .. "   belegt: " .. (b and b.vorhanden or 0)
    end
    return z
end
