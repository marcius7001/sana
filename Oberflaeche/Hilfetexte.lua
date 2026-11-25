--[[
Hilfetexte: was ein Bedienelement tut, in ein bis drei Saetzen.

Verlangt (0.117.0): "ich faende kleine Info-Symbole an Funktionen gut,
dann waere das immer zur Hand" -- statt eines Handbuchs, das man erst
suchen muss.

WIE ES ZUSAMMENHAENGT. Jeder Baustein in Oberflaeche/Fenster.lua
(F.Haken, F.Liste, F.Regler, F.Feld, F.Farbe, F.Textur) fragt F.Info
nach einem Text zu seiner BESCHRIFTUNG. Steht hier einer, bekommt das
Element ein kleines "i" hinter der Beschriftung und beim Ueberfahren
ein Hinweisfenster. Eine Seite braucht dafuer nichts zu tun, ausser zu
sagen, welche sie ist (F.hilfeSeite) -- neue Funktionen bekommen ihre
Erklaerung, indem hier eine Zeile dazukommt.

JE SEITE EINE TABELLE, Schluessel ist die deutsche Beschriftung, WIE SIE
IM CODE STEHT. Je Seite und nicht eine fuer alle: "Abstand" heisst im
Designer der Raum zwischen zwei Symbolen und auf der Seite "Gruppe" der
zwischen zwei Unitframes.

DIE TEXTE SIND DEUTSCH und laufen beim Zeigen durch Kern/Sprache wie
jede Beschriftung; die englische Fassung steht in Werkzeug-sprache.py.
Pruefung/hilfe_dry.lua haelt nach, dass jede Beschriftung des Designers
einen Text hat, jeder Text eine Uebersetzung und kein Text verwaist.

Kein Addonname in den Texten ausser dort, wo der Satz ihn braucht --
und dann steht er als Wort, nicht als Kennung.
]]
local _, S = ...

S.oberflaeche = S.oberflaeche or {}
local H = {}
S.oberflaeche.hilfe = H

