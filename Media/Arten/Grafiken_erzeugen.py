"""Erzeugt Sanas eigene Symbole fuer die zehn Indikatorarten.

Aufruf (im Ordner Media/Arten):  python3 Grafiken_erzeugen.py
Braucht numpy. Die erzeugten Dateien liegen im Repo; neu erzeugen muss
man sie nur, wenn an den Zahlen oder Formen hier etwas geaendert wird.

Gebaut nach dem Muster von Media/Dispel/Grafiken_erzeugen.py: dasselbe
TGA-Format, dieselbe Ueberabtastung, derselbe Schreiber, dieselbe Art,
Formen als Abstandsfelder zu rechnen.

WOFUER SIE DA SIND
---------------------------------------------------------------------
Die Indikatorenliste des Designers zeigte bis 0.23.0 je Eintrag ZWEI
Textzeilen: die Kennung oben, darunter "Text - Name der Charakter".
Der Fehlerbericht des Nutzers dazu lautete "die Liste mit den
aktivierten Indikatoren ist unformatiert". Seit 0.24.0 ist eine Zeile
20 hoch und traegt rechts ein 16er Symbol fuer die ART -- so macht es
der eigene Vorgänger in derselben Liste
(dort: typeIcon, 16 x 16,
RIGHT -2).

WARUM EIGENE DATEIEN UND KEIN ATLAS
---------------------------------------------------------------------
Es gibt in den beiden Quellbaeumen keinen Atlas, der "Text", "Flaeche",
"Rahmen" und "Auren" unterscheidbar zeigt -- und ein Atlasname, der nur
in EINEM Baum vorkommt, ist fuer Sana unbrauchbar (Midnight UND
Forever). Fuer einen Dateipfad gibt es ausserdem keine Existenzpruefung
(C_Texture.GetAtlasInfo gilt nur fuer Atlanten): ein Pfad, den es nicht
gibt, wirft nicht, die Flaeche bleibt leer. Also eigene Dateien, und
ein Trockenlauf sieht nach, dass sie im Repo liegen.

WARUM GRAUSTUFIG
---------------------------------------------------------------------
Wie bei den Entfernarten: R = G = B in jedem Texel. SetVertexColor
multipliziert, und was grau ist, nimmt jeden Farbton an -- die Liste
blendet das Symbol eines ABGESCHALTETEN Indikators ab, und sie faerbt
das Symbol des gewaehlten heller. Eine Farbe in der Datei waere eine
zweite Wahrheit darueber.

Format: 32 x 32 UND 64 x 64 Texel, TGA unkomprimiert, 32 Bit, Ursprung
unten links.
"""
import struct
import numpy as np

GROESSEN = (32, 64)
UEBER = 8

# Anteile der Kantenlaenge, damit 32 und 64 GLEICH aussehen.
RAND_ANTEIL = 1.0 / 16.0
SAUM_ANTEIL = 1.0 / 16.0

LUM_OBEN = 1.00
LUM_UNTEN = 0.62
RAND_LUM = 0.14

# Die sieben Arten. Die Namen sind Sanas eigene Schluessel aus
# Rahmen/Indikator.ARTEN und zugleich die Dateinamen -- EINE Wahrheit:
# Oberflaeche/Designer.lua baut den Pfad aus demselben Wort.
ARTEN = ("text", "symbol", "kasten", "rahmen", "auren", "faehigkeiten",
         "heilvorschau", "ressourcen", "punkte", "lebensbalken")


def tga_schreiben(name, alpha, lum):
    """alpha, lum: Felder (hoehe, breite) mit Werten 0..1, Zeile 0 = oben."""
    h, w = alpha.shape
    a = np.clip(np.round(alpha * 255), 0, 255).astype(np.uint8)
    g = np.clip(np.round(lum * 255), 0, 255).astype(np.uint8)
    kopf = struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, w, h, 32, 8)
    roh = bytearray(kopf)
    for y in range(h - 1, -1, -1):
        for x in range(w):
            v = int(g[y, x])
            roh += bytes((v, v, v, int(a[y, x])))
    with open(name, "wb") as f:
        f.write(bytes(roh))


