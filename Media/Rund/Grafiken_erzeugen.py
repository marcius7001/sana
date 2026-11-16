"""Erzeugt Sanas Masken für abgerundete Ecken und die Schlagschatten.

Aufruf (im Ordner Media/Rund):  python3 Grafiken_erzeugen.py
Braucht numpy. Die erzeugten Dateien liegen im Repo; neu erzeugen muss man
sie nur, wenn RADIUS_MAX, GROESSE, SCHATTEN oder VERSATZ sich ändern.

Format: Masken 32 x 32, Schatten 64 x 64 Texel, TGA unkomprimiert, 32 Bit,
Ursprung unten links -- das Format, das der Client ohne Umweg liest.

Benutzt werden die Dateien als NEUN-TEILE-GRAFIK auf einer MaskTexture:

    maske:SetTexture(datei, "CLAMP", "CLAMP")
    maske:SetTextureSliceMargins(r, r, r, r)
    maske:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched)

Der Client zeichnet eine Eckzelle so viele UI-Einheiten groß, wie der Rand
in Texeln angibt. Darum gibt es eine Datei je Radius: die Ecken behalten ihre
Form bei jeder Rahmengröße, gedehnt werden nur Kanten und Mitte. Das ist der
Unterschied zu einer einzelnen gestreckten Maske, aus der bei 300 x 60 ein
Oval wird.

    RundNN.tga   weisse Fläche mit Eckradius NN.
                 Als Maske: zeigt, was INNERHALB liegt.
    LochNN.tga   Loch mit Eckradius NN, außen deckend, mit einem Texel
                 deckendem Rand ringsum.
                 Als Maske: zeigt, was AUSSERHALB des Lochs liegt. Der
                 deckende Rand sorgt zusammen mit CLAMP dafür, dass auch
                 alles jenseits des Maskenrechtecks sichtbar bleibt.

Ein Ring (der 1-Pixel-Rand) entsteht aus BEIDEN zugleich auf derselben
Textur: Masken multiplizieren sich, also bleibt genau der Schnitt stehen --
innerhalb der Aussenform UND außerhalb des Lochs.

    SchattenRundNN.tga   weicher schwarzer Schatten um einen Kasten mit
                         Eckradius NN, nach unten versetzt. Innen LEER,
                         damit der Knopf selbst unverändert bleibt -- auch
                         ein halb durchsichtiger Hintergrund.
    SchattenEckig.tga    derselbe Schatten um einen ECKIGEN Kasten.

SchattenRund00.tga gibt es ABSICHTLICH NICHT: bei Radius 0 ist der Kasten
eckig, und das ist Texel für Texel SchattenEckig.tga. Zwei Namen für
dieselbe Grafik wären zwei Wahrheiten, von denen eine irgendwann wegläuft.
Kern/Aussehen.lua greift bei Radius 0 darum auf SchattenEckig.tga.

Der Schatten ist keine Maske, sondern eine gewöhnliche Textur -- aber
dieselbe Neun-Teile-Technik, damit die Ecken der Rundung folgen statt
mitgedehnt zu werden.

Die Zahlen hier müssen zu RADIUS_MAX, SCHATTEN und VERSATZ in
Kern/Aussehen.lua passen.
"""
import struct
import numpy as np

GROESSE = 32
RADIUS_MAX = 16     # groesster Radius mit eigener Datei
UEBER = 8           # Ueberabtastung je Achse, fuer glatte Kanten

# ---- Schatten ----
SCHATTEN = 7        # Breite des Schattens in UI-Einheiten
VERSATZ = 2         # so weit nach unten versetzt
AUSDEHNUNG = 1      # Schattenform ragt so weit ueber den Kasten hinaus
DECKKRAFT = 1.0     # staerkste Deckung; die Staerke setzt Lua per SetAlpha