H["designer"] = {
    -- Die linke Spalte: Werkzeuge der Vorschau.
    ["Template"] =
        "Welche Vorlage der Designer gerade zeigt und ändert: die eines Unitframes oder, bei der Gruppe, die eines Größenprofils.",
    ["Lupe"] =
        "Vergrößert die Vorschau. Ändert nur die Ansicht, nicht das Unitframe.",
    ["Raster (0 = aus)"] =
        "Legt ein Hilfsraster über die Vorschau; die Zahl ist die Maschenweite in Bildpunkten. 0 blendet es aus.",
    ["Raster dunkel"] =
        "Zeichnet das Raster schwarz statt weiß -- für helle Klassenfarben, auf denen die weißen Linien verschwinden.",
    ["Einrasten"] =
        "Beim Ziehen in der Vorschau springt die obere linke Ecke des Indikators auf den nächsten Rasterpunkt. Ohne Raster rastet nichts ein.",
    ["Fangweite"] =
        "Gilt für den Knopf „Bündig ausrichten“: Kanten von Leisten und Flächen, die höchstens so viele Bildpunkte auseinander liegen, zieht er auf eine Linie.",
    ["Indikator an"] =
        "Schaltet diesen Indikator ein oder aus. Ausgeschaltet bleibt er mit allen Einstellungen in der Vorlage, wird aber nicht gezeigt.",
    ["Art"] =
        "Die Bauart des Indikators: Text, Symbol, Fläche, Rahmen, eine Leiste oder Auren. Sie bestimmt, welche Einstellungen darunter erscheinen.",
    ["Inhalt"] =
        "Was der Indikator zeigt, zum Beispiel Name, Gesundheit, Bedrohung oder Buffs. Die Auswahl hängt von der Art ab.",
    ["Text"] =
        "Der feste Text, den der Indikator zeigt.",
    ["Schrift"] =
        "Die Schriftart des Textes. „Wählen“ öffnet eine Liste mit Vorschau; ohne Auswahl gilt die Schrift des Spiels.",
    ["Ausrichtung"] =
        "Ob der Text links, mittig oder rechts an seinem Punkt steht.",
    ["Größe"] =
        "Die Größe in Bildpunkten. Bei Schrift ist es die Schriftgröße, bei Symbolen die Kantenlänge.",
    ["Texturpfad"] =
        "Die Grafik der Leiste oder des Symbols: aus der Liste wählen oder einen eigenen Pfad eintragen. Bleibt die Vorschau daneben leer, stimmt der Pfad nicht.",
    ["Punkt"] =
        "Die Stelle des Unitframes, an der der Indikator hängt, zum Beispiel oben links oder Mitte. Versatz waagerecht und senkrecht verschieben ihn von dort aus.",
    ["Ebene"] =
        "Was über was liegt. Ein Indikator auf einer höheren Ebene verdeckt die darunter.",
    ["Versatz waagerecht"] =
        "Verschiebt den Indikator waagerecht, in Bildpunkten: positiv nach rechts, negativ nach links.",
    ["Versatz senkrecht"] =
        "Verschiebt den Indikator senkrecht, in Bildpunkten: positiv nach oben, negativ nach unten.",
    ["Breite"] =
        "Die Breite in Bildpunkten. Bei Text begrenzt sie die Zeile; 0 heißt keine Grenze.",
    ["Höhe"] =
        "Die Höhe in Bildpunkten.",
    ["Senkrecht stapeln"] =
        "Mehrere Symbole stehen untereinander statt nebeneinander.",
    ["Senkrecht füllen"] =
        "Die Leiste füllt sich von unten nach oben statt von links nach rechts.",
    ["Farbe"] =
        "Die Farbe des Indikators. Ist Klassenfarbe oder Reaktionsfarbe angehakt, gehen die vor.",
    ["Klassenfarbe"] =
        "Färbt in der Klassenfarbe der Einheit statt in der eigenen Farbe.",
    ["Reaktionsfarbe (NPC)"] =
        "Für Einheiten ohne Klasse, etwa das Ziel eines Gruppenmitglieds: grün, gelb oder rot je nach Gesinnung.",
    ["Zierrahmen"] =
        "Ein gezeichneter Schmuckrahmen um das ganze Unitframe. „Keiner“ schaltet ihn ab.",
    ["Eigene Balkenfarbe"] =
        "Die Leiste bekommt die Farbe daneben. Ohne Haken färbt der Ressourcentyp: Mana blau, Wut rot, Energie gelb.",
    ["Balkenfarbe"] =
        "Die Farbe der Ressourcenleiste, wenn „Eigene Balkenfarbe“ angehakt ist.",
    ["Akzentrand"] =
        "Zieht eine feine Linie um diese Leiste oder Fläche und hebt sie so vom Rest des Unitframes ab.",
    ["Art des Akzentrands"] =
        "Statt der einfachen Linie ein fein gezeichneter Rahmen. Braucht den Haken „Akzentrand“.",
    ["Dicke des Akzentrands"] =
        "Die Stärke der einfachen Linie in Bildpunkten. Ein Band bringt seine eigene mit.",
    ["Farbe des Akzentrands"] =
        "Die Farbe der einfachen Linie. Ein Band bringt seine eigene mit.",
    ["Einkürzen"] =
        "Schneidet zu langen Text am Rand des Unitframes ab und setzt drei Punkte. Eine eingetragene Breite geht vor.",
    ["Animation"] =
        "Wie sich der Indikator bewegt (Bedrohung, Gesundheitswarnung): blinken, pulsieren oder als Lauflicht. „Aus“ lässt ihn stillstehen.",
    ["Grün ab (% Mana)"] =
        "Ab diesem Manaanteil ist die Ampel grün.",
    ["Gelb ab (% Mana)"] =
        "Ab diesem Manaanteil ist die Ampel gelb, darunter rot. Liegt immer unter der Grenze für Grün.",
    ["Warnt unter (%)"] =
        "Der Indikator erscheint, solange die Gesundheit unter diesem Anteil liegt. Tote und Abwesende warnen nicht.",
    ["Rahmendicke"] =
        "Wie stark die Linie des Rahmens ist, in Bildpunkten. Ein Zierrahmen bringt seine eigene Stärke mit.",
    ["Tempo (%)"] =
        "Die Geschwindigkeit der Animation. 100 ist das normale Tempo.",
    ["Im Gleichtakt"] =
        "Alle Unitframes bewegen sich gemeinsam, das wirkt ruhiger. Ohne Haken beginnt jedes in dem Moment, in dem es Bedrohung bekommt.",
    ["Färbt ab Stufe"] =
        "Ab welcher Bedrohung der Indikator erscheint: 1 hohe Bedrohung, 2 tankend, 3 sicher tankend.",
    ["Statusfarbe"] =
        "Färbt nach Bedrohungsstufe gelb, orange oder rot statt in der eigenen Farbe.",
    ["Dauer zeigen"] =
        "Hängt an „Tot“, „Geist“, „Offline“ und „AFK“ die Zeit an, die der Zustand schon gilt. Gezählt wird ab dem Moment, in dem Sana ihn zuerst sieht -- nach einem /reload also von vorn.",
    ["Zzz animiert"] =
        "Das Erholt-Symbol bewegt sich. Ohne Haken steht es still.",
    ["Form"] =
        "Der Umriss des Portraits: eckig, abgerundet oder rund.",
    ["Rundung"] =
        "Der Eckradius bei der Form „Abgerundet“.",
    ["Zoom"] =
        "Schneidet das Bild rundum an und holt es so näher heran, in Prozent je Seite. Gilt für das Bild der Einheit, nicht für das Klassensymbol.",
    ["Grau wenn tot"] =
        "Das Portrait verliert seine Farbe, solange die Einheit tot ist.",
    ["Grau wenn offline"] =
        "Das Portrait verliert seine Farbe, solange der Spieler nicht verbunden ist.",
    ["Eckradius"] =
        "Wie stark die Ecken der Fläche abgerundet sind. 0 ergibt scharfe Ecken.",
    ["Rand"] =
        "Zieht eine Linie um die Fläche. Dicke und Farbe stehen darunter.",
    ["Dicke des Randes"] =
        "Die Stärke des Randes in Bildpunkten.",
    ["Art des Randes"] =
        "Wie der Rand der Fläche aussieht: eine einfache Linie in eigener Dicke und Farbe oder ein fein gezeichnetes Band. Braucht den Haken „Rand“.",
    ["Farbe des Randes"] =
        "Die Farbe der Linie um die Fläche.",
    ["Schatten"] =
        "Legt einen weichen Schatten hinter die Fläche.",
    ["Stärke des Schattens"] =
        "Wie dunkel der Schatten ist.",
    ["Eigene Farbe"] =
        "Die Farbe der Gesundheitsleiste, wenn weder Klassenfarbe noch Reaktionsfarbe noch Farbverlauf gilt.",
    ["Verlust"] =
        "Die Farbe des fehlenden Teils der Gesundheit.",
    ["Farbverlauf"] =
        "Die Leiste wechselt mit sinkender Gesundheit von Grün über Gelb nach Rot.",
    ["Bereich von UnitHealthPercent"] =
        "Eine technische Einstellung für den Farbverlauf. Bleibt die Leiste trotz Verlauf immer grün, hier auf 0 bis 100 stellen. /sana leben misst, was der Client liefert.",
    ["Glanzkante"] =
        "Eine helle Kante am Ende der Füllung; sie macht kleine Änderungen der Gesundheit besser sichtbar.",
    ["Stärke der Glanzkante"] =
        "Wie hell die Glanzkante leuchtet.",
    ["Abstand der Punkte"] =
        "Der Zwischenraum zwischen zwei Punkten, in Bildpunkten.",
    ["Runde Punkte"] =
        "Zeigt Kreise statt Rechtecke. Der Durchmesser ist die kleinere der beiden Kanten.",
    ["Eigene Punktfarbe"] =
        "Die Punkte bekommen die Farbe daneben. Ohne Haken färbt der Ressourcentyp.",
    ["Punktfarbe"] =
        "Die Farbe der Punkte, wenn „Eigene Punktfarbe“ angehakt ist.",
    ["Breite eines Punktes"] =
        "Die feste Breite eines Punktes. Bei 0 teilen sich die Punkte die Breite des Indikators.",
    ["Höhe eines Punktes"] =
        "Die feste Höhe eines Punktes. Bei 0 nehmen die Punkte die Höhe des Indikators.",
    ["Auf welcher Leiste"] =
        "An welcher Gesundheitsleiste die Vorschau hängt; Lage und Größe folgen ihr. Leer heißt: die erste, die es gibt.",
    ["Eigene Heilung"] =
        "Die Farbe für Heilung, die du selbst gerade wirkst.",
    ["Fremde Heilung"] =
        "Die Farbe für Heilung, die andere gerade wirken.",
    ["Schild"] =
        "Die Farbe für Schilde, die Schaden abfangen.",
    ["Heilabsorption"] =
        "Die Farbe für Effekte, die eintreffende Heilung schlucken.",
    ["Eigene getrennt färben"] =
        "Zeigt deine Heilung und die der anderen in zwei Farben. Ohne Haken haben beide die Farbe „Eigene Heilung“.",
    ["Schild zeigen"] =
        "Zeigt Schilde als eigenes Stück hinter der Gesundheit.",
    ["Heilabsorption zeigen"] =
        "Zeigt, wie viel der nächsten Heilung geschluckt wird.",
    ["Klassenfarbe (nur Heilung)"] =
        "Färbt die eintreffende Heilung in der Klassenfarbe der Einheit. Schild und Heilabsorption behalten ihre Farben.",
    ["Deckkraft (alle vier)"] =
        "Wie deckend Heilung, Schild und Heilabsorption gezeichnet werden.",
    ["Wirken"] =
        "Die Farbe der Leiste bei einem gewöhnlichen Zauber.",
    ["Kanalisieren"] =
        "Die Farbe der Leiste bei einem kanalisierten Zauber.",
    ["Nicht unterbrechbar"] =
        "Die Farbe der Leiste, wenn der Zauber nicht unterbrochen werden kann.",
    ["Schriftfarbe"] =
        "Die Farbe von Zaubername und Zeit auf der Leiste.",
    ["Laufzeit zeigen"] =
        "Zeigt die verbleibende Wirkzeit als Zahl.",
    ["Unterbrechbarkeit zeigen"] =
        "Wechselt auf die Farbe „Nicht unterbrechbar“, wenn der Zauber nicht unterbrochen werden kann.",
    ["Symbolgröße"] =
        "Die Kantenlänge eines Aurensymbols in Bildpunkten.",
    ["Abstand"] =
        "Der Zwischenraum zwischen zwei Symbolen, in Bildpunkten.",
    ["Darstellung"] =
        "Wie ein Buff erscheint: als Zaubersymbol, Farbfläche, Farbverlauf oder Form. Gilt für das, was in Schritt 1 gewählt ist.",
    ["Farbe der Darstellung"] =
        "Die Farbe von Fläche, Verlauf, Form und Laufzeit-Balken. Gilt für das, was in Schritt 1 gewählt ist.",
    ["1  Zauber wählen"] =
        "Wessen Aussehen Schritt 2 zeigt und ändert. Ein Buff unter „Neu einrichten“ wird aufgenommen und steht dann vorn in der Reihe; höchstens acht je Indikator. Die Liste zeigt Buffs, die Sana schon gesehen hat.",
    ["Übrige Buffs zeigen"] =
        "Buffs ohne eigenen Eintrag erscheinen hinter den eigenen Zaubern. Ohne Haken zeigt der Indikator nur die eigenen Zauber.",
    ["Buff suchen"] =
        "Kürzt die Buff-Listen auf Namen, die dieses Wort enthalten. Mit Enter bestätigen; leeren zeigt wieder alle.",
    ["Nur Zauber meiner Klasse"] =
        "Die Buff-Listen zeigen nur Buffs, deren Name im Zauberbuch dieses Charakters steht. Für einen fremden Buff den Haken kurz lösen.",
    ["Nur eigene"] =
        "Zeigt nur Buffs, die du selbst gewirkt hast.",
    ["Füllrichtung"] =
        "Wohin weitere Symbole und neue Reihen oder Spalten wachsen. Das erste Symbol bleibt an seinem Platz. „Nach links“ füllt von rechts nach links.",
    ["Umbruch nach (0 = Rand)"] =
        "Nach so vielen Symbolen beginnt eine neue Reihe, bei „Senkrecht stapeln“ eine neue Spalte. 0 bricht erst am Rand des Unitframes um.",
    ["Schriftfarbe je Klasse"] =
        "Eine eigene Schriftfarbe für einzelne Klassen, etwa dunkle Schrift für Priester auf dem hellen Balken. Sie hat Vorrang vor Farbe und Klassenfarbe und gilt nur für Spieler. Erst die Klasse wählen, dann rechts die Farbe.",
    ["Farbe dieser Klasse"] =
        "Die eigene Schriftfarbe der links gewählten Klasse. Ohne eigene Farbe zeigt das Feld die Farbe des Indikators.",
    ["Höchstzahl (0 = alle)"] =
        "Wie viele Symbole der Indikator höchstens zeigt. 0 setzt keine Grenze.",
    ["Nur Dauerbuffs (ab 5 Minuten)"] =
        "Zeigt nur lang laufende Buffs wie Mal der Wildnis oder Seelenstärke. Sana lernt sie außerhalb des Kampfes von selbst.",
    ["Nur diese Kennungen"] =
        "Zauberkennungen, durch Komma getrennt. Ist das Feld gefüllt, zeigt der Indikator nur diese Zauber.",
    ["Buff ausblenden"] =
        "Dieser Buff erscheint in diesem Indikator nicht mehr. Die Liste zeigt Buffs, die Sana schon gesehen hat.",
    ["Ausgeblendeten Buff wieder zeigen"] =
        "Nimmt einen Buff aus der Ausblendliste heraus.",
    ["Buff auch von anderen zeigen"] =
        "Die Erweiterung von „Nur eigene“: zeigt Buffs, die dein Charakter selbst wirken kann, auch wenn sie nicht von ihm stammen -- etwa von einem Klassenkollegen. Wirkt nur bei Charakteren, die den Buff im Zauberbuch haben; sonst ruht der Eintrag.",
    ["Buff wieder nur von mir zeigen"] =
        "Hebt die Ausnahme auf; der Buff erscheint wieder nur, wenn du ihn gewirkt hast.",
    ["Diese Kennungen aus"] =
        "Zauberkennungen, durch Komma getrennt, die dieser Indikator nie zeigt.",
    ["Magie"] =
        "Zeigt entfernbare Magie-Effekte.",
    ["Fluch"] =
        "Zeigt entfernbare Flüche.",
    ["Krankheit"] =
        "Zeigt entfernbare Krankheiten.",
    ["Gift"] =
        "Zeigt entfernbare Gifte.",
    ["Blutung"] =
        "Zeigt Blutungen.",
    ["Raserei"] =
        "Zeigt Raserei-Effekte.",
    ["Symbol blinkt"] =
        "Lässt das Symbol blinken, solange ein entfernbarer Debuff anliegt. Im Designer nicht zu sehen: die Animation spielt das Spiel selbst, sobald ein Debuff da ist.",
    ["Blinkdauer"] =
        "Wie lange ein Blinken dauert, hin und zurück, in Zehntelsekunden: 9 sind 0,9 Sekunden. Kleiner blinkt schneller.",
    ["Blinktiefe"] =
        "Wie weit das Symbol beim Blinken verblasst, in Prozent: bei 85 bleibt es zu 15 % sichtbar, bei 100 verschwindet es jedes Mal ganz.",
    ["Unitframe einfärben"] =
        "Färbt das ganze Unitframe in der Farbe der Art, solange ein entfernbarer Debuff anliegt.",
    ["Stärke"] =
        "Wie deckend die Einfärbung ist.",
    ["Einfärbung"] =
        "Ob die Farbe als gleichmäßige Fläche oder als auslaufender Verlauf über dem Unitframe liegt.",
    ["Reichweite"] =
        "Wie weit der Verlauf von unten nach oben reicht. Gilt nur bei der Einfärbung „Verlauf“.",
    ["Laufzeit"] =
        "Zeigt die verbleibende Zeit als Zahl auf dem Symbol.",
    ["Stapelzahl"] =
        "Zeigt die Zahl der Stapel auf dem Symbol.",
    ["Cooldownwischer"] =
        "Ein dunkler Zeiger, der im Uhrzeigersinn über das Symbol läuft und die verbleibende Zeit zeigt.",
    ["Laufzeit-Balken"] =
        "Ein schmaler Balken am unteren Rand des Buffs, der mit der Restzeit schrumpft. Er trägt die Farbe der Darstellung.",
}

