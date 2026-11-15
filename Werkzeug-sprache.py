# Werkzeug-sprache.py: baut Sprache/Englisch.lua.
#
#     python3 Werkzeug-sprache.py        (aus der Wurzel des Quellbaums)
#
# HIER STEHT DIE UEBERSETZUNG -- Sprache/Englisch.lua ist erzeugt. Wer
# einen englischen Text aendert oder einen neuen deutschen uebersetzt,
# tut es in dieser Datei und laesst sie laufen.
#
# Jeder Eintrag: E("Deutsch, wie es GEZEIGT wird", "English"). Der
# deutsche Text muss Zeichen fuer Zeichen stimmen -- am sichersten
# kopiert man ihn aus der Meldung von Pruefung/sprache_dry.lua.
#
# Texte, die der Code ZUSAMMENSETZT (eine Zahl, ein Name mittendrin),
# stehen unten als MUSTER.
#
# Was fehlt, sagt Pruefung/sprache_dry.lua: sie oeffnet auf einem
# englischen Client jede Seite und meldet jeden Text, der deutsch
# geblieben ist.
import sys

T = {}
fehler = []

def E(de, en):
    T[de] = en

# ---------------------------------------------------------------- Seiten
E("Gruppe", "Group")
E("Unitframes", "Unit Frames")
E("Unitframe", "Unit Frame")
E("Profile", "Profiles")
E("Klickzauber", "Click Casting")
E("Vererbung", "Inheritance")
E("Bearbeitungsmodus", "Edit Mode")
E("Designer", "Designer")
E("Reichweite", "Range")
E("Wie viele Unitframes nebeneinander stehen, wie weit sie auseinander liegen, und ob das Ziel jedes Mitglieds dazukommt.", "How many unit frames sit side by side, how far apart they are, and whether each member's target is added.")
E("Welche Unitframes Sana zeigt, und ob Blizzards eigene dabei verschwinden.", "Which unit frames Sana shows, and whether Blizzard's own disappear.")
E("Einstellungssätze und Klickbelegungen -- je Charakter einer, und der Weg nach draußen.", "Settings profiles and click bindings -- one per character, plus import and export.")
E("Welcher Klick auf ein Unitframe was tut -- je Unitframe getrennt.", "What each click on a unit frame does -- separately for each unit frame.")
E("Welche Bereiche dieses Unitframe von einem anderen uebernimmt -- lebendig, nicht abgeschrieben.", "Which areas this unit frame takes from another one -- live, not copied.")
E("Unitframes mit der Maus an ihren Platz ziehen, und wie groß sie alle sind.", "Drag unit frames into place with the mouse, and set how big they all are.")
E("Jedes Unitframe hat sein eigenes Template. Links die Indikatoren, rechts deren Eigenschaften; in der schwebenden Vorschau lässt sich jeder mit der Maus an seinen Platz ziehen. Oben in der Liste liegt vorn -- \"Runter\" schiebt einen Indikator hinter die anderen, etwa die Gesundheitsleiste.", "Every unit frame has its own template. Indicators on the left, their properties on the right; in the floating preview each one can be dragged into place. The top of the list is in front -- \"Down\" moves an indicator behind the others, such as the health bar.")
E("Abblenden, was außerhalb der eigenen Reichweite ist.", "Fade whatever is out of your own range.")

# ---------------------------------------------------------------- Rahmennamen
E("Spieler", "Player")
E("Ziel", "Target")
E("Ziel des Ziels", "Target of Target")
E("Fokus", "Focus")
E("Begleiter", "Pet")
E("Ziel des Mitglieds", "Member's Target")
E("Schlachtzug", "Raid")
E("Tank", "Tank")
E("Heiler", "Healer")
E("Schaden", "Damage")

# ---------------------------------------------------------------- Gruppe
E("Anordnung", "Layout")
E("Senkrecht anordnen", "Arrange Vertically")
E("Unitframes je Block", "Unit Frames per Block")
E("Abstand waagerecht", "Horizontal Spacing")
E("Abstand senkrecht", "Vertical Spacing")
E("Nach Rollen sortieren", "Sort by Role")
E("Reihenfolge", "Order")
E("Linksziehen: Reihenfolge ändern", "Left-drag: change order")
E("Ziel jedes Mitglieds zeigen", "Show Each Member's Target")
E("Gruppe zur Probe", "Test Group")
E("aus", "off")
E("Aus", "Off")
E("Tote", "Dead")
E("Bei senkrechter Anordnung ist ein Block eine Spalte: 5 heißt eine Spalte je Gruppe. Die Maße eines einzelnen Unitframes gehören zum Template und stehen auf der Seite \"Designer\".", "With a vertical layout a block is a column: 5 means one column per group. The size of a single unit frame belongs to the template and is set on the \"Designer\" page.")
E("Versatz waagerecht", "Horizontal Offset")
E("Versatz senkrecht", "Vertical Offset")
E("links daneben", "to the left")
E("rechts daneben", "to the right")
E("darueber", "above")
E("darunter", "below")
E("|cffff4040Die Gruppe ist nicht geladen.|r", "|cffff4040The group is not loaded.|r")