# Randbreite der Neun-Teile-Grafik, je Seite, in Texeln:
#     rand = SCHATTEN + VERSATZ + radius
# Der Versatz zaehlt mit, weil die untere Kante um VERSATZ weiter nach
# aussen reicht als die obere -- und ein Neun-Teile-Rand ist auf allen
# vier Seiten gleich breit. Groesster Fall: 7 + 2 + 16 = 25.
#
# Die Datei muss also mehr als 2 * 25 = 50 Texel breit sein, sonst
# ueberlappen sich linker und rechter Rand und es bleibt keine Mitte zum
# Dehnen. 64 ist die naechste Zweierpotenz darueber (die Masken sind 32)
# und laesst im schlimmsten Fall ein Mittelband von 64 - 50 = 14 Texeln.
# Bei kleinem Radius ist der Rand schmaler und das Mittelband breiter;
# gedehnt wird es ohnehin, es genuegt also EIN Texel.
#
# Der Vorgänger hatte 48 bei Rand 19 (= 7 + 2 + 10, Radius hoechstens 10) und
# damit ein Mittelband von 10. Seine Dateien passen hier nicht: ab
# Radius 15 waere 2 * rand = 48 und die Mitte verschwunden.
SCHATTEN_GROESSE = 64


def tga_schreiben(name, alpha, grau=1.0):
    """alpha: Feld (höhe, breite) mit Werten 0..1, Zeile 0 = oben.
    grau: Grauwert der RGB-Kanäle -- 1.0 weiß (Masken), 0.0 schwarz
    (Schatten). Eine Maske liest nur den Alphakanal, ein Schatten wird
    wirklich gezeichnet und muss dunkel sein."""
    h, w = alpha.shape
    a = np.clip(np.round(alpha * 255), 0, 255).astype(np.uint8)
    g = int(np.clip(round(grau * 255), 0, 255))
    kopf = struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, w, h, 32, 8)
    roh = bytearray(kopf)
    for y in range(h - 1, -1, -1):          # Ursprung unten links
        for x in range(w):
            roh += bytes((g, g, g, a[y, x]))
    with open(name, "wb") as f:
        f.write(bytes(roh))


def abgerundet(hoehe, breite, x0, y0, x1, y1, r):
    """Deckung 0..1 eines Rechtecks [x0,x1] x [y0,y1] mit Eckradius r.

    Gerechnet wird UEBER-fach feiner und dann gemittelt -- das ist die
    Kantenglättung. Eine harte Schwelle gäbe Treppen."""
    ys = (np.arange(hoehe * UEBER) + 0.5) / UEBER
    xs = (np.arange(breite * UEBER) + 0.5) / UEBER
    X, Y = np.meshgrid(xs, ys)
    innen = (X >= x0) & (X <= x1) & (Y >= y0) & (Y <= y1)
    if r > 0:
        # Nächster Punkt des inneren Rechtecks, um das der Radius läuft.
        cx = np.clip(X, x0 + r, x1 - r)
        cy = np.clip(Y, y0 + r, y1 - r)
        innen &= (X - cx) ** 2 + (Y - cy) ** 2 <= r * r
    return innen.astype(np.float64).reshape(
        hoehe, UEBER, breite, UEBER).mean(axis=(1, 3))


def linienzug(punkte, strich):
    """Deckung 0..1 eines Linienzugs mit runden Enden und Ecken.

    punkte: Liste (x, y) in Texeln, Ursprung oben links.
    strich: Strichbreite in Texeln.

    Gerechnet wird als Abstandsfeld: ein Texel gehoert zum Strich, wenn
    sein Abstand zur naechsten Strecke hoechstens die halbe Breite ist.
    Das gibt runde Enden und runde Ecken geschenkt -- einen Linienzug
    Segment fuer Segment zu fuellen liesse an jeder Ecke eine Kerbe.
    UEBER-fach abgetastet und gemittelt, wie bei abgerundet()."""
    ys = (np.arange(GROESSE * UEBER) + 0.5) / UEBER
    xs = (np.arange(GROESSE * UEBER) + 0.5) / UEBER
    X, Y = np.meshgrid(xs, ys)
    nah = np.full(X.shape, np.inf)
    for (ax, ay), (bx, by) in zip(punkte, punkte[1:]):
        dx, dy = bx - ax, by - ay
        laenge = dx * dx + dy * dy
        if laenge == 0:
            t = np.zeros(X.shape)
        else:
            # Fusspunkt auf der Strecke, auf [0,1] geklemmt -- darum
            # runde Enden statt ueberstehender Geraden.
            t = np.clip(((X - ax) * dx + (Y - ay) * dy) / laenge, 0.0, 1.0)
        abstand = np.sqrt((X - (ax + t * dx)) ** 2 + (Y - (ay + t * dy)) ** 2)
        nah = np.minimum(nah, abstand)
    innen = nah <= strich / 2.0
    return innen.astype(np.float64).reshape(
        GROESSE, UEBER, GROESSE, UEBER).mean(axis=(1, 3))


