--[[
Portrait: das Bild des Charakters als Indikator.

Verlangt war es so: "es fehlt noch das Portrait des Spielers in der
Liste steht auch im Vorgänger". Also kein neuer Rahmentyp, sondern ZWEI
Quellen für Indikatoren -- frei positionierbar wie jeder andere.

  portrait        das Bild der Einheit über SetPortraitTexture
  portraitKlasse  das runde Klassensymbol aus UI-Classes-Circles;
                  ist die Klassenmarke nicht lesbar (Geheimwerte 12.0),
                  fällt es auf das Einheitenbild zurück

Die Technik stammt aus dem eigenen Vorgänger
(dort nach dem Vorbild von eines Unitframe-Addons);
übernommen ist der GEDANKE, neu gebaut ist alles in Sanas Begriffen.
Kein fremder Code.


WARUM EINE EIGENE DATEI UND NICHT DAZU ZU DEN NEUN
--------------------------------------------------
Module/Zustand.lua heißt "die neun BILLIGEN Quellen", und der
Dateikopf dort nennt die Bedingung ausdrücklich: ein API-Aufruf je
Charakter und je Ereignis, keine eigene Einstellung, keine eigenen
Grafikfragen. Das Portrait reisst drei davon:

  * Es braucht EIGENE Ereignisse, die keine der neun teilt
    (UNIT_PORTRAIT_UPDATE, PORTRAITS_UPDATED) -- und eines davon
    trägt gar keine Nutzlast.
  * Es fasst SetTexCoord an. Damit hängt am Vorrat von
    Rahmen/Indikator.lua ein Zustand, den keine der neun hinterlaesst
    (siehe LOESEN weiter unten) -- die neun setzen Alpha und
    Scheitelfarbe, nie einen Ausschnitt.
  * Es hat ZWEI Wege zum Bild und einen Rückfall zwischen ihnen.

Der Dateikopf von Zustand.lua wäre danach nicht mehr wahr, und eine
Datei, deren Kopf nicht stimmt, ist die nächste, die falsch
weitergebaut wird. ANGEMELDET WIRD GENAUSO -- I.QuelleAnmelden, das
gleiche Muster, nur in einer eigenen Datei.


WARUM EINE TEXTUR UND KEIN 3D-MODELL
------------------------------------
(Seit 0.87.0 gibt es das Modell DANEBEN, als dritte Quelle in
Module/Portrait3D.lua -- ausdrücklich verlangt. Was hier steht, gilt
weiter für die zwei flachen Bilder.)

Ein PlayerModel wäre ein eigener Rahmentyp mit eigenem Takt. Das
Bild aus SetPortraitTexture ist eine gewöhnliche Textur -- genau das,
was Rahmen/Indikator.lua für die Art "symbol" ohnehin anlegt. Es
kostet also KEINE zusaetzliche Region je Knopf: gesetzt wird auf
teil.region, und die ist bei "symbol" eine Texture.

Dasselbe Urteil steht im Kopf des Portraits im Vorgänger.


WELCHE ARTEN -- NUR "symbol", UND DAS IST MESSBAR BEGRUENDET
------------------------------------------------------------
  symbol  JA. teil.region ist dort eine Texture, und
          SetPortraitTexture verlangt genau das:
          textureObject, Type = "SimpleTexture", Nilable = false
          (UnitDocumentation.lua:574 forever, :565 retail).

  kasten  NEIN, rahmen NEIN. Dort ist teil.region ein FRAME (die
          Hülle, siehe BauKasten/BauRahmen in Rahmen/Indikator.lua).
          Ein Frame in SetPortraitTexture ist kein SimpleTexture --
          der Aufruf gäbe einen Lua-Fehler, und ein einfarbiger
          Kasten kann ein Bild ohnehin nicht zeigen. Die Innentextur
          (teil.flaeche) zu nehmen wäre technisch möglich und
          trotzdem falsch: ein Kasten ist in Sana der Weg für einen
          ZUSTAND als Farbe, und seine Maske rundet die ganze Hülle.

  text    NEIN. Das einzige, was ein Portrait als Text sagen könnte,
          ist der Klassenname aus UnitClass (className, cstring,
          ConditionalSecret = true -- UnitDocumentation.lua:923
          forever, :912 retail). Das ist aber kein Portrait, sondern
          ein Klassenname, und Sana hat dafür schon zwei Stellen:
          das Feld "klassenfarbe" und die Quelle "klasse". Eine
          Quelle mit dem Namen "portrait", die ein Wort zeigt, wäre
          eine dritte Wahrheit über dieselbe Frage -- und eine, die
          ihren Namen nicht hält. Dasselbe Urteil wie bei "marker"
          in Module/Zustand.lua (nur symbol).

  auren   NEIN. Dort entsteht am Knopf ein AuraContainer.


WIE DER NUTZER ZWISCHEN DEN ZWEI BILDERN WAEHLT: ZWEI QUELLEN
-------------------------------------------------------------
Die Alternative wäre EIN neues Feld in V.FELDER ("portraitArt") und
ein neues Bedienelement im Designer. Dagegen stehen zwei Gründe, und
der erste ist gemessen:

  * Eine neue Reihe in der rechten Designer-Spalte kostet 24 + 6 = 30
    Einheiten. "Symbol" steht heute bei 364 von 372 nutzbaren
    (Pruefung/designer_dry.lua, Abschnitt 5). 394 passt nicht. Es
    wäre also nicht ein Feld, sondern ein Feld PLUS eine Lasche --
    für eine Frage mit zwei Antworten.
  * Die Frage "Bild der Einheit oder Klassensymbol" IST die Frage
    "was wird gezeigt", und die stellt der Designer schon: in der
    Quellenliste. Zwei Quellen sind dort zwei Zeilen und kosten
    nichts.

Damit bleibt V.NeuerEintrag unberuehrt, und die Behauptung "jeder
Katalogeintrag besteht V.Pruefen in JEDEM Feld" bleibt wahr, ohne
dass eine Vorgabe nachzutragen wäre.


DIE BELEGSTELLEN, IN BEIDEN QUELLBAEUMEN ZEICHENGLEICH GEPRUEFT
---------------------------------------------------------------
SetPortraitTexture(textureObject, unitToken, disableMasking)
  UnitDocumentation.lua:572-583 (forever), :563-574 (retail)
    SecretArguments = "AllowedWhenUntainted"
      -- ein Addon darf also KEINEN Geheimwert hineingeben. Der
      -- Charaktertoken ist eine gewöhnliche Zeichenkette aus
      -- Rahmen/Knopf.lua, nie ein Spielwert -- der Weg trägt.
    textureObject   SimpleTexture, Nilable = false
    unitToken       UnitToken,     Nilable = false
    disableMasking  bool,          Nilable = false, Default = false
    KEIN Returns-Block, KEIN IsProtectedFunction
      -- also W.Gelingt und nicht W.Ruf. Der Fund aus 0.4.0: W.Ruf
      -- wirft "hat geworfen" und "hat nichts zurückgegeben" in
      -- denselben Topf, und ein Setter ohne Returns gibt nichts.

disableMasking WIRD AUF true GESETZT, und das ist eine Entscheidung:
  * Blizzards eigener Spielerrahmen macht es genauso --
    PlayerFrame.xml:19 (forever) / :20 (retail),
    <KeyValue key="disablePortraitMask" value="true"/>, und
    UnitFrame.lua:195 (forever) / :188 (retail) reicht es durch:
    SetPortraitTexture(self.portrait, self.unit, self.disablePortraitMask)
  * Ein Sana-Indikator ist ein RECHTECK in der Größe, die der
    Nutzer gestellt hat -- 16 x 16 in der Vorgabe, aber 24 x 12 ist
    erlaubt. Was die Maske genau tut, steht in KEINER der beiden
    Dokus; auf einem nicht quadratischen Rechteck wäre eine runde
    Maske eine Ellipse, die niemand bestellt hat. Alle anderen
    Symbole in Sana sind harte Rechtecke.
  Wie es AUSSIEHT, ist nur im Spiel messbar -- steht im Bericht.

CLASS_ICON_TCOORDS
  Blizzard_SharedXML/SharedConstants.lua:27, in beiden Baeumen
  ZEICHENGLEICH (vierzehn Einträge, WARRIOR bis TRAVELER).
  Die Reihenfolge ist die von SetTexCoord und NICHT die der
  Variablennamen in PortraitFrame.lua: Blizzard packt sie direkt aus,
  Blizzard_Communities/CommunitiesMemberList.lua:1280 in BEIDEN
  Baeumen auf derselben Zeile:
    self.Class:SetTexCoord(unpack(CLASS_ICON_TCOORDS[classInfo.classFile]))
  (PortraitFrameMixin:SetPortraitToClassIcon, PortraitFrame.lua:67-71,
  nennt seine Hilfsvariablen "left, right, bottom, top" -- derselbe
  unpack in derselbe Reihenfolge, nur mit irrefuehrenden Namen.)

SetTexCoord(left, right, bottom, top)
  SimpleTextureBaseAPIDocumentation.lua:580-592, beide Baeume,
  alle vier Nilable = false, KEIN Returns-Block -> W.Gelingt.

Interface\TargetingFrame\UI-Classes-Circles
  Blizzard_SharedXML/PortraitFrame.lua:68 und
  Blizzard_Deprecated_ArenaUI/Deprecated_ArenaUI.lua:214 und :485,
  in beiden Baeumen.

UNIT_PORTRAIT_UPDATE
  UnitDocumentation.lua:4473-4481 (forever), :4343-4351 (retail):
    Name = "UnitPortraitUpdate", SynchronousEvent, UniqueEvent,
    Payload = { unitTarget, UnitTokenVariant, Nilable = false }
  Angemeldet wird es auch von Blizzards eigenem Rahmen:
  Blizzard_UnitFrame/Mainline/UnitFrame.lua:84 in beiden Baeumen.

PORTRAITS_UPDATED
  UnitDocumentation.lua:3989-3994 (forever), :3879-3884 (retail):
    Name = "PortraitsUpdated", UniqueEvent -- und KEIN Payload.
  Also OHNE Charaktertoken. Der Fund aus 0.18.0 trifft hier zu:
  Module/Indikatoren.lua sieht "kein Token" und frischt von selbst
  JEDEN Knopf auf (kennToken false -> jeden true). Darum braucht
  diese Quelle KEIN "alle = true" -- das Feld ist für den anderen
  Fall da (ein Ereignis MIT Token, das trotzdem alle angeht, wie
  UNIT_TARGET bei zielzahl). Ein Merker, der nie den Unterschied
  macht, ist ein Merker, den keine Gegenprobe trifft.

Ob ein Client ein Ereignis wirklich kennt, entscheidet er selbst:
Kern/Faehigkeiten.EreignisGilt. Gefragt wird zur Laufzeit.


DER KNIFF AUS DEM VORGÄNGER: ERST DER RUECKFALL, DANN DER VERSUCH
------------------------------------------------------------
Zuerst steht eine gewöhnliche Textur in der Fläche, danach wird
SetPortraitTexture versucht. Wirft der Aufruf, fehlt die Funktion
oder kennt der Client die Einheit nicht, steht wenigstens etwas da --
und nicht eine leere Fläche, die wie ein kaputter Indikator aussieht.

NICHT die Rueckfalldatei aus dem Vorgänger. Dort steht
"Interface\CharacterFrame\TemporaryPortrait-Monster"; dieser Pfad hat
in BEIDEN Quellbaeumen NULL Treffer. Und für einen Dateipfad gibt es
keine Existenzpruefung (Kern/Aussehen.lua, derselbe Fund):
SetTexture auf einen Pfad, den es nicht gibt, wirft nicht, die
Fläche bleibt leer. Ein unbelegter Pfad als Rückfall wäre also ein
Rückfall, der still nichts tut -- genau das, was er verhindern soll.

Genommen wird darum Blizzards Fragezeichen:
  Interface\Icons\INV_Misc_QuestionMark
  Blizzard_SharedTalentUI/Blizzard_TalentButtonSelect.lua:295 und
  :377, in beiden Baeumen auf denselben Zeilen; dazu
  Blizzard_TalentButtonArt.xml:25. Es ist quadratisch, also passt es
  in einen quadratischen Indikator, und Oberflaeche/Designer.lua
  führt es schon als Vorschlag für das Texturfeld.

Der Nutzer kann ihn ueberschreiben: eintrag.wert (das Feld "Inhalt",
das bei art == "symbol" ohnehin als Texturpfad dasteht) gilt als
Rueckfallbild. Derselbe Weg wie bei "marker", "anfuehrer" und
"kampf" in Module/Zustand.lua -- und damit tut das Bedienelement, das
der Designer für ein Symbol ohnehin zeigt, auch bei einem Portrait
etwas. Eine Reihe, die nichts tut, wäre schlimmer als keine.


DIE KLASSENMARKE DARF GEHEIM SEIN -- UND ES GIBT KEINE FREIGEGEBENE
SCHNITTSTELLE DAFUER. DAS IST EIN BEFUND.
-------------------------------------------------------------------
UnitClassBase  UnitDocumentation.lua:930-947 (forever), :919-936
               (retail): MayReturnNothing = true,
               SecretWhenUnitIdentityRestricted = true,
               Returns: classFilename (cstring), classID (number).
UnitClass      :911-928 (forever), :900-917 (retail): dieselben
               Marken, und className trägt zusätzlich
               ConditionalSecret = true.

Bei der ROLLE gibt es Blizzards eigene, ausdrücklich für Addons
freigegebene Schnittstelle (UnitFrameUtil.GetUnitRoleIconDisplayInfo,
ein CreateSecureDelegate -- UnitFrameUtil.lua:473 forever, :442
retail). FUER DAS KLASSENSYMBOL GIBT ES NICHTS VERGLEICHBARES:
CreateSecureDelegate steht in UnitFrameUtil.lua an sieben Stellen
(460, 463, 467, 473, 480, 483, 486 forever; 429, 432, 436, 442, 449,
452, 455 retail), und keine davon betrifft die Klasse. Alle
Verwender von CLASS_ICON_TCOORDS in beiden Baeumen sind gewoehnlicher
Code, der die Marke ANSIEHT (CommunitiesMemberList, RaidUI,
PortraitFrame, Calendar, PVPMatchTable, ClubFinderApplicantList).

Also gilt Sanas Hausregel: ein Geheimwert als Tabellenschlüssel
WIRFT, und darum steht W.Lesbar davor. Ist die Marke unlesbar, wird
NICHTS nachgeschlagen und NICHTS verglichen -- dann fällt das
Klassensymbol auf das Einheitenbild zurück. Lieber das richtige Bild
der Einheit als das Symbol einer falschen Klasse.

Dieselben Zeilen stehen in Rahmen/Indikator.Klassenfarbe und in
Module/Lebensbalken.lua. Geteilt werden sie weiter absichtlich nicht:
dort wird eine FARBE nachgeschlagen, hier ein AUSSCHNITT, und
Rahmen/ lädt vor Module/.


LOESEN: DER AUSSCHNITT MUSS ZURUECK
-----------------------------------
Rahmen/Indikator.lua kann eine Texture nicht löschen (WoW kann das
nicht) und hält darum einen Vorrat. Ein Teil, auf dem hier
SetTexCoord gelaufen ist, zeigte beim nächsten Mal ein Viertel
irgendeiner anderen Grafik -- derselbe Fehler wie die Scheitelfarbe
bei Module/Aggro.lua, und er sieht aus wie "Indikator kaputt" und
lässt sich nur im Vorrat erklären. Darum setzt Lösen den
Ausschnitt auf die ganze Datei zurück.

UND AUCH BEIM WECHSEL DER QUELLE, nicht nur beim Lösen: wer von
"portraitKlasse" auf "portrait" umstellt, bekommt dasselbe Teil
zurück. Darum setzt AUCH der Weg für das Einheitenbild den
Ausschnitt ausdrücklich auf 0/1/0/1.
]]
local _, S = ...
local M = {}
S.module.portrait = M

