--[==[
Trockenlauf 0.155.2: die Riegel-Diagnose.

  1. Ein unauffälliger Knopf: Zeile mit allen vier Angaben, nicht
     auffällig; der Bericht zeigt ein Muster.
  2. Ein Knopf mit verbotenem Aspekt oder Zugriffsbeschränkung ist
     auffällig und steht mit seiner Kette im Bericht.
  3. Geheime Antworten werden als GEHEIM gezeigt und gelten als
     auffällig -- nie verglichen.
  4. Ein Vorfall wird nur festgehalten, wenn der Client Sana nennt;
     höchstens fünf; kontoweit mitgeschrieben.
  5. Die Diagnose ändert nichts: kein SetAttribute, kein Show/Hide.
  6. Befehl und englisches Wort.
]==]
local WURZEL = os.getenv("SANA") or ".."
local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")
local TOC = os.getenv("TOC") or "Sana.toc"
local fehler = 0
local function pruefe(t, ist, soll)
    if ist ~= soll then
        print("FEHLER: " .. t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll))
        fehler = fehler + 1
    end
end
local function wahr(t, ist) pruefe(t, ist and true or false, true) end

local welt = {
    print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
    name = "Nolaf", reich = "Thrall", klasse = "DRUID", kraftTyp = 0,
    kraftToken = "MANA", zeiger = {0, 0}, keineVorlagen = os.getenv("KARG") == "1",
    verbunden = true, rolle = "HEALER", zauberBekannt = {}, zauberImBuch = {},
}
local S, u = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)
u.date = function() return "13:14:00" end
u.Enum = u.Enum or {}
u.Enum.ForbiddenAspect = {SetToDefaults = 1, UntrustedLayoutScriptExecution = 8}
u.Enum.SecretAspect = {ObjectName = 1, ObjectDebug = 1, Alpha = 128}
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