def weichzeichnen(feld, sigma):
    """Trennbarer Gauss auf dem fein abgetasteten Feld."""
    radius = int(np.ceil(3 * sigma))
    k = np.exp(-0.5 * (np.arange(-radius, radius + 1) / sigma) ** 2)
    k /= k.sum()
    zeilen = np.apply_along_axis(
        lambda v: np.convolve(v, k, mode="same"), 1, feld)
    return np.apply_along_axis(
        lambda v: np.convolve(v, k, mode="same"), 0, zeilen)


def schatten(name, r):
    """Ein Schatten um einen Kasten mit Eckradius r.

    Gerechnet wird auf einer GROSSEN Fläche und danach in Ecken, Kanten
    und leere Mitte zerlegt: nur so sind die vier Kanten beim Dehnen
    exakt gleichförmig. Wer die Datei direkt in ihrer Endgröße rechnet,
    bekommt eine Kante, deren Helligkeit von der Entfernung zur Ecke
    abhängt -- und die sieht man beim Dehnen sofort.

    Gibt die Randbreite zurück, mit der Lua die Datei schneiden muss.
    """
    s, d = SCHATTEN, VERSATZ
    rand = s + d + r
    if 2 * rand >= SCHATTEN_GROESSE:
        raise ValueError(
            "Rand %d passt nicht in %d Texel -- SCHATTEN_GROESSE erhöhen"
            % (rand, SCHATTEN_GROESSE))
    gross = 2 * rand + 40

    # Der Kasten (= das Loch) sitzt so, dass ringsum der Rand bleibt und
    # er selbst um VERSATZ nach OBEN aus der Mitte rückt; der Schatten
    # liegt damit unter ihm. Zeile 0 ist oben, y wächst nach unten.
    kx0, ky0, kx1, ky1 = s, s - d, gross - s, gross - (s + d)
    # Die Schattenform: derselbe Kasten, um VERSATZ nach unten geschoben
    # und um AUSDEHNUNG größer.
    e = AUSDEHNUNG
    sx0, sy0, sx1, sy1 = kx0 - e, ky0 + d - e, kx1 + e, ky1 + d + e
    achse = (np.arange(gross * UEBER) + 0.5) / UEBER
    X, Y = np.meshgrid(achse, achse)
    form = (X >= sx0) & (X <= sx1) & (Y >= sy0) & (Y <= sy1)
    if r > 0:
        cx = np.clip(X, sx0 + r + e, sx1 - r - e)
        cy = np.clip(Y, sy0 + r + e, sy1 - r - e)
        form &= (X - cx) ** 2 + (Y - cy) ** 2 <= (r + e) ** 2
    # sigma = SCHATTEN / 3: bei drei Sigma ist der Gauss praktisch null,
    # der Schatten läuft also genau innerhalb seiner SCHATTEN Einheiten
    # aus.
    weich = weichzeichnen(form.astype(np.float64), sigma=(s / 3.0) * UEBER)
    weich = weich.reshape(gross, UEBER, gross, UEBER).mean(axis=(1, 3))
    loch = abgerundet(gross, gross, kx0, ky0, kx1, ky1, r)
    # Innen leer: der Knopf liegt darüber, und ein Schatten UNTER einem
    # halb durchsichtigen Hintergrund würde ihn abdunkeln.
    gross_alpha = DECKKRAFT * weich * (1.0 - loch)

    # Ecken aus den Ecken, Kanten aus der Mitte der jeweiligen Seite
    # (eine Zeile bzw. Spalte, breitgezogen), Mitte leer.
    g, m, G = SCHATTEN_GROESSE, rand, gross
    mitte = G // 2
    a = np.zeros((g, g))
    a[:m, :m] = gross_alpha[:m, :m]
    a[:m, g - m:] = gross_alpha[:m, G - m:]
    a[g - m:, :m] = gross_alpha[G - m:, :m]
    a[g - m:, g - m:] = gross_alpha[G - m:, G - m:]
    a[:m, m:g - m] = gross_alpha[:m, mitte][:, None]
    a[g - m:, m:g - m] = gross_alpha[G - m:, mitte][:, None]
    a[m:g - m, :m] = gross_alpha[mitte, :m][None, :]
    a[m:g - m, g - m:] = gross_alpha[mitte, G - m:][None, :]
    tga_schreiben(name, a, grau=0.0)
    return rand


