"""Erzeugt Sanas eigene Grafiken für die sechs Entfernarten.

Aufruf (im Ordner Media/Dispel):  python3 Grafiken_erzeugen.py
Braucht numpy. Die erzeugten Dateien liegen im Repo; neu erzeugen muss
man sie nur, wenn an den Zahlen oder Formen hier etwas geändert wird.

Gebaut nach dem Muster von Media/Rund/Grafiken_erzeugen.py: dasselbe
TGA-Format, dieselbe Überabtastung, derselbe Schreiber.

Format: 32 x 32 UND 64 x 64 Texel, TGA unkomprimiert, 32 Bit, Ursprung
unten links -- das Format, das der Client ohne Umweg liest.

Benutzt werden die Dateien als customDispelAssetMap eines
Aurenbehälters:

    CustomAuraButtonDispelTypeTextureOptions = {
        style = Enum.CustomAuraButtonDispelTypeTextureStyle.CustomAsset,
        customDispelAssetMap = { ["Magic"] = {asset = <pfad>, ...}, ... },
        customDispelColorMap  = { ["Magic"] = <ColorMixin>, ... },
    }

Blizzards eigener Code dazu steht in
Blizzard_AuraContainer/Blizzard_CustomAuraButton.lua:499-547.


WARUM DIE DATEIEN GRAUSTUFIG SIND -- und was das mit den Gradienten
zu tun hat
---------------------------------------------------------------------
Der Gradient ist HIER EINGEBACKEN, nicht zur Laufzeit gesetzt. Grund:
die Fläche, auf der die Grafik landet, gehört Blizzard. Sana bekommt
sie nie in die Hand, und Blizzard ruft auf ihr bei JEDER Auffrischung
SetVertexColor -- erst (1,1,1,1) in ApplyDispelTypeTextureStyle, dann
die Farbe aus customDispelColorMap in ApplyCustomDispelTypeTextureColor.
SetVertexColor und SetGradient schreiben denselben Kanal: der spätere
Aufruf gewinnt. Ein Verlauf, zur Laufzeit gesetzt, wäre also beim
nächsten Aurenwechsel weg. Und customDispelColorCurve ist überhaupt
kein Verlauf über die FLÄCHE, sondern eine Zuordnung Entfernart ->
EINE flache Farbe.

Also: Form und Verlauf in der Datei, Farbe in der Karte. Damit die
Farbe aus customDispelColorMap sauber durchkommt, trägt die Datei
KEINE eigene Farbe -- R = G = B in jedem Texel. SetVertexColor
multipliziert, und was grau ist, nimmt jeden Farbton an. Eine zweite
Farbe in der Datei wäre eine zweite Wahrheit über die Farbe, und zwei
multiplizierte Farbtöne ergeben einen dritten, dunkleren.

Zwei Verläufe stecken drin:

  * Der Körper läuft von LUM_OBEN (oben) nach LUM_UNTEN (unten). Das
    ist der sichtbare Gradient.
  * Der Saum (RAND_LUM) ist dunkel und bleibt dunkel, egal welche
    Farbe die Karte gibt -- ein dunkler Saum ist nötig, weil die
    Grafik auf einem hellen Zaubersymbol sitzt.

Die Kante selbst ist weich: gerechnet wird UEBER-fach feiner und
gemittelt, und zwar VORMULTIPLIZIERT (Leuchtkraft mit Deckung gewichtet,
danach geteilt). Wer nachträglich mittelt, bekommt am Rand einen
dunklen Fransen, weil dort Leuchtkraft von Texeln mitgemittelt wird,
die gar nicht deckend sind.


WARUM JEDE ART IHRE EIGENE FORM HAT
-----------------------------------
Weil Farbe allein die Art nicht trägt. Ein Heiler, der im Kampf auf
sechs kleine Flächen sieht, soll die Art an der FORM erkennen -- und
etwa acht von hundert Männern unterscheiden Rot und Grün schlecht.
Blizzards eigener Weg (style = Icon) macht es genauso.


WIEDERHOLBARKEIT
----------------
Zweimal gefahren muss dieses Werkzeug Byte für Byte dieselben Dateien
schreiben. Darum: kein Zufall, keine Uhrzeit, keine Umgebung, und die
Reihenfolge der Arten steht als LISTE da (ARTEN), nicht als dict --
über ein dict zu laufen hieße, sich auf dessen Reihenfolge zu
verlassen. Gerechnet wird nur mit Vergleichen, Mitteln und Runden.
Pruefung/dispel_dry.lua sieht nach, dass diese Datei keine der
unzuverlässigen Quellen benutzt.
"""
import struct
import numpy as np