H["optionen"] = {
    ["Sprache"] =
        "Die Sprache dieses Fensters und der Meldungen, für alle Charaktere. Ein Wechsel gilt sofort.",
    ["Nach einem Update zeigen, was neu ist"] =
        "Zeigt nach einem Update einmal ein Fenster mit den wichtigsten Änderungen. Der Knopf daneben zeigt es jederzeit.",
    ["Auf neuere Version hinweisen"] =
        "Meldet beim Anmelden im Chat, wenn ein anderer Spieler in Gilde oder Gruppe eine neuere Version hat. Wer allein spielt, erfährt auf diesem Weg nichts.",
    ["Info-Symbole zeigen"] =
        "Blendet die kleinen i hinter den Beschriftungen ein oder aus. Gilt für alle Charaktere.",
    ["Farbthema"] =
        "Die Farben dieses Fensters. Im Standard ist der Akzent die Klassenfarbe; die anderen Themen bringen ihren eigenen mit. Gilt sofort und für alle Charaktere.",
    ["Farbenblind-Palette"] =
        "Färbt die Debuff-Arten in sechs Farben, die auch bei Farbfehlsichtigkeit auseinanderzuhalten sind. Gilt für Symbolränder, Dispelbilder und Legende, für alle Charaktere.",
}

H["allgemein.eigen"] = {
    ["Schlachtzugsgruppen (leer = alle)"] =
        "Zeigt im Schlachtzug nur Mitglieder dieser Gruppen, zum Beispiel 1,2 für die ersten beiden. Leer zeigt alle. In einer 5er-Gruppe gilt das Feld nicht.",
    ["Nach Rollen sortieren"] =
        "Ordnet die Mitglieder des Fensters nach Rolle. Die Reihenfolge der Rollen ist die der Gruppe (Lasche „Gruppe“). Umgeordnet wird nur außerhalb des Kampfes.",
    ["Name für ein neues Fenster"] =
        "So heißt das Fenster in den Listen und an seinem Griff im Bearbeitungsmodus. Höchstens 24 Zeichen.",
    ["Anfangen mit"] =
        "Kopie der Gruppe: das Fenster sieht zunächst aus wie die Gruppe. Nur der Name: ein leeres Template, in das du im Designer legst, was du brauchst.",
    ["Fenster"] =
        "Welches Fenster die Einstellungen darunter stellen.",
    ["Name des Fensters"] =
        "Benennt das gewählte Fenster um. Seine Einstellungen und sein Template bleiben.",
    ["Fenster zeigen"] =
        "Schaltet das Fenster ein oder aus, ohne es zu löschen.",
    ["Wer darin steht"] =
        "Alle Mitglieder oder nur eine Rolle. Heiler und Schadensklassen brauchen eine gewählte Rolle; Tanks gilt auch für Haupttanks im Schlachtzug.",
    ["Fenster im Schlachtzug"] =
        "Zeigt das Fenster im Schlachtzug.",
    ["Fenster in der 5er-Gruppe"] =
        "Zeigt das Fenster in der 5er-Gruppe.",
    ["Titel als Reiter"] =
        "Blendet den Namen des Fensters als kleinen Reiter über seiner linken oberen Ecke ein -- auch außerhalb des Bearbeitungsmodus. Am Reiter lässt sich das Fenster außerhalb des Kampfes ziehen.",
    ["Aus einem anderen Profil"] =
        "Eigene Fenster aus den anderen Profilen dieses Kontos, also von deinen anderen Charakteren. \"Fenster holen\" legt eine Kopie samt Template, Lage und Skalierung in dieses Profil; danach sind beide unabhängig.",
    ["Fenster auch allein"] =
        "Zeigt das Fenster auch ohne Gruppe -- dann steht nur dein eigener Charakter darin.",
    ["Mitglieder senkrecht anordnen"] =
        "Stapelt die Mitglieder senkrecht. Ohne Haken stehen sie nebeneinander.",
    ["Mitglieder je Reihe"] =
        "Nach so vielen Mitgliedern beginnt eine neue Reihe oder Spalte.",
    ["Abstand der Mitglieder"] =
        "Der Zwischenraum zwischen zwei Mitgliedern, in Bildpunkten.",
}

