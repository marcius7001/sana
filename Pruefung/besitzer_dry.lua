--[==[
Trockenlauf 0.150.0: zu wem ein Begleiter gehört.

Verlangt: "Im Namen des Begleiters hätte ich gern noch eine Möglichkeit,
dass gezeigt wird, zu wem der Begleiter gehört."

  1. Der Besitzer steht im Token: pet -> player, partypetN -> partyN,
     raidpetN -> raidN; alles andere hat keinen.
  2. "besitzer": der Name des Besitzers; auf einem Spieler leer.
  3. "namebesitzer": "Wolf (Nolaf)"; auf einem Spieler nur der Name;
     fehlt einer der beiden Namen, der Name allein.
  4. GEHEIME Namen: es wird nichts verglichen und nichts verkettet --
     zusammengesetzt wird von SetFormattedText.
  5. Beide Quellen sind angemeldet, nur für Text, mit Katalogeintrag
     und deutschem Namen.
  6. Am echten Knopf des Gruppenbegleiters.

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
    name = "Nolaf", reich = "Thrall", klasse = "HUNTER", kraftTyp = 0,
    kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
    verbunden = true, rolle = "DAMAGER", zauberBekannt = {}, zauberImBuch = {},
    vorhanden = {player = true, party1 = true, party2 = true, pet = true,
        partypet1 = true},
}
local S, u = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)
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

local Z, I, D = S.module.zustand, S.rahmen.indikator, S.oberflaeche.designer
local W = S.kern.werte

-- Die Namen der Welt. "GEHEIM" ist die Marke der Stube für einen
-- Geheimwert.
local NAMEN = {player = "Nolaf", pet = "Wolf", party1 = "Mira", partypet1 = "Bär",
    raid7 = "Tarn", raidpet7 = "Eule"}
local verkettet = 0
u.UnitName = function(einheit) return NAMEN[einheit] end

-- 1. Der Besitzer
for token, soll in pairs({pet = "player", playerpet = "player", partypet1 = "party1",
    partypet4 = "party4", raidpet7 = "raid7", raidpet40 = "raid40"}) do
    pruefe("1 Besitzer von " .. token, Z.BesitzerVon(token), soll)
end
for _, token in ipairs({"player", "party1", "raid7", "target", "focus", "boss1",
    "partypet", "raidpetx", "petpet", ""}) do
    pruefe("1 " .. token .. " hat einen Besitzer", Z.BesitzerVon(token), nil)
end
pruefe("1 keine Zeichenkette", Z.BesitzerVon(nil), nil)

-- Ein Textteil zum Füllen.
local function Teil()
    return {art = "text", region = Stube.Attrappe("FontString")}
end
local function Fuellen(quelle, einheit)
    local t = Teil()
    Z.FUELLEN[quelle](t, {quelle = quelle}, einheit)
    return t.region._text, t.region
end

-- 2. besitzer
pruefe("2 Begleiter des Spielers", Fuellen("besitzer", "pet"), "Nolaf")
pruefe("2 Begleiter eines Mitglieds", Fuellen("besitzer", "partypet1"), "Mira")
pruefe("2 Begleiter im Schlachtzug", Fuellen("besitzer", "raidpet7"), "Tarn")
pruefe("2 ein Spieler hat keinen", Fuellen("besitzer", "party1"), "")
pruefe("2 das Ziel hat keinen", Fuellen("besitzer", "target"), "")
wahr("2 die Vorschau ist leer", (Fuellen("besitzer", nil) or "") ~= "")

-- 3. namebesitzer
pruefe("3 Begleiter des Spielers", Fuellen("namebesitzer", "pet"), "Wolf (Nolaf)")
pruefe("3 Begleiter eines Mitglieds", Fuellen("namebesitzer", "partypet1"), "Bär (Mira)")
pruefe("3 Begleiter im Schlachtzug", Fuellen("namebesitzer", "raidpet7"), "Eule (Tarn)")
pruefe("3 ein Spieler: nur der Name", Fuellen("namebesitzer", "party1"), "Mira")
-- Der Besitzer hat (noch) keinen Namen: der Name allein, keine leere Klammer.
NAMEN.party2, NAMEN.partypet2 = nil, "Katze"
pruefe("3 ohne Namen des Besitzers keine Klammer", Fuellen("namebesitzer", "partypet2"), "Katze")
NAMEN.party2 = ""
pruefe("3 leerer Name des Besitzers", Fuellen("namebesitzer", "partypet2"), "Katze")
wahr("3 die Vorschau zeigt beides", (Fuellen("namebesitzer", nil) or ""):find("%(") ~= nil)
-- Nur andere Arten als Text bleiben unberührt.
do
    local t = {art = "kasten", region = Stube.Attrappe("Texture")}
    wahr("3 ein Kasten wirft", (pcall(Z.FUELLEN["namebesitzer"], t, {}, "pet")))
    wahr("3 ein Kasten wirft (besitzer)", (pcall(Z.FUELLEN["besitzer"], t, {}, "pet")))