# ---- Masse ----
GROESSEN = (32, 64)   # je Art eine Datei je Groesse
UEBER = 8             # Ueberabtastung je Achse, fuer glatte Kanten

# Alles Folgende ist in Anteilen der Kantenlaenge angegeben, damit die
# 32er und die 64er Fassung GLEICH AUSSEHEN und nicht nur gleich heissen.
RAND_ANTEIL = 1.0 / 16.0    # Luft ringsum: 2 Texel bei 32, 4 bei 64
SAUM_ANTEIL = 1.0 / 16.0    # Dicke des dunklen Saums, genauso

LUM_OBEN = 1.00      # Leuchtkraft des Koerpers oben
LUM_UNTEN = 0.52     # und unten -- DER GRADIENT
RAND_LUM = 0.12      # der Saum, dunkel und farbunabhaengig

# Die sechs Arten. Die Namen sind Blizzards Schluessel fuer
# auraData.dispelName (AuraUtil.lua:5-10 fuer die ersten fuenf; Enrage
# steht dort NICHT -- Begruendung in Module/Dispelbilder.lua) und
# gleichzeitig die Dateinamen. EINE Wahrheit: Modul und Datei bauen den
# Pfad aus demselben Wort.
ARTEN = ("Magic", "Curse", "Disease", "Poison", "Bleed", "Enrage")


def tga_schreiben(name, alpha, lum):
    """alpha, lum: Felder (hoehe, breite) mit Werten 0..1, Zeile 0 = oben.

    Dasselbe Format wie Media/Rund/Grafiken_erzeugen.py: 32 Bit BGRA,
    unkomprimiert (Typ 2), Ursprung unten links (Deskriptor 8). Hier ist
    der Grauwert je Texel verschieden -- bei den Masken war er fest."""
    h, w = alpha.shape
    a = np.clip(np.round(alpha * 255), 0, 255).astype(np.uint8)
    g = np.clip(np.round(lum * 255), 0, 255).astype(np.uint8)
    kopf = struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, w, h, 32, 8)
    roh = bytearray(kopf)
    for y in range(h - 1, -1, -1):          # Ursprung unten links
        for x in range(w):
            v = int(g[y, x])
            roh += bytes((v, v, v, int(a[y, x])))
    with open(name, "wb") as f:
        f.write(bytes(roh))


# -------------------------------------------------
# Abstandsfelder
#
# Jede Form ist ein Feld f(x, y): negativ innen, null auf der Kante,
# positiv ausserhalb, und zwar in Texeln gemessen. Damit sind beide
# Fragen mit EINEM Feld zu beantworten: "liegt der Texel innen?"
# (f <= 0) und "liegt er im Saum?" (-saum < f <= 0). Wer stattdessen
# zwei Formen rechnet -- eine grosse und eine geschrumpfte --, bekommt
# bei einem dünnen Strich einen Saum, der den Körper auffrisst.
#
# Vereinigung ist min, Schnitt ist max. Alle Felder hier sind so gebaut,
# dass der Betrag des Gradienten nahe der Kante etwa 1 ist -- nur dann
# ist der Saum wirklich ueberall gleich dick.
# -------------------------------------------------
def f_kreis(X, Y, cx, cy, r):
    return np.hypot(X - cx, Y - cy) - r


def f_kapsel(X, Y, x0, y0, x1, y1, r):
    """Strecke (x0,y0)-(x1,y1), rundum um r verdickt."""
    dx, dy = x1 - x0, y1 - y0
    laenge2 = dx * dx + dy * dy
    t = ((X - x0) * dx + (Y - y0) * dy) / laenge2
    t = np.clip(t, 0.0, 1.0)
    return np.hypot(X - (x0 + t * dx), Y - (y0 + t * dy)) - r


