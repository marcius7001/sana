-- Trockenlauf: das Gerippe -- TOC, Dateien, Fremdcode.
local WURZEL = os.getenv("SANA") or ".."
local fehler = 0
local function melde(t) print("FEHLER: " .. t) fehler = fehler + 1 end
local function pruefe(t, ist, soll)
    if ist ~= soll then melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll)) end
end
local function Lies(rel)
    local f = io.open(WURZEL .. "/" .. rel, "rb")
    if not f then return nil end
    local s = f:read("*a"):gsub("\r\n", "\n"); f:close(); return s
end

-------------------------------------------------
-- 1. Beide TOC tragen dieselbe Dateiliste
-------------------------------------------------
local function Dateiliste(toc)
    local t = assert(Lies(toc), toc .. " fehlt")
    local liste = {}
    for zeile in t:gmatch("[^\n]+") do
        zeile = zeile:gsub("%s+$", "")
        if zeile ~= "" and not zeile:match("^##") and not zeile:match("^#") then
            liste[#liste + 1] = zeile
        end
    end
    return liste, t
end

local haupt, tocHaupt = Dateiliste("Sana.toc")
local camelot, tocCamelot = Dateiliste("Sana_Camelot.toc")

pruefe("1 gleich viele Dateien in beiden TOC", #haupt, #camelot)
for i = 1, math.min(#haupt, #camelot) do
    if haupt[i] ~= camelot[i] then
        melde("1 Zeile " .. i .. " weicht ab: " .. haupt[i] .. " / " .. camelot[i])
    end
end

-- Die Interface-Zeilen müssen sich unterscheiden -- sonst lädt ein
-- Client die falsche Fassung oder gar keine.
pruefe("1 Mainline-Interface", tocHaupt:match("## Interface: (%d+)"), "120005")
pruefe("1 Camelot-Interface", tocCamelot:match("## Interface: (%d+)"), "16001")

-------------------------------------------------
-- 2. Jede TOC-Zeile gibt es, jede Datei steht in der TOC
-------------------------------------------------
local inToc = {}
for _, zeile in ipairs(haupt) do
    local rel = zeile:gsub("\\", "/")
    inToc[rel] = true
    if not Lies(rel) then melde("2 in der TOC, aber nicht da: " .. rel) end
end

-- NOCH NICHT EINGETRAGEN.
--
-- Eine Datei darf hier stehen, solange sie gebaut, aber noch nicht in
-- die beiden TOC aufgenommen ist -- der Eintrag kommt von Hand, weil
-- an den TOC in derselben Runde noch anderes geschieht. Die Ausnahme
-- ist eng und räumt sich selbst auf: steht die Datei in der TOC,
-- schlägt der Eintrag HIER an und muss weg. Für jede andere neue
-- Datei bleibt die Prüfung scharf.
local NOCH_NICHT = {}

for rel in pairs(NOCH_NICHT) do
    if inToc[rel] then
        melde("2 " .. rel .. " steht jetzt in der TOC"
            .. " -- die Ausnahme NOCH_NICHT gehoert weg")
    end
    if not Lies(rel) then
        melde("2 " .. rel .. " gibt es nicht mehr"
            .. " -- die Ausnahme NOCH_NICHT gehoert weg")
    end
    -- LAUT GESAGT, bei JEDEM Lauf. Eine Ausnahme, die still gilt, ist
    -- eine Datei, die im Spiel nicht geladen wird und von der es
    -- niemand merkt -- im Trockenlauf ist sie dabei (Stube.Ladeliste
    -- hängt sie ein), im Spiel nicht.
    print("   HINWEIS: " .. rel .. " ist gebaut, steht aber noch in"
        .. " KEINER der beiden TOC -- der Eintrag kommt von Hand")
end

local p = io.popen('find "' .. WURZEL .. '" -type f \\( -name "*.lua" -o -name "*.xml" \\) '
    .. '-not -path "*/Pruefung/*" -not -path "*/.git/*" '
    -- "Werkzeug-*" seit 0.81.0: Werkzeug-preset.lua ist Lua, laeuft
    -- aber AUSSERHALB des Spiels und gehoert in keine TOC -- wie die
    -- beiden anderen Werkzeuge, die es nur nie traf, weil sie .py und
    -- .sh sind.
    .. '-not -name "Werkzeug-*"')
for pfad in p:lines() do
    local rel = pfad:sub(#WURZEL + 2)
    if not inToc[rel] and not NOCH_NICHT[rel] then
        melde("2 nicht in der TOC: " .. rel)
    end
end
p:close()

-------------------------------------------------
-- 3. Ladereihenfolge
-------------------------------------------------
local pos = {}
for i, zeile in ipairs(haupt) do pos[zeile:gsub("\\", "/")] = i end
pruefe("3 Kennung zuerst", pos["Kern/Kennung.lua"], 1)
if pos["Rahmen/Knopf.xml"] and pos["Rahmen/Knopf.lua"]
    and pos["Rahmen/Knopf.xml"] > pos["Rahmen/Knopf.lua"] then
    melde("3 Knopf.xml laedt nach Knopf.lua -- die Vorlage fehlt dann")
end
for _, paar in ipairs({
    {"Kern/Werte.lua", "Module/Lebensbalken.lua"},
    {"Kern/Pixel.lua", "Rahmen/Knopf.lua"},
    {"Rahmen/Knopf.lua", "Rahmen/Gruppe.lua"},
    {"Rahmen/Knopf.lua", "Klick/Klickzauber.lua"},
    -- Seit 0.12.0 liegt die Klickbelegung in SanaDB: Klick/Klickzauber
    -- holt Sp.Rahmenteil und Sp.Auffuellen beim LADEN (VORGABE,
    -- Einstellung) und braucht Kern/Speicher davor.
    {"Kern/Speicher.lua", "Klick/Klickzauber.lua"},
}) do
    if pos[paar[1]] and pos[paar[2]] and pos[paar[1]] > pos[paar[2]] then
        melde("3 " .. paar[1] .. " muss vor " .. paar[2] .. " laden")
    end
end

-------------------------------------------------
-- 4. Kein fremder Code
--
-- Sana enthält keine Zeile fremden Codes. Diese Prüfung hält das fest,
-- damit es auch in einem halben Jahr noch gilt.
-------------------------------------------------
-- Zusammengesetzt, damit diese Datei nicht selbst anschlägt: sie wird
-- mitgeprüft, und das soll sie auch.
local C = "C" .. "ell"
local verboten = {C .. "%.", C .. "DB", C .. "Parent", C .. "_",
                  "iF" .. "uncs", "ender" .. "neko", "pixelPerfect" .. "Funcs"}

-- 4e. (0.91.4) BEIDE TOC NENNEN DAS LOGO, und die Datei liegt da. Ein
-- IconTexture auf eine fehlende Datei zeigt in der Addon-Liste ein
-- gruenes Quadrat.
do
    local soll = "Interface\\AddOns\\Sana\\Media\\Logo\\Sana"
    for _, name in ipairs({"Sana.toc", "Sana_Camelot.toc"}) do
        local f = io.open(WURZEL .. "/" .. name, "rb")
        local inhalt = f and f:read("*a") or ""
        if f then f:close() end
        if inhalt:match("## IconTexture: ([^\r\n]+)") ~= soll then
            melde("4e " .. name .. " nennt das Logo nicht")
        end
    end
    for _, datei in ipairs({"Sana.tga", "Knopf.tga"}) do
        local f = io.open(WURZEL .. "/Media/Logo/" .. datei, "rb")
        if not f then melde("4e Media/Logo/" .. datei .. " fehlt")
        else
            -- Unkomprimiert, 32 Bit, Kantenlaenge eine Zweierpotenz:
            -- alles andere zeigt der Client nicht.
            local k = f:read(18); f:close()
            local w, h = k:byte(13) + k:byte(14) * 256, k:byte(15) + k:byte(16) * 256
            if k:byte(3) ~= 2 or k:byte(17) ~= 32 or w ~= h
                or (w ~= 64 and w ~= 128 and w ~= 256) then
                melde("4e Media/Logo/" .. datei .. " hat das falsche Format")
            end
        end
    end
end

-- 4a. DER NAME DES VORBILDS STEHT NIRGENDS MEHR (0.91.1) -- nicht im
-- Code und auch nicht in Kommentaren, Changelog oder README.
-- Verlangt: "Da Sana eine komplett eigene Entwicklung ist, bitte alle
-- Hinweise darauf entfernen -- das kommt später in die Beschreibung".
--
-- ZWEI AUSNAHMEN, beide gehören Blizzard: die Methode
-- SetSpriteSheet<Name> und ihr Argument, das kleingeschrieben so heißt.
do
    local gross, klein = C, "c" .. "ell"
    local wort2 = "F" .. "ork"
    local L = "%." .. "lua"
    local FREMD = {"Click" .. "Castings" .. L, "Unit" .. "Button" .. L,
        "Aura" .. "Native" .. L, "Widgets/" .. "Widgets", "Modules/" .. "Indicators",
        "Modules/" .. "Layouts", "Defaults/" .. "%w+_", "[^%w_]Raid" .. "Frames/",
        "[^%w/_]Utils" .. L .. ":%d",
        "Gou" .. "yen", "Pri" .. "ss%f[%A]", "Ki" .. "va%f[%A]", "Ja" .. "das"}
    local p0 = io.popen('find "' .. WURZEL .. '" -type f \\( -name "*.lua" -o -name "*.xml"'
        .. ' -o -name "*.md" -o -name "*.py" -o -name "*.toc" -o -name "*.sh" \\)'
        .. ' -not -path "*/.git/*"')
    local dateien = 0
    for pfad in p0:lines() do
        dateien = dateien + 1
        local f = io.open(pfad, "rb")
        local nr = 0
        for zeile in f:lines() do
            nr = nr + 1
            local rest = zeile:gsub("SpriteSheet" .. gross, "")
            local tief = rest:lower()
            if rest:find(gross, 1, true) or tief:find(wort2:lower(), 1, true)
                or tief:find("ge" .. wort2:lower() .. "t", 1, true) then
                melde("4a der Name des Vorbilds steht in " .. pfad:sub(#WURZEL + 2)
                    .. ":" .. nr .. " -- " .. zeile:sub(1, 60))
            end
            -- 4d. (0.91.3) KEINE DATEIPFADE EINES FREMDEN QUELLBAUMS und
            -- keine Namen echter Charaktere. Ein Verweis "Datei:Zeile"
            -- in einen Baum, der nicht Sana und nicht Blizzard ist,
            -- liest sich wie eine Abschrift, auch wo keine ist.
            -- Zusammengesetzt, damit diese Datei nicht selbst anschlägt.
            for _, m in ipairs(FREMD) do
                if zeile:find(m) then
                    melde("4d fremder Dateipfad oder echter Name in "
                        .. pfad:sub(#WURZEL + 2) .. ":" .. nr .. " -- " .. zeile:sub(1, 60))
                end
            end
        end
        f:close()
    end
    p0:close()
    if dateien < 150 then melde("4a zu wenige Dateien gelesen (" .. dateien .. ")") end
end
local p2 = io.popen('find "' .. WURZEL .. '" -type f \\( -name "*.lua" -o -name "*.xml" \\) '
    .. '-not -path "*/.git/*"')
for pfad in p2:lines() do
    local f = io.open(pfad, "rb")
    local inhalt = f:read("*a"); f:close()
    -- Blockkommentare ausblenden, Zeilen aber erhalten.
    inhalt = inhalt:gsub("%-%-%[%[.-%]%]", function(block)
        return (block:gsub("[^\n]", " "))
    end)
    for _, muster in ipairs(verboten) do
        local zeileNr = 0
        for zeile in inhalt:gmatch("[^\n]*") do
            zeileNr = zeileNr + 1
            -- Der Name darf in Kommentaren vorkommen (wir erklären ja,
            -- warum etwas anders ist) -- aber nicht im Code.
            if zeile:match(muster) and not zeile:match("^%s*%-%-") then
                melde("4 Fremdcode-Verdacht in " .. pfad:sub(#WURZEL + 2)
                    .. ":" .. zeileNr .. " -- " .. muster)
            end
        end
    end
end
p2:close()

-------------------------------------------------
-- 4c. DIE BEGLEITTEXTE GIBT ES AUCH AUF ENGLISCH (0.91.2)
--
-- Verlangt: "entsprechende Dateien auch in englisch verfügbar machen"
-- -- und davor schon: "bitte immer gleich englisch nachziehen". Die
-- englische Versionsgeschichte veraltet sonst mit der ersten Fassung,
-- bei der niemand daran denkt.
-------------------------------------------------
do
    local function Lies(name)
        local f = io.open(WURZEL .. "/" .. name, "rb")
        if not f then melde("4c " .. name .. " fehlt") return "" end
        local t = f:read("*a"); f:close()
        return t
    end
    local de, en = Lies("CHANGELOG.md"), Lies("CHANGELOG.en.md")
    local fassungen = {}
    for v in de:gmatch("\n## (%d+%.%d+%.%d+) ") do fassungen[#fassungen + 1] = v end
    if #fassungen < 140 then melde("4c zu wenige Fassungen im Changelog gelesen") end
    local englisch = {}
    for v in en:gmatch("\n| (%d+%.%d+%.%d+) | [^\n]-%S |") do englisch[#englisch + 1] = v end
    if #englisch ~= #fassungen then
        melde("4c die englische Versionsgeschichte führt " .. #englisch
            .. " Fassungen, der Changelog " .. #fassungen)
    end
    for i, v in ipairs(fassungen) do
        if englisch[i] ~= v then
            melde("4c an Stelle " .. i .. " steht englisch " .. tostring(englisch[i])
                .. ", im Changelog " .. v)
            break
        end
    end
    -- Die zwei README verweisen aufeinander.
    local rEn, rDe = Lies("README.md"), Lies("README.de.md")
    if not rEn:find("README.de.md", 1, true) then melde("4c README.md verweist nicht auf die deutsche Fassung") end
    if not rDe:find("README.md", 1, true) then melde("4c README.de.md verweist nicht auf die englische Fassung") end
    if not rEn:find("## Features", 1, true) then melde("4c README.md ist nicht englisch") end
    if not rDe:find("## Was es kann", 1, true) then melde("4c README.de.md ist nicht deutsch") end
    if not rEn:find("CHANGELOG.en.md", 1, true) then melde("4c README.md nennt die englische Versionsgeschichte nicht") end
    -- Die Beschreibung in beiden TOC, englisch und deutsch.
    for _, toc in ipairs({"Sana.toc", "Sana_Camelot.toc"}) do
        local t = Lies(toc)
        if not t:find("\n## Notes: Healer", 1, false) then melde("4c " .. toc .. ": keine englische Beschreibung") end
        if not t:find("\n## Notes%-deDE: Heiler") then melde("4c " .. toc .. ": keine deutsche Beschreibung") end
    end
end

-------------------------------------------------
-- 4b. Die XML-Dateien müssen wohlgeformt sein
--
-- Gekostet hat das eine Fassung: in einem XML-Kommentar stand ein
-- doppelter Bindestrich. XML verbietet "--" innerhalb von <!-- -->; der
-- Parser bricht ab, die Vorlage wird nie angelegt, und der Folgefehler
-- lautet dann "Couldn't find inherited node" -- weit weg von der
-- Ursache. In Lua ist derselbe Bindestrich ein Kommentar, darum
-- schreibt er sich so leicht an die falsche Stelle.
-------------------------------------------------
local xmlDateien = {}
local p4 = io.popen('find "' .. WURZEL .. '" -name "*.xml" -not -path "*/.git/*"')
for pfad in p4:lines() do xmlDateien[#xmlDateien + 1] = pfad end
p4:close()

if #xmlDateien == 0 then melde("4b keine XML gefunden -- Schnitt veraltet?") end

for _, pfad in ipairs(xmlDateien) do
    local kurz = pfad:sub(#WURZEL + 2)
    local f = io.open(pfad, "rb")
    local inhalt = f:read("*a"); f:close()

    -- a) doppelter Bindestrich im Kommentar
    for block in inhalt:gmatch("<!%-%-(.-)%-%->") do
        if block:find("%-%-") then
            melde("4b doppelter Bindestrich im XML-Kommentar: " .. kurz)
        end
    end
    -- Ein unbeendeter Kommentar fällt oben durch das Raster.
    local auf = select(2, inhalt:gsub("<!%-%-", ""))
    local zu = select(2, inhalt:gsub("%-%->", ""))
    if auf ~= zu then
        melde("4b " .. kurz .. ": " .. auf .. " Kommentaranfaenge, " .. zu .. " Enden")
    end

    -- b) wenn python3 da ist, richtig parsen lassen
    local probe = io.popen("command -v python3 2>/dev/null")
    local haben = probe:read("*l"); probe:close()
    if haben and haben ~= "" then
        local lauf = io.popen('python3 -I -c "import xml.etree.ElementTree as E,sys;'
            .. 'E.parse(sys.argv[1])" "' .. pfad .. '" 2>&1')
        local ausgabe = lauf:read("*a"); lauf:close()
        if ausgabe and ausgabe:match("%S") then
            melde("4b XML nicht wohlgeformt: " .. kurz .. " -- "
                .. ausgabe:gsub("%s+$", ""))
        end
    end

    -- c) jede virtuelle Vorlage, die hier steht, muss auch benutzt werden
    --    (und umgekehrt findet Abschnitt 4c den fehlenden Eintrag)
    for name in inhalt:gmatch('name="([%w_]+)"[^>]*virtual="true"') do
        local gefunden = false
        local p5 = io.popen('grep -rl "' .. name .. '" "' .. WURZEL
            .. '" --include="*.lua" | grep -v Pruefung || true')
        for _ in p5:lines() do gefunden = true end
        p5:close()
        if not gefunden then
            melde("4b Vorlage " .. name .. " wird nirgends benutzt")
        end
    end
end

-------------------------------------------------
-- 5. Der Name steht an einer Stelle
-------------------------------------------------
local kennung = assert(Lies("Kern/Kennung.lua"))
pruefe("5 Name in Kennung.lua", kennung:match('S%.NAME = "(%a+)"'), "Sana")
-- Der Name darf in Kennung.lua stehen und in der XML (die kennt keine
-- Variablen). Überall sonst wäre er ein späteres Umbenennungsproblem.
-- DER NAME ALS WORT (0.141.0): danach kein Buchstabe. Im Spanischen
-- beginnen "Sanador" und "Sanación" mit denselben vier Buchstaben, und
-- das sind Blizzards Wörter für Heiler und Heilung, nicht der Name.
local p3 = io.popen('grep -rlE --include="*.lua" "\\"' .. "Sa" .. 'na([^a-zA-Z\\x80-\\xff]|$)" "' .. WURZEL .. '" '
    .. '| grep -v Pruefung | grep -v Kennung.lua || true')
for pfad in p3:lines() do
    if pfad ~= "" then
        melde("5 harter Name außerhalb von Kennung.lua: " .. pfad:sub(#WURZEL + 2))
    end
end
p3:close()

-------------------------------------------------
-- 5b. Die Vorgabe-Balkentextur hat EINEN Besitzer
--
-- Derselbe Grund wie beim Namen oben: der Pfad stand dreimal im Baum
-- (Kern/Speicher.lua, Module/Lebensbalken.lua, Oberflaeche/Fenster.lua).
-- Liefe eine der Abschriften weg, wäre der Fehler still -- die
-- Auswahl zeigte den rohen Pfad statt "Glatt", weil der Vergleich
-- in AuswahlBauen auf Zeichengleichheit beruht. Jetzt steht er in
-- Kern/Aussehen.lua, und nur dort.
--
-- Das Muster ist zusammengesetzt, damit diese Datei nicht über sich
-- selbst anschlägt -- sie wird von Abschnitt 4 mitgeprüft.
local WEISS = "WHITE" .. "8x8"
local p5 = io.popen('grep -ril --include="*.lua" "' .. WEISS .. '" "' .. WURZEL
    -- Kern/Preset.lua UND DAS WERKZEUG DAZU sind ausgenommen (0.81.0):
    -- das Preset ist ERZEUGTE DATEN -- ein gespeichertes Profil, in
    -- dem der Pfad als Wert eines Indikators steht, nicht als zweite
    -- Vorgabe. Verglichen wird er dort mit nichts.
    .. '" | grep -v Pruefung | grep -v "Kern/Preset.lua" | grep -v "Werkzeug-" || true')
local weissDateien = {}
for pfad in p5:lines() do
    if pfad ~= "" then weissDateien[#weissDateien + 1] = pfad:sub(#WURZEL + 2) end
end
p5:close()
pruefe("5b Vorgabe-Balkentextur steht in: "
    .. table.concat(weissDateien, ", "), #weissDateien, 1)
if #weissDateien == 1 then
    pruefe("5b Vorgabe-Balkentextur steht in der falschen Datei",
        weissDateien[1], "Kern/Aussehen.lua")
end

-------------------------------------------------
-- 5c. Die Grafiken LIEGEN DA und sind gültige TGA
--
-- Es ist die EINZIGE Stelle, an der sich das prüfen lässt: SetTexture
-- WIRFT NICHT bei einem fehlenden Pfad, es lässt die Fläche leer. Eine
-- fehlende Schattengrafik wäre im Spiel also ein Knopf ohne Schatten,
-- und niemand käme auf die Datei. Im Repo lässt sich dagegen nachsehen.
--
-- Gemessen wird gegen das Format, das Media/Rund/Grafiken_erzeugen.py
-- schreibt: 64 x 64 Texel, unkomprimiert (Typ 2), 32 Bit, Ursprung
-- unten links (Deskriptor 8). 18 Byte Kopf + 64 * 64 * 4 = 16402.
local TGA_GROESSE = 64
local TGA_BYTES = 18 + TGA_GROESSE * TGA_GROESSE * 4

local function TgaPruefen(name)
    local roh = Lies("Media/Rund/" .. name)
    if not roh then
        melde("5c Grafik fehlt: " .. name)
        return
    end
    -- Lies() ersetzt \r\n durch \n -- bei einer Binärdatei wäre das
    -- eine Verfälschung. Darum roh neu lesen, ohne Ersetzung.
    local f = io.open(WURZEL .. "/Media/Rund/" .. name, "rb")
    roh = f:read("*a"); f:close()
    if #roh ~= TGA_BYTES then
        melde("5c " .. name .. " ist " .. #roh .. " Byte, erwartet " .. TGA_BYTES)
        return
    end
    local function b(i) return roh:byte(i) end
    -- Kopf: ID-Länge 0, keine Farbkarte, Typ 2 (unkomprimiert RGB)
    pruefe("5c " .. name .. " ID-Laenge", b(1), 0)
    pruefe("5c " .. name .. " Farbkartentyp", b(2), 0)
    pruefe("5c " .. name .. " Bildtyp", b(3), 2)
    -- Breite und Höhe, little endian, an Byte 13 und 15
    pruefe("5c " .. name .. " Breite", b(13) + b(14) * 256, TGA_GROESSE)
    pruefe("5c " .. name .. " Höhe", b(15) + b(16) * 256, TGA_GROESSE)
    pruefe("5c " .. name .. " Bittiefe", b(17), 32)
    pruefe("5c " .. name .. " Deskriptor (8 = Alpha, unten links)", b(18), 8)
end

TgaPruefen("SchattenEckig.tga")
for r = 1, 16 do
    TgaPruefen(("SchattenRund%02d.tga"):format(r))
end
-- Und SchattenRund00.tga darf es NICHT geben: bei Radius 0 ist der
-- Kasten eckig, das ist SchattenEckig.tga. Zwei Namen für dieselbe
-- Grafik wären zwei Wahrheiten -- und A.SchattenDatei(0) nennt
-- ausdrücklich die eckige.
local f00 = io.open(WURZEL .. "/Media/Rund/SchattenRund00.tga", "rb")
if f00 then
    f00:close()
    melde("5c SchattenRund00.tga liegt da -- bei Radius 0 gilt"
        .. " SchattenEckig.tga, zwei Namen für eine Grafik")
end

-- Die Masken genauso, nur 32 x 32: ohne sie gibt es keine runden Ecken,
-- und auch das wäre im Spiel still.
local MASKE_BYTES = 18 + 32 * 32 * 4
-- DIE BEIDEN ZEICHEN, seit 0.35.0: Haken und Pfeil. Sie sind keine
-- Masken, sondern weisse Texturen, die Lua einfaerbt -- dieselbe
-- Größe und darum dieselbe Prüfung. Fehlt eine davon, hat der
-- Haken kein Häkchen und die Auswahlliste keinen Pfeil, und zwar
-- still: SetTexture auf eine fehlende Datei wirft nicht.
for _, name in ipairs({"Haken.tga", "Pfeil.tga", "Kehre.tga"}) do
    local f = io.open(WURZEL .. "/Media/Rund/" .. name, "rb")
    if not f then
        melde("5c Zeichen fehlt: " .. name)
    else
        local n = #f:read("*a"); f:close()
        if n ~= MASKE_BYTES then
            melde("5c " .. name .. " ist " .. n .. " Byte, erwartet "
                .. MASKE_BYTES)
        end
    end
end
for r = 0, 16 do
    for _, art in ipairs({"Rund", "Loch"}) do
        local name = ("%s%02d.tga"):format(art, r)
        local f = io.open(WURZEL .. "/Media/Rund/" .. name, "rb")
        if not f then
            melde("5c Maske fehlt: " .. name)
        else
            local n = #f:read("*a"); f:close()
            if n ~= MASKE_BYTES then
                melde("5c " .. name .. " ist " .. n .. " Byte, erwartet "
                    .. MASKE_BYTES)
            end
        end
    end
end

-------------------------------------------------
-- 6. WAS DAS ADDON IN DER WELT HINTERLAESST: genau zwei Namen
--
-- In WoW ist der globale Namensraum GETEILT. Ein Addon, das dort
-- einen Namen wie "Zeigen" oder "Anwenden" ablegt, kollidiert mit
-- jedem anderen Addon, das denselben Namen vergibt -- und zwar
-- still: der eine ueberschreibt den anderen, und was danach
-- geschieht, hängt an der Ladereihenfolge. Es ist der unangenehmste
-- Fehler, den es gibt, weil er beim Nutzer auftritt und bei uns nie.
--
-- GEMESSEN UND NICHT GELESEN: ein Blick in die Quellen fand solche
-- Namen nur, wenn man weiß, wonach man sucht -- eine vergessene
-- Vorwaertsdeklaration (local Zeigen) sieht aus wie eine Zuweisung.
-- Gemessen wird darum die UMGEBUNG: was nach dem Laden darin steht
-- und vorher nicht, hat das Addon angelegt.
--
--   Sana        -- die Addon-Tabelle, wie im Spiel global angemeldet
--   SLASH_SANA1 -- der Schraegstrichbefehl; Blizzard LIEST diesen
--                  Namen aus dem globalen Raum, er MUSS dort stehen
-------------------------------------------------
do
    local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")
    -- DER ADDON-NAME wird NICHT abgeschrieben, sondern nach dem
    -- Laden aus Kern/Kennung.lua genommen -- Abschnitt 5b dieses
    -- Laufs besteht ohnehin darauf, dass er sonst nirgends in einer
    -- Zeichenkette steht. Gesetzt wird er weiter unten, gebraucht
    -- erst danach.
    local ADDON
    local welt = {print = function() end, gruppe = 5, leben = "GEHEIM",
        lebenMax = "GEHEIM", name = "GEHEIM", klasse = "PRIEST",
        kraftTyp = 0, kraftToken = "MANA", zeiger = {0, 0}}
    -- Eine FRISCHE Umgebung als Vergleich, nicht eine abgeschriebene
    -- Liste: die Attrappe wächst mit jeder neuen API, und eine
    -- abgeschriebene Liste wäre beim nächsten Zuwachs falsch.
    local rein = Stube.Umgebung(welt)
    local vorher = {}
    for k in pairs(rein) do vorher[k] = true end

    -- DIE REGEL: ein globaler Name MUSS mit dem Addon-Namen
    -- anfangen. Das ist schaerfer als eine Liste von Ausnahmen und
    -- braucht keine Pflege: "Sana" selbst, die Schriftobjekte
    -- (CreateFont meldet seinen Namen global an -- so referenziert
    -- WoW ein Schriftobjekt, es gibt keinen anderen Weg), und was
    -- später dazukommt, tragen alle dasselbe Präfix. Ein
    -- verrutschtes "Zeigen" oder "Anwenden" trägt es nicht.
    --
    -- SLASH_SANA1 ist die eine Ausnahme, und keine beliebige:
    -- Blizzard LIEST diesen Namen aus dem globalen Raum, er muss
    -- genau so heissen.
    local ERLAUBT = {SLASH_SANA1 = true}
    local function Erlaubt(name)
        if ERLAUBT[name] then return true end
        return name:sub(1, #ADDON) == ADDON
    end
    local function Neue(u, vorher)
        local liste = {}
        for k in pairs(u) do
            if not vorher[k] then liste[#liste + 1] = tostring(k) end
        end
        table.sort(liste)
        return liste
    end
    local function Melden(wann, liste)
        for _, name in ipairs(liste) do
            if not Erlaubt(name) then
                melde("6 DAS ADDON LEGT " .. wann .. " EINEN GLOBALEN"
                    .. " NAMEN AN: " .. name .. " -- fehlt ein local?")
            end
        end
    end
    -- Die TOC führt Windows-Pfade und auch die XML-Dateien; geladen
    -- wird nur Lua, wie in jedem anderen Lauf.
    local dateien = {}
    for _, rel in ipairs(haupt) do
        if rel:match("%.lua$") then
            dateien[#dateien + 1] = (rel:gsub("\\", "/"))
        end
    end
    local S6, u = Stube.Laden(WURZEL, dateien, welt)
    ADDON = S6 and S6.ORDNER
    if type(ADDON) ~= "string" or ADDON == "" then
        melde("6 der Addon-Name ist nicht zu bekommen -- die"
            .. " Praefixregel prüft nichts")
        ADDON = "\0"
    end
    local neue = Neue(u, vorher)
    Melden("BEIM LADEN", neue)

    -- UND NOCH EINMAL, NACHDEM ALLES GEBAUT IST.
    --
    -- Eine Zuweisung innerhalb einer Funktion läuft erst, wenn die
    -- Funktion läuft -- eine vergessene Vorwaertsdeklaration in
    -- einem Baustein entsteht also NICHT beim Laden, sondern erst
    -- beim Aufbau der Seite, die ihn benutzt. Genau so eine Lücke
    -- hat 0.35.0 gefunden: die Messung oben allein blieb stumm.
    for _, f in ipairs(welt.rahmen or {}) do
        if f._ereignisse and f._ereignisse["PLAYER_LOGIN"]
            and f._skripte and f._skripte.OnEvent then
            pcall(f._skripte.OnEvent, f, "PLAYER_LOGIN")
        end
    end
    local F6 = S6 and S6.oberflaeche and S6.oberflaeche.fenster
    if F6 and type(F6.Seiten) == "function" then
        pcall(F6.Umschalten, true)
        for _, k in ipairs(F6.Seiten()) do
            pcall(F6.Oeffnen, k)
        end
        -- Und jede Lasche: ihre Fächer werden mitgebaut, aber ein
        -- Umschalten läuft erst beim Wählen.
        if type(F6.Laschenliste) == "function" then
            for _, k in ipairs(F6.Seiten()) do
                for _, e in ipairs(F6.Laschenliste(k)) do
                    pcall(F6.LascheWaehlen, k, e.schluessel)
                end
            end
        end
    end
    local spaeter = Neue(u, vorher)
    Melden("BEIM BAUEN DER SEITEN", spaeter)
    -- GEGENPROBE: die erwarteten sind auch wirklich da. Ohne diese
    -- Zeilen wäre der Abschnitt auch grün, wenn gar nichts geladen
    -- würde.
    for _, name in ipairs({ADDON, "SLASH_SANA1"}) do
        local da = false
        for _, k in ipairs(spaeter) do if k == name then da = true end end
        if not da then
            melde("6 der erwartete globale Name fehlt: " .. name)
        end
    end
    -- Und die Schriftobjekte: sie sind der Grund für die
    -- Praefixregel, und ohne sie wäre sie nur Theorie.
    local schriften = 0
    for _, k in ipairs(spaeter) do
        if k:sub(1, #ADDON + 7) == ADDON .. "Schrift" then
            schriften = schriften + 1
        end
    end
    if schriften == 0 then
        melde("6 kein einziges Schriftobjekt global angemeldet --"
            .. " die Praefixregel prüft nichts")
    end
end

print(fehler == 0 and "gerippe_dry: alles gut" or ("gerippe_dry: " .. fehler .. " Fehler"))
os.exit(fehler == 0 and 0 or 1)