# ---------------------------------------------------------------- Unitframes
E("Einzelne Unitframes", "Single Unit Frames")
E("Blizzards Unitframe aus", "Hide Blizzard's Unit Frame")
E("Das Ziel des Mitglieds steht auf der Seite \"Gruppe\". Blizzards Unitframes gehen über einen Zustandstreiber weg, nicht per Hide -- im Kampf holt Sana es nach.", "The member's target is on the \"Group\" page. Blizzard's unit frames are hidden through a state driver, not Hide -- in combat Sana catches up afterwards.")
E("|cffff4040Die Einzelrahmen sind auf diesem Stand nicht zu haben.|r", "|cffff4040Single unit frames are not available in this state.|r")
E("Knopf an der Minimap", "Minimap Button")
E("Knopf an der Minimap zeigen", "Show Minimap Button")
E("Linksklick öffnet und schließt dieses Fenster, Rechtsklick gibt die Unitframes frei. Mit der Maus lässt sich der Knopf am Kartenrand entlang ziehen.", "Left-click opens and closes this window, right-click unlocks the unit frames. The button can be dragged along the edge of the map.")
E("Links: Einstellungen auf und zu", "Left: open and close settings")
E("Rechts: Unitframes freigeben und festsetzen", "Right: unlock and lock unit frames")
E("Ziehen: am Kartenrand entlang", "Drag: along the edge of the map")

# ---------------------------------------------------------------- Profile
E("Einstellungen", "Settings")
E("Klickbelegungen", "Click Bindings")
E("Preset", "Preset")
E("Preset laden", "Load Preset")
E("Profil wählen", "Choose Profile")
E("Aktiv", "Active")
E("Neu", "New")
E("Name", "Name")
E("Kopie des aktiven", "Copy of Active")
E("Löschen", "Delete")
E("Export und Import", "Export and Import")
E("Exportieren", "Export")
E("Importieren", "Import")
E("Kette", "String")
E("Ein Profil umfasst alle Einstellungen -- NICHT die Klickbelegung, die steht in der Lasche daneben. Der Wechsel wirkt beim nächsten /reload. Eingefügt wird immer als NEUES Profil.", "A profile holds all settings -- NOT the click bindings, those are on the tab next to this one. Switching takes effect on the next /reload. Importing always creates a NEW profile.")
E("Kette steht unten -- Strg+C kopiert sie.", "The string is below -- Ctrl+C copies it.")
E("|cffff4040Die Profile sind auf diesem Stand nicht zu haben.|r", "|cffff4040Profiles are not available in this state.|r")
E("|cffff4040Dieser Client kann Import und Export nicht (C_EncodingUtil fehlt).|r", "|cffff4040This client cannot import or export (C_EncodingUtil is missing).|r")
E("Klickprofil wählen", "Choose Click Profile")
E("Ein Klickprofil ist die Belegung ALLER sechs Unitframes. Der Wechsel wirkt sofort (im Kampf nach dem Kampf) -- belegt wird auf der Seite |cff66ccffKlickzauber|r.", "A click profile is the bindings of ALL six unit frames. Switching takes effect at once (in combat: after combat) -- bindings are set on the |cff66ccffClick casting|r page.")
E("|cffff4040Die Klickprofile sind auf diesem Stand nicht zu haben.|r", "|cffff4040Click profiles are not available in this state.|r")
E("Charakter wählen", "Choose Character")
E("Sprache / Language", "Sprache / Language")
E("Sprache", "Language")
E("Automatisch (Client)", "Automatic (Client)")
E("Deutsch", "Deutsch")
E("English", "English")
E("Die Sprache wechselt nach /reload.", "The language changes after /reload.")
E("Folgt dem Client: Deutsch im deutschen, sonst Englisch.", "Follows the client: German on a German client, English otherwise.")
# Gruende aus Kern/Profil und Kern/Klickprofil
E("Standard bleibt", "Standard Stays")
E("Vorlage gibt es nicht", "source does not exist")
E("Vorlage ist leer", "source is empty")
E("aus einer neueren Fassung", "from a newer version")
E("das Preset ist nicht zu lesen", "the preset cannot be read")
E("das aktive Profil bleibt", "the active profile stays")
E("der Speicher ist nicht zu haben", "storage is not available")
E("der eigene Name ist nicht lesbar", "your own name cannot be read")
E("dieser Client kann es nicht", "this client cannot do it")
E("gibt es nicht", "does not exist")
E("gibt es schon", "already exists")
E("kein Name", "no name")
E("kein Preset mitgeliefert", "no preset shipped")
E("keine Daten", "no data")
E("keine Einstellungen", "no settings")
E("keine Zeichenkette", "not a string")
E("keine gültige Kette", "not a valid string")
E("leer", "empty")
E("leerer Name", "empty name")
E("nicht einzuhängen", "cannot be attached")
E("nicht zu entpacken", "cannot be unpacked")
E("nicht zu kodieren", "cannot be encoded")
E("nicht zu lesen", "cannot be read")
E("nicht zu verdichten", "cannot be compressed")
E("nicht zu verpacken", "cannot be packed")
E("zu viele gleichnamige Profile", "too many profiles with that name")
E("wirkt beim nächsten /reload", "takes effect on the next /reload")