# -------------------------------------------------
# Abstandsfelder: negativ innen, null auf der Kante, positiv aussen,
# in Texeln gemessen. Vereinigung ist min, Schnitt ist max, und der
# Betrag des Gradienten ist nahe der Kante etwa 1 -- nur dann ist der
# Saum ueberall gleich dick.
# -------------------------------------------------
def f_rbox(X, Y, x0, y0, x1, y1, r=0.0):
    """Rechteck mit runden Ecken. r = 0 gibt das scharfe Rechteck.

    Die uebliche Form: Abstand zur geschrumpften Mitte, danach den
    Radius abgezogen. Mit max(dx, dy) < 0 im Inneren stimmt auch der
    NEGATIVE Abstand -- und den braucht der Saum."""
    cx, cy = 0.5 * (x0 + x1), 0.5 * (y0 + y1)
    hx, hy = 0.5 * (x1 - x0) - r, 0.5 * (y1 - y0) - r
    dx = np.abs(X - cx) - hx
    dy = np.abs(Y - cy) - hy
    return (np.hypot(np.maximum(dx, 0.0), np.maximum(dy, 0.0))
            + np.minimum(np.maximum(dx, dy), 0.0) - r)


def f_ring(X, Y, x0, y0, x1, y1, dicke, r=0.0):
    """Rechteckiger Ring: innen hohl. Schnitt aus "im aeusseren
    Rechteck" und "nicht im inneren" -- also max(aussen, -innen)."""
    aussen = f_rbox(X, Y, x0, y0, x1, y1, r)
    innen = f_rbox(X, Y, x0 + dicke, y0 + dicke, x1 - dicke, y1 - dicke,
                   max(0.0, r - dicke))
    return np.maximum(aussen, -innen)


# -------------------------------------------------
# Die sieben Formen
#
# Jede bekommt die Kantenlaenge g und das Rechteck [rand, g - rand],
# in dem sie liegen darf. Unterscheidbar bei 16 Bildpunkten ist die
# Bedingung -- darum keine feinen Linien und keine Schrift.
# -------------------------------------------------
def form_text(X, Y, g, rand):
    """Drei Zeilen, die unterste kuerzer -- ein Absatz."""
    a, b = rand, g - rand
    breite = b - a
    dicke = breite * 0.17
    luft = (breite - 3.0 * dicke) / 2.0
    f = None
    for i, anteil in enumerate((1.00, 0.84, 0.55)):
        y0 = a + i * (dicke + luft)
        zeile = f_rbox(X, Y, a, y0, a + breite * anteil, y0 + dicke,
                       dicke * 0.35)
        f = zeile if f is None else np.minimum(f, zeile)
    return f


def form_symbol(X, Y, g, rand):
    """Gefuelltes Quadrat mit runden Ecken -- ein Zaubersymbol."""
    return f_rbox(X, Y, rand, rand, g - rand, g - rand, (g - 2 * rand) * 0.22)


def form_kasten(X, Y, g, rand):
    """Breite gefuellte Leiste -- eine FLAECHE, kein Symbol.

    Deutlich flacher als form_symbol, sonst waeren die beiden bei 16
    Bildpunkten dasselbe Bild."""
    hoehe = (g - 2 * rand) * 0.60
    mitte = g * 0.5
    return f_rbox(X, Y, rand, mitte - hoehe / 2.0, g - rand,
                  mitte + hoehe / 2.0, hoehe * 0.18)


def form_rahmen(X, Y, g, rand):
    """Quadratischer Ring -- nur der Rand."""
    dicke = (g - 2 * rand) * 0.20
    return f_ring(X, Y, rand, rand, g - rand, g - rand, dicke,
                  (g - 2 * rand) * 0.14)


def form_auren(X, Y, g, rand):
    """Drei Kaestchen nebeneinander -- eine Reihe Aurensymbole.

    GEMESSEN AN DER ANZEIGEGROESSE und nicht am Entwurf: bei 0,28
    Kantenlaenge und 16 Bildpunkten zerfielen die drei zu Punkten, und
    die Leiste von form_kasten war bei 0,46 kaum von der untersten
    Textzeile zu unterscheiden. Beides erst am gerenderten 16er Bild
    gesehen, nicht am 64er."""
    a, b = rand, g - rand
    breite = b - a
    kante = breite * 0.30
    luft = (breite - 3.0 * kante) / 2.0
    mitte = g * 0.5
    f = None
    for i in range(3):
        x0 = a + i * (kante + luft)
        k = f_rbox(X, Y, x0, mitte - kante / 2.0, x0 + kante,
                   mitte + kante / 2.0, kante * 0.22)
        f = k if f is None else np.minimum(f, k)
    return f


