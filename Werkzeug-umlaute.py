# -*- coding: utf-8 -*-
"""Umlaute dort einsetzen, wo Menschen lesen -- und nur dort.

    python3 Werkzeug-umlaute.py <ordner>

Lua 5.1 verbietet Umlaute in BEZEICHNERN: `local Groesse` geht, dasselbe
mit oe nicht ("unexpected symbol"). Gemessen, nicht geraten. Also:

  - Kommentare und Prosa-Zeichenketten bekommen Umlaute.
  - Bezeichner bleiben ASCII -- der Zerleger unten trennt Code,
    Kommentar und Zeichenkette, es wird nie blind ersetzt.
  - Zeichenketten OHNE Leerzeichen sind Schluessel oder Feldnamen
    (BRAUCHT = {"Einhaengen", ...}) und bleiben unangetastet. Die
    wenigen, die doch Anzeigetexte sind, stehen in EINWORT_TEXTE.
  - Zeichenketten mit Pfad- oder Befehlszeichen bleiben ganz heil.
    Beim ersten Lauf wurde in einem Shell-Befehl aus dem ORDNERNAMEN
    "Pruefung" ein "Pruefung" mit Umlaut -- ein Trockenlauf brach still.
  - PFAD nimmt auch im Kommentar Pfade, Dateinamen und Schluessel in
    Anfuehrungszeichen heraus: `SanaDB["ressourcen"]["hoehe"] = 6` in
    einem Kommentar ist ein Befehl zum Abtippen, keine Prosa. Ein Pfad,
    der ueber einen Zeilenumbruch geht, ist nicht erkennbar -- solche
    Umbrueche gehoeren vor dem Lauf zusammengezogen.
  - GESCHUETZT sind Funktionsnamen. Sie bleiben, wo sie als Funktion
    dastehen: hinter Punkt oder Doppelpunkt (P.Groesse, I:Fuellen) oder
    vor einer Klammer. Ein BLOSSES Wort im Kommentar ist Prosa.

Gegenprobe, die zu jedem Lauf gehoert: die CODE-Bereiche jeder Datei
muessen davor und danach Byte fuer Byte gleich sein.
"""
import io, os, re, sys