# ---------------------------------------------------------------- Klickzauber
E("Taste", "Button")
E("Zauber oder Makro", "Spell or Macro")
E("Zauber", "Spell")
E("Makro", "Macro")
E("Makrotext", "Macro Text")
E("Ziel", "Target")
E("Fokus setzen", "Set Focus")
E("Menü öffnen", "Open Menu")
E("Unterstützen", "Assist")
E("Zeile hinzufügen", "Add Row")
E("entfernen", "remove")
E("Entfernen", "Remove")
E("nicht belegt", "not bound")
E("Neu herstellen", "Restore Defaults")
E("übernehmen von", "copy from")
E("Kennung eintippen", "Type an ID")
E("Nicht im Zauberbuch", "Not in Spellbook")
E("|cff66ccffTaste drücken|r", "|cff66ccffPress a Key|r")
E("|cff808080nichts gewählt|r", "|cff808080nothing chosen|r")
E("Zauber: Liste oder Kennung tippen. |cff66ccff/sana klick|r", "Spell: pick from the list or type an ID. |cff66ccff/sana klick|r")
E("|cffff4040Klick/Klickzauber.lua ist nicht geladen.|r", "|cffff4040Klick/Klickzauber.lua is not loaded.|r")
E("nur was auf Verbündete wirkt", "only what works on allies")
E("das ganze Zauberbuch", "the whole spellbook")
E("Umsch", "Shift")
E("Strg", "Ctrl")
E("Links", "Left")
E("Rechts", "Right")
E("Mitte", "Middle")
E("Taste 4", "Button 4")
E("Taste 5", "Button 5")
E("Rad hoch", "Wheel Up")
E("Rad runter", "Wheel Down")

# ---------------------------------------------------------------- Vererbung
E("eigen", "own")
E("Eckradius des Unitframes", "Unit Frame Corner Radius")
E("Template (Maße und Indikatoren)", "Template (Size and Indicators)")
E("Lebendig: der Erbe hat in dem Bereich keine eigenen Werte, er liest die der Quelle. Wer die Quelle ändert, ändert jeden Erben mit. Auf der Seite des Erben steht \"geerbt von\" in der Ueberschrift, und die Bedienelemente sind gesperrt. |cff66ccff/sana vererbung|r zeigt alle sechs Unitframes auf einmal.", "Live: the heir has no values of its own in that area, it reads those of the source. Changing the source changes every heir. On the heir's page the heading says \"inherited from\" and the controls are locked. |cff66ccff/sana vererbung|r shows all six unit frames at once.")
E("|cffff4040Die Vererbung ist auf diesem Stand nicht zu haben.|r", "|cffff4040Inheritance is not available in this state.|r")

# ---------------------------------------------------------------- Bearbeitungsmodus
E("Unitframes verschieben", "Move Unit Frames")
E("Verschieben an", "Unlock")
E("Verschieben aus", "Lock")
E("Unitframes in die Bildmitte", "Unit Frames to Screen Center")
E("In die Bildmitte", "To Screen Center")
E("|cff66ff66Kein Kampf.|r Die Unitframes lassen sich verschieben -- die blauen Flächen ziehen.", "|cff66ff66Out of combat.|r The unit frames can be moved -- drag the blue areas.")
E("Der Kampfzustand ist nicht zu erfragen.", "The combat state cannot be queried.")
E("Größe und Deckkraft aller Unitframes", "Size and Opacity of All Unit Frames")
E("Deckkraft", "Opacity")
E("Skala", "Scale")
E("Gilt für alle Sana-Unitframes, nicht für dieses Fenster. Gelegte Unitframes bleiben liegen; im Kampf wirkt die Skala erst danach.", "Applies to all Sana unit frames, not to this window. Placed unit frames stay where they are; in combat the scale takes effect afterwards.")

# ---------------------------------------------------------------- Reichweite
E("Unitframes außerhalb der Reichweite abblenden", "Fade unit frames that are out of range")
E("Deckkraft außerhalb", "Opacity Out of Range")
E("Außerhalb der Reichweite", "Out of Range")
E("Auf 1,00 wird nichts abgeblendet.", "At 1.00 nothing is faded.")
E("Freundlich", "Friendly")
E("Feindlich", "Hostile")
E("Tot", "Dead")
E("Gemessen wird mit", "Measured With")
E("Wählen", "Choose")
E("Vorgabe", "Default")

# ---------------------------------------------------------------- Designer: Kopf, Liste
E("Template", "Template")
E("Breite", "Width")
E("Höhe", "Height")
E("Lupe", "Zoom")
E("Eckradius", "Corner Radius")
E("Eckradius |cffffd100(geerbt)|r", "Corner Radius |cffffd100(Inherited)|r")
E("Anlegen: aus Katalog", "Add: from catalog")
E("Ebene +", "Layer +")
E("Ebene -", "Layer -")
E("Hoch", "Up")
E("Runter", "Down")
E("Probe beenden", "End Test")
E("Probe auf dem Unitframe", "Test on the Unit Frame")
E("Links einen Indikator waehlen -- oder einen in der Vorschau anklicken.", "Choose an indicator on the left -- or click one in the preview.")
E("|cffff4040Kern/Vorlage.lua ist nicht geladen.|r", "|cffff4040Kern/Vorlage.lua is not loaded.|r")
E("|cffff4040Rahmen/Indikator.lua ist nicht geladen.|r", "|cffff4040Rahmen/Indikator.lua is not loaded.|r")