H["allgemein.gruppentanks"] = {
    ["Titel der Tanks als Reiter"] =
        "Blendet \"Tanks\" als kleinen Reiter über der linken oberen Ecke des Fensters ein.",
    ["Tanks allein"] =
        "Zeigt das Fenster auch ohne Gruppe -- mit deinem Charakter, wenn er die Rolle Tank hat.",
    ["Tanks in eigenem Fenster zeigen"] =
        "Führt alle Tanks der Gruppe zusätzlich in einem eigenen, verschiebbaren Fenster. In der Gruppe selbst bleiben sie stehen.",
    ["Tanks senkrecht anordnen"] =
        "Stapelt die Tanks senkrecht. Ohne Haken stehen sie nebeneinander.",
    ["Tanks im Schlachtzug"] =
        "Zeigt das Fenster im Schlachtzug.",
    ["Tank in der 5er-Gruppe"] =
        "Zeigt das Fenster auch in der 5er-Gruppe, in der es meist nur einen Tank gibt.",
    ["Tanks je Reihe"] =
        "Nach so vielen Tanks beginnt eine neue Reihe oder Spalte.",
    ["Abstand der Tanks"] =
        "Der Zwischenraum zwischen zwei Tanks, in Bildpunkten.",
}

H["allgemein.gruppe"] = {
    ["Gruppe mit Reiter"] =
        "Blendet „Gruppe“ als kleinen Reiter über der linken oberen Ecke des Gruppenfensters ein. Am Reiter lässt sich das Fenster außerhalb des Kampfes ziehen.",
    ["Gruppe allein zeigen"] =
        "Zeigt das Gruppenfenster auch ohne Gruppe -- mit deinem eigenen Charakter.",
    ["Gruppe in der 5er-Gruppe"] =
        "Zeigt das Gruppenfenster in der 5er-Gruppe.",
    ["Gruppe im Schlachtzug"] =
        "Zeigt das Gruppenfenster im Schlachtzug.",
    ["Unitframes je Block"] =
        "Nach so vielen Unitframes beginnt eine neue Reihe oder Spalte.",
    ["Senkrecht anordnen"] =
        "Stellt die Unitframes eines Blocks untereinander statt nebeneinander.",
    ["Abstand waagerecht"] =
        "Der Zwischenraum zwischen zwei Unitframes nebeneinander, in Bildpunkten.",
    ["Abstand senkrecht"] =
        "Der Zwischenraum zwischen zwei Unitframes untereinander, in Bildpunkten.",
    ["Nach Rollen sortieren"] =
        "Ordnet die Gruppe nach Rolle in der Reihenfolge darunter. Umgeordnet wird nur außerhalb des Kampfes.",
    ["Ziel jedes Mitglieds zeigen"] =
        "Hängt an jedes Unitframe der Gruppe ein kleines zweites, das zeigt, wen dieses Mitglied im Ziel hat.",
    ["Seite"] =
        "An welcher Seite des Unitframes das Ziel des Mitglieds hängt.",
    ["Versatz waagerecht"] =
        "Verschiebt das Ziel des Mitglieds waagerecht, in Bildpunkten.",
    ["Versatz senkrecht"] =
        "Verschiebt das Ziel des Mitglieds senkrecht, in Bildpunkten.",
}