local W = S.kern.werte

-- Die Namen der zwei Quellen. ASCII, wie jeder Tabellenschlüssel in
-- Sana.
local EINHEIT = "portrait"
local KLASSE = "portraitKlasse"
M.EINHEIT = EINHEIT
M.KLASSE = KLASSE

local ORDNUNG = {EINHEIT, KLASSE}
M.ORDNUNG = ORDNUNG

-- Die Ereignisse. Beide Quellen brauchen beide: das Klassensymbol
-- fällt auf das Einheitenbild zurück, also betrifft ein
-- Portraitwechsel auch sie.
local EREIGNISSE = {"UNIT_PORTRAIT_UPDATE", "PORTRAITS_UPDATED"}
M.EREIGNISSE = EREIGNISSE

-- Beide Quellen tragen GENAU eine Art. Begründung im Dateikopf.
local ARTEN = {["symbol"] = true}

-- Die Streifengrafik der Klassensymbole und die Rueckfalldatei.
-- Belegstellen im Dateikopf.
local KLASSEN_DATEI = "Interface\\TargetingFrame\\UI-Classes-Circles"
local RUECKFALL_DATEI = "Interface\\Icons\\INV_Misc_QuestionMark"
M.KLASSEN_DATEI = KLASSEN_DATEI
M.RUECKFALL_DATEI = RUECKFALL_DATEI

