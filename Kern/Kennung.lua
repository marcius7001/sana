--[[
Kennung: der Name des Addons an genau EINER Stelle.

Umbenennen heißt: diese Datei, die beiden .toc und den Ordnernamen --
sonst nichts. Alle Rahmennamen setzen sich aus S.PRAEFIX zusammen.
]]
local ordner, S = ...

S.NAME = "Sana"
S.PRAEFIX = "Sana"          -- Rahmennamen: SanaGruppe1, SanaKnopf3 ...
S.BEFEHL = "sana"           -- /sana
-- Der Name der XML-Vorlage. Steht zwangsläufig auch in
-- Rahmen/Knopf.xml -- XML kennt keine Variablen. Beim Umbenennen
-- also: diese Datei, die XML, die beiden .toc, der Ordner.
S.VORLAGE = "SanaKnopfVorlage"
S.ORDNER = ordner           -- wie WoW den Ordner nennt
S.VERSION = C_AddOns and C_AddOns.GetAddOnMetadata
    and C_AddOns.GetAddOnMetadata(ordner, "Version") or "0.0.0"

-- Jedes Modul hängt sich hier ein. Kein globaler Namensraum ausser
-- diesem einen, der erst beim Laden angelegt wird.
S.kern = {}
S.rahmen = {}
S.module = {}
S.vars = {}

_G[S.NAME] = S