# Katalog
E("Namenstext", "Name Text")
E("Gesundheitstext", "Health Text")
E("Ressourcentext", "Resource Text")
E("Statustext", "Status Text")
E("Statussymbol", "Status Icon")
E("Statusbalken", "Status Bar")
E("Rollensymbol", "Role Icon")
E("Anführersymbol", "Leader Icon")
E("Kampfsymbol", "Combat Icon")
E("Erholt-Symbol", "Resting Icon")
E("Bereitschaft", "Ready Check")
E("Zielmarkierungssymbol", "Raid Target Icon")
E("Zielmarkierungssymbol (Spieler)", "Raid Target Icon (Player)")
E("Zielmarkierungssymbol (Ziel)", "Raid Target Icon (Target)")
E("Stufe und Art", "Level and Type")
E("Elite/Selten", "Elite/Rare")
E("Zielzähler", "Target Counter")
E("Bedrohung", "Threat")
E("Bedrohung (Rand)", "Threat (Border)")
E("Bedrohung (Leiste)", "Threat (Bar)")
E("Mouseover (Rand)", "Mouseover (Border)")
E("Mouseover (Fläche)", "Mouseover (Fill)")
E("Buffs", "Buffs")
E("Debuffs", "Debuffs")
E("Bannbare Debuffs", "Dispellable Debuffs")
E("Dauerbuffs", "Long Buffs")
E("Zauberleiste", "Cast Bar")
E("Eintreffende Heilung", "Incoming Heals")
E("Ressourcenleiste", "Resource Bar")
E("Klassenressourcen", "Class Resources")
E("Gesundheitsleiste", "Health Bar")
E("Kopfleiste", "Header Bar")
E("Hintergrund", "Background")
E("Porträt (Charakter)", "Portrait (Character)")
E("Porträt (Klasse)", "Portrait (Class)")
E("Porträt (3D)", "Portrait (3D)")
E("Max. Rang", "Max Rank")
E("höchster Rang", "highest rank")
E("|cffff4040Das Menü öffnet das Spiel nur auf Rechts ohne Zusatztaste.|r", "|cffff4040The game opens the menu only on right-click without a modifier.|r")
# 0.88.0: die sechs Zustandsquellen und die zwei defensiven Aurengruppen
E("Mein Ziel", "My Target")
E("Mein Ziel (Rand)", "My Target (Border)")
E("Mein Ziel (Fläche)", "My Target (Fill)")
E("Andere Phase", "Other Phase")
E("Phasen-Symbol", "Phase Icon")
E("Wiederbelebung", "Resurrection")
E("Wiederbelebungs-Symbol", "Resurrection Icon")
E("Beschwörungs-Symbol", "Summon Icon")
E("PvP-Symbol", "PvP Icon")
E("Gruppennummer", "Group Number")
E("Defensive Cooldowns", "Defensive Cooldowns")
E("Externe Defensive", "External Defensives")
E("Portrait", "Portrait")
E("Zielfenster", "Target Frame")
E("Leerer Text", "Empty Text")
E("Fester Text", "Fixed Text")

# Arten, Quellen, Ebenen
E("Text", "Text")
E("Symbol", "Icon")
E("Kasten", "Box")
E("Rahmen", "Border")
E("Auren", "Auras")
E("Fähigkeiten", "Abilities")
E("Ressourcen", "Resources")
E("Name des Charakters", "Character Name")
E("Gesundheit", "Health")
E("Ressource", "Resource")
E("Klassenfarbe", "Class Color")
E("Zustand (tot, offline, AFK ...)", "State (Dead, Offline, AFK ...)")
E("Rolle", "Role")
E("Anführer", "Leader")
E("Im Kampf", "In Combat")
E("Erholt (Gasthaus, Stadt)", "Resting (Inn, City)")
E("Hinter den Leisten", "Behind the Bars")
E("Über den Leisten, unter dem Text", "Above the bars, below the text")
E("Über allem", "Above Everything")