local R = S.rahmen.knopf
local knoepfe = {}
for k in pairs(R.alle) do knoepfe[#knoepfe + 1] = k end
table.sort(knoepfe, function(a, b) return a:GetName() < b:GetName() end)
wahr("0 es gibt Knöpfe", #knoepfe > 0)
local k1, k2 = knoepfe[1], knoepfe[2]

-- Die Marken als Attrappe: je Rahmen eine Tabelle.
local marken = setmetatable({}, {__mode = "k"})
local function Stellen(f, t) marken[f] = t end
for k in pairs(R.alle) do
    k.HasAccessConstraints = function(self) return (marken[self] or {}).zugriff or false end
    k.HasAnyForbiddenAspects = function(self, a)
        local m = (marken[self] or {}).verboten
        if m == "GEHEIM" then return "GEHEIM" end
        return m == a
    end
    k.HasSecretAspect = function(self, a) return (marken[self] or {}).geheim == a end
end

-- 1. Unauffällig
local zeile, auff = R.RiegelZeile(k1)
pruefe("1 nicht auffällig", auff, false)
for _, teil in ipairs({k1:GetName(), "geschuetzt=", "zugriff=false", "verboten=-", "geheim=-"}) do
    wahr("1 Zeile nennt " .. teil .. ": " .. zeile, zeile:find(teil, 1, true))
end
local b = table.concat(R.RiegelBericht(), "\n") if os.getenv("ZEIG") then print(b) end
wahr("1 null auffällig", b:find(", 0 auffaellig", 1, true))
wahr("1 kampf und gestalt im Kopf", b:find("kampf=", 1, true) and b:find("gestalt=", 1, true))

-- 2. Verbotener Aspekt, Zugriffsbeschränkung
Stellen(k1, {verboten = 8})
zeile, auff = R.RiegelZeile(k1)
pruefe("2 auffällig", auff, true)
wahr("2 Aspekt beim Namen: " .. zeile, zeile:find("verboten=UntrustedLayoutScriptExecution", 1, true))
Stellen(k2, {zugriff = true, geheim = 128})
zeile, auff = R.RiegelZeile(k2)
pruefe("2 Zugriff auffällig", auff, true)
wahr("2 geheimer Aspekt beim Namen: " .. zeile, zeile:find("geheim=Alpha", 1, true))
Stellen(k2, {geheim = 1})
zeile, auff = R.RiegelZeile(k2)
pruefe("2 geheimer Aspekt allein ist nicht auffällig", auff, false)
wahr("2 je Wert ein Name: " .. zeile, zeile:find("geheim=ObjectDebug", 1, true)
    and not zeile:find("ObjectName", 1, true))
b = table.concat(R.RiegelBericht(), "\n")
wahr("2 Bericht zählt einen", b:find(", 1 auffaellig", 1, true))
wahr("2 Bericht zeigt die Kette", b:find("  ^ ", 1, true))

-- 3. Geheime Antwort
Stellen(k1, {verboten = "GEHEIM"})
zeile, auff = R.RiegelZeile(k1)
pruefe("3 geheim ist auffällig", auff, true)
wahr("3 GEHEIM gezeigt: " .. zeile, zeile:find("=GEHEIM", 1, true))
Stellen(k1, {verboten = 8})

-- 4. Vorfälle
u.SanaProfile = u.SanaProfile or {}
pruefe("4 fremdes Addon zählt nicht", R.RiegelVorfall("ADDON_ACTION_FORBIDDEN", "Anderes", "X()"), false)
pruefe("4 noch nichts", #R.riegelVorfaelle, 0)
welt.mausfoci = {k1}
u.GetMouseFoci = function() return welt.mausfoci end
Feuern("ADDON_ACTION_FORBIDDEN", "Sana", "RunMacroText()")
pruefe("4 festgehalten", #R.riegelVorfaelle, 1)
local v = table.concat(R.riegelVorfaelle[1], "\n")
wahr("4 Zeit, Ereignis, Funktion", v:find("13:14:00 ADDON_ACTION_FORBIDDEN RunMacroText()", 1, true))
wahr("4 Knopf unter der Maus mit Marke", v:find("maus: " .. k1:GetName(), 1, true)
    and v:find("UntrustedLayoutScriptExecution", 1, true))
wahr("4 Zahl der auffälligen", v:find("insgesamt: 1", 1, true))
for i = 1, 10 do Feuern("ADDON_ACTION_BLOCKED", "Sana", "F" .. i .. "()") end
pruefe("4 höchstens acht", #R.riegelVorfaelle, 8)
wahr("4 neuester zuerst", R.riegelVorfaelle[1][1]:find("F10()", 1, true))
wahr("4 kontoweit mitgeschrieben", type(u.SanaProfile.riegel) == "table"
    and #u.SanaProfile.riegel > 5)
b = table.concat(R.RiegelBericht(), "\n")
wahr("4 Bericht nennt die Vorfälle", b:find("8 festgehaltene Vorfaelle", 1, true))

-- 5. Ändert nichts
local d = assert(io.open(WURZEL .. "/Rahmen/Knopf.lua", "rb"))
local ganz = d:read("*a"):gsub("\r\n", "\n") d:close()
local ab = assert(ganz:find("-- Die Riegel-Diagnose (0.155.2)", 1, true))
local teil = ganz:sub(ab)
for _, wort in ipairs({"SetAttribute", ":Show(", ":Hide(", "SetPoint", "SetScale", "SetAlpha"}) do
    wahr("5 Diagnose ruft kein " .. wort, not teil:find(wort, 1, true))
end

-- 7. Der Puls (0.167.1): lief das _onenter des Knopfes unter der Maus?
if type(k1:GetAttribute("_onenter")) ~= "string" then
    -- EINE WELT OHNE SCHNIPSEL (der Client führt keine aus): dann trägt
    -- kein Knopf ein _onenter, und der Puls hat nichts zu prüfen -- er
    -- darf dort auch nichts melden.
    welt.mausfoci = {}
    R.RiegelPuls()
    welt.mausfoci = {k1}
    pruefe("7 ohne Schnipsel ein Vorfall", R.RiegelPuls(), false)
    welt.mausfoci = {}
    R.RiegelPuls()
else
    local Z = S.klick.klickzauber
    wahr("7 das _onenter zählt nicht mit",
        tostring(k1:GetAttribute("_onenter")):find('SetAttribute("sanaherz"', 1, true) ~= nil)
    wahr("7 der Zähler steht nicht in der ERSTEN Zeile",
        tostring(k1:GetAttribute("_onenter")):find("^%s*self:SetAttribute%(\"sanaherz\"") ~= nil)
    local function Vorfaelle() return #R.riegelVorfaelle end
    local function Erster() return table.concat(R.riegelVorfaelle[1], "\n") end
    Stellen(k1, nil) Stellen(k2, nil)
    welt.zeit = 5000
    -- Maus auf nichts: kein Vorfall, und der Ausgangsstand.
    welt.mausfoci = {}
    pruefe("7 ohne Knopf ein Vorfall", R.RiegelPuls(), false)
    local vorher = Vorfaelle()
    -- GESUND: die Maus kommt auf k1, das _onenter lief (Zähler + 1).
    k1:SetAttribute("sanaherz", (k1:GetAttribute("sanaherz") or 0) + 1)
    welt.mausfoci = {k1}
    pruefe("7 gesund und doch ein Vorfall", R.RiegelPuls(), false)
    pruefe("7 derselbe Knopf wird wieder geprüft", R.RiegelPuls(), false)
    welt.mausfoci = {}
    R.RiegelPuls()
    -- KRANK: die Maus kommt wieder auf k1, der Zähler blieb stehen.
    welt.mausfoci = {k1}
    pruefe("7 DER STEHENDE ZÄHLER IST KEIN VORFALL", R.RiegelPuls(), true)
    pruefe("7 nicht festgehalten", Vorfaelle() >= math.min(vorher + 1, 8), true)
    local v7 = Erster()
    wahr("7 Überschrift: " .. v7, v7:find("KEIN ZUGRIFF: _onenter lief nicht", 1, true) ~= nil)
    wahr("7 der Knopf fehlt", v7:find(k1:GetName(), 1, true) ~= nil)
    wahr("7 die Lage fehlt", v7:find("kampf=", 1, true) ~= nil)
    wahr("7 die Einheit fehlt", v7:find("einheit=", 1, true) ~= nil)
    wahr("7 die Zahl der auffälligen fehlt", v7:find("insgesamt:", 1, true) ~= nil)
    wahr("7 kontoweit nicht mitgeschrieben",
        table.concat(u.SanaProfile.riegel, "\n"):find("KEIN ZUGRIFF", 1, true) ~= nil)
    -- Dieselbe Minute: nicht noch einmal.
    welt.mausfoci = {} R.RiegelPuls()
    welt.mausfoci = {k1}
    pruefe("7 in derselben Minute zweimal gemeldet", R.RiegelPuls(), false)
    -- Nach der Minute wieder.
    welt.zeit = 5000 + 61
    welt.mausfoci = {} R.RiegelPuls()
    welt.mausfoci = {k1}
    pruefe("7 nach der Minute nicht wieder", R.RiegelPuls(), true)
    -- Von Knopf zu Knopf, ohne Lücke: k2 ist gesund.
    k2:SetAttribute("sanaherz", (k2:GetAttribute("sanaherz") or 0) + 1)
    welt.mausfoci = {k2}
    pruefe("7 der gesunde Nachbar gilt als krank", R.RiegelPuls(), false)
    -- OHNE _onenter gibt es nichts zu prüfen.
    welt.mausfoci = {} R.RiegelPuls()
    local merk = k2:GetAttribute("_onenter")
    k2:SetAttribute("_onenter", nil)
    welt.mausfoci = {k2}
    pruefe("7 ohne _onenter ein Vorfall", R.RiegelPuls(), false)
    k2:SetAttribute("_onenter", merk)
    -- Ein fremder Rahmen unter der Maus ist kein Knopf.
    welt.mausfoci = {u.CreateFrame("Frame")}
    pruefe("7 ein fremder Rahmen", R.RiegelPuls(), false)
    welt.mausfoci = {}
    -- Der Takt hängt am Lauscher.
    local hat = false
    for _, f in ipairs(welt.rahmen or {}) do
        if f._ereignisse and f._ereignisse["ADDON_ACTION_FORBIDDEN"]
            and f._skripte and f._skripte.OnUpdate then hat = true end
    end
    wahr("7 kein Takt am Lauscher", hat)
end

-- 8. Ziehen im Kampf (0.167.1)
do
    local V = S.kern.verschieben
    local Kampf = S.kern.kampf
    wahr("8 INSTRUMENT: keine Griffe", type(V.griffe) == "table" and #V.griffe > 0)
    local e = V.griffe[1]
    local griff, ziel = e.griff, e.ziel
    local bewegt, gestoppt = 0, 0
    ziel.StartMoving = function() bewegt = bewegt + 1 end
    ziel.StopMovingOrSizing = function() gestoppt = gestoppt + 1 end
    local gesagt = {}
    u.print = function(...) gesagt[#gesagt + 1] = table.concat({...}, " ") end
    pruefe("8 außerhalb des Kampfes gesperrt", V.ZiehenFrei(true), true)
    griff._skripte.OnDragStart(griff)
    griff._skripte.OnDragStop(griff)
    pruefe("8 außerhalb des Kampfes nicht gezogen", bewegt, 1)
    pruefe("8 außerhalb des Kampfes nicht beendet", gestoppt, 1)
    pruefe("8 außerhalb des Kampfes etwas gesagt", #gesagt, 0)
    welt.kampf = true
    pruefe("8 im Kampf frei", V.ZiehenFrei(false), false)
    pruefe("8 ohne 'melden' etwas gesagt", #gesagt, 0)
    griff._skripte.OnDragStart(griff)
    griff._skripte.OnDragStop(griff)
    pruefe("8 IM KAMPF GEZOGEN", bewegt, 1)
    pruefe("8 im Kampf beendet, was nie begann", gestoppt, 1)
    pruefe("8 im Kampf nichts gesagt", #gesagt, 1)
    wahr("8 die Meldung nennt den Kampf nicht: " .. tostring(gesagt[1]),
        tostring(gesagt[1]):find("Im Kampf lassen sich Unitframes nicht verschieben.", 1, true) ~= nil)
    griff._skripte.OnDragStart(griff)
    pruefe("8 zweimal in fünf Sekunden gesagt", #gesagt, 1)
    welt.zeit = (welt.zeit or 1000) + 6
    griff._skripte.OnDragStart(griff)
    pruefe("8 nach fünf Sekunden nicht wieder gesagt", #gesagt, 2)
    pruefe("8 im Kampf doch gezogen", bewegt, 1)
    welt.kampf = false
    griff._skripte.OnDragStart(griff)
    griff._skripte.OnDragStop(griff)
    pruefe("8 nach dem Kampf nicht wieder ziehbar", bewegt, 2)
    pruefe("8 nach dem Kampf nicht beendet", gestoppt, 2)
end

-- 6. Befehl
local d2 = assert(io.open(WURZEL .. "/Sana.lua", "rb"))
local haupt = d2:read("*a") d2:close()
wahr("6 Befehl", haupt:find('befehl == "riegel"', 1, true))
wahr("6 englisches Wort", haupt:find('locks = "riegel"', 1, true))

print(fehler == 0 and "---- riegel_dry: alles gut" or ("---- riegel_dry: " .. fehler .. " FEHLER"))
os.exit(fehler == 0 and 0 or 1)