H["allgemein.schlachtzug"] = {
    ["Titelleisten \"Gruppe 1\", \"Gruppe 2\" ... zeigen"] =
        "Setzt über jede Schlachtzugsgruppe einen Titel und ordnet die Mitglieder nach ihrer echten Gruppe. Leere Gruppen fallen weg.",
    ["Eigenes Profil bis 10"] =
        "Gibt Gruppen mit bis zu 10 Mitgliedern ein eigenes Aussehen und Raster. Es beginnt als Kopie und wird im Designer unter „Gruppe (bis 10)“ gestaltet.",
    ["Eigenes Profil bis 25"] =
        "Gibt Gruppen mit bis zu 25 Mitgliedern ein eigenes Aussehen und Raster. Es beginnt als Kopie und wird im Designer unter „Gruppe (bis 25)“ gestaltet.",
    ["Eigenes Profil bis 40"] =
        "Gibt Gruppen mit bis zu 40 Mitgliedern ein eigenes Aussehen und Raster. Es beginnt als Kopie und wird im Designer unter „Gruppe (bis 40)“ gestaltet.",
}

H["allgemein.gruppenbegleiter"] = {
    ["Titel der Begleiter als Reiter"] =
        "Blendet \"Begleiter\" als kleinen Reiter über der linken oberen Ecke des Fensters ein.",
    ["Begleiter allein"] =
        "Zeigt das Fenster auch ohne Gruppe -- mit deinem eigenen Begleiter.",
    ["Begleiter in eigenem Fenster zeigen"] =
        "Führt die Begleiter aller Gruppenmitglieder in einem eigenen, verschiebbaren Fenster.",
    ["Begleiter senkrecht anordnen"] =
        "Stapelt die Begleiter senkrecht. Ohne Haken stehen sie nebeneinander.",
    ["Begleiter in der 5er-Gruppe"] =
        "Zeigt das Fenster in der 5er-Gruppe.",
    ["Begleiter im Schlachtzug"] =
        "Zeigt das Fenster im Schlachtzug.",
    ["Begleiter je Reihe"] =
        "Nach so vielen Begleitern beginnt eine neue Reihe oder Spalte.",
    ["Abstand der Begleiter"] =
        "Der Zwischenraum zwischen zwei Begleitern, in Bildpunkten.",
}