WOERTERBUCH = [
    # laengere zuerst, damit "Groesse" nicht als "oe" in "Groe" zerfaellt
    ("Zuruecksetzen","Zurücksetzen"), ("zuruecksetzen","zurücksetzen"),
    ("Ueberschrift","Überschrift"), ("ueberschrift","überschrift"),
    ("Auffuellen","Auffüllen"), ("auffuellen","auffüllen"),
    ("Hinzufuegen","Hinzufügen"), ("hinzufuegen","hinzufügen"),
    ("Einhaengen","Einhängen"), ("einhaengen","einhängen"),
    ("RundeGroesse","RundeGroesse"),
    ("Ruecksprung","Rücksprung"), ("Rueckfall","Rückfall"), ("rueckfall","rückfall"),
    ("Rueckgabe","Rückgabe"), ("rueckgabe","rückgabe"),
    ("Rueckruf","Rückruf"), ("rueckruf","rückruf"),
    ("Rueckweg","Rückweg"), ("rueckweg","rückweg"),
    ("Rueckkopplung","Rückkopplung"), ("rueckkopplung","rückkopplung"),
    ("Rueckrichtung","Rückrichtung"),
    ("Schluessel","Schlüssel"), ("schluessel","schlüssel"),
    ("Schluesselstein","Schlüsselstein"),
    ("Groesse","Größe"), ("groesse","größe"), ("GROESSE","GRÖSSE"),
    ("Hoehe","Höhe"), ("hoehe","höhe"), ("HOEHE","HÖHE"),
    ("Flaeche","Fläche"), ("flaeche","fläche"),
    ("Faecher","Fächer"), ("faecher","fächer"),
    ("Behaelter","Behälter"), ("behaelter","behälter"),
    ("Huelle","Hülle"), ("huelle","hülle"),
    ("Hoerer","Hörer"), ("hoerer","hörer"),
    ("Fuellen","Füllen"), ("fuellen","füllen"),
    ("Fuellung","Füllung"), ("fuellung","füllung"),
    ("Faerben","Färben"), ("faerben","färben"), ("faerbt","färbt"),
    ("Loesen","Lösen"), ("loesen","lösen"), ("loescht","löscht"),
    ("Loeschen","Löschen"), ("geloescht","gelöscht"), ("loeschen","löschen"),
    ("Oeffnen","Öffnen"), ("oeffnen","öffnen"), ("oeffnet","öffnet"),
    ("Waehlen","Wählen"), ("waehlen","wählen"), ("waehlt","wählt"),
    ("gewaehlt","gewählt"), ("Gewaehlt","Gewählt"),
    ("Geaendert","Geändert"), ("geaendert","geändert"),
    ("Aenderung","Änderung"), ("aenderung","änderung"), ("aendert","ändert"),
    ("aendern","ändern"), ("Aendern","Ändern"),
    ("Pruefung","Prüfung"), ("pruefung","prüfung"), ("prueft","prüft"),
    ("pruefen","prüfen"), ("Pruefen","Prüfen"), ("geprueft","geprüft"),
    ("Praedikat","Prädikat"), ("praedikat","prädikat"),
    ("Praefix","Präfix"),
    ("Eintraege","Einträge"), ("eintraege","einträge"),
    ("Traegheit","Trägheit"), ("traege","träge"), ("traegt","trägt"),
    ("Gehoert","Gehört"), ("gehoert","gehört"), ("gehoeren","gehören"),
    ("Moeglich","Möglich"), ("moeglich","möglich"),
    ("Naechste","Nächste"), ("naechste","nächste"), ("naechsten","nächsten"),
    ("Zaehler","Zähler"), ("zaehler","zähler"), ("zaehlt","zählt"),
    ("zaehlen","zählen"), ("Zaehlen","Zählen"), ("gezaehlt","gezählt"),
    ("Zusaetzlich","Zusätzlich"), ("zusaetzlich","zusätzlich"),
    ("Aussen","Außen"), ("aussen","außen"),
    ("Schliessen","Schließen"), ("schliessen","schließen"),
    ("schliesst","schließt"), ("Schliesslich","Schließlich"),
    ("heisst","heißt"), ("Heisst","Heißt"), ("weiss","weiß"), ("Weiss","Weiß"),
    ("Weisstoene","Weisstoene"),
    ("muessen","müssen"), ("Muessen","Müssen"), ("muesste","müsste"),
    ("muesten","müssten"), ("muessten","müssten"),
    ("koennen","können"), ("Koennen","Können"), ("koennte","könnte"),
    ("koennten","könnten"),
    ("waere","wäre"), ("Waere","Wäre"), ("waeren","wären"),
    ("wuerde","würde"), ("Wuerde","Würde"), ("wuerden","würden"),
    ("haengt","hängt"), ("haengen","hängen"), ("Haengt","Hängt"),
    ("haenge","hänge"), ("angehaengt","angehängt"), ("abhaengig","abhängig"),
    ("Abhaengigkeit","Abhängigkeit"), ("abhaengt","abhängt"),
    ("laesst","lässt"), ("Laesst","Lässt"), ("laeuft","läuft"),
    ("Laeuft","Läuft"), ("laufen","laufen"),
    ("faellt","fällt"), ("Faellt","Fällt"), ("faelle","fälle"),
    ("Faelle","Fälle"), ("Faellen","Fällen"),
    ("ueber","über"), ("Ueber","Über"), ("darueber","darüber"),
    ("gegenueber","gegenüber"), ("Gegenueber","Gegenüber"),
    ("fuer","für"), ("Fuer","Für"), ("dafuer","dafür"), ("Dafuer","Dafür"),
    ("worauf","worauf"),
    ("zurueck","zurück"), ("Zurueck","Zurück"),
    ("fuenf","fünf"), ("Fuenf","Fünf"),
    ("geschuetzt","geschützt"), ("Geschuetzt","Geschützt"),
    ("geschuetzten","geschützten"), ("geschuetzter","geschützter"),
    ("geschuetztes","geschütztes"), ("geschuetzte","geschützte"),
    ("ungeschuetzt","ungeschützt"), ("ungeschuetzter","ungeschützter"),
    ("ungeschuetzten","ungeschützten"), ("ungeschuetztes","ungeschütztes"),
    ("ungeschuetzte","ungeschützte"),
    ("Ausloeser","Auslöser"), ("ausloest","auslöst"), ("ausloesen","auslösen"),
    ("Masse","Maße"), ("masse","maße"),
    ("Mass","Maß"), ("mass","maß"),
    ("Stueck","Stück"), ("stueck","stück"),
    ("Kaestchen","Kästchen"), ("kaestchen","kästchen"),
    ("Taeuschung","Täuschung"),
    ("Umriss","Umriss"),
    ("Erzeuger","Erzeuger"),
    ("spaeter","später"), ("Spaeter","Später"), ("spaetere","spätere"),
    ("spaeteres","späteres"), ("spaeteren","späteren"),
    ("Verstaendnis","Verständnis"),
    ("Vollstaendig","Vollständig"), ("vollstaendig","vollständig"),
    ("vollstaendige","vollständige"), ("vollstaendigen","vollständigen"),
    ("unabhaengig","unabhängig"), ("Unabhaengig","Unabhängig"),
    ("Anhaengeversuch","Anhängeversuch"),
    ("Grundsaetzlich","Grundsätzlich"), ("grundsaetzlich","grundsätzlich"),
    ("ungefaehr","ungefähr"),
    ("Ressourcenbalken","Ressourcenbalken"),
    ("Beschraenkung","Beschränkung"), ("beschraenkt","beschränkt"),
    ("Beschraenkungen","Beschränkungen"),
    ("Verzoegerung","Verzögerung"),
    ("moegliche","mögliche"), ("moeglicherweise","möglicherweise"),
    ("Unmoeglich","Unmöglich"),
    ("Fuellstand","Füllstand"),
    ("Kuerzen","Kürzen"), ("kuerzer","kürzer"), ("kuerzeste","kürzeste"),
    ("kuerzesten","kürzesten"),
    ("Luecke","Lücke"), ("luecke","lücke"), ("Luecken","Lücken"),
    ("lueckenlos","lückenlos"), ("Lueckenlos","Lückenlos"),
    ("lueckenlose","lückenlose"), ("lueckenlosen","lückenlosen"),
    ("Loch","Loch"),
    ("Haeufig","Häufig"), ("haeufig","häufig"), ("haeufigste","häufigste"),
    ("haeufigsten","häufigsten"),
    ("Schaetzung","Schätzung"), ("geschaetzt","geschätzt"),
    ("Saettigung","Sättigung"),
    ("Schwaechung","Schwächung"), ("schwaechung","schwächung"),
    ("Schwaechungszauber","Schwächungszauber"),
    ("Staerkung","Stärkung"), ("Staerkungen","Stärkungen"),
    ("Staerke","Stärke"), ("staerke","stärke"),
    ("Erschoepfung","Erschöpfung"),
    ("Groessenordnung","Größenordnung"),
    ("Aussehen","Aussehen"),
    ("Verhaeltnis","Verhältnis"),
    ("Anfuehrer","Anführer"), ("anfuehrer","anführer"),
    ("Zugehoerig","Zugehörig"), ("zugehoerig","zugehörig"),
    ("Erklaerung","Erklärung"), ("erklaert","erklärt"),
    ("waehrend","während"), ("Waehrend","Während"),
    ("Umstaende","Umstände"), ("Umstaenden","Umständen"),
    ("Verfuegung","Verfügung"), ("verfuegbar","verfügbar"),
    ("Entfernungsart","Entfernungsart"),
    ("ueblich","üblich"), ("Ueblich","Üblich"), ("ueblichen","üblichen"),
    ("Pruefstueck","Prüfstück"), ("Pruefwerkzeug","Prüfwerkzeug"),
    ("Pruefgeruest","Prüfgerüst"), ("Geruest","Gerüst"), ("geruest","gerüst"),
    ("Ankerpunkt","Ankerpunkt"),
    ("Luft","Luft"),
    ("Nachfuehrung","Nachführung"), ("nachfuehren","nachführen"),
    ("Mitfuehren","Mitführen"), ("mitfuehrt","mitführt"),
    ("Durchlaeufe","Durchläufe"), ("Durchlauf","Durchlauf"),
    ("Anmeldereihenfolge","Anmeldereihenfolge"),
    ("Vorgaenger","Vorgänger"),
    ("ergaenzt","ergänzt"), ("Ergaenzt","Ergänzt"), ("ergaenzen","ergänzen"),
    ("Ergaenzung","Ergänzung"),
    ("gaebe","gäbe"), ("Gaebe","Gäbe"),
    ("taeglich","täglich"),
    ("Ueberabtastung","Überabtastung"),
    ("Uebersicht","Übersicht"),
    ("Uebernehmen","Übernehmen"), ("uebernehmen","übernehmen"),
    ("uebernimmt","übernimmt"), ("uebernommen","übernommen"),
    ("Uebergabe","Übergabe"), ("uebergeben","übergeben"),
    ("Uebertragung","Übertragung"),
    ("Uebrige","Übrige"), ("uebrige","übrige"), ("uebrigen","übrigen"),
    ("Uebrigens","Übrigens"),
    ("Umschalten","Umschalten"),
    ("unguenstig","ungünstig"), ("unguenstigsten","ungünstigsten"),
    ("Guenstig","Günstig"), ("guenstig","günstig"),
    ("Gueltig","Gültig"), ("gueltig","gültig"), ("gueltige","gültige"),
    ("gueltigen","gültigen"), ("Ungueltig","Ungültig"), ("ungueltig","ungültig"),
    ("Stuetzpunkt","Stützpunkt"), ("Stuetzen","Stützen"), ("stuetzt","stützt"),
    ("Stuerzen","Stürzen"),
    ("Schuetzen","Schützen"), ("schuetzt","schützt"),
    ("Nuetzlich","Nützlich"), ("nuetzlich","nützlich"),
    ("nuetzlichere","nützlichere"), ("Nuetzlichere","Nützlichere"),
    ("Schnipsel","Schnipsel"),
    ("Werkstatt","Werkstatt"),
    ("Begruendung","Begründung"), ("begruendet","begründet"),
    ("begruenden","begründen"), ("Begruendet","Begründet"),
    ("Gruende","Gründe"), ("Gruenden","Gründen"),
    ("gruen","grün"), ("Gruen","Grün"), ("gruene","grüne"), ("gruenen","grünen"),
    ("Einfuehrung","Einführung"), ("einfuehren","einführen"),
    ("Ausfuehrung","Ausführung"), ("ausfuehren","ausführen"),
    ("ausfuehrlich","ausführlich"),
    ("Durchfuehrung","Durchführung"), ("durchfuehren","durchführen"),
    ("Schriftgroesse","Schriftgröße"),
    ("Ueberall","Überall"), ("ueberall","überall"),
    ("enthaelt","enthält"), ("Enthaelt","Enthält"),
    ("haelt","hält"), ("Haelt","Hält"), ("behaelt","behält"),
    ("laedt","lädt"), ("Laedt","Lädt"),
    ("erhaelt","erhält"), ("verhaelt","verhält"),
    ("Zustaendig","Zuständig"), ("zustaendig","zuständig"),
    ("Taeter","Täter"),
    ("Aehnlich","Ähnlich"), ("aehnlich","ähnlich"),
    ("Groesser","Größer"), ("groesser","größer"), ("groessere","größere"),
    ("groesseren","größeren"), ("groesste","größte"), ("groessten","größten"),
    ("Hoeher","Höher"), ("hoeher","höher"), ("hoehere","höhere"),
    ("hoeheren","höheren"), ("hoechste","höchste"), ("Hoechstwert","Höchstwert"),
    ("hoechstens","höchstens"),
    ("Draussen","Draußen"), ("draussen","draußen"), ("drinnen","drinnen"),
    ("Strasse","Straße"),
    ("Anhaenge","Anhänge"), ("anhaengen","anhängen"), ("anhaengt","anhängt"),
    ("abhaengen","abhängen"),
    ("Maechtig","Mächtig"),
    ("Saeule","Säule"),
    ("Erlaeutert","Erläutert"), ("erlaeutert","erläutert"),
    ("Zugaenglich","Zugänglich"),
    ("Verfuegbar","Verfügbar"),
    ("Schluss","Schluss"),
    ("Schlussfolgerung","Schlussfolgerung"),
    ("Entschluss","Entschluss"),
    ("Einfluss","Einfluss"),
    ("Fluss","Fluss"),
    ("Gross","Groß"), ("gross","groß"), ("grosse","große"),
    ("grossen","großen"), ("grosser","großer"), ("grosses","großes"),
    ("Grosse","Große"), ("Grossen","Großen"),
]
# Woerter, die im Kommentar auf einen BEZEICHNER zeigen und darum
# ASCII bleiben muessen, auch als Prosa.
GESCHUETZT = set("""
Groesse RundeGroesse Hoehe Breite Pixel Punkt Oeffnen Waehlen Fuellen
Loesen Faerben Geaendert Hinzufuegen Auffuellen Einhaengen Zuruecksetzen
Ueberschrift Pruefen Zaehlen Aufbauen Bauen Stellen Anlegen Herstellen
Umschalten Nachtragen QuellenNachziehen MassSetzen Lesbar Gelingt Ruf Zahl
Bool Aufschieben Nachholen Frei Teil Laden Bericht Kann EreignisGilt
Beispiel Vorschau Anwenden Neu Alles Seite Seiten Jetzt Spalten Regler
Haken Farbe Knopf Liste Feld Textur Trenner Hinweis Nutzbreite Reiter
Maske Rundrahmen KannRunden Ecken Radius Dicke Hintergrund Rand Zeigen
Verstecken Horchen Finden Entfernen Verschieben Setzen Holen Indikatoren
Arten Quellen Felder Masse Mass
""".split())