-- Die ganze Datei, kein Ausschnitt.
local VOLL = {0, 1, 0, 1}

-- Die Klasse, die die Vorschau des Designers zeigt. EINE FESTE
-- ZEICHENKETTE und kein Spielwert: die Vorschau fasst keinen
-- Charakter an (Kopfkommentar von Oberflaeche/Designer.lua), und ein
-- SetText oder ein gelesener Spielwert dort machte die Anker geheim.
-- "PRIEST" passt zu Rahmen/Indikator.BEISPIEL["klasse"] ("Priester")
-- -- eine zweite Klasse an zweiter Stelle wäre eine zweite Wahrheit
-- darüber, welche Klasse Sana in der Vorschau annimmt.
local BEISPIEL_KLASSE = "PRIEST"
M.BEISPIEL_KLASSE = BEISPIEL_KLASSE

-- Die Beispielwerte für die Designer-Liste. Sie müssen VERSCHIEDEN
-- sein (Pruefung/zustand_dry.lua hält das für die neun fest): zwei
-- Quellen mit demselben Wort sagen nichts über die Breite.
local BEISPIEL = {
    [EINHEIT] = "Portrait",
    [KLASSE] = "Klassenbild",
}
M.BEISPIEL = BEISPIEL

-------------------------------------------------
-- Kleinkram
-------------------------------------------------
-- Der Ausschnitt. W.Gelingt und nicht W.Ruf: SetTexCoord hat keinen
-- Returns-Block.
local function Ausschnitt(region, l, r, u, o)
    return W.Gelingt(region.SetTexCoord, region, l, r, u, o)
