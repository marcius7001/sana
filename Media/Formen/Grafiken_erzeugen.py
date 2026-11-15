"""Erzeugt die fuenf Formen des Buff-Indikators (0.115.0).

Aufruf (im Ordner Media/Formen):  python3 Grafiken_erzeugen.py
Braucht numpy.

Quadrat, Kreis, Raute, Dreieck, Stern -- je 32 x 32 Texel, heller Kern
und dunkle Kante. GRAUSTUFIG wie die Entfernarten: SetVertexColor
multipliziert, der Kern nimmt die gewaehlte Farbe an, die Kante bleibt
dunkel und haelt die Form auch auf einem gleichfarbigen Lebensbalken
lesbar.

Format wie Media/Dispel: TGA unkomprimiert, 32 Bit BGRA, Ursprung unten
links. Gerechnet als Abstandsfeld mit vierfacher Ueberabtastung.
"""
import math
import struct
import numpy as np

N = 32          # Kantenlaenge in Texeln
UE = 4          # Ueberabtastung
KANTE = 0.075   # Breite der dunklen Kante (Anteil der halben Kantenlaenge)
KERN = 1.0
DUNKEL = 0.12


def tga_schreiben(name, alpha, lum):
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


def vieleck(punkte):
    """Abstandsfeld eines Vielecks: negativ innen. y zeigt nach OBEN."""
    def feld(x, y):
        d = np.full(x.shape, 1e9)
        innen = np.zeros(x.shape, dtype=bool)
        n = len(punkte)
        for i in range(n):
            ax, ay = punkte[i]
            bx, by = punkte[(i + 1) % n]
            ex, ey = bx - ax, by - ay
            wx, wy = x - ax, y - ay
            t = np.clip((wx * ex + wy * ey) / (ex * ex + ey * ey), 0, 1)
            d = np.minimum(d, np.hypot(wx - ex * t, wy - ey * t))
            kreuzt = ((ay > y) != (by > y)) & (
                x < (bx - ax) * (y - ay) / (by - ay + 1e-12) + ax)
            innen ^= kreuzt
        return np.where(innen, -d, d)
    return feld


def stern():
    p = []
    for i in range(10):
        r = 0.92 if i % 2 == 0 else 0.42
        w = math.pi / 2 + i * math.pi / 5
        p.append((r * math.cos(w), r * math.sin(w) - 0.04))
    return vieleck(p)


FORMEN = {
    "Quadrat": vieleck([(-0.86, -0.86), (0.86, -0.86), (0.86, 0.86), (-0.86, 0.86)]),
    "Kreis": lambda x, y: np.hypot(x, y) - 0.9,
    "Raute": vieleck([(0, -0.94), (0.94, 0), (0, 0.94), (-0.94, 0)]),
    "Dreieck": vieleck([(-0.92, -0.8), (0.92, -0.8), (0, 0.86)]),
    "Stern": stern(),
}


def zeichnen(feld):
    m = N * UE
    k = (np.arange(m) + 0.5) / m * 2 - 1
    x, y = np.meshgrid(k, -k)           # Zeile 0 = oben
    d = feld(x, y)
    alpha = (d <= 0).astype(float)
    lum = np.where(d <= -KANTE, KERN, DUNKEL)
    # Vormultipliziert mitteln, damit die Kante nicht ausblutet.
    a = alpha.reshape(N, UE, N, UE).mean(axis=(1, 3))
    la = (lum * alpha).reshape(N, UE, N, UE).mean(axis=(1, 3))
    l = np.where(a > 0, la / np.maximum(a, 1e-9), KERN)
    return a, l


if __name__ == "__main__":
    for name, feld in FORMEN.items():
        a, l = zeichnen(feld)
        tga_schreiben(name + ".tga", a, l)
        print(name, "geschrieben")
