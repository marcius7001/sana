--[==[
bearbeitungsmodus_dry: Sanas Verschieben in Blizzards Bearbeitungsmodus
(0.168.12).

Verlangt: "können wir die Verschiebefunktion auch noch zusätzlich im
Bearbeitungsmodus mit anbieten".

  1. "EditMode.Enter" zeigt die Griffe, "EditMode.Exit" versteckt sie.
  2. Wer vorher schon verschiebt, behält es nach dem Schließen.
  3. Wer mittendrin von Hand ausschaltet, bekommt nichts zurück.
  4. Im Kampf: das Verstecken der Griffe ist keine gesperrte Handlung.
  5. Ein Client ohne EventRegistry lädt trotzdem.

WAS DIE ATTRAPPE NICHT KANN: den Bearbeitungsmodus öffnen. Dass er
genau diese beiden Ereignisse meldet, steht in
Blizzard_EditMode/Shared/EditModeManager.lua:107 und :126 (forever).
]==]
local WURZEL = os.getenv("SANA") or ".."
local Stube = dofile(WURZEL .. "/Pruefung/stube.lua")
local TOC = os.getenv("TOC") or "Sana.toc"
local KARG = os.getenv("KARG") == "1"
local fehler = 0
local function melde(t) print("FEHLER: " .. t) fehler = fehler + 1 end
local function pruefe(t, ist, soll)
    if ist ~= soll then melde(t .. " -> " .. tostring(ist) .. ", erwartet " .. tostring(soll)) end
end
local function wahr(t, ist) if not ist then melde(t) end end

local function Welt(zusatz)
    local welt = {print = function() end, gruppe = 5, leben = 70, lebenMax = 100,
        kraft = 40, name = "Priester", klasse = "PRIEST", kraftTyp = 0,
        kraftToken = "MANA", zeiger = {0, 0}, zeit = 100,
        keineVorlagen = KARG, verbunden = true, rolle = "HEALER",
        zauberBekannt = {}, zauberImBuch = {}}
    for k, v in pairs(zusatz or {}) do welt[k] = v end
    local S, u = Stube.Laden(WURZEL, Stube.AusToc(WURZEL, TOC), welt)
    for _, e in ipairs({"ADDON_LOADED", "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "GROUP_ROSTER_UPDATE"}) do
        for _, f in ipairs(welt.rahmen or {}) do
            if f._ereignisse and f._ereignisse[e] and f._skripte and f._skripte.OnEvent then
                pcall(f._skripte.OnEvent, f, e, e == "ADDON_LOADED" and "Sana" or nil)
            end
        end
    end
    S.kern.kampf.Nachholen()
    return S, u, welt
end

local S, u, welt = Welt()
local V = S.kern.verschieben
local R = u.EventRegistry
wahr("0 die Attrappe hat kein EventRegistry", type(R) == "table")
wahr("0 keine Griffe angemeldet -- der Lauf prüfte nichts", #V.griffe > 0)
local function Sichtbar()
    local n = 0
    for _, e in ipairs(V.griffe) do if e.griff:IsShown() then n = n + 1 end end
    return n
end

-- 1.
do
    pruefe("1 vor dem Bearbeitungsmodus sind Griffe zu sehen", Sichtbar(), 0)
    R:TriggerEvent("EditMode.Enter")
    pruefe("1 im Bearbeitungsmodus ist das Verschieben nicht an", V.offen, true)
    pruefe("1 im Bearbeitungsmodus fehlen Griffe", Sichtbar(), #V.griffe)
    R:TriggerEvent("EditMode.Exit")
    pruefe("1 nach dem Bearbeitungsmodus ist das Verschieben noch an", V.offen, false)
    pruefe("1 nach dem Bearbeitungsmodus stehen noch Griffe", Sichtbar(), 0)
    -- Genau ein Hörer je Ereignis: ein zweites Betreten zählt nicht doppelt.
    local n = 0
    for _ in pairs(R._hoerer["EditMode.Enter"] or {}) do n = n + 1 end
    pruefe("1 nicht genau ein Hörer", n, 1)
end

-- 2.
do
    V.Umschalten(true)
    R:TriggerEvent("EditMode.Enter")
    R:TriggerEvent("EditMode.Exit")
    pruefe("2 wer vorher verschob, wurde beim Schließen ausgeschaltet", V.offen, true)
    V.Umschalten(false)
end

-- 3.
do
    R:TriggerEvent("EditMode.Enter")
    V.Umschalten(false)             -- von Hand aus
    V.Umschalten(true)              -- und wieder an: jetzt ist es SEINS
    V.Umschalten(false)
    R:TriggerEvent("EditMode.Exit")
    pruefe("3 nach dem Ausschalten von Hand ist es wieder an", V.offen, false)
    -- Ein Exit ohne Enter tut nichts.
    V.Umschalten(true)
    R:TriggerEvent("EditMode.Exit")
    pruefe("3 ein Schließen ohne Öffnen schaltet aus", V.offen, true)
    V.Umschalten(false)
end

-- 4.
do
    R:TriggerEvent("EditMode.Enter")
    local vorher = #(Stube.verboten or {})
    local gemeldet = #(Stube.gemeldet or {})
    welt.kampf = true
    for _, f in ipairs(welt.rahmen or {}) do
        if f._ereignisse and f._ereignisse["PLAYER_REGEN_DISABLED"] and f._skripte.OnEvent then
            pcall(f._skripte.OnEvent, f, "PLAYER_REGEN_DISABLED")
        end
    end
    R:TriggerEvent("EditMode.Exit")
    pruefe("4 im Kampf geschlossen: noch an", V.offen, false)
    pruefe("4 im Kampf geschlossen: Griffe stehen noch", Sichtbar(), 0)
    pruefe("4 das Schließen im Kampf ruft etwas Geschütztes",
        #(Stube.verboten or {}) - vorher, 0)
    pruefe("4 das Schließen im Kampf wirft", #(Stube.gemeldet or {}) - gemeldet, 0)
    welt.kampf = false
end

-- 5.
do
    local S5, u5 = Welt({ohneRegistry = true})
    pruefe("5 die Welt hat doch ein EventRegistry", u5.EventRegistry, nil)
    wahr("5 ohne EventRegistry lädt Kern/Verschieben.lua nicht",
        type(S5.kern.verschieben) == "table"
        and type(S5.kern.verschieben.ModusBetreten) == "function")
    pruefe("5 von Hand geht es weiter", S5.kern.verschieben.Umschalten(true), true)
end

print("---- bearbeitungsmodus_dry" .. (KARG and " (karg)" or "") .. ": "
    .. (fehler == 0 and "alles gut" or (fehler .. " Fehler")))
os.exit(fehler == 0 and 0 or 1)