end

-- Die Farbe des Eintrags, geklemmt und immer vollständig -- dieselbe
-- Lesart wie in Module/Zustand.lua.
local function Farbe(eintrag)
    local f = type(eintrag) == "table" and eintrag.farbe or nil
    if type(f) ~= "table" then return 1, 1, 1, 1 end
    local r, g, b, a = W.Zahl(f[1]), W.Zahl(f[2]), W.Zahl(f[3]), W.Zahl(f[4])
    if not r or not g or not b then return 1, 1, 1, 1 end
    return r, g, b, a or 1
end

-- Welche Datei als Rückfall. Der Nutzerpfad gewinnt; er ist eine
-- Einstellung und nie geheim.
local function RueckfallPfad(eintrag)
    local pfad = type(eintrag) == "table" and eintrag.wert or nil
    if type(pfad) ~= "string" or pfad == "" then return RUECKFALL_DATEI end
    return pfad
end
M.RueckfallPfad = RueckfallPfad

-- ERST DER RUECKFALL. Der ganze Kniff aus dem Vorgänger steht in diesen
-- vier Zeilen: Ausschnitt zurück, Bild hin, sichtbar, Farbe.
local function RueckfallSetzen(teil, eintrag)
    local region = teil.region
    Ausschnitt(region, VOLL[1], VOLL[2], VOLL[3], VOLL[4])
    W.Gelingt(region.SetTexture, region, RueckfallPfad(eintrag))
    -- Über Alpha und nie über Show: ein Show auf einem Kind des
    -- geschützten Knopfes ist im Kampf gesperrt.
    W.Gelingt(region.SetAlpha, region, 1)
    local r, g, b, a = Farbe(eintrag)
    W.Gelingt(region.SetVertexColor, region, r, g, b, a)
end

-- DANN DER VERSUCH. Gibt true, wenn das Bild der Einheit wirklich
-- gesetzt wurde.
--
-- Der Charaktertoken geht UNANGESEHEN hinein -- er ist Sanas eigene
-- Zeichenkette aus Rahmen/Knopf.lua, kein Spielwert. Geprüft wird
-- nur, DASS es eine Zeichenkette ist: SecretArguments =
-- "AllowedWhenUntainted" heißt, ein Addon darf dort keinen
-- Geheimwert abliefern.
local function EinheitenbildSetzen(teil, charakter)
    local fn = _G.SetPortraitTexture
    if type(fn) ~= "function" then return false end
    if type(charakter) ~= "string" then return false end
    -- disableMasking = true. Begründung im Dateikopf.
    return W.Gelingt(fn, teil.region, charakter, true)