WOERTERBUCH += [
    # --- Nachtrag 0.7.1: was beim ersten Lauf nicht im Woerterbuch stand,
    # plus alles aus Schriftwahl.lua und Modulseiten.lua, die nach dem
    # ersten Lauf entstanden sind.
    ("Aufloesung","Auflösung"), ("Aufloesungen","Auflösungen"),
    ("Aufzaehlung","Aufzählung"), ("Aufzaehlungen","Aufzählungen"),
    ("Aurenbehaelter","Aurenbehälter"), ("Aurenbehaelters","Aurenbehälters"),
    ("Behaelters","Behälters"), ("Behaeltern","Behältern"),
    ("Ausdruecklich","Ausdrücklich"), ("ausdruecklich","ausdrücklich"),
    ("ausdruecken","ausdrücken"), ("Ausdruecken","Ausdrücken"),
    ("Balkenflaeche","Balkenfläche"), ("Grundflaeche","Grundfläche"),
    ("Gruppenflaeche","Gruppenfläche"), ("Hintergrundflaeche","Hintergrundfläche"),
    ("Verlustflaeche","Verlustfläche"), ("Farbflaeche","Farbfläche"),
    ("Farbflaechen","Farbflächen"), ("Flaechen","Flächen"),
    ("Berichtsbloecke","Berichtsblöcke"), ("Bloecke","Blöcke"),
    ("bloecke","blöcke"), ("Berichtsblock","Berichtsblock"),
    ("Besaenftigen","Besänftigen"), ("besaenftigen","besänftigen"),
    ("Bruchstueck","Bruchstück"), ("Bruchstuecke","Bruchstücke"),
    ("Druecken","Drücken"), ("druecken","drücken"),
    ("gedrueckte","gedrückte"), ("gedrueckt","gedrückt"),
    ("Einstellungsaenderung","Einstellungsänderung"),
    ("Vorlagenaenderungen","Vorlagenänderungen"),
    ("Skalenaenderung","Skalenänderung"), ("eigeneAenderung","eigeneAenderung"),
    ("Aenderungen","Änderungen"), ("Aendert","Ändert"),
    ("Faechern","Fächern"), ("Spaltenfaecher","Spaltenfächer"),
    ("Zahlenfaecher","Zahlenfächer"),
    ("Fuehrer","Führer"), ("Fuehrt","Führt"), ("fuehrt","führt"),
    ("fuehren","führen"), ("Fuehren","Führen"),
    ("Fuellfunktion","Füllfunktion"), ("Fuelltextur","Fülltextur"),
    ("gefuellt","gefüllt"), ("gefuellten","gefüllten"), ("fuellt","füllt"),
    ("aufgefuellt","aufgefüllt"), ("zusammengefuegte","zusammengefügte"),
    ("hinzugefuegt","hinzugefügt"), ("Zusammenfuehren","Zusammenführen"),
    ("Zusammenfuehrung","Zusammenführung"), ("einzufuehren","einzuführen"),
    ("Geheimpraedikat","Geheimprädikat"), ("Praedikatsdoku","Prädikatsdoku"),
    ("Geprueft","Geprüft"), ("Gepruefte","Geprüfte"), ("Gepruefts","Geprüfts"),
    ("Geprueftes","Geprüftes"), ("mitgeprueft","mitgeprüft"),
    ("pruefbar","prüfbar"), ("Pruefern","Prüfern"), ("Pruefer","Prüfer"),
    ("Pruefregel","Prüfregel"), ("Pruefungen","Prüfungen"),
    ("Pruefwege","Prüfwege"), ("Pruefweg","Prüfweg"),
    ("Sichtpruefung","Sichtprüfung"),
    ("Groessen","Größen"), ("Groessere","Größere"),
    ("Gruppengroesse","Gruppengröße"), ("Rahmengroesse","Rahmengröße"),
    ("Haekchen","Häkchen"), ("Haelfte","Hälfte"), ("Haengte","Hängte"),
    ("Hoehen","Höhen"), ("Hoehenrechnung","Höhenrechnung"),
    ("Zeilenhoehe","Zeilenhöhe"), ("Hoechster","Höchster"),
    ("hoechsten","höchsten"), ("Identitaet","Identität"),
    ("Knoepfe","Knöpfe"), ("Knoepfen","Knöpfen"), ("knoepfe","knöpfe"),
    ("Laerm","Lärm"), ("Loecher","Löcher"), ("Loechern","Löchern"),
    ("Lueckenlose","Lückenlose"), ("Lueckenlosigkeit","Lückenlosigkeit"),
    ("Luekenlose","Lückenlose"), ("luekenlose","lückenlose"),
    ("Menue","Menü"), ("Menues","Menüs"),
    ("Mitzaehlen","Mitzählen"), ("nachgezaehlt","nachgezählt"),
    ("zaehlbar","zählbar"), ("Ueberzaehlige","Überzählige"),
    ("Muell","Müll"), ("Neue","Neue"),
    ("Oeffnens","Öffnens"), ("Oeffnet","Öffnet"),
    ("Plaetze","Plätze"), ("Plaetzen","Plätzen"),
    ("Primaerbalken","Primärbalken"), ("Primaerressource","Primärressource"),
    ("Primaerressourcen","Primärressourcen"),
    ("Sekundaerressourcen","Sekundärressourcen"),
    ("Quellenliste","Quellenliste"), ("Quellenregister","Quellenregister"),
    ("Raender","Ränder"), ("Reihenfolgeabhaengigkeit","Reihenfolgeabhängigkeit"),
    ("Restdauer","Restdauer"),
    ("Rueckfaelle","Rückfälle"), ("Rueckfallknopf","Rückfallknopf"),
    ("Rueckgaben","Rückgaben"), ("Rueckgabesatz","Rückgabesatz"),
    ("Rueckrufe","Rückrufe"), ("rueckrufe","rückrufe"),
    ("Schraegstrich","Schrägstrich"),
    ("Schwaechungszaubern","Schwächungszaubern"),
    ("Staende","Stände"), ("Steuerfolgen","Steuerfolgen"),
    ("Stuecke","Stücke"), ("Stuetzpunkte","Stützpunkte"),
    ("Tabellenschluessel","Tabellenschlüssel"),
    ("Zahlenschluessel","Zahlenschlüssel"),
    ("Traege","Träge"), ("Traegt","Trägt"),
    ("Ueberschriften","Überschriften"),
    ("Verbuendetem","Verbündetem"), ("Verbuendeten","Verbündeten"),
    ("Verbuendete","Verbündete"), ("Verlaessliches","Verlässliches"),
    ("Versaetze","Versätze"), ("Versaetzen","Versätzen"),
    ("Vorschlaege","Vorschläge"),
    ("Vorwaerts","Vorwärts"), ("vorwaerts","vorwärts"),
    ("abwaerts","abwärts"), ("aufwaerts","aufwärts"),
    ("Waechst","Wächst"), ("waechst","wächst"), ("Waehler","Wähler"),
    ("Woerter","Wörter"), ("Woerterbuch","Wörterbuch"),
    ("Zerstoerung","Zerstörung"), ("Zerstoerungs","Zerstörungs"),
    ("Zuerst","Zuerst"), ("zuerst","zuerst"),
    ("abbauen","abbauen"), ("Abbauen","Abbauen"),
    ("aelter","älter"), ("aeltere","ältere"), ("aelteren","älteren"),
    ("aeussere","äußere"), ("aeusseren","äußeren"), ("aeusserste","äußerste"),
    ("ausserhalb","außerhalb"), ("Ausserhalb","Außerhalb"),
    ("Ausserdem","Außerdem"), ("ausserdem","außerdem"),
    ("anfaellt","anfällt"), ("anfaengt","anfängt"), ("faengt","fängt"),
    ("anschlaegt","anschlägt"), ("schlaegt","schlägt"),
    ("anstoesst","anstößt"), ("stoesst","stößt"),
    ("ausgeloest","ausgelöst"), ("loest","löst"),
    ("bekaeme","bekäme"), ("bekaemen","bekämen"), ("kaeme","käme"),
    ("kaemen","kämen"), ("saehe","sähe"), ("gewaenne","gewänne"),
    ("geschaehe","geschähe"), ("stuenden","stünden"), ("haette","hätte"),
    ("haetten","hätten"),
    ("bestaetigt","bestätigt"), ("bestaetigen","bestätigen"),
    ("duenne","dünne"), ("duenner","dünner"), ("duennen","dünnen"),
    ("duerfen","dürfen"), ("Duerfen","Dürfen"), ("darf","darf"),
    ("eingefaerbt","eingefärbt"), ("gefaerbt","gefärbt"),
    ("eintraegt","einträgt"),
    ("erfaehrt","erfährt"), ("erklaeren","erklären"),
    ("fruehe","frühe"), ("frueher","früher"), ("fruehen","frühen"),
    ("genaue","genaue"), ("genuegt","genügt"), ("genuegen","genügen"),
    ("geloeschter","gelöschter"), ("geloeschte","gelöschte"),
    ("gewaehlte","gewählte"), ("gewaehlten","gewählten"),
    ("Gewaehlten","Gewählten"),
    ("gewoehnliche","gewöhnliche"), ("gewoehnlichen","gewöhnlichen"),
    ("gewoehnlich","gewöhnlich"), ("ungewoehnlich","ungewöhnlich"),
    ("gueltiger","gültiger"),
    ("haengenden","hängenden"), ("hineinhaengen","hineinhängen"),
    ("gehaengt","gehängt"),
    ("haeufigeren","häufigeren"), ("haeufige","häufige"),
    ("hoeflich","höflich"), ("hoeren","hören"), ("Hoeren","Hören"),
    ("kantengeglaettet","kantengeglättet"),
    ("laenger","länger"), ("laengst","längst"), ("laengere","längere"),
    ("laengeren","längeren"),
    ("lauffaehig","lauffähig"), ("leerraeumen","leerräumen"),
    ("raeumt","räumt"), ("raeumen","räumen"),
    ("linksbuendig","linksbündig"), ("rechtsbuendig","rechtsbündig"),
    ("Linksbuendig","Linksbündig"), ("Rechtsbuendig","Rechtsbündig"),
    ("naechstgelegene","nächstgelegene"), ("naechster","nächster"),
    ("noetig","nötig"), ("Noetig","Nötig"), ("unnoetig","unnötig"),
    ("nuetzt","nützt"),
    ("rueckzulesen","rückzulesen"),
    ("schaedlich","schädlich"), ("schaedlichen","schädlichen"),
    ("schaedliche","schädliche"), ("schaetzt","schätzt"),
    ("schoenen","schönen"), ("schoene","schöne"),
    ("schraenkt","schränkt"),
    ("spielergefuehrt","spielergeführt"),
    ("spielergefuehrten","spielergeführten"),
    ("spielergefuehrte","spielergeführte"),
    ("teuer","teuer"), ("teuerste","teuerste"), ("teuersten","teuersten"),
    ("ueberdecken","überdecken"), ("uebereinander","übereinander"),
    ("uebereinanderliegende","übereinanderliegende"),
    ("uebergebene","übergebene"), ("ueberhaupt","überhaupt"),
    ("ueberleben","überleben"), ("ueberschrieben","überschrieben"),
    ("uebersprungen","übersprungen"),
    ("unabhaengige","unabhängige"), ("unabhaengigen","unabhängigen"),
    ("ungeruehrt","ungerührt"), ("unveraendert","unverändert"),
    ("veraendert","verändert"), ("verrueckt","verrückt"),
    ("vertraegt","verträgt"), ("voellig","völlig"),
    ("virtuelle","virtuelle"),
    ("weiterlaeuft","weiterläuft"), ("weiterruecken","weiterrücken"),
    ("zufaellig","zufällig"), ("zwangslaeufig","zwangsläufig"),
    ("zurueckbekommen","zurückbekommen"), ("zurueckgeben","zurückgeben"),
    ("zurueckgegeben","zurückgegeben"), ("zurueckgenommen","zurückgenommen"),
    ("zurueckgesetzt","zurückgesetzt"), ("zurueckgestellt","zurückgestellt"),
    ("zurueckgibt","zurückgibt"), ("zurueckkehren","zurückkehren"),
    ("zurueckschreiben","zurückschreiben"), ("zurueckzunehmen","zurückzunehmen"),
    ("zurueckholt","zurückholt"), ("zurueckstellen","zurückstellen"),
    ("Oberflaechencode","Oberflächencode"), ("Oberflaeche","Oberfläche"),
    ("Rueckgabewert","Rückgabewert"), ("Rueckgabewerte","Rückgabewerte"),
    ("Geheimbeschraenkungen","Geheimbeschränkungen"),
    ("Geheimbeschraenkung","Geheimbeschränkung"),
    ("Trockenlaeufe","Trockenläufe"), ("Trockenlauf","Trockenlauf"),
    ("Fehlschlaege","Fehlschläge"), ("Fehlschlag","Fehlschlag"),
    ("Kantenglaettung","Kantenglättung"),
    ("Naechster","Nächster"), ("Syntaxpruefung","Syntaxprüfung"),
    ("befuellen","befüllen"), ("groesster","größter"),
    ("quer","quer"), ("dauern","dauern"), ("dauert","dauert"),
    ("feuern","feuern"), ("feuert","feuert"), ("neue","neue"),
    ("neuen","neuen"), ("bequem","bequem"), ("Bequemlichkeit","Bequemlichkeit"),
    ("Dauer","Dauer"), ("aktuell","aktuell"),
]