# Reihen
E("Was wird gezeigt", "What Is Shown")
E("Indikator an", "Indicator On")
E("Art", "Type")
E("Inhalt", "Content")
E("Wo", "Where")
E("Punkt", "Anchor")
E("Ebene", "Layer")
E("Versatz X", "Offset X")
E("Versatz Y", "Offset Y")
E("Größe", "Size")
E("Aussehen", "Appearance")
E("Farbe", "Color")
E("Reaktionsfarbe (NPC)", "Reaction Color (NPC)")
E("Für NPC-Ziele -- ein Gruppenziel hat keine Klasse. Grün, gelb oder rot nach Gesinnung.", "For NPC targets -- a group member's target has no class. Green, yellow or red by reaction.")
E("Texturpfad", "Texture Path")
E("Textur", "Texture")
E("Pfad", "Path")
E("Schrift", "Font")
E("Schriftfarbe", "Font Color")
E("Ausrichtung", "Alignment")
E("Linksbündig", "Left")
E("Zentriert", "Centered")
E("Rechtsbündig", "Right")
E("Einkürzen", "Truncate")
E("Oben", "Top")
E("Unten", "Bottom")
E("Oben links", "Top Left")
E("Oben rechts", "Top Right")
E("Unten links", "Bottom Left")
E("Unten rechts", "Bottom Right")
E("Animation", "Animation")
E("Blinken", "Blink")
E("Pulsieren", "Pulse")
E("Lauflicht", "Running Light")
E("Lauflicht ⇅", "Running Light ⇅")
E("Tempo (%)", "Speed (%)")
E("Im Gleichtakt", "In Sync")
E("Färbt ab Stufe", "Colors from Level")
E("Statusfarbe", "Status Color")
E("1 hohe Bedrohung |cff999999(gelb)|r, 2 tankend |cff999999(orange)|r, 3 sicher tankend |cff999999(rot)|r. Die Farben in Klammern gelten mit \"Statusfarbe\"; ohne sie gilt die \"Farbe\" dieses Indikators.", "1 high threat |cff999999(yellow)|r, 2 tanking |cff999999(orange)|r, 3 securely tanking |cff999999(red)|r. The colors in brackets apply with \"Status color\"; without it this indicator's \"Color\" is used.")
E("Zzz animiert", "Animated Zzz")
E("Form", "Shape")
E("Rund", "Round")
E("Eckig", "Square")
E("Abgerundet", "Rounded")
E("Zoom", "Zoom")
E("Grau wenn tot", "Gray When Dead")
E("Grau wenn offline", "Gray When Offline")
E("Fläche", "Fill")
E("Rand", "Border")
E("Randdicke", "Border Width")
E("Randfarbe", "Border Color")
E("Farbe des Randes", "Border Color")
E("Rundung", "Rounding")
E("Schatten", "Shadow")
E("Stärke des Schattens", "Shadow Strength")
E("Glanzkante", "Gloss Edge")
E("Stärke der Glanzkante", "Gloss Edge Strength")
E("Wölbung", "Bevel")
E("Kante", "Edge")
E("Band", "Band")
E("Tal", "Groove")
E("Verlauf", "Gradient")
E("Farbverlauf", "Color Gradient")
E("Stärke", "Strength")
E("Deckkraft (alle vier)", "Opacity (All Four)")
E("Leiste", "Bar")
E("Wirken", "Casting")
E("Kanalisieren", "Channeling")
E("Nicht unterbrechbar", "Not Interruptible")
E("Unterbrechbarkeit zeigen", "Show Interruptibility")
E("Zauberbalken", "Cast Bar")
E("Abklingleiste", "Cooldown Bar")
E("Fortschritt", "Progress")
E("Eigene Heilung", "Own Heals")
E("Fremde Heilung", "Others' Heals")
E("Eigene getrennt färben", "Color Own Heals Separately")
E("Absorption", "Absorb")
E("Schild", "Shield")
E("Schild zeigen", "Show Shield")
E("Schildgitter", "Shield Overlay")
E("Heilabsorption", "Heal Absorb")
E("Heilabsorption zeigen", "Show Heal Absorb")
E("Auf welcher Leiste", "On Which Bar")
E("Hängt an der Gesundheitsleiste -- Lage und Größe folgen ihm.", "Attached to the health bar -- position and size follow it.")
E("der erste", "the first")
E("Verlust", "Loss")
E("Bereich von UnitHealthPercent", "Range of UnitHealthPercent")
E("0 bis 1", "0 to 1")
E("0 bis 100", "0 to 100")
E("Bleibt die Leiste mit Verlauf grün: Bereich auf 0 bis 100. /sana leben misst es.", "If the bar with a gradient stays green: set the range to 0 to 100. /sana leben measures it.")
E("Klassenfarbe (nur Heilung)", "Class Color (Heals Only)")
E("Eigene Farbe", "Own Color")
E("Ohne eigene Farbe färbt der Ressourcentyp. Punkte zeigt nur der eigene Charakter.", "Without a custom color the resource type sets the color. Points are shown only by your own character.")
E("Eigene Balkenfarbe", "Custom Bar Color")
E("Balkenfarbe", "Bar Color")
E("Abstand der Punkte", "Point Spacing")
E("Bufftracker", "Buff Tracker")
E("Zeigt außerhalb des Kampfes, wem in der Gruppe ein Dauerbuff fehlt.", "Shows out of combat who in the group is missing a long buff.")
E("Fehlende Buffs", "Missing Buffs")
E("Bufftracker anzeigen", "Show Buff Tracker")
E("Probegruppe beleben (Leben, Buffs, Fluch, Gift, Tod)", "Bring Test Group to Life (Health, Buffs, Curse, Poison, Death)")
E("Größe von Schrift und Symbolen", "Size of Text and Icons")
E("Buff überwachen", "Track Buff")
E("Buff nicht mehr überwachen", "Stop Tracking Buff")
E("Auswählen", "Select")
E("Überwacht", "Tracked")
E("Dauerbuffs werden außerhalb des Kampfes von selbst gelernt und stehen erst danach in der Liste. Das Fenster lässt sich mit der Maus verschieben. Ein Klick auf das Symbol gibt den Buff dem Nächsten, dem er fehlt. Ohne gewählte Rolle oder Klasse gilt ein Buff für alle.", "Long buffs are learned automatically while out of combat and only then appear in the list. The window can be dragged with the mouse. Clicking the icon casts the buff on the next member missing it. Without a role or class selected, a buff applies to everyone.")
E("Nur für bestimmte Rollen oder Klassen", "Only for Certain Roles or Classes")
E("Buff", "Buff")
E("Rolle oder Klasse an/aus", "Toggle Role or Class")
E("alle", "everyone")
E("Raster (0 = aus)", "Grid (0 = Off)")
E("Einrasten", "Snap to Grid")
E("Fangweite", "Snap Distance")
E("Überwacht (dieser Charakter)", "Tracked (This Character)")
E("Mausrad: Rasten bis zum Auslösen (1 = sofort)", "Mouse Wheel: Notches Until It Fires (1 = Immediately)")
E("Verstecken", "Hide")
E("In der Vorschau verstecken", "Hide in Preview")
E("Indikator", "Indicator")
E("Werkzeuge zum Anordnen", "Layout Tools")
E("Buff ausblenden", "Hide a Buff")
E("Buff auch von anderen zeigen", "Also Show a Buff from Others")
E("Buff wieder nur von mir zeigen", "Show a Buff Only from Me Again")
E("Ausgeblendeten Buff wieder zeigen", "Show a Hidden Buff Again")
E("Bündig ausrichten", "Align Flush")
E("Zurücknehmen", "Undo")
E("Alle", "Everyone")
E("Katze", "Cat")
E("Bär", "Bear")
E("Eule", "Moonkin")
E("Runde Punkte", "Round Points")
E("Eigene Punktfarbe", "Custom Point Color")
E("Punktfarbe", "Point Color")
E("Senkrecht stapeln", "Stack Vertically")
E("Senkrecht füllen", "Fill Vertically")
E("Punktmaß 0: die Punkte teilen sich Breite und Höhe. Rund: Durchmesser ist die kleinere Kante.", "Point size 0: the points share width and height. Round: the diameter is the shorter edge.")
E("Breite eines Punktes", "Point Width")
E("Höhe eines Punktes", "Point Height")
E("Abstand", "Spacing")
E("Farbe und Texturpfad gelten dem Rückfallbild.", "Color and texture path apply to the fallback image.")

