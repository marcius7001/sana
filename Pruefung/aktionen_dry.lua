--[==[
Trockenlauf 0.154.0: die Aktionsliste.

Verlangt: eine mitlaufende Liste der eigenen Zauber -- Zauber, Ziel,
Zeit, Erfolg oder Fehlschlag --, "bitte optional einschaltbar".

  1. AUS als Vorgabe: kein Fenster, kein Zauberereignis angemeldet.
  2. An: die fünf Ereignisse sind angemeldet, das Fenster steht.
  3. SENT öffnet eine Zeile mit Name (Rang), Ziel, Zeit; der Ausgang
     schließt sie über die castGUID -- auch wenn eine jüngere offen ist.
  4. Der erste Ausgang gilt.
  5. SUCCEEDED und FAILED_QUIET ohne SENT: nichts. FAILED ohne SENT:
     eine Zeile ohne Ziel; derselbe Zauber zählt hoch.
  6. GEHEIME Werte: keine castGUID wird verglichen, kein Name
     verkettet; der Ausgang geht an die jüngste offene Zeile.
  7. Fremde Einheit: nichts.
  8. Die Liste hält höchstens MERKEN Einträge; das Fenster zeigt die
     eingestellte Zeilenzahl, das Neueste oben.
  9. Aus: abgemeldet, Fenster weg. Leeren leert.
 10. Profilwechsel-Schritt, Befehl, Lasche, Hilfe, beide Ladelisten.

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

local welt = {
    print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
    name = "Nolaf", reich = "Thrall", klasse = "PRIEST", kraftTyp = 0,
    kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
    verbunden = true, rolle = "HEALER", zauberBekannt = {}, zauberImBuch = {},
    zauber = {[2060] = "Große Heilung", [139] = "Erneuerung"},
    zauberName = {[2060] = "Große Heilung", [139] = "Erneuerung"},
    untertitel = {[2060] = "Rang 4"},
}
local S, u = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)
u.date = function() return "12:00:00" end
local function Feuern(e, ...)
    local liste = {}
    for i, f in ipairs(welt.rahmen or {}) do liste[i] = f end
    for _, f in ipairs(liste) do
        if f._ereignisse and f._ereignisse[e] and f._skripte and f._skripte.OnEvent then
            pcall(f._skripte.OnEvent, f, e, ...)
        end
    end
end
Feuern("ADDON_LOADED", "Sana")
Feuern("PLAYER_LOGIN")
Feuern("PLAYER_ENTERING_WORLD")
S.kern.kampf.Nachholen()

local A = S.module.aktionen
wahr("0 Modul geladen", type(A) == "table")
if type(A) ~= "table" then print("---- aktionen_dry: " .. fehler .. " FEHLER") os.exit(1) end

local function Lauscht(e)
    for _, f in ipairs(welt.rahmen or {}) do
        if f._ereignisse and f._ereignisse[e] and f._skripte
            and f._skripte.OnEvent and f ~= nil then
            -- nur der Lauscher der Aktionsliste meldet SENT an
            if e ~= "UNIT_SPELLCAST_SENT" then return true end
            return true
        end
    end
    return false
end

-- 1. Aus als Vorgabe
pruefe("1 Vorgabe aus", A.An(), false)
pruefe("1 kein Fenster", A.Fenster(), nil)
pruefe("1 nicht angemeldet", A.Angemeldet(), false)
pruefe("1 SENT nicht angemeldet", Lauscht("UNIT_SPELLCAST_SENT"), false)
Feuern("UNIT_SPELLCAST_SENT", "player", "Mira", "g0", 2060)
pruefe("1 aus merkt nichts", #A.liste, 0)

-- 2. An
pruefe("2 Umschalten", A.Umschalten(true), true)
pruefe("2 angemeldet", A.Angemeldet(), true)
pruefe("2 SENT angemeldet", Lauscht("UNIT_SPELLCAST_SENT"), true)
local f = A.Fenster()
wahr("2 Fenster gebaut", type(f) == "table")
pruefe("2 Fenster gezeigt", f:IsShown(), true)
pruefe("2 Name ohne Addonnamen im Quelltext", f:GetName(), S.NAME .. "Aktionsliste")

-- 3. SENT und Ausgang über die castGUID
Feuern("UNIT_SPELLCAST_SENT", "player", "Mira", "g1", 2060)
pruefe("3 eine Zeile", #A.liste, 1)
pruefe("3 Name mit Rang", A.liste[1].name, "Große Heilung (Rang 4)")
pruefe("3 Ziel", A.liste[1].ziel, "Mira")
pruefe("3 läuft", A.liste[1].ausgang, "laeuft")
pruefe("3 Zeit", A.liste[1].zeit, "12:00:00")
Feuern("UNIT_SPELLCAST_SENT", "player", "Tarn", "g2", 139)
pruefe("3 Neuestes oben", A.liste[1].ziel, "Tarn")
pruefe("3 ohne Rang kein Klammerpaar", A.liste[1].name, "Erneuerung")
Feuern("UNIT_SPELLCAST_SUCCEEDED", "player", "g1", 2060)
pruefe("3 g1 Erfolg", A.liste[2].ausgang, "erfolg")
pruefe("3 g2 läuft weiter", A.liste[1].ausgang, "laeuft")
-- am Fenster
local r1, r2 = f.reihen[1], f.reihen[2]
pruefe("3 Reihe 1 Name", r1.name:GetText(), "Erneuerung")
pruefe("3 Reihe 1 Ziel", r1.ziel:GetText(), "Tarn")
pruefe("3 Reihe 2 Ausgang", r2.ausgang:GetText(), "Erfolg")
pruefe("3 Reihe 2 Bild", r2.bild:GetTexture(), 902060)
pruefe("3 Reihe 3 leer", f.reihen[3].name:IsShown(), false)

-- 4. Der erste Ausgang gilt
Feuern("UNIT_SPELLCAST_INTERRUPTED", "player", "g2", 139)
pruefe("4 Abbruch", A.liste[1].ausgang, "abbruch")
Feuern("UNIT_SPELLCAST_FAILED", "player", "g2", 139)
pruefe("4 bleibt Abbruch", A.liste[1].ausgang, "abbruch")
pruefe("4 keine neue Zeile", #A.liste, 2)

-- 5. Ohne SENT
Feuern("UNIT_SPELLCAST_SUCCEEDED", "player", "gx", 2060)
Feuern("UNIT_SPELLCAST_FAILED_QUIET", "player", "gy", 2060)
pruefe("5 nichts für Ausgelöstes", #A.liste, 2)
Feuern("UNIT_SPELLCAST_FAILED", "player", "f1", 2060)
pruefe("5 FAILED ohne SENT gibt eine Zeile", #A.liste, 3)
pruefe("5 ohne Ziel", A.liste[1].ziel, nil)
pruefe("5 Fehlschlag", A.liste[1].ausgang, "fehl")
Feuern("UNIT_SPELLCAST_FAILED", "player", "f2", 2060)
Feuern("UNIT_SPELLCAST_FAILED", "player", "f3", 2060)
pruefe("5 zählt hoch statt zu füllen", #A.liste, 3)
pruefe("5 dreimal", A.liste[1].mal, 3)
pruefe("5 am Fenster", f.reihen[1].ausgang:GetText(), "Fehlschlag x3")
Feuern("UNIT_SPELLCAST_FAILED", "player", "f4", 139)
pruefe("5 anderer Zauber, neue Zeile", #A.liste, 4)

-- 6. Geheimwerte. "GEHEIM" ist die Marke der Stube.
A.Leeren()
pruefe("6 geleert", #A.liste, 0)
wahr("6 die Stube kennt die Marke", not S.kern.werte.Lesbar("GEHEIM"))
Feuern("UNIT_SPELLCAST_SENT", "player", "GEHEIM", "GEHEIM", 2060)
Feuern("UNIT_SPELLCAST_SUCCEEDED", "player", "GEHEIM", 2060)
pruefe("6 erste geheime Zeile geschlossen", A.liste[1].ausgang, "erfolg")
Feuern("UNIT_SPELLCAST_SENT", "player", "GEHEIM", "GEHEIM", "GEHEIM")
pruefe("6 geheime Kennung: Name unverkettet", A.liste[1].name, "?")
-- Verglichen würde "GEHEIM" == "GEHEIM" die ÄLTERE Zeile treffen.
Feuern("UNIT_SPELLCAST_INTERRUPTED", "player", "GEHEIM", "GEHEIM")
pruefe("6 Ausgang an die jüngste offene", A.liste[1].ausgang, "abbruch")
pruefe("6 die ältere bleibt", A.liste[2].ausgang, "erfolg")
pruefe("6 Ziel durchgereicht", f.reihen[1].ziel:GetText(), "GEHEIM")
local bericht = table.concat(A.Bericht(), "\n")
wahr("6 Bericht nennt GEHEIM statt zu verketten", bericht:find("%-> GEHEIM") ~= nil)
-- FAILED ohne SENT mit geheimer Kennung zählt nicht hoch
A.Leeren()
Feuern("UNIT_SPELLCAST_FAILED", "player", "GEHEIM", "GEHEIM")
Feuern("UNIT_SPELLCAST_FAILED", "player", "GEHEIM", "GEHEIM")
pruefe("6 geheime Kennung wird nicht verglichen", #A.liste, 2)

-- 7. Fremde Einheit (für Clients ohne RegisterUnitEvent)
A.Leeren()
A.Ereignis("UNIT_SPELLCAST_SENT", "party1", "Mira", "p1", 2060)
pruefe("7 fremde Einheit", #A.liste, 0)

-- 8. Obergrenze und Zeilenzahl
for i = 1, A.MERKEN + 7 do
    Feuern("UNIT_SPELLCAST_SENT", "player", "Z" .. i, "m" .. i, 139)
end
pruefe("8 Obergrenze", #A.liste, A.MERKEN)
pruefe("8 Neuestes oben", A.liste[1].ziel, "Z" .. (A.MERKEN + 7))
pruefe("8 Vorgabe acht Zeilen", A.Zeilen(), 8)
pruefe("8 Reihe 8 gezeigt", f.reihen[8].name:IsShown(), true)
pruefe("8 Reihe 9 nicht", f.reihen[9].name:IsShown(), false)
local hoehe8 = f:GetHeight()
A.ZeilenStellen(4)
pruefe("8 Reihe 5 nicht mehr", f.reihen[5].name:IsShown(), false)
wahr("8 Fenster niedriger", f:GetHeight() < hoehe8)
A.ZeilenStellen(99)
pruefe("8 gedeckelt", A.Zeilen(), A.ZEILEN_MAX)
pruefe("8 Reihe 15 gezeigt", f.reihen[A.ZEILEN_MAX].name:IsShown(), true)
A.ZeilenStellen(0)
pruefe("8 Untergrenze", A.Zeilen(), A.ZEILEN_MIN)
pruefe("8 Größe gedeckelt", (A.GroesseStellen(9) and A.Groesse()), A.GROESSE_MAX)
A.GroesseStellen(1)
wahr("8 Breite passt auf einen kleinen Schirm", A.BREITE <= 480)

-- 9. Aus
A.Umschalten(false)
pruefe("9 abgemeldet", A.Angemeldet(), false)
pruefe("9 SENT abgemeldet", Lauscht("UNIT_SPELLCAST_SENT"), false)
pruefe("9 Fenster weg", f:IsShown(), false)
local vorher = #A.liste
Feuern("UNIT_SPELLCAST_SENT", "player", "Mira", "a1", 2060)
pruefe("9 aus merkt nichts", #A.liste, vorher)

-- 10. Einbindung
local function Lies(p)
    local d = assert(io.open(WURZEL .. "/" .. p, "rb"))
    local s = d:read("*a"):gsub("\r\n", "\n") d:close() return s
end
for _, toc in ipairs({"Sana.toc", "Sana_Camelot.toc"}) do
    wahr("10 " .. toc, Lies(toc):find("Module\\Aktionsliste.lua", 1, true) ~= nil)
end
local haupt = Lies("Sana.lua")
wahr("10 Profilwechsel-Schritt",
    haupt:find('Ruf("aktionen", S.module.aktionen, "Anwenden")', 1, true) ~= nil)
wahr("10 Befehl", haupt:find('befehl == "aktionen"', 1, true) ~= nil)
wahr("10 englisches Wort", haupt:find('actions = "aktionen"', 1, true) ~= nil)
-- der Schritt wirkt: Einstellung von außen, dann Anwenden
A.Einstellung()["an"] = true
A.Anwenden()
pruefe("10 Anwenden meldet an", A.Angemeldet(), true)
pruefe("10 Anwenden zeigt", f:IsShown(), true)
A.Einstellung()["an"] = false
A.Anwenden()
pruefe("10 Anwenden meldet ab", A.Angemeldet(), false)
local H = S.oberflaeche and S.oberflaeche.hilfetexte
local seiten = Lies("Oberflaeche/Modulseiten.lua")
wahr("10 Lasche", seiten:find('F.Lasche("allgemein", "aktionen", "Aktionsliste"', 1, true) ~= nil)
local hilfe = Lies("Oberflaeche/Hilfetexte.lua")
wahr("10 Knopf zum Leeren", seiten:find('"Aktionsliste leeren"', 1, true) ~= nil)
for _, b in ipairs({"Aktionsliste anzeigen", "Zeilen der Aktionsliste",
    "Größe der Aktionsliste"}) do
    wahr("10 Baustein " .. b, seiten:find('"' .. b .. '"', 1, true) ~= nil)
    wahr("10 Hilfe " .. b, hilfe:find('["' .. b .. '"]', 1, true) ~= nil)
end
local modul = Lies("Module/Aktionsliste.lua")
wahr("10 kein Addonname im Modul", modul:find('"Sana', 1, true) == nil)

print(fehler == 0 and "---- aktionen_dry: alles gut"
    or ("---- aktionen_dry: " .. fehler .. " FEHLER"))
os.exit(fehler == 0 and 0 or 1)