end

-- 4. GEHEIM: nichts wird verglichen oder verkettet. Die Stube wirft auf
--    einem Vergleich mit der Marke nicht -- darum wird hier gemessen,
--    WOMIT SetFormattedText gerufen wird: mit den rohen Werten.
do
    NAMEN.pet, NAMEN.player = "GEHEIM", "GEHEIM"
    local t = Teil()
    local gerufen
    t.region.SetFormattedText = function(self, muster, a, b)
        gerufen = {muster, a, b}
    end
    local gesetzt
    t.region.SetText = function(self, text) gesetzt = text end
    wahr("4 geheim wirft", (pcall(Z.FUELLEN["namebesitzer"], t, {}, "pet")))
    wahr("4 nicht über SetFormattedText gesetzt", type(gerufen) == "table")
    if gerufen then
        pruefe("4 das Muster", gerufen[1], "%s (%s)")
        pruefe("4 der Name geht roh hinein", gerufen[2], "GEHEIM")
        pruefe("4 der Besitzer geht roh hinein", gerufen[3], "GEHEIM")
    end
    pruefe("4 daneben wurde SetText gerufen", gesetzt, nil)
    -- besitzer: der rohe Wert in SetText.
    local t2 = Teil()
    local roh
    t2.region.SetText = function(self, text) roh = text end
    Z.FUELLEN["besitzer"](t2, {}, "pet")
    pruefe("4 besitzer reicht den Geheimwert durch", roh, "GEHEIM")
    NAMEN.pet, NAMEN.player = "Wolf", "Nolaf"
    -- Im Quelltext steht kein ".." mit einem Namen.
    local q = io.open(WURZEL .. "/Module/Zustand.lua"):read("*a"):gsub("\r\n", "\n")
    local a = q:find("local function NameBesitzerFuellen", 1, true)
    local b = q:find("\nend\n", a, true)
    local rumpf = q:sub(a, b)
    wahr("4 NameBesitzerFuellen verkettet", rumpf:find("%.%.%s*besitzer") == nil
        and rumpf:find("name%s*%.%.") == nil)
end

-- 5. Angemeldet
for _, quelle in ipairs({"besitzer", "namebesitzer"}) do
    local drin = false
    for _, q in ipairs(I.QUELLEN) do if q == quelle then drin = true end end
    wahr("5 " .. quelle .. " nicht in I.QUELLEN", drin)
    local arten = I.QuellenArten(quelle) or {}
    pruefe("5 " .. quelle .. " trägt text", arten.text, true)
    pruefe("5 " .. quelle .. " trägt symbol", arten.symbol, nil)
    local n, name = 0, nil
    for _, e in ipairs(D.KATALOG) do
        if type(e.vorgabe) == "table" and e.vorgabe.quelle == quelle then
            n = n + 1
            name = e.name
            pruefe("5 " .. quelle .. ": Art im Katalog", e.vorgabe.art, "text")
        end
    end
    pruefe("5 " .. quelle .. ": ein Katalogeintrag", n, 1)
    wahr("5 " .. quelle .. ": kein Ereignis", #(I.QuellenEreignisse(quelle) or {}) >= 1)
    -- In der Vorlage anlegbar.
    local V = S.kern.vorlage
    local neu = V.Hinzufuegen("gruppenbegleiter", {art = "text", quelle = quelle,
        anker = "CENTER", x = 0, y = 0})
    wahr("5 " .. quelle .. ": nicht anzulegen", type(neu) == "table")
    pruefe("5 " .. quelle .. ": Quelle zurückgefallen", type(neu) == "table" and neu.quelle, quelle)
end

print(fehler == 0 and "---- besitzer_dry: alles gut"
    or ("---- besitzer_dry: " .. fehler .. " Fehler"))
os.exit(fehler == 0 and 0 or 1)
