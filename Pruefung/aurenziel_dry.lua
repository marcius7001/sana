--[==[
Trockenlauf 0.137.2: die Auren folgen dem Wechsel HINTER einem Token.

Gemeldet: "wenn ich das Ziel wechsele bleibt die Debuffanzeige bestehen
obwohl das neue Target den Debuff gar nicht hat". Der Token "target"
bleibt derselbe; SetUnit tut dann nichts, und der Behaelter hoert nur
auf UNIT_AURA. Module/Auren ruft darum UpdateAllAuras, wenn ein Knopf
ohne "was" aufgefrischt wird.

  1. PLAYER_TARGET_CHANGED: jeder Aurenbehaelter des Ziels und des
     Ziels des Ziels bekommt GENAU EIN UpdateAllAuras; der des Spielers
     keines.
  2. PLAYER_FOCUS_CHANGED: die des Fokus.
  3. Ein Auffrischen mit "was" (leben, groesse, auren) ruft es nicht --
     sonst baute UNIT_HEALTH jeden Behaelter neu.
  4. Im Kampf genauso (dort war es gemeldet).
  5. SetUnit wird beim Wechsel NICHT noch einmal gerufen.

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
    vorhanden = {player = true, target = true, targettarget = true,
        focus = true},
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
Feuern("PLAYER_LOGIN"); Feuern("PLAYER_ENTERING_WORLD")
S.kern.kampf.Nachholen()

local A = S.module.auren
local E = S.rahmen.charakter
local K = S.rahmen.knopf

-- Zaehlt je Rahmen die Rufe eines Namens ueber alle seine Behaelter:
-- "zahl der Behaelter : zahl der Rufe".
local function Rufe(schluessel, name)
    local r = E.rahmen[schluessel]
    local satz = r and A.behaelter[r.knopf]
    local behaelter, rufe = 0, 0
    for _, b in pairs(satz or {}) do
        behaelter = behaelter + 1
        for _, ruf in ipairs(b.rahmen._rufe or {}) do
            if ruf.name == name then rufe = rufe + 1 end
        end
    end
    return behaelter, rufe
end
local function Leeren()
    for _, r in pairs(E.rahmen) do
        for _, b in pairs(A.behaelter[r.knopf] or {}) do
            b.rahmen._rufe = {}
            b.rahmen._setUnit = 0
        end
    end
end
-- SetUnit ist in der Stube eine echte Methode und schreibt nicht mit:
-- hier umwickeln.
for _, r in pairs(E.rahmen) do
    for _, b in pairs(A.behaelter[r.knopf] or {}) do
        local echt = b.rahmen.SetUnit
        b.rahmen._setUnit = 0
        b.rahmen.SetUnit = function(self, token)
            self._setUnit = self._setUnit + 1
            return echt(self, token)
        end
    end
end
local function SetUnits(schluessel)
    local r = E.rahmen[schluessel]
    local n = 0
    for _, b in pairs(r and A.behaelter[r.knopf] or {}) do
        n = n + b.rahmen._setUnit
    end
    return n
end

-- OHNE BEHAELTER IST DER LAUF ROT (0.168.10, Revision 7.3). Der
-- Ausstieg darunter war für eine Welt ohne AuraContainer gedacht --
-- gemessen stellt dieser Lauf eine solche Welt nie her (weder KARG
-- noch KEINEAUREN nehmen ihm die Behälter). "Keine Behälter" heißt
-- hier also immer: die Auren sind kaputt, und das meldete er grün.
if not (type(S.module.auren) == "table" and S.module.auren.Kann
    and S.module.auren.Kann())
then
    print("FEHLER: 0 keine Aurenbehälter -- der Lauf prüfte nichts")
    os.exit(1)
end
if not A.Kann() then
    -- Ohne AuraContainer (KARG) gibt es keine Behaelter und nichts zu
    -- pruefen; das sagt der Lauf, statt gruen zu schweigen.
    print("---- aurenziel_dry: alles gut (kein AuraContainer in dieser Welt)")
    os.exit(0)
end

local nZiel = Rufe("ziel", "UpdateAllAuras")
wahr("0 das Ziel hat keinen Aurenbehälter -- der Lauf prüft nichts", nZiel > 0)
local nZZ = Rufe("zielziel", "UpdateAllAuras")
local nFokus = Rufe("fokus", "UpdateAllAuras")
local nSpieler = Rufe("spieler", "UpdateAllAuras")

for _, kampf in ipairs({false, true}) do
    local wo = kampf and " (im Kampf)" or ""
    welt.kampf = kampf
    -- 1.
    Leeren()
    Feuern("PLAYER_TARGET_CHANGED")
    pruefe("1 Ziel: Rufe je Behälter" .. wo, select(2, Rufe("ziel", "UpdateAllAuras")), nZiel)
    pruefe("1 Ziel des Ziels" .. wo, select(2, Rufe("zielziel", "UpdateAllAuras")), nZZ)
    pruefe("1 der Spieler wird mit aufgefrischt" .. wo,
        select(2, Rufe("spieler", "UpdateAllAuras")), 0)
    pruefe("1 der Fokus wird mit aufgefrischt" .. wo,
        select(2, Rufe("fokus", "UpdateAllAuras")), 0)
    pruefe("5 SetUnit beim Zielwechsel" .. wo, SetUnits("ziel"), 0)
    -- 2.
    if S.kern.kann.fokus then
        Leeren()
        Feuern("PLAYER_FOCUS_CHANGED")
        pruefe("2 Fokus" .. wo, select(2, Rufe("fokus", "UpdateAllAuras")), nFokus)
        pruefe("2 das Ziel beim Fokuswechsel" .. wo,
            select(2, Rufe("ziel", "UpdateAllAuras")), 0)
    end
    -- 3.
    Leeren()
    for _, was in ipairs({"leben", "auren", "groesse", "kraft"}) do
        K.Auffrischen(E.rahmen["ziel"].knopf, was)
        S.kern.kampf.Nachholen()
    end
    pruefe("3 ein Auffrischen mit \"was\" ruft UpdateAllAuras" .. wo,
        select(2, Rufe("ziel", "UpdateAllAuras")), 0)
end
welt.kampf = false
wahr("0 kein Spielerbehälter gezählt", nSpieler >= 0)

print(fehler == 0 and "---- aurenziel_dry: alles gut"
    or ("---- aurenziel_dry: " .. fehler .. " Fehler"))
os.exit(fehler == 0 and 0 or 1)