# Dateinamen und Pfade im KOMMENTAR bleiben ASCII: ein Umlaut in
# "Oberflaeche/Fenster.lua" liesse den Kommentar auf eine Datei zeigen,
# die es nicht gibt. (Fuer Zeichenketten tut das schon die Pfadregel.)
PFAD = re.compile(
    r"(?:[A-Za-z_][\w.-]*[/\\])+[A-Za-z_][\w.-]*"      # Ordner/Datei
    r"|[A-Za-z_]\w*\.(?:lua|xml|toc|sh|py|md|tga|ttf)\b"  # Datei.endung
    # Ein Wort in Anfuehrungszeichen ist im Kommentar ein SCHLUESSEL,
    # kein Prosawort. Gefunden an einer Zeile, die dem Nutzer einen
    # /run-Befehl zeigt: SanaDB["ressourcen"]["hoehe"] -- ein Umlaut
    # darin haette den Befehl still falsch gemacht.
    r"|[\"\'][A-Za-z_]\w*[\"\']"
)

# Einzelne Woerter in einer Zeichenkette OHNE Leerzeichen sind in der
# Regel Schluessel oder Feldnamen (BRAUCHT = {"Einhaengen", ...}) und
# bleiben darum unangetastet. Diese hier sind nachgesehen Anzeigetexte:
EINWORT_TEXTE = {
    "Hoehe": "Höhe",
    "Masse": "Maße",
    "Oeffnen": "Öffnen",
    "Primaerbalken": "Primärbalken",
    "Linksbuendig": "Linksbündig",
    "Rechtsbuendig": "Rechtsbündig",
}