if __name__ == "__main__":
    for r in range(RADIUS_MAX + 1):
        tga_schreiben("Rund%02d.tga" % r,
                      abgerundet(GROESSE, GROESSE, 0, 0, GROESSE, GROESSE, r))
        # Das Loch sitzt einen Texel innen, damit ringsum ein deckender
        # Rand bleibt.
        loch = abgerundet(GROESSE, GROESSE, 1, 1, GROESSE - 1, GROESSE - 1, r)
        tga_schreiben("Loch%02d.tga" % r, 1.0 - loch)
    print("fertig: %d Masken je Rund und Loch" % (RADIUS_MAX + 1))

    # ---- Die beiden Zeichen ----
    #
    # Sie sind KEINE Masken, sondern weisse Texturen: Lua faerbt sie
    # ueber SetVertexColor. Die Koordinaten stehen hier und nicht in
    # Lua -- eine Form gehoert dorthin, wo sie gezeichnet wird.
    #
    # Gezeichnet auf 32 x 32, benutzt werden sie bei 10 x 10. Die
    # Strichbreite ist darum grosszuegig: bei 3,5 Texeln bleibt nach
    # dem Verkleinern etwa ein Bildpunkt, und duenner verschwindet das
    # Zeichen auf dem Bildschirm.
    tga_schreiben("Haken.tga", linienzug([(6, 17), (13, 24), (26, 9)], 4.5))
    # Der Pfeil zeigt NACH UNTEN (aufklappen). Wer ihn nach oben
    # braucht, dreht die Textur in Lua -- eine zweite Datei waere
    # dieselbe Form unter zwei Namen.
    tga_schreiben("Pfeil.tga", linienzug([(7, 12), (16, 21), (25, 12)], 3.5))
    # Die KEHRE (0.127.1): "auf Vorgabe zurueck". Ein Pfeil nach links,
    # der hinten in einem Bogen umkehrt -- zwei Linienzuege, Schaft mit
    # Bogen und die Spitze, uebereinandergelegt.
    import math
    bogen = [(19 + 6.5 * math.cos(math.radians(-90 + 180 * i / 24.0)),
              18.5 + 6.5 * math.sin(math.radians(-90 + 180 * i / 24.0)))
             for i in range(25)]
    schaft = linienzug([(8, 12), (19, 12)] + bogen[1:] + [(10, 25)], 3.6)
    spitze = linienzug([(13, 5.5), (6.5, 12), (13, 18.5)], 3.6)
    tga_schreiben("Kehre.tga", np.maximum(schaft, spitze))
    print("fertig: Haken.tga, Pfeil.tga und Kehre.tga, %d x %d Texel"
          % (GROESSE, GROESSE))

    # Radius 0 ist SchattenEckig.tga -- siehe Kopf.
    print("Rand SchattenEckig: %d" % schatten("SchattenEckig.tga", 0))
    for r in range(1, RADIUS_MAX + 1):
        print("Rand SchattenRund%02d: %d"
              % (r, schatten("SchattenRund%02d.tga" % r, r)))
    print("fertig: %d Schattengrafiken, %d x %d Texel"
          % (RADIUS_MAX + 1, SCHATTEN_GROESSE, SCHATTEN_GROESSE))