H["allgemein.bufftracker"] = {
    ["Bufftracker anzeigen"] =
        "Zeigt außerhalb des Kampfes ein kleines Fenster mit allen, denen ein überwachter Dauerbuff fehlt.",
    ["Buff überwachen"] =
        "Nimmt einen Dauerbuff in die Überwachung auf. Die Liste zeigt Buffs, die Sana schon gesehen hat.",
    ["Buff nicht mehr überwachen"] =
        "Nimmt einen Buff wieder aus der Überwachung.",
    ["Buff"] =
        "Wählt einen überwachten Buff, um daneben einzugrenzen, für wen er gilt.",
    ["Rolle oder Klasse an/aus"] =
        "Grenzt den gewählten Buff auf Rollen oder Klassen ein, etwa Intelligenz nur für Manaklassen. „Nur ich selbst“ ist für Buffs, die nur auf dich selbst gehen. Ohne Auswahl gilt er für alle.",
    ["Größe von Schrift und Symbolen"] =
        "Wie groß das Fenster des Bufftrackers zeichnet.",
}

H["allgemein.aktionen"] = {
    ["Aktionsliste anzeigen"] =
        "Zeigt ein kleines Fenster, das jeden eigenen Zauber mit Uhrzeit, Ziel und Ausgang mitschreibt. Aus kostet es nichts.",
    ["Zeilen der Aktionsliste"] =
        "Wie viele Zauber das Fenster zugleich zeigt.",
    ["Größe der Aktionsliste"] =
        "Wie groß das Fenster der Aktionsliste zeichnet.",
}

