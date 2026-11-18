--[==[
Trockenlauf 0.146.0: der Zurück-Knopf des Einstellungsfensters.

Verlangt: "ein Zurück-Button ... rechts oben -- wenn ich bei Erste
Schritte etwas auswähle und direkt dort lande, wäre es gut, wenn ich
wieder zum vorherigen kann".

  1. Der Knopf steht in der Kopfzeile und ist ohne Verlauf gesperrt.
  2. Ein Seitenwechsel legt den alten Ort ab; Zurück führt hin.
  3. Ein Ort ist Seite UND Lasche.
  4. F.Oeffnen auf eine Lasche einer anderen Seite ist EIN Schritt.
  5. Wer sich nicht bewegt, legt nichts ab.
  6. Der Verlauf ist begrenzt, und Zurück selbst legt nichts ab.
  7. Die drei Stellen, an denen gewechselt wird, merken alle.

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
    print = function() end,
    gruppe = 0, leben = 70, lebenMax = 100,
    name = "Nolaf", reich = "Thrall", klasse = "PRIEST", kraftTyp = 0,
    kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
    verbunden = true, rolle = "DAMAGER",
    vorhanden = {player = true},
}
local S, u = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)
for _, f in ipairs(welt.rahmen or {}) do
    for _, e in ipairs({"PLAYER_LOGIN", "PLAYER_ENTERING_WORLD"}) do
        if f._ereignisse and f._ereignisse[e] and f._skripte
            and f._skripte.OnEvent then
            pcall(f._skripte.OnEvent, f, e)
        end
    end
end
local F = S.oberflaeche.fenster
local function Ort()
    local s = F.Jetzt()
    return tostring(s) .. "/" .. tostring(F.LascheJetzt(s))
end

-- 1. Der Knopf
local f = F.Zeigen()
local k = f and f.sanaZurueck
wahr("1 kein Knopf", type(k) == "table")
pruefe("1 Verlauf am Anfang", #F.verlauf, 0)
pruefe("1 am Anfang gesperrt", k and k._gesperrt, true)
pruefe("1 Zurück ohne Verlauf", F.Zurueck(), false)
wahr("1 Klickskript fehlt", k and type(k._skripte.OnClick) == "function")
-- 0.146.1, gemeldet: "der Zurückknopf reagiert nicht". Der Ziehgriff
-- deckt die Kopfzeile der Seite ab; wer darin geklickt werden soll,
-- muss ÜBER ihm liegen. Das Skript direkt zu rufen (wie unten) prüft
-- das nicht -- darum hier die Ebenen.
local griff = f and f.sanaGriff
wahr("1 kein Griff", type(griff) == "table")
wahr("1 der Knopf liegt nicht über dem Griff: " .. tostring(k and k:GetFrameLevel())
    .. " gegen " .. tostring(griff and griff:GetFrameLevel()),
    k and griff and k:GetFrameLevel() > griff:GetFrameLevel())
wahr("1 der Schließknopf liegt nicht über dem Griff",
    f.sanaZu and griff and f.sanaZu:GetFrameLevel() > griff:GetFrameLevel())

-- 2. Seitenwechsel
pruefe("2 allgemein öffnet", F.Oeffnen("allgemein"), true)
F.LascheWaehlen("allgemein", "gruppe")
local n0 = #F.verlauf
local a = Ort()
pruefe("2 optionen öffnet", F.Oeffnen("optionen"), true)
pruefe("2 ein Schritt abgelegt", #F.verlauf, n0 + 1)
pruefe("2 Knopf frei", k._gesperrt, false)
k._skripte.OnClick(k)
pruefe("2 zurück am alten Ort", Ort(), a)
pruefe("2 Schritt verbraucht", #F.verlauf, n0)

-- 3. Seite und Lasche
F.LascheWaehlen("allgemein", "eigen")
pruefe("3 Laschenwechsel ist ein Schritt", #F.verlauf, n0 + 1)
pruefe("3 jetzt", Ort(), "allgemein/eigen")
F.Zurueck()
pruefe("3 zurück auf die Lasche davor", Ort(), "allgemein/gruppe")

-- 4. Der Sprung aus "Erste Schritte": Seite UND Lasche, ein Schritt
pruefe("4 Einstieg öffnet", F.Oeffnen("einstieg"), true)
local start = Ort()
local n1 = #F.verlauf
pruefe("4 Sprung", F.Oeffnen("eigen"), true)
pruefe("4 gelandet", Ort(), "allgemein/eigen")
pruefe("4 EIN Schritt", #F.verlauf, n1 + 1)
F.Zurueck()
pruefe("4 wieder bei Erste Schritte", Ort(), start)
pruefe("4 Zurück legt nichts ab", #F.verlauf, n1)

-- 5. Stillstand
F.Oeffnen("einstieg"); F.Waehlen(F.Jetzt())
F.LascheWaehlen(F.Jetzt(), F.LascheJetzt(F.Jetzt()))
pruefe("5 kein Schritt ohne Bewegung", #F.verlauf, n1)

-- 6. Begrenzt
for i = 1, F.VERLAUF_MAX + 4 do
    F.Oeffnen((i % 2 == 1) and "optionen" or "allgemein")
end
pruefe("6 höchstens VERLAUF_MAX", #F.verlauf, F.VERLAUF_MAX)
local schritte = 0
-- Begrenzt gezählt: ein Zurück, das selbst ablegt, liefe sonst ewig.
while schritte < 50 and F.Zurueck() do schritte = schritte + 1 end
pruefe("6 so viele Schritte zurück", schritte, F.VERLAUF_MAX)
pruefe("6 danach gesperrt", k._gesperrt, true)

-- 7. Alle drei Wechselstellen merken (statisch)
local quelle = io.open(WURZEL .. "/Oberflaeche/Fenster.lua"):read("*a")
local zahl = 0
for _ in quelle:gmatch("F%.VerlaufMerken%(%)") do zahl = zahl + 1 end
-- Waehlen, F.LascheWaehlen, Laschenklick, F.Oeffnen (Fehlweg), Definition
pruefe("7 Aufrufe von F.VerlaufMerken", zahl, 5)
wahr("7 der Laschenklick merkt nicht", quelle:gsub("\r\n", "\n"):find(
    "lascheJetzt[seite] = wert\n            Zeigen(seite)\n            F.VerlaufMerken()",
    1, true) ~= nil)

print(fehler == 0 and "---- zurueck_dry: alles gut"
    or ("---- zurueck_dry: " .. fehler .. " Fehler"))
os.exit(fehler == 0 and 0 or 1)