def form_faehigkeiten(X, Y, g, rand):
    """Ein Quadrat links, daneben eine TEILGEFUELLTE Leiste.

    Das Quadrat ist das Zaubersymbol, die Leiste der Balken. Die Luecke
    rechts ist das Unterscheidungsmerkmal: ohne sie waere das Bild bei
    16 Bildpunkten von form_kasten (durchgehende Leiste) kaum zu
    trennen, und das Quadrat allein saehe aus wie form_auren mit einem
    Kaestchen zu wenig.

    DIESELBE HOEHE WIE form_kasten (0,60), damit beide als "Flaeche"
    erkennbar bleiben und sich nur im Inhalt unterscheiden."""
    hoehe = (g - 2 * rand) * 0.60
    mitte = g * 0.5
    y0, y1 = mitte - hoehe / 2.0, mitte + hoehe / 2.0
    a, b = rand, g - rand
    luft = (b - a) * 0.08

    symbol = f_rbox(X, Y, a, y0, a + hoehe, y1, hoehe * 0.18)
    balken = f_rbox(X, Y, a + hoehe + luft, y0,
                    a + hoehe + luft + (b - a - hoehe - luft) * 0.68, y1,
                    hoehe * 0.18)
    return np.minimum(symbol, balken)


def form_heilvorschau(X, Y, g, rand):
    """Eine Leiste und ein PLUS daneben — der Balken und das, was
    hinzukommt.

    DER ERSTE ENTWURF WAR ZWEI LEISTEN NEBENEINANDER und ist am
    gerenderten 16er Bild gescheitert: von form_faehigkeiten (Quadrat
    plus Leiste) war er nicht zu unterscheiden, beides las sich als
    "Block plus Block". Das Plus ist bei 16 Bildpunkten eindeutig und
    sagt zugleich, worum es geht.

    Dieselbe Leistenhoehe wie form_kasten (0,60); das Plus ist so
    hoch wie die Leiste und sitzt rechts daneben."""
    hoehe = (g - 2 * rand) * 0.60
    mitte = g * 0.5
    y0, y1 = mitte - hoehe / 2.0, mitte + hoehe / 2.0
    a, b = rand, g - rand
    breite = b - a
    luft = breite * 0.08

    plusMass = hoehe
    leisteB = breite - plusMass - luft
    leiste = f_rbox(X, Y, a, y0, a + leisteB, y1, hoehe * 0.18)

    # Das Plus: zwei gekreuzte Balken, jeder ein Drittel so dick wie
    # das Quadrat hoch ist. Duenner zerfaellt es beim Verkleinern.
    px0 = a + leisteB + luft
    dicke = plusMass / 3.0
    quer = f_rbox(X, Y, px0, mitte - dicke / 2.0, px0 + plusMass,
                  mitte + dicke / 2.0, 0.0)
    hoch = f_rbox(X, Y, px0 + plusMass / 2.0 - dicke / 2.0, y0,
                  px0 + plusMass / 2.0 + dicke / 2.0, y1, 0.0)
    return np.minimum(leiste, np.minimum(quer, hoch))


def form_ressourcen(X, Y, g, rand):
    """Eine SCHMALE Leiste am UNTEREN Rand -- der Primaerbalken, so wie
    er am Knopf sitzt.

    Zwei Unterschiede zu form_kasten, und beide sind noetig: halb so
    dick (0,30 statt 0,60) UND unten statt mittig. Nur eines von
    beiden reichte bei 16 Bildpunkten nicht -- eine mittige duenne
    Leiste war von der untersten Textzeile kaum zu trennen, eine dicke
    unten von form_kasten nicht.

    Ueber die ganze Breite und VOLL: der Balken steht im Spiel meist
    voll, und eine Luecke rechts ist schon das Merkmal von
    form_faehigkeiten."""
    hoehe = (g - 2 * rand) * 0.30
    # Y WAECHST NACH UNTEN (Zeile 0 ist oben, siehe tga_schreiben) --
    # "unten" heisst darum g - rand - hoehe bis g - rand und nicht
    # rand bis rand + hoehe. Beim ersten Versuch sass die Leiste oben,
    # und am gerenderten 16er Bild war das sofort zu sehen.
    return f_rbox(X, Y, rand, g - rand - hoehe, g - rand, g - rand,
                  hoehe * 0.25)