# Auren
E("Anzeige", "Display")
E("Filter", "Filter")
E("Zeit", "Time")
E("Zeit und Stapel", "Time and Stacks")
E("Einfärbung", "Tint")
E("Symbolgröße", "Icon Size")
E("Höchstzahl (0 = alle)", "Maximum (0 = All)")
E("Nur eigene", "Own Only")
E("Nur diese Kennungen", "Only These IDs")
E("Diese Kennungen aus", "Exclude These IDs")
E("Cooldownwischer", "Cooldown Swipe")
E("Laufzeit", "Duration")
E("Laufzeit zeigen", "Show Duration")
E("Stapelzahl", "Stack Count")
E("Dauerbuffs werden außerhalb des Kampfes von selbst gelernt.", "Long buffs are learned automatically while out of combat.")
E("Nur Dauerbuffs (ab 5 Minuten)", "Long Buffs Only (5 Minutes or More)")
E("Unitframe einfärben", "Tint Unit Frame")
E("Artfarbe gewinnt. |cff66ccff/sana dispel|r", "The dispel type color wins. |cff66ccff/sana dispel|r")
E("Magie", "Magic")
E("Fluch", "Curse")
E("Krankheit", "Disease")
E("Gift", "Poison")
E("Blutung", "Bleed")
E("Raserei", "Enrage")
E("Beruf", "Profession")
E("Seite", "Side")

# Texturen
E("Glatt", "Smooth")
E("Sanft", "Soft")
E("Glas", "Glass")
E("Matt", "Matte")
E("Stahl", "Steel")
E("Glut", "Ember")
E("Streifen", "Stripes")
E("Rippen", "Ribs")
E("Darstellung", "Display")
E("Farbe der Darstellung", "Display Color")
E("Zaubersymbol", "Spell Icon")
E("Farbfläche", "Color Area")
E("Farbverlauf", "Color Gradient")
E("Quadrat", "Square")
E("Kreis", "Circle")
E("Raute", "Diamond")
E("Dreieck", "Triangle")
E("Stern", "Star")
E("Restzeit-Balken", "Remaining-Time Bar")
E("Buff (Farbform)", "Buff (Color Shape)")
E("Eigene Zauber stehen vorn, jeder in seiner Form und Farbe.", "Custom spells come first, each in its own shape and color.")
E("Einstellen für", "Settings For")
E("Übrige Buffs", "Other Buffs")
E("Übrige Buffs zeigen", "Show Other Buffs")
E("Eigenen Zauber hinzufügen", "Add a Custom Spell")
E("Eigenen Zauber entfernen", "Remove a Custom Spell")
E("Buff suchen", "Search Buffs")
E("Nur Zauber meiner Klasse", "Only My Class's Spells")
E("Rechtsklick: andocken", "Right-click: dock")
E("Ein Profil trägt das Aussehen der Unitframes (Maße, Indikatoren) und ihr Raster (je Block, Richtung, Abstände). Es beginnt als Kopie dessen, was für diese Größe bisher galt. Zum Bearbeiten im Designer in der Liste \"Template\" den Eintrag \"Gruppe (bis 25)\" wählen; die Seite Gruppe stellt dann das Raster dieses Profils. Ohne eigenes Profil gilt das der nächstkleineren Größe. Ein abgewählter Haken schaltet das Profil ab, löscht es aber nicht. Gewechselt wird nur außerhalb des Kampfes.", "A profile holds the look of the unit frames (size, indicators) and their grid (per block, direction, spacing). It starts as a copy of what applied to that size before. To edit it, pick the entry \"Group (up to 25)\" in the designer's \"Template\" list; the Group page then sets the grid of that profile. Without its own profile, a size uses that of the next smaller one. Unticking a box switches the profile off but does not delete it. Switching only happens out of combat.")
E("Mitglieder", "members")
E("bis", "up to")
E("Unitframe-Profil:", "Unit frame profile:")
E("Eigenes Profil bis 40", "Own Profile (Max 40)")
E("Eigenes Profil bis 25", "Own Profile (Max 25)")
E("Eigenes Profil bis 10", "Own Profile (Max 10)")
E("Eigene Unitframes je Gruppengröße", "Unit Frames per Group Size")
E("Titelleisten \"Gruppe 1\", \"Gruppe 2\" ... zeigen", "Show Title Bars \"Group 1\", \"Group 2\" ...")
E("Mit Titelleisten stehen die Mitglieder nach ihrer Schlachtzugsgruppe: jede Gruppe ist ein Block mit ihrem Titel darüber, leere Gruppen fallen weg. \"Unitframes je Block\" gilt dann nicht. \"Senkrecht anordnen\" auf der Seite Gruppe stellt die Gruppen als Spalten nebeneinander, sonst als Zeilen untereinander. Umgeordnet wird nur außerhalb des Kampfes. Die Gruppenvorschau zeigt die Titel ab sechs Plätzen.", "With title bars, members are arranged by raid group: each group is a block with its title above it, and empty groups are skipped. \"Unit Frames per Block\" does not apply then. \"Arrange Vertically\" on the Group page places the groups as columns side by side, otherwise as rows. Reordering only happens out of combat. The group preview shows the titles from six slots up.")
E("Titelleisten der Schlachtzugsgruppen und eigene Unitframes je Gruppengröße.", "Title bars for raid groups and separate unit frames per group size.")
E("Gruppen des Schlachtzugs", "Raid Groups")
E("Die Begleiter der Gruppenmitglieder in einem eigenen Fenster.", "The pets of your group members in a window of their own.")
E("Gruppenbegleiter", "Group Pets")
E("Begleiter der Gruppe", "Group Pets")
E("Begleiter in eigenem Fenster zeigen", "Show Pets in Their Own Window")
E("Begleiter untereinander", "Stack Pets Vertically")
E("Begleiter in der 5er-Gruppe", "Pets in 5-Player Groups")
E("Begleiter im Schlachtzug", "Pets in Raids")
E("Begleiter je Reihe", "Pets per Row")
E("Abstand der Begleiter", "Pet Spacing")
E("Akzentrand", "Accent Border")
E("Akzentrahmen", "Accent Frame")
E("Linie", "Line")
E("Dicke des Akzentrands", "Accent Border Thickness")
E("Farbe des Akzentrands", "Accent Border Color")
E("Zierrahmen", "Ornamental Frame")
E("Keiner", "None")
E("Gold", "Gold")
E("Bronze", "Bronze")
E("Eisen", "Iron")
E("Silber", "Silver")
E("Stein", "Stone")
E("Rohr", "Tube")
E("Rillen", "Grooves")
E("Segmente", "Segments")
E("Schuppen", "Scales")
E("Diamant", "Diamond")
E("Sand", "Sand")
E("Korn", "Grain")