def f_polygon(X, Y, punkte):
    """KONVEXES Polygon, Punkte im Uhrzeigersinn (y zeigt nach unten).

    Fuer ein konvexes Polygon ist das Maximum der vorzeichenbehafteten
    Abstaende zu den Kantengeraden das richtige Abstandsfeld. Fuer ein
    nicht konvexes waere es falsch -- darum sind die Sterne und der
    Winkel hier aus mehreren konvexen Stuecken vereinigt."""
    f = None
    n = len(punkte)
    for i in range(n):
        x0, y0 = punkte[i]
        x1, y1 = punkte[(i + 1) % n]
        ex, ey = x1 - x0, y1 - y0
        laenge = np.hypot(ex, ey)
        # Normale nach aussen. Auf dem Schirm, wo y nach UNTEN zeigt,
        # ist der Umlauf im Uhrzeigersinn mathematisch gegen den
        # Uhrzeigersinn -- die aeussere Normale einer Kante (ex, ey) ist
        # darum (ey, -ex), nicht (-ey, ex). Mit dem falschen Vorzeichen
        # ist JEDER Punkt "aussen" und es bleibt ein leeres Bild.
        d = ((X - x0) * ey + (Y - y0) * (-ex)) / laenge
        f = d if f is None else np.maximum(f, d)
    return f


def f_raute(X, Y, cx, cy, a, b):
    """Raute mit Halbachsen a (waagerecht) und b (senkrecht)."""
    return f_polygon(X, Y, [(cx, cy - b), (cx + a, cy), (cx, cy + b),
                            (cx - a, cy)])


# -------------------------------------------------
# Die sechs Formen
#
# Jede bekommt die Kantenlaenge g und das Rechteck [rand, g - rand],
# in dem sie liegen darf, und gibt ihr Abstandsfeld zurueck. Dass die
# Luft ringsum bleibt, prueft Pruefung/dispel_dry.lua am fertigen
# Bild nach -- ohne sie frisst die bilineare Filterung des Clients den
# Rand an.
# -------------------------------------------------
def form_magic(X, Y, g, rand):
    """Ring: die EINZIGE Form mit einem Loch (0.65.0).

    Bis 0.64.0 war Magie eine Vierspitze -- und damit besetzte sie den
    "zackig"-Platz, den Spieler aus Blizzards UI fuer den FLUCH
    gelernt haben. Blizzards eigenes Magie-Zeichen ist ein Ring mit
    eingerollter Spirale (Atlas ui-debuff-border-magic-noicon,
    RaidFrame-Icon-DebuffMagic); die Spirale verschwindet bei 16
    Bildpunkten ohnehin, der Ring bleibt. Also der Ring ohne sie.

    DAS LOCH IST DER TRAEGER. Es ist eine topologische Eigenschaft --
    keine andere der sechs Formen hat eines, und ein Loch verwechselt
    man mit keiner Beule. Innenradius 0.46 des aeusseren: bei 16
    Bildpunkten ist das Loch noch 6,4 Texel weit und haelt auch bei
    12."""
    m = g / 2.0
    d = m - rand
    return np.maximum(f_kreis(X, Y, m, m, d),
                      -f_kreis(X, Y, m, m, d * 0.46))