end
M.EinheitenbildSetzen = EinheitenbildSetzen

-- Das Klassensymbol. Gibt true, wenn es wirklich gesetzt wurde.
--
-- DER EINZIGE RIEGEL IST W.Lesbar, und er wird gebraucht: die Marke
-- geht als TABELLENSCHLUESSEL in CLASS_ICON_TCOORDS, und ein
-- Geheimwert als Schlüssel wirft. type() allein genügt NICHT -- es
-- ist auf einem Geheimwert erlaubt und sagt über einen geheimen
-- String "string".
local function KlassensymbolSetzen(teil, marke)
    local tabelle = _G.CLASS_ICON_TCOORDS
    if type(tabelle) ~= "table" then return false end
    if not W.Lesbar(marke) then return false end
    if type(marke) ~= "string" or marke == "" then return false end
    -- string.upper wie Blizzard selbst (PortraitFrame.lua:69).
    -- UnitClassBase liefert die Marke schon groß; ein Client, der
    -- es anders hält, soll das Symbol trotzdem bekommen. Erst NACH
    -- W.Lesbar: auf einem Geheimwert ist string.upper nicht erlaubt.
    local schluessel = string.upper(marke)
    local c = tabelle[schluessel]
    if type(c) ~= "table" then return false end
    -- KEINE EIGENE PRUEFUNG DER VIER ZAHLEN. Sie stand hier und ist
    -- wieder weg: eine Gegenprobe darauf schlug nicht an. SetTexCoord
    -- trägt alle vier Argumente als Nilable = false und WIRFT bei
    -- einem fehlenden -- Ausschnitt() fängt das mit W.Gelingt und
    -- gibt false, und der Aufrufer fällt auf das Einheitenbild
    -- zurück. Ein Riegel vor demselben Tor wäre ein zweiter, von
    -- dem einer nie zuerst greift: dieselbe Begründung wie bei den
    -- zwei Riegeln in Module/Zustand.KarteBauen.
    local region = teil.region
    if not W.Gelingt(region.SetTexture, region, KLASSEN_DATEI) then
        return false
    end
    return Ausschnitt(region, c[1], c[2], c[3], c[4])
end
M.KlassensymbolSetzen = KlassensymbolSetzen

-- Die Marke dieses Charakters, ungelesen weitergereicht.
local function Klassenmarke(charakter)
    local fn = _G.UnitClassBase
    if type(fn) ~= "function" then return nil end
    return W.Ruf(fn, charakter)
end
M.Klassenmarke = Klassenmarke

-------------------------------------------------
-- Die zwei Fuellfunktionen
-------------------------------------------------
-- 1. portrait -- das Bild der Einheit
-------------------------------------------------
-- GESTALTEN, seit 0.47.0: Form, Zoom, Entfaerben
--
-- Drei Dinge, die an der VORHANDENEN Textur hängen -- keine zweite
-- Region je Knopf, kein eigener Takt, nichts, was im Kampf angelegt
-- werden müsste. Der Ring ist darum NICHT hier: er braucht einen
-- eigenen Rahmen, und der will beim Anlegen des Teils entstehen.
--
-- Gerufen wird es aus BEIDEN Fuellwegen, als letzte Zeile. Die Form
-- und das Entfaerben gelten für beide Quellen, der Zoom nur für das
-- Einheitenbild (siehe ZoomSetzen).
-------------------------------------------------

-- Der Zoom. Prozent je Seite: 10 heißt, links, rechts, oben und
-- unten fallen je zehn Prozent weg, das Bild wird also um ein Viertel
-- größer. Mehr als 30 wäre kein Portrait mehr, sondern ein
-- Nasenloch.
local function ZoomRand(eintrag)
    local z = W.Zahl(type(eintrag) == "table" and eintrag.portraitZoom or nil)
    if type(z) ~= "number" then return 0 end
    if z < 0 then return 0 end
    if z > 30 then return 0.3 end
    return z / 100
end
M.ZoomRand = ZoomRand

-- NUR FUER DAS EINHEITENBILD. Beim Klassensymbol steht der Ausschnitt
-- schon in CLASS_ICON_TCOORDS, und ein Zoom darauf schnitte die
-- Nachbarklassen der Streifengrafik an -- vierzehn Symbole auf einer
-- Datei. Der Designer zeigt den Regler darum nur bei der Quelle
-- "portrait", und hier steht derselbe Riegel noch einmal: ein Feld
-- lässt sich von Hand verbiegen.
local function ZoomSetzen(teil, eintrag)
    local rand = ZoomRand(eintrag)
    if rand <= 0 then return false end
    return Ausschnitt(teil.region, rand, 1 - rand, rand, 1 - rand)
end
M.ZoomSetzen = ZoomSetzen