# Schriftwahl
E("Schrift wählen", "Choose Font")
E("Zurück", "Back")
E("Weiter", "Next")
E("Eigene Datei", "Custom File")
E("Nehmen", "Use")
E("Jetzt eingestellt", "Current")
E("(nicht zu setzen)", "(cannot be set)")
E("|cffff4040keine Schriften gefunden|r", "|cffff4040no fonts found|r")
E("Hell, klein", "Light, Small")
E("Hell", "Light")
E("Hell, groß", "Light, Large")
E("Normal, klein", "Normal, Small")
E("Normal", "Normal")
E("Normal, groß", "Normal, Large")
E("Normal, sehr groß", "Normal, Very Large")
E("Grau, klein", "Gray, Small")
E("Grau", "Gray")
E("Grün", "Green")
E("Zahlen, klein", "Numbers, Small")
E("Zahlen", "Numbers")
E("Zahlen, groß", "Numbers, Large")
E("Zahlen, sehr groß", "Numbers, Very Large")
E("Zahlen, gelb", "Numbers, Yellow")
E("System, klein", "System, Small")
E("System mit Schatten", "System with Shadow")
E("System mit Umriss", "System with Outline")
E("Quest (verziert)", "Quest (Ornate)")
E("Questtitel (verziert)", "Quest Title (Ornate)")
E("Gebietsname (groß)", "Zone Name (Large)")
E("Untergebiet", "Subzone")
E("Friz Quadrata (Standard)", "Friz Quadrata (Default)")
E("Arial Narrow (schmal)", "Arial Narrow (Narrow)")
E("Morpheus (verziert)", "Morpheus (Ornate)")

# Blizzards Einstellungsliste
E("Öffnen", "Open")
E("Fenster öffnen", "Open Window")

# ---------------------------------------------------------------- Zustandswoerter auf den Unitframes
E("Offline", "Offline")
E("Geist", "Ghost")
E("Belebung", "Resurrecting")
E("Beschwörung", "Summon")
E("Angenommen", "Accepted")
E("Abgelehnt", "Declined")
E("Andere Gruppe", "Other Group")
E("Trinkt", "Drinking")
E("Kampf", "Combat")
E("Anfuehrer", "Leader")
E("Marker", "Marker")
E("Erholt", "Resting")
E("bereit", "ready")
E("Elite", "Elite")
E("Selten", "Rare")
E("Schwach", "Weak")
E("80 Elite", "80 Elite")

if fehler:
    for a, n in fehler:
        print("ANFANG nicht eindeutig (%d):" % n, a)
    sys.exit(1)

def q(s):
    return '"' + s.replace('\\', '\\\\').replace('"', '\\"').replace('\n', '\\n') + '"'

out = []
out.append('''--[[
Englisch: die Uebersetzung der Oberflaeche.

ERZEUGT -- die Quelle ist Werkzeug-sprache.py. Jeder Schluessel ist der
deutsche Text, WIE ER IM CODE STEHT (Kern/Sprache.lua erklaert, warum).
Aendert sich dort ein Wort, trifft der Schluessel nicht mehr, und der
Text erscheint deutsch -- Pruefung/sprache_dry.lua meldet es.

MUSTER (unten) sind fuer Texte, die der Code zusammensetzt: eine Zahl,
ein Name, eine Farbe um einen Satz. Sie werden nur gefragt, wenn der
ganze Text in der Tabelle fehlt.
]]
local _, S = ...
local L = S.kern.sprache

L.Lade("en", {
''')
for de in sorted(T):
    out.append('    [%s] = %s,\n' % (q(de), q(T[de])))