def form_curse(X, Y, g, rand):
    """Hexagramm: zwei gleichseitige Dreiecke, 60 Grad versetzt.
    Eine Spitze genau nach oben (0.65.0).

    DAS SECHSECK WAR BEI 16 BILDPUNKTEN EIN RUNDER KLOTZ. Gemessen am
    gerenderten Bild: ab etwa sechs Ecken ist die Abweichung vom Kreis
    kleiner als ein Texel. "Die Form, die am wenigsten nach etwas
    anderem aussieht" war sie nur bei 64.

    UND EIN SECHSSTRAHLIGER STERN WAR ES AUCH NICHT. Er war der erste
    Entwurf dieser Runde und sah auf dem weissen Papier richtig aus --
    EINGEFAERBT war er fast schwarz. Der Grund ist der Saum: er ist
    g/16 breit (4 Texel bei 64), und eine Sternzacke wird zur Spitze
    hin beliebig duenn. Gemessen: vom Koerper des Sterns waren nur
    19 Prozent kein Saum. Ein duennerer Saum half kaum (auch bei g/32
    blieben die Zacken dunkel), ein groesserer Innenradius machte nur
    den Kern dicker und die Zacken nicht -- bei 0.70 sah er aus wie
    ein Ring mit Noppen und kam damit der Magie zu nahe.
    SPITZE ZACKEN UND EIN SAUM VERTRAGEN SICH NICHT. Das ist eine
    Eigenschaft, keine Einstellung.

    Das Hexagramm behaelt die eingebuergerte Fluchform -- Blizzards
    Zeichen ist ein sechszackiger Stern --, hat aber Zacken mit 60
    Grad Oeffnung statt der spitzen. Die tragen den Saum und leuchten.

    SECHSZAEHLIG BLEIBT ES. Dickinson, Bell & Badcock 2013 (PLoS ONE
    8(6):e66015) zeigen, dass nahe der Wahrnehmungsschwelle die
    PERIODIK der Ecken die Formen trennt, nicht ihre Zahl -- und
    sechszaehlig ist hier nur diese Form."""
    m = g / 2.0
    r = m - rand

    def dreieck(phase):
        # -90 Grad: die erste Spitze sitzt oben. Im Uhrzeigersinn,
        # weil y nach unten zeigt.
        punkte = []
        for i in range(3):
            w = -np.pi / 2.0 + phase + i * (2.0 * np.pi / 3.0)
            punkte.append((m + r * np.cos(w), m + r * np.sin(w)))
        return f_polygon(X, Y, punkte)

    # Das zweite Dreieck um 60 Grad gedreht -- zusammen sechs Spitzen.
    return np.minimum(dreieck(0.0), dreieck(np.pi / 3.0))


def form_disease(X, Y, g, rand):
    """Dickes Andreaskreuz (0.65.0).

    DER BLASENHAUFEN WAR BEI 16 BILDPUNKTEN MATSCH. "Nichts sonst ist
    mehrteilig" stimmte -- aber mehrteilig ist genau die Eigenschaft,
    die klein als erste verlorengeht: die drei Blasen massen dort gut
    4 Texel bei 1 Texel Luft dazwischen, und die bilineare Filterung
    des Clients schliesst solche Luecken. Bei 12 Bildpunkten war es
    ein Fleck.

    Das Kreuz ist Blizzards Totenkopf ohne sein Innenleben -- Augen
    und Zahnluecken traegt eine einfarbige Silhouette ohnehin nicht.
    Es ist die einzige Form, die sich SELBST SCHNEIDET.

    DIE ARME LIEGEN AUF 45 GRAD und damit maximal versetzt gegen die
    Sternspitzen daneben (die sitzen auf 90 und +-30). Kapselradius
    0.30 nicht duenner machen: stumpf und schwer ist hier die Absicht,
    sonst faellt das Paar Stern/Kreuz zusammen."""
    m = g / 2.0
    d = m - rand
    dicke = d * 0.30
    # Die Kapsel zaehlt ihren Radius UEBER die Endpunkte hinaus --
    # darum reichen die Arme nur bis 0.68 und nicht bis an den Rand.
    reich = d * 0.68
    a = f_kapsel(X, Y, m - reich, m - reich, m + reich, m + reich, dicke)
    b = f_kapsel(X, Y, m + reich, m - reich, m - reich, m + reich, dicke)
    return np.minimum(a, b)


def form_poison(X, Y, g, rand):
    """Tropfen: Kreis unten, Dreieck darueber."""
    m = g / 2.0
    hoch = m - rand
    r = hoch * 0.62
    cy = (g - rand) - r
    spitze = rand
    # Das Dreieck sitzt auf dem Kreis auf; seine Grundlinie liegt auf
    # Hoehe des Kreismittelpunkts, damit nichts vorsteht.
    halb = r * 0.86
    dreieck = f_polygon(X, Y, [(m, spitze), (m + halb, cy), (m - halb, cy)])
    return np.minimum(f_kreis(X, Y, m, cy, r), dreieck)