def spans(s):
    """(art, anfang, ende) fuer code | comment | string."""
    i, n, out = 0, len(s), []
    code_start = 0
    while i < n:
        c = s[i]
        if c == "-" and s.startswith("--", i):
            if code_start < i: out.append(("code", code_start, i))
            m = re.match(r"--\[(=*)\[", s[i:])
            if m:
                marke = "]" + m.group(1) + "]"
                j = s.find(marke, i)
                j = n if j < 0 else j + len(marke)
            else:
                j = s.find("\n", i)
                j = n if j < 0 else j
            out.append(("comment", i, j)); i = code_start = j; continue
        if c in "\"'":
            if code_start < i: out.append(("code", code_start, i))
            j, q = i + 1, c
            while j < n:
                if s[j] == "\\": j += 2; continue
                if s[j] == q: j += 1; break
                if s[j] == "\n": break
                j += 1
            out.append(("string", i, j)); i = code_start = j; continue
        if c == "[" and re.match(r"\[(=*)\[", s[i:]):
            m = re.match(r"\[(=*)\[", s[i:])
            if code_start < i: out.append(("code", code_start, i))
            marke = "]" + m.group(1) + "]"
            j = s.find(marke, i)
            j = n if j < 0 else j + len(marke)
            out.append(("string", i, j)); i = code_start = j; continue
        i += 1
    if code_start < n: out.append(("code", code_start, n))
    return out