out.append('})\n')
out.append(r"""
-------------------------------------------------
-- MUSTER: zusammengesetzte Texte. {Lua-Muster, Ersatz}; der Ersatz ist
-- eine gsub-Zeichenkette (%1 ...) oder eine Funktion der Fundstuecke.
-- Die Reihenfolge zaehlt: das erste, das trifft, gilt.
-------------------------------------------------
local T = L.T
L.Muster("en", {
    {"^   |cffffd100%(geerbt von (.-)%)|r$", function(a)
        return "   |cffffd100(inherited from " .. T(a) .. ")|r" end},
    {"^(.-) |cff808080%(Vorgabe%)|r$", function(a)
        return T(a) .. " |cff808080(default)|r" end},
    {"^(.-)  (%d+ x %d+)$", function(a, b) return T(a) .. "  " .. b end},
    {"^(%d+) Mitglieder$", "%1 members"},
    {"^Empfohlen: (.+)$", "Recommended: %1"},
    {"^Belegung %-%- (%d+) Zeilen(.*)$", "Bindings -- %1 rows%2"},
    {"^Was (.-) übernimmt$", function(a) return "What " .. T(a) .. " inherits" end},
    {"^Zeigt: (.*)$", "Shows: %1"},
    {"^Gemessen wird mit %((.-)%)$", "Measured with (%1)"},
    {"^Preset geladen als Profil \"(.-)\" %-%- wirkt nach /reload%. Das bisherige Profil bleibt erhalten%.$",
        "Preset loaded as profile \"%1\" -- takes effect after /reload. Your previous profile is kept."},
    {"^Preset angelegt als \"(.-)\", aber nicht gewählt: (.*)$", function(a, b)
        return "Preset created as \"" .. a .. "\", but not selected: " .. T(b) end},
    {"^Kein Preset: (.*)$", function(a) return "No preset: " .. T(a) end},
    {"^Geht nicht: (.*)$", function(a) return "Not possible: " .. T(a) end},
    {"^Angelegt: (.-) %(Auswählen und Menü wie beim Standard%)$",
        "Created: %1 (select and menu as in Standard)"},
    {"^Angelegt: (.*)$", "Created: %1"},
    {"^Kopiert nach: (.*)$", "Copied to: %1"},
    {"^Gelöscht: (.*)$", "Deleted: %1"},
    {"^Kein Export: (.*)$", function(a) return "No export: " .. T(a) end},
    {"^Kein Import: (.*)$", function(a) return "No import: " .. T(a) end},
    {"^Eingefügt als Profil \"(.-)\" %-%- oben wählen, dann /reload%.$",
        "Imported as profile \"%1\" -- choose it above, then /reload."},
    {"^Profil \"(.-)\": (.*)$", function(a, b)
        return "Profile \"" .. a .. "\": " .. T(b) end},
    {"^Klickprofil \"(.-)\": (.*)$", function(a, b)
        return "Click profile \"" .. a .. "\": " .. T(b) end},
    {"^länger als (%d+) Zeichen$", "longer than %1 characters"},
    {"^Das eigene Preset %(Stand (.-)%)%. Wird als neues Profil angelegt%.$",
        "Your own preset (as of %1). It is created as a new profile."},
    {"^Das eigene Preset%. Wird als neues Profil angelegt%.$",
        "Your own preset. It is created as a new profile."},
    {"^Das mitgelieferte Anfangsprofil %(Stand (.-)%)%. Wird als neues Profil angelegt%.$",
        "The shipped starter profile (as of %1). It is created as a new profile."},
    {"^Das mitgelieferte Anfangsprofil%. Wird als neues Profil angelegt%.$",
        "The shipped starter profile. It is created as a new profile."},
    {"^Aussehen, Maße, Indikatoren und Klickbelegung stehen unter dem Unitframe \"(.-)\"%. Ohne Ziel kein Unitframe; im Kampf entsteht keines%.$",
        function(a)
            return "Appearance, size, indicators and click bindings are under the unit frame \""
                .. T(a) .. "\". No target, no unit frame; none is created in combat." end},
    {"^Das Fenster lässt sich wie die Gruppe verschieben%. Aussehen, Maße, Indikatoren und Klickbelegung stehen unter dem Unitframe \"(.-)\"; die Klickbelegung erbt zunächst von der Gruppe%. Wer im Kampf einen Begleiter ruft, rückt danach auf%.$",
        function(a)
            return "The window can be moved like the group. Appearance, size, indicators and click bindings are under the unit frame \""
                .. T(a) .. "\"; click bindings initially inherit from the group. A pet summoned in combat moves up afterwards." end},
    {"^Außerhalb steht ein Unitframe auf ([%d%.,]+) statt 1,00%.$",
        "Out of range a unit frame is at %1 instead of 1.00."},
    {"^|cffff4040Im Kampf%.|r Geschützte Unitframes lassen sich jetzt nicht verschieben %-%- was hier angestossen wird, holt (.-) nach dem Kampf nach%.$",
        "|cffff4040In combat.|r Protected unit frames cannot be moved now -- whatever is started here, %1 catches up after combat."},
    {"^|cffffd100%.%.%. (%d+) weitere Zeilen %-%- ganz in |r|cff66ccff(.-)|r$",
        "|cffffd100... %1 more lines -- all of them in |r|cff66ccff%2|r"},
    -- ZULETZT, weil es am meisten trifft: eine Farbe um einen Text.
    {"^(|c%x%x%x%x%x%x%x%x)([^|]+)(|r)$", function(a, b, c)
        return a .. T(b) .. c end},
})
""")
open('Sprache/Englisch.lua', 'w', encoding='utf8', newline='\n').write(''.join(out))
print("Eintraege:", len(T))