def form_bleed(X, Y, g, rand):
    """Liegende Linse: ein Schnitt (0.65.0).

    DIE ZWEI KRALLENSTRICHE WAREN ZU DUENN. dicke = d*0.24 ergibt bei
    16 Bildpunkten 1,7 Texel, und davon frisst der dunkle Saum (1
    Texel) von beiden Seiten -- der Strich wurde fransig. Schlimmer:
    zwei schraege Striche neben einem Winkel aus zwei schraegen
    Strichen (Enrage) ist ein Paar zuviel.

    UND SIE WAR NICHT DAS PROBLEM, DAS BLIZZARD HAT: dort sind Gift
    und Blutung BEIDE ein Tropfen und nur durch Gruen und Rot
    getrennt -- was bei Rotgruenschwaeche zusammenfaellt. Sana umgeht
    beides.

    Die Linse ist die EINZIGE FORM, DIE BREITER ALS HOCH IST (rund
    2,1 zu 1). Sie faellt schon am Umriss aus der Reihe und braucht
    dafuer keinen duennen Strich. Bewusst KEIN einzelner Schraegstrich:
    der waere ein halbes Andreaskreuz und bei 12 Bildpunkten mit ihm
    zu verwechseln."""
    m = g / 2.0
    d = m - rand
    # Schnittmenge zweier grosser Kreise, deren Mittelpunkte ueber und
    # unter der Mitte liegen. Der Versatz folgt aus dem Radius, damit
    # die Linse genau 2d breit wird.
    R = d * 1.30
    versatz = np.sqrt(R * R - d * d)
    return np.maximum(f_kreis(X, Y, m, m + versatz, R),
                      f_kreis(X, Y, m, m - versatz, R))


def form_enrage(X, Y, g, rand):
    """Winkel nach oben -- Raserei zeigt nach oben, wie ein Pfeil.
    Besaenftigen ist kein Entfernen; die Form soll sich darum auch
    nicht wie die fuenf anderen anfuehlen.

    UND SIE TUT ES AUCH FORMAL: dies ist die EINZIGE OFFENE FORM des
    Satzes -- alle fuenf anderen sind geschlossene Koerper. Dass
    Besaenftigen etwas anderes ist als Entfernen, traegt damit die
    Silhouette selbst und nicht nur die Farbe."""
    m = g / 2.0
    d = m - rand
    # 0.34 STATT 0.22 SEIT 0.65.0: bei 16 Bildpunkten waren die
    # Schenkel 1,5 Texel dick, und der dunkle Saum frass von beiden
    # Seiten. Jetzt sind es 4,7 -- die Form bleibt dieselbe, sie
    # traegt nur klein.
    dicke = d * 0.34
    # Zwei Schenkel, die sich oben in der Mitte treffen.
    oben = m - d + dicke
    unten = m + d - dicke
    a = f_kapsel(X, Y, m - d + dicke, unten, m, oben, dicke)
    b = f_kapsel(X, Y, m + d - dicke, unten, m, oben, dicke)
    return np.minimum(a, b)


FORMEN = {
    "Magic": form_magic,
    "Curse": form_curse,
    "Disease": form_disease,
    "Poison": form_poison,
    "Bleed": form_bleed,
    "Enrage": form_enrage,
}


def zeichnen(art, g):
    """Gibt (alpha, lum) fuer eine Art in der Kantenlaenge g."""
    rand = g * RAND_ANTEIL
    saum = g * SAUM_ANTEIL
    achse = (np.arange(g * UEBER) + 0.5) / UEBER
    X, Y = np.meshgrid(achse, achse)

    f = FORMEN[art](X, Y, float(g), rand)
    innen = f <= 0.0
    imSaum = innen & (f > -saum)

    # DER GRADIENT: von oben nach unten durch den Koerper. Gemessen am
    # erlaubten Rechteck, nicht an der Form -- dann laufen alle sechs
    # Formen durch denselben Verlauf und sehen zusammengehoerig aus.
    t = np.clip((Y - rand) / (g - 2.0 * rand), 0.0, 1.0)
    lum = LUM_OBEN + (LUM_UNTEN - LUM_OBEN) * t
    lum = np.where(imSaum, RAND_LUM, lum)

    deckung = innen.astype(np.float64)
    # VORMULTIPLIZIERT mitteln, danach teilen -- sonst dunkle Fransen.
    a_fein = deckung.reshape(g, UEBER, g, UEBER).mean(axis=(1, 3))
    l_fein = (lum * deckung).reshape(g, UEBER, g, UEBER).mean(axis=(1, 3))
    lum_grob = np.where(a_fein > 0.0, l_fein / np.maximum(a_fein, 1e-12), 0.0)

    # Die Luft ringsum ist keine Bitte, sondern Bedingung: der Client
    # filtert bilinear, und eine Form, die den Dateirand beruehrt,
    # schmiert beim Verkleinern ueber die Kante. Hier gemessen statt
    # beim Entwerfen nachgerechnet -- bei einer Kapsel zaehlt der
    # Radius ueber die Endpunkte hinaus, und das vergisst man.
    r = int(np.ceil(rand)) - 1
    if r >= 0:
        aussen = a_fein.copy()
        aussen[r + 1:g - r - 1, r + 1:g - r - 1] = 0.0
        if aussen.max() > 0.0:
            raise ValueError(
                "%s bei %d: die Form ragt in die Luft am Rand (%.3f)"
                % (art, g, aussen.max()))
    return a_fein, lum_grob


