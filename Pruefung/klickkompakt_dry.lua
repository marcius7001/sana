--[==[
Trockenlauf 0.139.1: die Seite "Klickzauber" ist kompakt.

Gemeldet mit Bild: "das Click-Casting-Fenster verschwendet viel Platz".
Unter jeder Belegung stand eine eigene Zeile mit dem Namen des Zaubers,
den die Liste darüber schon zeigt.

  1. Eine Belegung ohne Hinweis nimmt 32 (Zeile 24 + Luft 8), nicht mehr.
  2. Eine Belegung, deren Hinweis etwas SAGT (Makrotext, ungültig),
     nimmt 56 (dazu 16 + 8) -- und nur die.
  3. Ändert sich eine Belegung, rücken die darunter mit: beim
     Auffrischen wird neu gestapelt.
  4. Die Hinweiszeile ist gezeigt genau dann, wenn sie Platz nimmt.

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
local Z = S.klick
local Kampf = S.kern.kampf

-- Eine bekannte Belegung: alles weg, dann vier Zeilen.
local R = F.Rahmen and F.Rahmen() or "gruppe"
while #Z.Liste(R) > 0 do Z.Entfernen(R, 1) end
Z.Hinzufuegen(R, {["taste"] = 1, ["vorsatz"] = "", ["art"] = "ziel"})
Z.Hinzufuegen(R, {["taste"] = 2, ["vorsatz"] = "", ["art"] = "makro",
    ["makro"] = "/tanzen"})
Z.Hinzufuegen(R, {["taste"] = 3, ["vorsatz"] = "", ["art"] = "ziel"})
Z.Hinzufuegen(R, {["taste"] = 4, ["vorsatz"] = "", ["art"] = "ziel"})
Kampf.Nachholen()
pruefe("0 INSTRUMENT: vier Belegungen", #Z.Liste(R), 4)

pruefe("0 die Seite öffnet nicht", F.Oeffnen("klick"), true)
local inh = F.seiten["klick"].inhalt
F.Alles(inh)

-- Das Fach der Zeilen: der Stapel mit den meisten Einträgen.
local fach = nil
local function Suche(e, tiefe)
    for _, k in ipairs(e._kinder or {}) do
        if type(k) == "table" then
            if k._sanaStapel and #k._sanaStapel >= 16
                and (not fach or #k._sanaStapel > #fach._sanaStapel) then
                fach = k
            end
            if tiefe < 6 then Suche(k, tiefe + 1) end
        end
    end
end
Suche(inh, 0)
wahr("0 kein Fach mit Zeilen gefunden", fach ~= nil)
if not fach then print("---- klickkompakt_dry: 1 Fehler") os.exit(1) end

-- Der Stapel wechselt ab: Zeile, Hinweis, Zeile, Hinweis ...
local st = fach._sanaStapel
local function ZeileY(i) return st[2 * i - 1].y end
local function Hinweis(i) return st[2 * i] end
local function Abstand(i) return ZeileY(i) - ZeileY(i + 1) end

-- 1. und 2.
pruefe("1 Belegung ohne Hinweis", Abstand(1), 32)
pruefe("2 Belegung mit Makrotext", Abstand(2), 56)
pruefe("1 danach wieder ohne", Abstand(3), 32)
-- Leere Plätze nehmen auch nur 32.
pruefe("1 ein leerer Platz", Abstand(5), 32)
-- 4.
pruefe("4 Hinweis 1 gezeigt", Hinweis(1).element._gezeigt, false)
pruefe("4 Hinweis 2 nicht gezeigt", Hinweis(2).element._gezeigt, true)
pruefe("4 Hinweis 2: Höhe", Hinweis(2).hoeheJetzt(), 16)
pruefe("4 Hinweis 1: nimmt Platz", Hinweis(1).hoeheJetzt(), -8)
wahr("4 der Hinweis 2 hat keinen Text",
    type(Hinweis(2).element.text._text) == "string"
    and Hinweis(2).element.text._text:find("tanzen", 1, true) ~= nil)
-- Jede Zeile hängt an der davor: sonst rückt sie nie mit.
for i = 2, #st do
    wahr("1 Eintrag " .. i .. " hängt nicht am vorigen", st[i].nach ~= nil)
end

-- 3. Die erste Belegung wird ein Makro: alles darunter rückt 24 tiefer.
local y3 = ZeileY(3)
local l = Z.Liste(R)
l[1]["art"] = "makro"; l[1]["makro"] = "/winken"
F.Alles(inh)
pruefe("3 die geänderte Belegung nimmt nicht 56", Abstand(1), 56)
pruefe("3 die dritte rückt nicht mit", ZeileY(3), y3 - 24)
pruefe("3 Hinweis 1 nicht gezeigt", Hinweis(1).element._gezeigt, true)
-- Und zurück.
l[1]["art"] = "ziel"; l[1]["makro"] = nil
F.Alles(inh)
pruefe("3 zurück: Abstand", Abstand(1), 32)
pruefe("3 zurück: die dritte", ZeileY(3), y3)
pruefe("3 zurück: Hinweis 1 gezeigt", Hinweis(1).element._gezeigt, false)

-- Acht Belegungen ohne Hinweis passen in 8 * 32: vorher waren es im
-- Spiel 84 je Belegung.
pruefe("1 acht Plätze", ZeileY(1) - ZeileY(9 <= #st / 2 and 9 or 8),
    (9 <= #st / 2) and (7 * 32 + 56) or (6 * 32 + 56))

print(fehler == 0 and "---- klickkompakt_dry: alles gut"
    or ("---- klickkompakt_dry: " .. fehler .. " Fehler"))
os.exit(fehler == 0 and 0 or 1)