H["allgemein.reichweite"] = {
    ["Unitframes außerhalb der Reichweite abblenden"] =
        "Macht Unitframes durchsichtiger, deren Einheit außerhalb der Reichweite deines Messzaubers steht.",
    ["Deckkraft außerhalb"] =
        "Wie deckend ein Unitframe außerhalb der Reichweite bleibt. 1,00 heißt: nicht abblenden.",
    ["Freundlich"] =
        "Der Zauber, mit dem die Reichweite zu Verbündeten gemessen wird. „Vorgabe“ nimmt den üblichen Zauber deiner Klasse.",
    ["Feindlich"] =
        "Der Zauber, mit dem die Reichweite zu Gegnern gemessen wird, etwa beim Ziel oder Fokus.",
    ["Begleiter"] =
        "Der Zauber, mit dem die Reichweite zu Begleitern gemessen wird.",
    ["Tot"] =
        "Der Zauber, mit dem die Reichweite zu Toten gemessen wird. Ein Heilzauber misst dort nicht, eine Wiederbelebung schon.",
}

H["anordnen"] = {
    ["Deckkraft"] =
        "Wie deckend alle Unitframes von Sana gezeichnet werden.",
    ["Gruppe zur Probe"] =
        "Zeigt eine Gruppe dieser Größe aus Platzhaltern, um Lage, Raster und Maße ohne echte Gruppe einzurichten.",
    ["Probegruppe beleben (Leben, Buffs, Fluch, Gift, Tod)"] =
        "Lässt in der Probegruppe Gesundheit, Buffs und Debuffs laufen, damit die Indikatoren etwas zu zeigen haben.",
    ["Knopf an der Minimap zeigen"] =
        "Zeigt den Knopf an der Minimap, der dieses Fenster öffnet.",
}

H["klick"] = {
    ["Unitframe"] =
        "Für welches Unitframe die Belegung darunter gilt. Erbt es seine Klickzauber von einem anderen Unitframe, ist die Belegung gesperrt und dort zu ändern.",
    ["Tote"] =
        "Der Zauber wirkt auf tote statt auf lebende Einheiten -- für Wiederbelebungen.",
    ["Rang an die Stufe des Ziels anpassen"] =
        "Gilt für Zeilen mit „Max. Rang“: ein Gruppenmitglied, dessen Stufe für den höchsten Rang zu niedrig ist, bekommt den höchsten Rang, den es annimmt. Gilt nicht für Ziel und Fokus.",
    ["Stopp"] =
        "Bricht vor diesem Zauber ab, was du gerade wirkst (/stopcasting) -- etwa das Schießen mit dem Zauberstab. Auch ein eigener laufender Zauber wird dabei abgebrochen.",
    ["Ziel"] =
        "Wählt die angeklickte Einheit zusätzlich als Ziel an (/target), bevor der Zauber gewirkt wird. Das Ziel wechselt auch dann, wenn der Zauber nicht gelingt.",
    ["Max. Rang"] =
        "Wirkt immer den höchsten Rang, den du kennst, auch nach dem Lernen eines neuen.",
    ["Mausrad: Rasten bis zum Auslösen (1 = sofort)"] =
        "Wie weit das Mausrad drehen muss, bevor eine Mausrad-Belegung auslöst. Mehr als 1 schützt vor versehentlichem Drehen.",
}