# -------------------------------------------------
# DIE FLUT: der Rahmen faerbt sich ein, von unten nach oben
#
# Verlangt war "fuer dispell noch eine Einfaerbung des Rahmens, am
# besten ein Gradient". Die Form ist eine reine Rampe ueber die Hoehe,
# gezogen auf den GANZEN Charakterknopf -- sie liegt also nicht beim
# Aurensymbol, sondern unter ihm.
#
# DER VERLAUF STECKT IM ALPHA, nicht in der Leuchtkraft. Das ist der
# Unterschied zu den sechs Formen oben, und er hat einen Grund: eine
# Rampe in der LEUCHTKRAFT waere eine deckende Flaeche, die nach oben
# dunkler wird -- sie wuerde den Lebensbalken unter sich begraben.
# Eine Rampe im ALPHA laesst ihn durchscheinen und faerbt ihn nur.
# Die Leuchtkraft bleibt darum ueberall 1.0: was weiss ist, nimmt
# Blizzards Artfarbe unveraendert an.
#
# WIE DIE STAERKE DAZUKOMMT: ueber das Alpha der Farbe in
# customDispelColorMap. Blizzard ruft texture:SetVertexColor(
# color:GetRGBA()) (Blizzard_CustomAuraButton.lua:545), und die
# Scheitelfarbe MULTIPLIZIERT das Alpha der Datei. Das Endalpha ist
# also Rampe x Staerke -- die Rampe gibt die Form, der Regler die
# Lautstaerke. Beides an einer Stelle zu regeln waere nicht moeglich:
# die Datei liegt fest, und das Alpha der Flaeche ist ein Geheimaspekt
# (ebd.:118).
#
# GAMMA 2.0 UND NICHT LINEAR. Linear faerbt die Mitte des Knopfes
# schon zur Haelfte ein, und dort steht der Name. Mit dem Quadrat
# liegt die halbe Deckung erst bei 71 Prozent der Hoehe: unten
# kraeftig, oben frei. Gewaehlt wurde die Form nach dem Bild, das der
# Nutzer bestaetigt hat -- "unten stark, oben frei".
#
# KEINE 32er FASSUNG, und das ist kein Vergessen: die sechs Formen
# brauchen zwei Aufloesungen, weil sie Kanten haben, die beim
# Verkleinern verschmieren. Eine lineare Rampe hat keine Kante --
# gestreckt oder gestaucht bleibt sie dieselbe Rampe. Eine zweite
# Datei waere dieselbe Information ein zweites Mal.
#
# UND KEINE LUFT RINGSUM. Die Regel oben ("die Form darf den
# Dateirand nicht beruehren") gilt fuer FORMEN, die beim bilinearen
# Filtern ueber die Kante schmieren. Die Flut SOLL die Kante
# beruehren: sie ist unten am Knopfrand am kraeftigsten, und ein
# Streifen Luft dort waere ein heller Saum, den niemand gewollt hat.
# -------------------------------------------------
FLUT_NAME = "Flut.tga"
# Die flache Spielart (0.65.0) -- ihr Gegenstueck, siehe flaeche().
FLAECHE_NAME = "Flaeche.tga"
FLUT_GROESSE = 64
FLUT_GAMMA = 2.0