def form_punkte(X, Y, g, rand):
    """VIER senkrechte Striche in voller Hoehe -- die Punkteleiste.

    Senkrecht und nicht waagerecht: waagerecht waere es form_text,
    quadratisch waere es form_auren. Vier und nicht fuenf: bei 16
    Bildpunkten bleiben nach dem Rand 14 uebrig, und fuenf Striche mit
    vier Luecken kaemen auf unter zwei Bildpunkte je Strich -- das
    zerfaellt beim Verkleinern. Vier traegt noch."""
    a, b = rand, g - rand
    breite = b - a
    n = 4
    dicke = breite * 0.17
    luft = (breite - n * dicke) / (n - 1)
    f = None
    for i in range(n):
        x0 = a + i * (dicke + luft)
        strich = f_rbox(X, Y, x0, a, x0 + dicke, b, dicke * 0.30)
        f = strich if f is None else np.minimum(f, strich)
    return f


def form_lebensbalken(X, Y, g, rand):
    """Ein hoher, breiter Block, der nur knapp zwei Drittel der Breite
    einnimmt -- die Flaeche des Knopfes, teilweise gefuellt.

    ERSTER ENTWURF WAR EIN RAHMEN MIT FUELLUNG DARIN und ist am
    gerenderten 16er Bild gescheitert: der Ring zerfiel, und uebrig
    blieb ein Punkt in der Mitte. Dasselbe Lehrstueck wie bei
    form_auren 0.24.0 -- gemessen wird an der Anzeigegroesse.

    Jetzt nur ein Block, und er unterscheidet sich von form_kasten in
    BEIDEN Achsen, gegenlaeufig: deutlich hoeher (0,82 statt 0,60) und
    deutlich schmaler (0,62 statt voll). Hoch heisst "das ist die
    Flaeche selbst", die Luecke rechts heisst "ein Balken, der nicht
    voll steht"."""
    hoehe = (g - 2 * rand) * 0.88
    mitte = g * 0.5
    y0, y1 = mitte - hoehe / 2.0, mitte + hoehe / 2.0
    a, b = rand, g - rand
    # 0,52 und nicht 0,62: bei 0,62 war der Block dem Quadrat von
    # form_symbol zu aehnlich (beides "ein Klotz"). Hochkant ist das
    # Merkmal -- hoeher als breit, und form_symbol ist quadratisch.
    return f_rbox(X, Y, a, y0, a + (b - a) * 0.52, y1,
                  (g - 2 * rand) * 0.10)


FORMEN = {
    "text": form_text,
    "symbol": form_symbol,
    "kasten": form_kasten,
    "rahmen": form_rahmen,
    "auren": form_auren,
    "faehigkeiten": form_faehigkeiten,
    "heilvorschau": form_heilvorschau,
    "ressourcen": form_ressourcen,
    "punkte": form_punkte,
    "lebensbalken": form_lebensbalken,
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

    # Der Gradient laeuft durch das ERLAUBTE RECHTECK, nicht durch die
    # Form: dann laufen alle fuenf Symbole durch denselben Verlauf und
    # sehen zusammengehoerig aus.
    t = np.clip((Y - rand) / (g - 2.0 * rand), 0.0, 1.0)
    lum = LUM_OBEN + (LUM_UNTEN - LUM_OBEN) * t
    lum = np.where(imSaum, RAND_LUM, lum)

    deckung = innen.astype(np.float64)
    a_fein = deckung.reshape(g, UEBER, g, UEBER).mean(axis=(1, 3))
    l_fein = (lum * deckung).reshape(g, UEBER, g, UEBER).mean(axis=(1, 3))
    lum_grob = np.where(a_fein > 0.0, l_fein / np.maximum(a_fein, 1e-12), 0.0)

    # Die Luft ringsum ist Bedingung, nicht Bitte: der Client filtert
    # bilinear, und eine Form, die den Dateirand beruehrt, schmiert
    # beim Verkleinern darueber. GEMESSEN statt beim Entwerfen
    # nachgerechnet -- bei einem runden Eck zaehlt der Radius ueber den
    # Eckpunkt hinaus, und das vergisst man.
    r = int(np.ceil(rand)) - 1
    if r >= 0:
        aussen = a_fein.copy()
        aussen[r + 1:g - r - 1, r + 1:g - r - 1] = 0.0
        if aussen.max() > 0.0:
            raise ValueError(
                "%s bei %d: die Form ragt in die Luft am Rand (%.3f)"
                % (art, g, aussen.max()))
    return a_fein, lum_grob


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