H["profile.einstellungen"] = {
    ["Profil für Löschen und Export"] =
        "Welches Profil „Löschen“ und „Exportieren“ meinen. Die Auswahl wechselt das aktive Profil nicht. Das aktive Profil und „Standard“ lassen sich nicht löschen.",
    ["Aktiv"] =
        "Der Einstellungssatz, den dieser Charakter benutzt. Ein Wechsel stellt alle Unitframes um.",
}

H["profile.klick"] = {
    ["Aktiv"] =
        "Die Klickbelegung, die dieser Charakter benutzt.",
}

H["profile.orte"] = {
    ["Profil nach Ort wechseln"] =
        "Lädt beim Betreten eines Ortes das Profil, das dort eingetragen ist. Im Kampf wird nach dem Kampf gewechselt.",
    ["Offene Welt"] =
        "Das Profil außerhalb jeder Instanz. Ohne Eintrag gilt dort wieder das Profil, das vor dem ersten Wechsel aktiv war.",
    ["Dungeon"] =
        "Das Profil in Dungeons für fünf Spieler.",
    ["Schlachtzug"] =
        "Das Profil in Schlachtzugsinstanzen.",
    ["Schlachtfeld"] =
        "Das Profil auf Schlachtfeldern.",
    ["Arena"] =
        "Das Profil in der Arena.",
    ["Szenario"] =
        "Das Profil in Szenarien.",
    ["Fenster ausblenden"] =
        "Versteckt die unten genannten Fenster anderer Addons an den gewählten Orten und zeigt sie beim Verlassen wieder. Experimentell.",
    ["Ausblenden"] =
        "An welchen Orten die Fenster versteckt werden.",
}

H["rahmen.skalierung"] = {
    ["Skalierung aller Unitframes"] =
        "Vergrößert oder verkleinert alle Unitframes von Sana gemeinsam.",
    ["Eigene Skalierung"] =
        "Die Größe nur dieses Unitframes. Sie wird mit der Skalierung aller Unitframes malgenommen; 1.00 heißt: wie alle anderen. Das Unitframe bleibt dabei liegen, wo es ist.",
    ["Eigenes Fenster"] =
        "Für welches eigene Fenster der Regler daneben gilt.",
    ["Skalierung des Fensters"] =
        "Die Größe nur des gewählten eigenen Fensters, malgenommen mit der Skalierung aller Unitframes.",
}

H["rahmen.boss"] = {
    ["Vorschau der Bosse"] =
        "Zeigt alle fünf Bossplätze mit dem eigenen Charakter und dem Reiter „Bosse“, zum Einrichten und Verschieben. Wird nicht gespeichert und endet mit Kampfbeginn.",
    ["Bosse zeigen"] =
        "Zeigt Sanas Unitframes für die Bosse eines Kampfes, bis zu fünf. Sie erscheinen, sobald das Spiel einen Boss führt.",
    ["Blizzards Bossrahmen aus"] =
        "Blendet die Bossrahmen des Spiels aus, damit sie nicht doppelt dastehen. Gilt nur, solange Sanas Bossrahmen gezeigt werden.",
    ["Bosse senkrecht anordnen"] =
        "Stapelt die Bosse untereinander. Ohne Haken stehen sie nebeneinander.",
    ["Abstand der Bosse"] =
        "Der Abstand zwischen zwei Bossen.",
}

H["rahmen.zeigen"] = {
    ["Unitframe zeigen"] =
        "Zeigt Sanas Unitframe für diese Einheit. Ohne Haken gibt es dort keines von Sana.",
    ["Blizzards Unitframe aus"] =
        "Blendet das Unitframe des Spiels für diese Einheit aus, damit es nicht doppelt dasteht.",
}

H["vererbung"] = {
    ["Unitframe"] =
        "Für welches Unitframe die Vererbung darunter gilt.",
    ["Template (Maße und Indikatoren)"] =
        "Von welchem Unitframe Maße und Indikatoren übernommen werden. „eigen“ heißt: dieses Unitframe hat seine eigene Vorlage.",
    ["Klickzauber"] =
        "Von welchem Unitframe die Klickbelegung übernommen wird. „eigen“ heißt: eigene Belegung.",
    ["Eckradius des Unitframes"] =
        "Von welchem Unitframe die Eckenrundung übernommen wird.",
}
