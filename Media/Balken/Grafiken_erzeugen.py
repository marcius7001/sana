"""Erzeugt Sanas eigene Balkentexturen (0.76.0).

Aufruf (im Ordner Media/Balken):  python3 Grafiken_erzeugen.py
Braucht numpy. Die erzeugten Dateien liegen im Repo; neu erzeugen muss
man sie nur, wenn sich eine Form aendert.

Format: 256 x 32 Texel, TGA unkomprimiert, 32 Bit, Ursprung unten links
-- dasselbe wie Media/Rund und Media/Dispel.

GRAUSTUFIG, ALPHA UEBERALL VOLL. Die Farbe kommt im Spiel aus der
Scheitelfarbe des Balkens (Klassenfarbe, Kraftfarbe ...) und wird
aufmultipliziert: Weiss in der Datei ist die volle Farbe, Grau
dunkelt sie ab. Darum ist keine Stelle heller als 1.0 und der hellste
Wert jeder Datei liegt nahe bei 1.0 -- sonst waere der ganze Balken
dunkler als "Glatt".

ZWEI GRUPPEN, und der Unterschied steht auch in Kern/Aussehen.lua
(BALKEN_EIGENE, Feld "kachelt"):

  * Neun aendern sich NUR VON OBEN NACH UNTEN. Sie lassen sich
    beliebig in die Breite ziehen, ohne dass etwas verzerrt.
  * Drei tragen ein MUSTER IN DER BREITE (Streifen, Rippen, Korn). Die
    muessen gekachelt werden. Ihre Periode teilt 256 (32, 8, 64), der
    rechte Rand schliesst also nahtlos an den linken an.

Die Zufallszahlen fuer Stahl und Korn haben einen festen Keim: zwei
Laeufe geben Byte fuer Byte dieselben Dateien.
"""
import struct
import numpy as np

H, W = 32, 256
Y = ((np.arange(H) + 0.5) / H)[:, None] * np.ones((1, W))   # 0 oben, 1 unten
SPALTE = np.arange(W)[None, :] * np.ones((H, 1))
ZEILE = np.arange(H)[:, None] * np.ones((1, W))


def sanft():        # oben heller, unten dunkler
    return 1.0 - 0.28 * Y


def matt():         # kaum Verlauf
    return 0.96 - 0.10 * Y


def glas():         # Glanz in der oberen Haelfte, harter Knick
    oben = 0.86 + 0.14 * np.clip(1 - Y / 0.48, 0, 1) ** 1.2
    unten = 0.74 - 0.10 * np.clip((Y - 0.48) / 0.52, 0, 1)
    return np.where(Y < 0.48, oben, unten)


def woelbung():     # wie ein runder Stab, hell in der oberen Mitte
    return 0.62 + 0.38 * np.cos((Y - 0.36) * np.pi * 0.95) ** 2


def kante():        # flach, helle Zeilen oben, dunkle unten
    g = np.full((H, W), 0.90)
    g[0:2, :] = 1.0
    g[2:4, :] = 0.95
    g[-3:, :] = 0.72
    g[-1:, :] = 0.60
    return g


def tal():          # Mitte hell, Raender dunkler
    return 0.70 + 0.30 * np.sin(Y * np.pi) ** 0.8


def glut():         # umgekehrt: unten hell, oben dunkel
    return 0.72 + 0.28 * Y ** 1.3


def stahl():        # gebuerstet: feine waagerechte Zeilen
    z = np.random.default_rng(7).normal(0, 0.035, (H, 1)) * np.ones((1, W))
    return 0.95 - 0.22 * Y + z


def band():         # zwei Stufen ohne Glanz
    return np.where(Y < 0.5, 0.98 - 0.06 * Y, 0.84 - 0.12 * (Y - 0.5))


def streifen():     # schraege Streifen, Periode 32
    d = ((SPALTE + ZEILE) % 32) / 32.0
    s = 0.5 + 0.5 * np.clip(np.sin(d * 2 * np.pi) * 3, -1, 1)
    return (0.84 + 0.12 * s) * (1.0 - 0.16 * Y)


def rippen():       # senkrechte Rippen, Periode 8
    d = (SPALTE % 8) / 8.0
    return (0.82 + 0.16 * np.sin(d * np.pi) ** 0.6) * (1.0 - 0.18 * Y)


def korn():         # feines Korn, Periode 64
    n = np.random.default_rng(11).normal(0, 0.045, (H, 64))
    return 0.93 - 0.20 * Y + np.tile(n, (1, W // 64))


# Die Namen sind die DATEINAMEN (ohne Umlaut); wie eine Textur in der
# Auswahl heisst, steht in Kern/Aussehen.lua.
FORMEN = [
    ("Sanft", sanft), ("Matt", matt), ("Glas", glas),
    ("Woelbung", woelbung), ("Kante", kante), ("Tal", tal),
    ("Glut", glut), ("Stahl", stahl), ("Band", band),
    ("Streifen", streifen), ("Rippen", rippen), ("Korn", korn),
]


def schreibe(pfad, grau):
    g = (np.clip(grau, 0.0, 1.0) * 255 + 0.5).astype(np.uint8)
    h, w = g.shape
    # BGRA, und die ZEILEN UMGEDREHT: Ursprung unten links.
    bgra = np.dstack([g, g, g, np.full_like(g, 255)])[::-1]
    with open(pfad, "wb") as f:
        f.write(struct.pack("<BBBHHBHHHHBB",
                            0, 0, 2, 0, 0, 0, 0, 0, w, h, 32, 8))
        f.write(bgra.tobytes())


if __name__ == "__main__":
    for name, form in FORMEN:
        schreibe(name + ".tga", form())
        print(name + ".tga")