-- Die Form. Gibt true, wenn eine Maske hängt.
--
-- "eckig" nimmt eine vorhandene Maske AB und lässt sie nicht liegen:
-- ein Teil kommt aus dem Vorrat von Rahmen/Indikator zurück, und ein
-- rundes Loch auf einem Statustext wäre derselbe Fehler wie der
-- liegengebliebene Ausschnitt (siehe LOESEN).
local function FormSetzen(teil, eintrag)
    local form = type(eintrag) == "table" and eintrag.portraitForm or nil
    local vorhanden = teil.region and teil.region._sanaTeilmaske
    if form ~= "weich" and form ~= "rund" then
        if vorhanden then vorhanden:Ab() end
        return false
    end
    local A = S.kern.aussehen
    if type(A) ~= "table" or type(A.Teilmaske) ~= "function" then
        return false
    end
    local radius = W.Zahl(eintrag.portraitRadius)
    local m = A.Teilmaske(teil.region, form, radius)
    if not m then
        -- Ein Client ohne Masken bleibt eckig. Eine schon haengende
        -- muss trotzdem ab, sonst trägt ein Teil die Form des
        -- vorigen Mieters.
        if vorhanden then vorhanden:Ab() end
        return false
    end
    return m:An()
end
M.FormSetzen = FormSetzen

-- Entfaerben bei tot oder offline.
--
-- SetDesaturated trägt SecretArguments = "AllowedWhenTainted"
-- (SimpleTextureBaseAPIDocumentation.lua:417-426) -- ein Addon darf
-- ihr also sogar einen Geheimwert reichen. GELESEN wird hier
-- trotzdem, und zwar weil ZWEI Bedingungen zu VERKNUEPFEN sind: ein
-- "oder" auf einem Geheimwert wirft. Beide Marken tragen keine
-- Geheimmarke (UnitIsDeadOrGhost :1931-1943, UnitIsConnected
-- :1855-1867, beide ohne SecretReturns und ohne SecretWhen...).
--
-- Ist eine davon doch unlesbar, gilt "nein" (W.Bool mit Vorgabe
-- false): dann bleibt das Bild farbig. Das ist die vorsichtige
-- Antwort -- ein graues Portrait heißt "da ist nichts zu heilen",
-- und das darf nicht raten.
--
-- DIE FRAGE ALLEIN (0.156.0): Grau() antwortet, ohne etwas zu färben.
-- Das 3D-Portrait stellt dieselbe Frage und färbt ein Modell statt
-- einer Textur.
local function Grau(eintrag, charakter)
    local tot = type(eintrag) == "table" and eintrag.portraitGrauTot == true
    local weg = type(eintrag) == "table"
        and eintrag.portraitGrauOffline == true
    if not tot and not weg then return false end
    -- Die Vorschau des Designers hat keinen Charakter. Sie zeigt das
    -- Bild farbig -- ein graues Beispiel sähe aus wie ein Fehler.
    if charakter == nil then return false end

    local grau = false
    if tot then
        grau = W.Bool(W.Ruf(_G.UnitIsDeadOrGhost, charakter), false)
    end
    if not grau and weg then
        -- UnitIsConnected gibt true, SOLANGE verbunden. Entfaerbt
        -- wird das Gegenteil, und die Vorgabe ist darum true: ein
        -- unlesbarer Wert heißt "verbunden" und färbt nicht.
        grau = not W.Bool(W.Ruf(_G.UnitIsConnected, charakter), true)
    end
    return grau
end
M.Grau = Grau

local function GrauSetzen(teil, eintrag, charakter)
    local grau = Grau(eintrag, charakter)
    W.Gelingt(teil.region.SetDesaturated, teil.region, grau)
    return grau
end
M.GrauSetzen = GrauSetzen

-------------------------------------------------
-- DAS GRAU FOLGT DEM ZUSTAND (0.168.8, Revision Fund 3.4)
--
-- Die zwei Quellen hören nur auf Portraitereignisse. Wer starb, blieb
-- farbig; wer beim letzten Vollauffrischen tot war und belebt wurde,
-- blieb grau bis zur nächsten Gruppenänderung. Das 3D-Portrait hat
-- dafür seit 0.156.0 einen eigenen, leichten Lauscher -- derselbe Weg
-- hier: nur Teile, deren Eintrag das Grau will, und nur die drei
-- Ereignisse, an denen es hängt. Das Bild selbst wird dabei nicht neu
-- geholt.
-------------------------------------------------
local grauWach = setmetatable({}, {__mode = "k"})
M.grauWach = grauWach
local GRAU_EREIGNISSE = {"UNIT_HEALTH", "UNIT_FLAGS", "UNIT_CONNECTION"}
M.GRAU_EREIGNISSE = GRAU_EREIGNISSE
local grauLauscher = CreateFrame("Frame")
local grauAngemeldet = false
grauLauscher:SetScript("OnEvent", function(_, _, einheit)
    local klar = W.Lesbar(einheit) and type(einheit) == "string"
    -- EINE EINHEIT OHNE UNITFRAME GEHT NIEMANDEN AN (0.168.22, zweite
    -- Revision, Prüfer 1, 3.10): UNIT_HEALTH feuert für alles in
    -- Sichtweite, und bis dahin lief jedes davon über alle Portraits.
    if klar then
        local Kn = S.rahmen and S.rahmen.knopf
        if type(Kn) == "table" and type(Kn.nachEinheit) == "table"
            and Kn.nachEinheit[einheit] == nil then
            return
        end
    end
    for teil, w in pairs(grauWach) do
        -- Eine unlesbare Einheit wird nicht verglichen: dann alle.
        if not klar or w.charakter == einheit then
            GrauSetzen(teil, w.eintrag, w.charakter)
        end
    end
end)
local function GrauWecken(teil, eintrag, charakter)
    local will = type(eintrag) == "table" and charakter ~= nil
        and (eintrag.portraitGrauTot == true or eintrag.portraitGrauOffline == true)
    if not will then
        grauWach[teil] = nil
        return
    end
    grauWach[teil] = {eintrag = eintrag, charakter = charakter}
    if grauAngemeldet then return end
    grauAngemeldet = true
    local kann = S.kern.kann
    for _, ereignis in ipairs(GRAU_EREIGNISSE) do
        local gilt = true
        if type(kann) == "table" and type(kann.EreignisGilt) == "function" then
            gilt = W.Bool(W.Ruf(kann.EreignisGilt, ereignis), false)
        end
        if gilt then W.Gelingt(grauLauscher.RegisterEvent, grauLauscher, ereignis) end
    end
