--[==[
Trockenlauf 0.134.0: geteilte Medien anderer Addons (LibSharedMedia).

  1. OHNE die Bibliothek: nichts ändert sich, nichts wirft.
  2. MIT ihr: ihre Balkentexturen stehen hinten in der Texturauswahl,
     mit Vorsatz; was Sana schon führt, kommt nicht doppelt; was keinen
     Pfad hat, gar nicht.
  3. Ihre Schriften stehen in der Schriftwahl, jede als Schriftobjekt
     mit einem Namen, der aus dem NAMEN der Schrift kommt.
  4. Meldet ein Addon später etwas an, kommt es dazu.
  5. Ein LibStub, das wirft oder Unsinn gibt, schadet nicht.
  6. Die Bibliothek ist NICHT eingebettet.

Umgebungsvariablen: SANA, TOC, KARG.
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

local function Welt()
    return {print = function() end, gruppe = 0, leben = 70, lebenMax = 100,
        name = "Nolaf", klasse = "PRIEST", kraftTyp = 0, kraftToken = "MANA",
        zeiger = {0, 0}, keineVorlagen = KARG, vorhanden = {player = true}}
end
local function Feuern(welt, ereignis)
    for _, f in ipairs(welt.rahmen or {}) do
        if f._ereignisse and f._ereignisse[ereignis] and f._skripte
            and f._skripte.OnEvent then
            pcall(f._skripte.OnEvent, f, ereignis)
        end
    end
end

-- Eine Bibliothek, wie die Doku sie beschreibt: List, Fetch,
-- RegisterCallback. Geholt über ein aufrufbares LibStub.
local function Bibliothek()
    local lib = {daten = {statusbar = {}, font = {}}, hoerer = {}, rufe = 0}
    function lib:List(art)
        local namen = {}
        for name in pairs(self.daten[art] or {}) do namen[#namen + 1] = name end
        table.sort(namen)
        return namen
    end
    function lib:Fetch(art, name, ohneVorgabe)
        self.rufe = self.rufe + 1
        self.letztesOhne = ohneVorgabe
        return (self.daten[art] or {})[name]
    end
    function lib.RegisterCallback(ziel, ereignis, fn)
        lib.hoerer[#lib.hoerer + 1] = {ziel = ziel, ereignis = ereignis, fn = fn}
    end
    function lib:Melden(art, name, pfad)
        self.daten[art][name] = pfad
        for _, h in ipairs(self.hoerer) do
            if h.ereignis == "LibSharedMedia_Registered" then
                h.fn("LibSharedMedia_Registered", art, name)
            end
        end
    end
    local stub = setmetatable({gefragt = {}}, {__call = function(selbst, name, still)
        selbst.gefragt[#selbst.gefragt + 1] = {name, still}
        if name == "LibSharedMedia-3.0" then return lib end
        return nil
    end})
    return lib, stub
end

local function Zaehlen(liste, vorsatz)
    local n = 0
    for _, e in ipairs(liste) do
        if type(e.text) == "string" and e.text:sub(1, #vorsatz) == vorsatz then
            n = n + 1
        end
    end
    return n
end
local function Finden(liste, text)
    for _, e in ipairs(liste) do if e.text == text then return e end end
    return nil
end

-------------------------------------------------
-- 1. Ohne die Bibliothek
-------------------------------------------------
local ohneTexturen, ohneSchriften
do
    local welt = Welt()
    local S, u = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)
    Feuern(welt, "PLAYER_LOGIN"); Feuern(welt, "PLAYER_ENTERING_WORLD")
    local A, F = S.kern.aussehen, S.oberflaeche.fenster
    local Sw = S.oberflaeche.schriftwahl
    pruefe("1 eine Bibliothek ohne LibStub", A.Medienbibliothek(), nil)
    pruefe("1 Medien ohne Bibliothek", #A.Medien("statusbar"), 0)
    pruefe("1 Horchen ohne Bibliothek", A.MedienHorchen(function() end), false)
    local t = F.Texturen()
    ohneTexturen = #t
    wahr("1 keine Texturen", ohneTexturen >= 10)
    pruefe("1 geteilte Texturen ohne Bibliothek", Zaehlen(t, "SM: "), 0)
    ohneSchriften = #Sw.Schriften()
    pruefe("1 geteilte Schriften ohne Bibliothek",
        Zaehlen(Sw.Schriften(), "SM: "), 0)
    wahr("1 der Bericht wirft", pcall(Sw.Bericht))
    -- Die Liste bleibt dieselbe Tabelle, solange sich nichts ändert.
    wahr("1 die Texturliste wird jedes Mal neu gebaut", F.Texturen() == t)
end

-------------------------------------------------
-- 2. bis 4. Mit der Bibliothek
-------------------------------------------------
do
    local welt = Welt()
    local S, u = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)
    local lib, stub = Bibliothek()
    u.LibStub = stub
    local A, F = S.kern.aussehen, S.oberflaeche.fenster
    local Sw = S.oberflaeche.schriftwahl
    local eigene = A.BALKEN_EIGENE[1].wert
    lib.daten.statusbar = {
        ["Minimalist"] = "Interface\\AddOns\\Fremd\\Minimalist.tga",
        ["Aluminium"] = "Interface\\AddOns\\Fremd\\Aluminium.tga",
        -- derselbe Pfad wie eine von Sanas eigenen: nicht doppelt
        ["Doppelt"] = eigene,
        -- kein Pfad, sondern eine Dateinummer: nicht in die Liste
        ["Nummer"] = 12345,
    }
    lib.daten.font = {
        ["Expressway"] = "Interface\\AddOns\\Fremd\\Expressway.ttf",
        ["PT Sans Narrow"] = "Interface\\AddOns\\Fremd\\PTSansNarrow.ttf",
    }
    Feuern(welt, "PLAYER_LOGIN"); Feuern(welt, "PLAYER_ENTERING_WORLD")

    wahr("2 die Bibliothek wird nicht gefunden", A.Medienbibliothek() == lib)
    pruefe("2 LibStub wird nicht still gefragt", stub.gefragt[1][2], true)
    pruefe("2 nach dem falschen Namen gefragt", stub.gefragt[1][1],
        "LibSharedMedia-3.0")
    pruefe("2 Medien: nur die mit Pfad", #A.Medien("statusbar"), 3)
    pruefe("2 Fetch ohne noDefault", lib.letztesOhne, true)

    local t = F.Texturen()
    pruefe("2 Zahl der geteilten Texturen", Zaehlen(t, "SM: "), 2)
    pruefe("2 Zahl der Texturen insgesamt", #t, ohneTexturen + 2)
    local m = Finden(t, "SM: Minimalist")
    wahr("2 Minimalist fehlt", m ~= nil)
    if m then
        pruefe("2 Pfad", m.wert, "Interface\\AddOns\\Fremd\\Minimalist.tga")
        pruefe("2 Muster", m.muster, m.wert)
    end
    pruefe("2 die doppelte steht drin", Finden(t, "SM: Doppelt"), nil)
    pruefe("2 die mit Dateinummer steht drin", Finden(t, "SM: Nummer"), nil)
    -- HINTEN: Sanas eigene und Blizzards bleiben davor.
    pruefe("2 die geteilten stehen nicht hinten", t[#t].geteilt, true)
    pruefe("2 die erste ist eine geteilte", t[1].geteilt, nil)
    -- Die Datenbank trägt den Pfad wie jeden anderen.
    wahr("2 die Texturprobe lehnt den Pfad ab", A.BalkenTraegt(m and m.wert))

    -- 3. Schriften
    local liste = Sw.Schriften()
    pruefe("3 Zahl der geteilten Schriften", Zaehlen(liste, "SM: "), 2)
    pruefe("3 Zahl der Schriften insgesamt", #liste, ohneSchriften + 2)
    local e = Finden(liste, "SM: PT Sans Narrow")
    wahr("3 PT Sans Narrow fehlt", e ~= nil)
    if e then
        pruefe("3 Name des Schriftobjekts", e.name,
            S.PRAEFIX .. "SchriftSMPTSansNarrow")
        pruefe("3 derselbe Name aus Sw.GeteiltName", e.name,
            Sw.GeteiltName("PT Sans Narrow"))
        wahr("3 das Schriftobjekt gibt es nicht", Sw.IstSchrift(e.name))
        local o = u[e.name]
        local pfad = o and o:GetFont()
        pruefe("3 das Objekt trägt nicht die Datei", type(pfad) == "string"
            and pfad:lower(), ("Interface\\AddOns\\Fremd\\PTSansNarrow.ttf"):lower())
    end
    pruefe("3 ein Name ohne Buchstaben", Sw.GeteiltName("---"), nil)
    pruefe("3 kein Name", Sw.GeteiltName(nil), nil)

    -- 4. Später angemeldet
    pruefe("4 kein Hörer angemeldet", #lib.hoerer, 1)
    lib:Melden("statusbar", "Spaet", "Interface\\AddOns\\Fremd\\Spaet.tga")
    local t2 = F.Texturen()
    wahr("4 die später angemeldete Textur fehlt", Finden(t2, "SM: Spaet") ~= nil)
    pruefe("4 Zahl danach", Zaehlen(t2, "SM: "), 3)
    lib:Melden("font", "Roboto", "Interface\\AddOns\\Fremd\\Roboto.ttf")
    wahr("4 die später angemeldete Schrift fehlt",
        Finden(Sw.Schriften(), "SM: Roboto") ~= nil)
    wahr("4 ihr Schriftobjekt fehlt", Sw.IstSchrift(Sw.GeteiltName("Roboto")))
    -- Die Namen der alten sind dieselben geblieben.
    pruefe("4 der Name einer alten Schrift hat sich geändert",
        Finden(Sw.Schriften(), "SM: PT Sans Narrow").name,
        S.PRAEFIX .. "SchriftSMPTSansNarrow")
    wahr("4 der Bericht wirft", pcall(Sw.Bericht))
end

-------------------------------------------------
-- 5. Ein LibStub, das wirft oder Unsinn gibt
-------------------------------------------------
do
    local welt = Welt()
    local S, u = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)
    local A, F = S.kern.aussehen, S.oberflaeche.fenster
    u.LibStub = function() error("mit Absicht") end
    Feuern(welt, "PLAYER_LOGIN")
    pruefe("5 wirft: Bibliothek", A.Medienbibliothek(), nil)
    wahr("5 wirft: die Texturliste wirft", pcall(F.Texturen))
    u.LibStub = function() return {} end
    pruefe("5 leere Tabelle: Bibliothek", A.Medienbibliothek(), nil)
    u.LibStub = function() return {List = function() error("x") end,
        Fetch = function() end} end
    pruefe("5 List wirft: Medien", #A.Medien("statusbar"), 0)
    u.LibStub = function() return {List = function() return {"A", "B"} end,
        Fetch = function(_, _, name) if name == "A" then error("x") end
            return "Pfad\\B" end} end
    pruefe("5 Fetch wirft bei einem: der andere bleibt",
        #A.Medien("statusbar"), 1)
    u.LibStub = "kein Aufruf"
    pruefe("5 LibStub ist eine Zeichenkette", A.Medienbibliothek(), nil)
end

-------------------------------------------------
-- 6. Nicht eingebettet
-------------------------------------------------
do
    local p = io.popen('find "' .. WURZEL .. '" -iname "*sharedmedia*" '
        .. '-not -path "*/.git/*" -o -iname "LibStub*" -not -path "*/.git/*"')
    local gefunden = p:read("*a") p:close()
    pruefe("6 die Bibliothek liegt im Paket: " .. gefunden, gefunden, "")
    for _, toc in ipairs({"Sana.toc", "Sana_Camelot.toc"}) do
        local f = assert(io.open(WURZEL .. "/" .. toc, "rb"))
        local text = f:read("*a") f:close()
        pruefe("6 " .. toc .. " lädt die Bibliothek",
            text:lower():find("sharedmedia", 1, true), nil)
    end
end

print("---- medien_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
