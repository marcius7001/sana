--[==[
Trockenlauf 0.137.0: die Bossrahmen (Rahmen/Boss.lua).

  1. Eingetragen: beide Ladedateien, Sp.RAHMEN, Vorlagenart, Vorgabe
     (aus), Zauberliste "alle", Name, Befehlswort, Lasche.
  2. Aus: kein Knopf, Blizzards Bossrahmen bleiben.
  3. An: fuenf Knoepfe mit boss1..boss5, jeder an seinem Platz; das
     Template erbt EINMAL vom Ziel; Blizzards Behaelter geht weg.
  4. Sichtbar ist nur, wen der Client fuehrt; eine Luecke bleibt Luecke.
  5. Anordnung: senkrecht, waagerecht, Abstand; der Halter umschliesst
     alle fuenf Plaetze.
  6. Ereignisse: ENGAGE frischt alle, TARGETABLE den einen; ein geheimer
     Token wirft nicht.
  7. Im Kampf: einschalten wirkt danach.
  8. Vorschau der Gruppe: fuenf Plaetze mit "player", danach zurueck.
  9. Ausschalten: Knoepfe leer, Blizzards wieder da. "Blizzards
     Bossrahmen aus" abgewaehlt: beide stehen.
 10. Die Lasche: drei Haken, ein Regler, sie schreiben.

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
-- Maße rasten auf ganze Bildpunkte ein (Kern/Pixel): nahe statt gleich.
local function nahe(t, ist, soll)
    if not (type(ist) == "number" and math.abs(ist - soll) < 0.5) then
        melde(t .. " -> " .. tostring(ist) .. ", erwartet etwa " .. tostring(soll))
    end
end

local gedruckt = {}
local welt = {
    print = function(...) gedruckt[#gedruckt + 1] = table.concat({...}, " ") end,
    gruppe = 0, leben = 70, lebenMax = 100,
    name = "Nolaf", reich = "Thrall", klasse = "PRIEST", kraftTyp = 0,
    kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = KARG,
    verbunden = true, rolle = "DAMAGER",
    vorhanden = {player = true},
}
local S, u = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)
local function Feuern(ereignis, ...)
    for _, f in ipairs(welt.rahmen or {}) do
        if f._ereignisse and f._ereignisse[ereignis] and f._skripte
            and f._skripte.OnEvent then
            pcall(f._skripte.OnEvent, f, ereignis, ...)
        end
    end
end
-- Blizzards Behaelter, bevor irgendetwas laeuft.
u._G.BossTargetFrameContainer = Stube.Attrappe("Frame", "BossTargetFrameContainer")
local blizz = u._G.BossTargetFrameContainer
Feuern("PLAYER_LOGIN"); Feuern("PLAYER_ENTERING_WORLD")

local Sp, V, B = S.kern.speicher, S.kern.vorlage, S.rahmen.boss
local Kampf = S.kern.kampf
local F = S.oberflaeche.fenster
local K = S.rahmen.knopf
wahr("0 kein Modul", type(B) == "table")
if type(B) ~= "table" then print("1 Fehler") os.exit(1) end

local function Belegt()
    local t = {}
    for i, knopf in ipairs(B.knoepfe) do
        t[i] = tostring(knopf.zustand.charakter)
    end
    return table.concat(t, ",")
end
local function Sichtbar()
    local t = {}
    for i, knopf in ipairs(B.knoepfe) do
        if knopf._gezeigt then t[#t + 1] = i end
    end
    return table.concat(t, ",")
end
local function Lage(i)
    local p = B.knoepfe[i]._punkte and B.knoepfe[i]._punkte[1]
    return p and p[4], p and p[5]
end
local function Lies(pfad)
    local d = assert(io.open(WURZEL .. "/" .. pfad, "rb"))
    local t = d:read("*a"); d:close()
    return t
end

-------------------------------------------------
-- 1. Eingetragen
-------------------------------------------------
do
    for _, toc in ipairs({"Sana.toc", "Sana_Camelot.toc"}) do
        wahr("1 " .. toc .. " lädt Rahmen\\Boss.lua nicht",
            Lies(toc):find("Rahmen\\Boss.lua", 1, true) ~= nil)
        -- NACH Rahmen/Charakter.lua? Nicht noetig (der Ausblendweg wird
        -- erst zur Laufzeit geholt), aber nach Knopf.lua muss es sein.
        local t = Lies(toc)
        wahr("1 " .. toc .. ": Boss.lua steht vor Knopf.lua",
            (t:find("Rahmen\\Knopf.lua", 1, true) or 1e9)
            < (t:find("Rahmen\\Boss.lua", 1, true) or 0))
    end
    wahr("1 kein Rahmen", Sp.IstRahmen("boss"))
    pruefe("1 Einzelrahmen", Sp.IstEinzel("boss"), false)
    wahr("1 keine Vorlagenart", V.Holen("boss") ~= nil)
    pruefe("1 Vorgabe: an", Sp.Teil("boss")["an"], false)
    pruefe("1 Vorgabe: Blizzards aus", Sp.Teil("boss")["blizzAus"], true)
    pruefe("1 Vorgabe: senkrecht", Sp.Teil("boss")["senkrecht"], true)
    pruefe("1 Zauberliste", S.klick.ZAUBERLISTE["boss"], "alle")
    pruefe("1 Name", F.RAHMEN_NAME["boss"], "Bosse")
    pruefe("1 englisches Befehlswort", S.BEFEHL_EN["bosses"], "boss")
    pruefe("1 die Lasche gehört nicht zu Unitframes", F.LascheVon("boss"),
        "rahmen")
    pruefe("1 fünf Plätze", B.ZAHL, 5)
end

-------------------------------------------------
-- 2. Aus
-------------------------------------------------
pruefe("2 aus: Knöpfe", #B.knoepfe, 0)
pruefe("2 aus: Blizzards Behälter ist ausgeblendet",
    blizz._treiber and blizz._treiber["visibility"], nil)

-------------------------------------------------
-- 3. An
-------------------------------------------------
pruefe("3 einschalten", B.Stellen("an", true), true); Kampf.Nachholen()
pruefe("3 Knöpfe", #B.knoepfe, 5)
pruefe("3 Token", Belegt(), "boss1,boss2,boss3,boss4,boss5")
for i, knopf in ipairs(B.knoepfe) do
    pruefe("3 Rahmen des Knopfes " .. i, knopf.rahmen, "boss")
    pruefe("3 Attribut unit " .. i, knopf:GetAttribute("unit"), "boss" .. i)
    wahr("3 keine Wache an " .. i, knopf._wache == true)
end
pruefe("3 Erbe: Vorlage", Sp.ErbtVon("boss", "vorlage"), "ziel")
pruefe("3 Erbe: Klick", Sp.ErbtVon("boss", "klick"), "ziel")
pruefe("3 Erbe: Aussehen", Sp.ErbtVon("boss", "aussehen"), "ziel")
pruefe("3 Merker", Sp.Teil("boss")["erbeGelegt"], true)
pruefe("3 Blizzards Behälter steht noch",
    blizz._treiber and blizz._treiber["visibility"], "hide")
-- EINMAL: ein gelöstes Erbe kommt nicht zurück.
Sp.Erben("boss", "vorlage", nil)
B.Aufbauen(); Kampf.Nachholen()
pruefe("3 das gelöste Erbe ist wieder da", Sp.ErbtVon("boss", "vorlage"), nil)
pruefe("3 nach dem zweiten Aufbauen mehr Knöpfe", #B.knoepfe, 5)

-------------------------------------------------
-- 4. Sichtbar ist, wen der Client führt
-------------------------------------------------
pruefe("4 ohne Boss sichtbar", Sichtbar(), "")
welt.vorhanden["boss1"] = true; welt.vorhanden["boss3"] = true
B.Aufbauen(); Kampf.Nachholen()
-- Die Wache der Attrappe stellt beim Anmelden; neu anmelden wie der
-- Client es beim Erscheinen selbst taete.
for _, knopf in ipairs(B.knoepfe) do u.RegisterUnitWatch(knopf) end
pruefe("4 boss1 und boss3", Sichtbar(), "1,3")
pruefe("4 die Lücke rückt auf", Belegt(), "boss1,boss2,boss3,boss4,boss5")

-------------------------------------------------
-- 5. Anordnung
-------------------------------------------------
do
    local breite, hoehe = B.Masse()
    local x1, y1 = Lage(1)
    local x3, y3 = Lage(3)
    nahe("5 senkrecht: x1", x1, 0); nahe("5 senkrecht: y1", y1, 0)
    nahe("5 senkrecht: x3", x3, 0)
    nahe("5 senkrecht: y3", y3, -2 * (hoehe + 6))
    nahe("5 Halter: Breite", B.Halter():GetWidth(), breite)
    nahe("5 Halter: Höhe", B.Halter():GetHeight(), 5 * hoehe + 4 * 6)
    pruefe("5 Abstand stellen", B.Stellen("abstand", 20), true)
    Kampf.Nachholen()
    nahe("5 Abstand 20: y2", select(2, Lage(2)), -(hoehe + 20))
    pruefe("5 Abstand zu groß", B.Stellen("abstand", 61), false)
    pruefe("5 Abstand falscher Art", B.Stellen("abstand", "3"), false)
    pruefe("5 unbekannter Schlüssel", B.Stellen("quatsch", true), false)
    B.Stellen("senkrecht", false); Kampf.Nachholen()
    x3, y3 = Lage(3)
    nahe("5 waagerecht: x3", x3, 2 * (breite + 20))
    nahe("5 waagerecht: y3", y3, 0)
    nahe("5 waagerecht: Halter breit", B.Halter():GetWidth(),
        5 * breite + 4 * 20)
    nahe("5 waagerecht: Halter hoch", B.Halter():GetHeight(), hoehe)
    B.Stellen("senkrecht", true); B.Stellen("abstand", 6); Kampf.Nachholen()
    -- Die Maße kommen aus der Vorlage.
    V.MassSetzen("boss", "breite", 180); Kampf.Nachholen()
    pruefe("5 die Vorlage bemisst nicht", (B.Masse()), 180)
    nahe("5 der Knopf folgt der Vorlage nicht", B.knoepfe[1]:GetWidth(), 180)
end

-------------------------------------------------
-- 6. Ereignisse
-------------------------------------------------
do
    wahr("6 ENGAGE nicht angemeldet",
        B.angemeldet["INSTANCE_ENCOUNTER_ENGAGE_UNIT"] == true)
    wahr("6 TARGETABLE nicht angemeldet",
        B.angemeldet["UNIT_TARGETABLE_CHANGED"] == true)
    local gezaehlt = {}
    local echt = K.Auffrischen
    K.Auffrischen = function(knopf, was)
        gezaehlt[#gezaehlt + 1] = tostring(knopf.zustand.charakter)
        return echt(knopf, was)
    end
    Feuern("INSTANCE_ENCOUNTER_ENGAGE_UNIT")
    pruefe("6 ENGAGE frischt", table.concat(gezaehlt, ","),
        "boss1,boss2,boss3,boss4,boss5")
    gezaehlt = {}
    Feuern("UNIT_TARGETABLE_CHANGED", "boss3")
    pruefe("6 TARGETABLE frischt", table.concat(gezaehlt, ","), "boss3")
    gezaehlt = {}
    Feuern("UNIT_TARGETABLE_CHANGED", "target")
    pruefe("6 TARGETABLE eines Fremden frischt", #gezaehlt, 0)
    -- Ein geheimer Token: nichts, und kein Wurf.
    -- (Die Stube fuehrt Geheimwerte als die Marke "GEHEIM".)
    wahr("6 INSTRUMENT: die Marke gilt als lesbar",
        S.kern.werte.Lesbar("GEHEIM") == false)
    gezaehlt = {}
    local ok = pcall(B.lauscher._skripte.OnEvent, B.lauscher,
        "UNIT_TARGETABLE_CHANGED", "GEHEIM")
    wahr("6 ein geheimer Token wirft", ok)
    pruefe("6 ein geheimer Token frischt", #gezaehlt, 0)
    K.Auffrischen = echt
end

-------------------------------------------------
-- 9a. Ausschalten und "Blizzards Bossrahmen aus"
-------------------------------------------------
B.Stellen("blizzAus", false); Kampf.Nachholen()
pruefe("9 abgewählt: Blizzards Behälter fehlt weiter",
    blizz._treiber and blizz._treiber["visibility"], nil)
pruefe("9 abgewählt: Sanas sind weg", Belegt(), "boss1,boss2,boss3,boss4,boss5")
B.Stellen("blizzAus", true); Kampf.Nachholen()
pruefe("9 wieder gewählt", blizz._treiber and blizz._treiber["visibility"], "hide")
B.Stellen("an", false); Kampf.Nachholen()
pruefe("9 aus: Token", Belegt(), "nil,nil,nil,nil,nil")
pruefe("9 aus: Blizzards Behälter bleibt weg",
    blizz._treiber and blizz._treiber["visibility"], nil)
pruefe("9 aus: Knöpfe bleiben (ein geschützter Knopf geht nicht weg)",
    #B.knoepfe, 5)

-------------------------------------------------
-- 7. Im Kampf
-------------------------------------------------
welt.kampf = true
B.Stellen("an", true)
pruefe("7 im Kampf zugewiesen", Belegt(), "nil,nil,nil,nil,nil")
pruefe("7 im Kampf Blizzards angefasst",
    blizz._treiber and blizz._treiber["visibility"], nil)
welt.kampf = false
Feuern("PLAYER_REGEN_ENABLED"); Kampf.Nachholen()
pruefe("7 nach dem Kampf", Belegt(), "boss1,boss2,boss3,boss4,boss5")
pruefe("7 nach dem Kampf Blizzards",
    blizz._treiber and blizz._treiber["visibility"], "hide")

-------------------------------------------------
-- 8. Die Vorschau der Gruppe
-------------------------------------------------
do
    local G = S.rahmen.gruppe
    G.VorschauStellen(5); Kampf.Nachholen()
    pruefe("8 Vorschau", Belegt(), "player,player,player,player,player")
    pruefe("8 Vorschau sichtbar", Sichtbar(), "1,2,3,4,5")
    G.VorschauStellen(0); Kampf.Nachholen()
    pruefe("8 nach der Vorschau", Belegt(), "boss1,boss2,boss3,boss4,boss5")
    -- Aus bleibt aus, auch in der Vorschau.
    B.Stellen("an", false); Kampf.Nachholen()
    G.VorschauStellen(5); Kampf.Nachholen()
    pruefe("8 Vorschau bei aus", Belegt(), "nil,nil,nil,nil,nil")
    G.VorschauStellen(0); Kampf.Nachholen()
end

-------------------------------------------------
-- 10. Die Lasche
-------------------------------------------------
do
    gedruckt = {}
    pruefe("10 die Lasche öffnet nicht", F.Oeffnen("boss"), true)
    for _, zeile in ipairs(gedruckt) do
        if zeile:find("Seite", 1, true) then melde("10 der Aufbau wirft: " .. zeile) end
    end
    local fach = F.seiten["rahmen"].inhalt._sanaLaschenFaecher["boss"]
    wahr("10 kein Fach", type(fach) == "table")
    local function Sammle(eltern, art, in_, tiefe)
        if type(eltern) ~= "table" or (tiefe or 0) > 12 then return in_ end
        for _, kind in ipairs(eltern._kinder or {}) do
            if type(kind) == "table" then
                if kind.sanaArt == art then in_[#in_ + 1] = kind end
                Sammle(kind, art, in_, (tiefe or 0) + 1)
            end
        end
        return in_
    end
    if type(fach) == "table" then
        local hoch = fach.inhalt:GetHeight()
        wahr("10 die Lasche ist höher als 440: " .. tostring(hoch),
            type(hoch) == "number" and hoch <= 440)
    end
    -- DIE SPERREN FOLGEN DEM HAKEN SOFORT (0.138.1): gemeldet war,
    -- dass nach "Bosse zeigen" die drei anderen grau blieben.
    if type(fach) == "table" then
        local function Einer(feld, text)
            local t = Stube.Bausteine(fach.inhalt, feld, text)
            wahr("10 nicht genau ein Baustein: " .. text, #t == 1)
            return t[1]
        end
        local zeigen = Einer("haken", "Bosse zeigen")
        local abhaengig = {Einer("haken", "Blizzards Bossrahmen aus"),
            Einer("haken", "Bosse senkrecht anordnen"),
            Einer("regler", "Abstand der Bosse")}
        pruefe("10 INSTRUMENT: die Bosse sind an", B.An(), false)
        for i, b in ipairs(abhaengig) do
            pruefe("10 aus: nicht gesperrt (" .. i .. ")", b and b._gesperrt, true)
        end
        if zeigen then
            zeigen.haken:SetChecked(true)
            zeigen.haken._skripte.OnClick(zeigen.haken)
            Kampf.Nachholen()
            pruefe("10 der Haken schaltet nicht ein", B.An(), true)
            for i, b in ipairs(abhaengig) do
                pruefe("10 an: noch gesperrt (" .. i .. ")", b and b._gesperrt, false)
            end
            zeigen.haken:SetChecked(false)
            zeigen.haken._skripte.OnClick(zeigen.haken)
            Kampf.Nachholen()
            for i, b in ipairs(abhaengig) do
                pruefe("10 wieder aus: nicht gesperrt (" .. i .. ")",
                    b and b._gesperrt, true)
            end
        end
    end
    -- Der Befehl.
    gedruckt = {}
    u.SlashCmdList["SANA"]("boss an"); Kampf.Nachholen()
    pruefe("10 /sana boss an", B.An(), true)
    gedruckt = {}
    u.SlashCmdList["SANA"]("boss")
    local alles = table.concat(gedruckt, "\n")
    wahr("10 der Bericht nennt die Plätze nicht",
        alles:find("boss5", 1, true) ~= nil)
    wahr("10 der Bericht nennt Blizzards Behälter nicht",
        alles:find("BossTargetFrameContainer=da", 1, true) ~= nil)
    u.SlashCmdList["SANA"]("bosses off"); Kampf.Nachholen()
    pruefe("10 /sana bosses off", B.An(), false)
end

print(fehler == 0 and "---- boss_dry: alles gut"
    or ("---- boss_dry: " .. fehler .. " Fehler"))
os.exit(fehler == 0 and 0 or 1)