end
M.GrauWecken = GrauWecken

-- Die EINE Stelle, die nach dem Bild gestaltet. Zoom nur, wenn der
-- Aufrufer es sagt -- das Klassensymbol gibt false mit.
local function Gestalten(teil, eintrag, charakter, mitZoom)
    if not teil or not teil.region then return end
    if mitZoom then ZoomSetzen(teil, eintrag) end
    FormSetzen(teil, eintrag)
    GrauSetzen(teil, eintrag, charakter)
    GrauWecken(teil, eintrag, charakter)
end
M.Gestalten = Gestalten

local function EinheitFuellen(teil, eintrag, charakter)
    if teil.art ~= "symbol" then return end
    RueckfallSetzen(teil, eintrag)
    -- Die Vorschau des Designers: kein Charakter, also bleibt der
    -- Rückfall stehen. Das ist kein Mangel -- SetPortraitTexture
    -- BRAUCHT einen Token, und die Vorschau darf keinen haben.
    if charakter == nil then
        -- Auch ohne Charakter gestalten: der Designer soll Form und
        -- Zoom sehen, sonst stellt man blind.
        Gestalten(teil, eintrag, nil, true)
        return
    end
    EinheitenbildSetzen(teil, charakter)
    Gestalten(teil, eintrag, charakter, true)
end

-- 2. portraitKlasse -- das runde Klassensymbol
local function KlasseFuellen(teil, eintrag, charakter)
    if teil.art ~= "symbol" then return end
    RueckfallSetzen(teil, eintrag)

    if charakter == nil then
        -- Vorschau: eine FESTE Klasse, kein Charakter.
        KlassensymbolSetzen(teil, BEISPIEL_KLASSE)
        Gestalten(teil, eintrag, nil, false)
        return
    end

    if KlassensymbolSetzen(teil, Klassenmarke(charakter)) then
        Gestalten(teil, eintrag, charakter, false)
        return
    end
    -- Die Marke war nicht zu lesen, die Tabelle kennt sie nicht, oder
    -- der Ausschnitt liess sich nicht setzen. Dann das Bild der
    -- Einheit -- das richtige Bild ist besser als das Symbol einer
    -- falschen Klasse.
    --
    -- NOCH EINMAL DER RUECKFALL und nicht drei abgeschriebene Zeilen:
    -- KlassensymbolSetzen kann die Klassendatei schon gesetzt und
    -- erst am Ausschnitt aufgegeben haben (welt.texCoordWirft stellt
    -- genau das her). Dann stuende die Streifengrafik ohne Ausschnitt
    -- da -- ein Viertel von vierzehn Klassensymbolen. EINE Stelle
    -- sagt, was der Rückfall ist.
    RueckfallSetzen(teil, eintrag)
    EinheitenbildSetzen(teil, charakter)
    -- IM RUECKFALL MIT ZOOM. Hier steht das Einheitenbild, nicht die
    -- Streifengrafik -- der Grund, den Zoom beim Klassensymbol zu
    -- unterlassen, gilt also gerade nicht.
    Gestalten(teil, eintrag, charakter, true)
end

-- Lösen: der Ausschnitt zurück auf die ganze Datei. Begründung im
-- Dateikopf.
local function Loesen(teil)
    if type(teil) ~= "table" or not teil.region then return end
    Ausschnitt(teil.region, VOLL[1], VOLL[2], VOLL[3], VOLL[4])
    -- UND DIE DREI AUS 0.47.0 ZURUECK. Dieselbe Begründung wie beim
    -- Ausschnitt: das Teil geht in den Vorrat, und ein Statustext mit
    -- rundem Loch oder grauer Schrift sieht aus wie "Indikator
    -- kaputt". Die Maske wird nur ABGENOMMEN, nicht gelöscht --
    -- Masken lassen sich in WoW so wenig wegwerfen wie Texturen, und
    -- sie hängt am Teil, nicht am Eintrag.
    local m = teil.region._sanaTeilmaske
    if m then m:Ab() end
    grauWach[teil] = nil
    W.Gelingt(teil.region.SetDesaturated, teil.region, false)
    -- NUR DER AUSSCHNITT, KEIN ALPHA. Module/Zustand.Loesen setzt
    -- auch das Alpha zurück, und dort wird es gebraucht: jene
    -- Quellen setzen es auf 0, wenn nichts zu zeigen ist. Diese
    -- Quellen setzen es NIE auf etwas anderes als 1 (RueckfallSetzen,
    -- bei jedem Füllen) -- ein Alpha hier wäre also ein Riegel, den
    -- kein Lauf trifft. Eine Gegenprobe darauf schlug nicht an, und
    -- darum steht er nicht da.