def flaeche():
    """Die FLACHE Spielart der Flut (0.65.0): ueberall gleich deckend.

    Verlangt war "ein Moeglichkeit den ganzen Frame mit einer Farbe
    und eingestellter Opazitaet ODER ein Gradient aehnlich der
    Glanzkante" -- also beides zur Wahl. Den Verlauf gibt es seit
    0.40.0; dies ist sein Gegenstueck.

    WARUM EINE ZWEITE DATEI UND KEIN ZWEITER WEG. Die Flut geht nicht
    an einer Sana-Textur vorbei, sondern als customDispelAssetMap in
    AddDispelTypeTexture hinein -- Blizzard besitzt die Flaeche danach
    (Alpha, VertexColor, TexCoords und Shown sind Geheimaspekte) und
    faerbt sie bei jeder Auffrischung selbst. Sana muesste die
    Entfernart sonst LESEN, und die ist im Kampf ein Geheimwert. Eine
    flache Einfaerbung ist darum keine neue Mechanik, sondern
    dieselbe Karte mit einer anderen Datei darin: ein Texel-Feld mit
    ueberall gleichem Alpha statt einer Rampe.

    DIE OPAZITAET IST DER VORHANDENE STAERKEREGLER. Sie steckt im
    Alpha der FARBE (D.FlutFarben), nicht in dieser Datei -- an der
    Flaeche selbst waere sie ein Geheimaspekt. Darum ist das Alpha
    hier glatt 1: das Produkt aus Datei und Farbe ergibt die Deckung,
    und bei der flachen Spielart ist der erste Faktor ueberall
    derselbe.

    KEIN GROESSENPAAR, wie bei der Rampe: ein Feld ohne Kante
    verschmiert beim Skalieren nicht."""
    alpha = np.ones((FLUT_GROESSE, FLUT_GROESSE))
    lum = np.ones_like(alpha)
    return alpha, lum


def flut():
    # Zeile 0 ist oben (siehe tga_schreiben). Die Mitte jedes Texels,
    # damit die oberste Zeile nicht genau 0 und die unterste nicht
    # genau 1 trifft -- ein Texel ist eine Flaeche, kein Punkt.
    y = (np.arange(FLUT_GROESSE) + 0.5) / FLUT_GROESSE
    rampe = np.power(y, FLUT_GAMMA)
    alpha = np.tile(rampe.reshape(-1, 1), (1, FLUT_GROESSE))
    lum = np.ones_like(alpha)
    return alpha, lum


if __name__ == "__main__":
    for g in GROESSEN:
        for art in ARTEN:
            alpha, lum = zeichnen(art, g)
            name = "%s%d.tga" % (art, g)
            tga_schreiben(name, alpha, lum)
            print("%-14s Deckung %5.1f%%  hellster %3d  dunkelster %3d"
                  % (name, 100.0 * alpha.mean(),
                     int(round(255 * lum[alpha > 0.99].max())),
                     int(round(255 * lum[alpha > 0.99].min()))))
    print("fertig: %d Arten x %d Groessen = %d Dateien"
          % (len(ARTEN), len(GROESSEN), len(ARTEN) * len(GROESSEN)))

    alpha, lum = flut()
    tga_schreiben(FLUT_NAME, alpha, lum)
    # DIE PROBE AUF DIE RAMPE, nicht nur auf die Datei: oben fast
    # nichts, unten fast alles, und in der Mitte deutlich unter der
    # Haelfte -- genau das macht den Namen lesbar.
    print("%-14s oben %3d  Mitte %3d  unten %3d  (Gamma %.1f)"
          % (FLUT_NAME, int(round(255 * alpha[0, 0])),
             int(round(255 * alpha[FLUT_GROESSE // 2, 0])),
             int(round(255 * alpha[-1, 0])), FLUT_GAMMA))

    alpha, lum = flaeche()
    tga_schreiben(FLAECHE_NAME, alpha, lum)
    # DIE PROBE AUF DIE GLEICHMAESSIGKEIT: oben, Mitte und unten
    # muessen DASSELBE sein -- das ist der ganze Unterschied zur
    # Rampe, und eine Datei, die hier drei verschiedene Zahlen zeigt,
    # waere eine zweite Rampe.
    print("%-14s oben %3d  Mitte %3d  unten %3d  (flach)"
          % (FLAECHE_NAME, int(round(255 * alpha[0, 0])),
             int(round(255 * alpha[FLUT_GROESSE // 2, 0])),
             int(round(255 * alpha[-1, 0]))))