def prosa(text, istString):
    # Einwort-Zeichenketten sind Schluessel, keine Anzeigetexte.
    if istString:
        inhalt = text[1:-1] if text[:1] in "\"'" else text
        # Ohne Leerzeichen ist es ein Schluessel oder ein Feldname --
        # ausser den paar, die nachgesehen Anzeigetexte sind.
        if not re.search(r"[ \t]", inhalt):
            if inhalt in EINWORT_TEXTE:
                return text[:1] + EINWORT_TEXTE[inhalt] + text[-1:] \
                    if text[:1] in "\"'" else EINWORT_TEXTE[inhalt]
            return text
        # Mit Pfad- oder Befehlszeichen ist es ein Pfad oder ein
        # Shell-Befehl. Dort steht "Pruefung" fuer einen ORDNERNAMEN --
        # ein Umlaut darin bricht die Suche still. Genau so ist es beim
        # ersten Lauf passiert.
        if re.search(r"[/\\\\*|]|--|%s|%%d", inhalt): return text
    # Pfade und Dateinamen herausnehmen, umschreiben, wieder einsetzen.
    schutz = []
    def merken(m):
        schutz.append(m.group(0))
        return "\0%d\0" % (len(schutz) - 1)
    aus = PFAD.sub(merken, text)
    for alt, neu in WOERTERBUCH:
        if alt == neu: continue
        # GESCHUETZT sind Funktionsnamen. Sie bleiben, wo sie als
        # Funktion dastehen -- hinter einem Punkt oder Doppelpunkt
        # (P.Groesse, I:Fuellen) oder vor einer Klammer (Auffuellen()).
        # Ein BLOSSES Wort im Kommentar ist Prosa: "gleiche Groesse ohne
        # eigene Rechnung" meint keine Funktion, und der Nutzer liest
        # diesen Satz. In einer Zeichenkette OHNE Leerzeichen greift die
        # Regel oben, die gar nichts anfasst.
        nach = r"(?!\w)" if alt not in GESCHUETZT else r"(?![\w(])"
        aus = re.sub(r"(?<![.:\w])" + re.escape(alt) + nach, neu, aus)
    for i, roh in enumerate(schutz):
        aus = aus.replace("\0%d\0" % i, roh)
    return aus

def umbauen(s):
    teile = []
    for art, a, b in spans(s):
        t = s[a:b]
        if art in ("comment", "string"):
            t = prosa(t, art == "string")
        teile.append(t)
    return "".join(teile)

if __name__ == "__main__":
    geaendert = 0
    for wurzel, _, dateien in os.walk(B if (B := sys.argv[1]) else "."):
        if "/.git" in wurzel: continue
        for d in sorted(dateien):
            if not d.endswith(".lua"): continue
            p = os.path.join(wurzel, d)
            s = io.open(p, encoding="utf-8").read()
            neu = umbauen(s)
            if neu != s:
                io.open(p, "w", encoding="utf-8", newline="\n").write(neu)
                geaendert += 1
    print("umgestellt:", geaendert, "Dateien")