end
M.Loesen = Loesen

local FUELLEN = {
    [EINHEIT] = EinheitFuellen,
    [KLASSE] = KlasseFuellen,
}
M.FUELLEN = FUELLEN

-------------------------------------------------
-- Anmelden
--
-- Fehlt QuelleAnmelden (eine ältere Fassung von
-- Rahmen/Indikator.lua), läuft diese Datei still durch -- wie
-- Module/Aggro.lua und Module/Zustand.lua. Kein Fehler: dann gibt es
-- die Quellen eben nicht.
-------------------------------------------------
local function GueltigeEreignisse()
    local liste = {}
    local kann = S.kern.kann
    for _, ereignis in ipairs(EREIGNISSE) do
        local gilt = true
        if type(kann) == "table" and type(kann.EreignisGilt) == "function" then
            gilt = W.Bool(W.Ruf(kann.EreignisGilt, ereignis), false)
        end
        if gilt then liste[#liste + 1] = ereignis end
    end
    return liste
end
M.GueltigeEreignisse = GueltigeEreignisse

local angemeldet = {}
M.angemeldet = angemeldet

local function Anmelden()
    local I = S.rahmen.indikator
    if type(I) ~= "table" or type(I.QuelleAnmelden) ~= "function" then
        return 0
    end
    local n = 0
    for _, name in ipairs(ORDNUNG) do
        if not angemeldet[name] then
            local gelungen = W.Gelingt(I.QuelleAnmelden, name, {
                beispiel = BEISPIEL[name],
                fuellen = FUELLEN[name],
                ereignisse = GueltigeEreignisse(),
                arten = ARTEN,
                loesen = Loesen,
            })
            if gelungen then
                angemeldet[name] = true
                n = n + 1
            end
        end
    end
    return n
end
M.Anmelden = Anmelden

Anmelden()

-- Noch einmal zu PLAYER_LOGIN: dann steht die Ladereihenfolge fest
-- und Kern/Vorlage.lua hat seine Listen. Ein zweiter Aufruf kostet
-- nichts -- angemeldet[name] hält ihn ab.
--
-- KEIN VORGABE-INDIKATOR, aus demselben Grund wie bei den neun:
-- "nach dem Laden ändert sich sichtbar nichts" ist die Bedingung
-- jeder Wanderung in diesem Addon. Der Katalog im Designer ist der
-- Weg, das Portrait zu bekommen.
local lauscher = CreateFrame("Frame")
lauscher:RegisterEvent("PLAYER_LOGIN")
lauscher:SetScript("OnEvent", function() Anmelden() end)

-------------------------------------------------
-- Bericht: /sana portrait
--
-- Der Zweck ist, die Lage auf DIESEM Client zu messen statt der Doku
-- zu glauben -- wie bei /sana zustand.
-------------------------------------------------
local function Da(wert)
    return type(wert) == "function" and "ja" or "FEHLT"
end

function M.Bericht()
    local z = {}
    local fehlt = {}
    for _, name in ipairs(ORDNUNG) do
        if not angemeldet[name] then fehlt[#fehlt + 1] = name end
    end
    z[#z + 1] = "angemeldet: " .. (#ORDNUNG - #fehlt) .. " von " .. #ORDNUNG
        .. (#fehlt > 0 and (" -- fehlt: " .. table.concat(fehlt, ", ")) or "")

    local e = GueltigeEreignisse()
    z[#z + 1] = "gültige Ereignisse: "
        .. (#e > 0 and table.concat(e, ", ") or "keine")
    for _, ereignis in ipairs(EREIGNISSE) do
        local gilt = "?"
        local kann = S.kern.kann
        if type(kann) == "table" and type(kann.EreignisGilt) == "function" then
            gilt = W.Bool(W.Ruf(kann.EreignisGilt, ereignis), false)
                and "ja" or "nein"
        end
        z[#z + 1] = "  " .. ereignis .. ": " .. gilt
    end

    z[#z + 1] = "SetPortraitTexture: " .. Da(_G.SetPortraitTexture)
        .. " | SetPortraitTextureFromCreatureDisplayID: "
        .. Da(_G.SetPortraitTextureFromCreatureDisplayID)
    z[#z + 1] = "UnitClassBase: " .. Da(_G.UnitClassBase)
        .. " | CLASS_ICON_TCOORDS: "
        .. (type(_G.CLASS_ICON_TCOORDS) == "table" and "da" or "FEHLT")

    -- WAS DIESER CLIENT WIRKLICH SAGT, nicht was die Doku sagt: ist
    -- die Marke des Spielers jetzt lesbar?
    local marke = Klassenmarke("player")
    z[#z + 1] = "Klassenmarke (player): "
        .. (W.Lesbar(marke)
            and (type(marke) == "string" and marke or "nichts")
            or "GEHEIM -- Rueckfall auf das Einheitenbild")

    local tabelle = _G.CLASS_ICON_TCOORDS
    if type(tabelle) == "table" then
        local n = 0
        for _ in pairs(tabelle) do n = n + 1 end
        z[#z + 1] = "Klassen in CLASS_ICON_TCOORDS: " .. n
            .. " | Streifengrafik: " .. KLASSEN_DATEI
    end
    z[#z + 1] = "Rueckfallbild: " .. RUECKFALL_DATEI
        .. " | Maske aus: ja (disableMasking = true)"
    return z
end
