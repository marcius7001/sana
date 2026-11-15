"""Erzeugt den Zierrahmen "Goldkette" (0.120.1, zweite Fassung).

Aufruf (im Ordner Media/Zier):  python3 Kette_erzeugen.py
Braucht numpy und Pillow.

Vorlage war ein Foto des Nutzers: eine fein gedrehte, duenne Goldkette.
NACHEMPFUNDEN, nicht eingebaut. Die erste Fassung (0.120.0) war zu grob
und zu rund: "die Ecken duerfen ruhig spitzer sein und die Kette noch
viel feiner ausarbeiten ... es darf schon fast fotorealistisch sein".
Gewaehlt wurde aus drei Entwuerfen "C": lang gezogene Windungen.

WAS GERECHNET WIRD: ein gedrehter Strang als Zylinder, auf dem die
Rillen schraeg umlaufen (darum verkuerzen sie sich zum Rand hin wie bei
einer echten Kordel), je Strang zwei Draehte; daraus Normalen, daraus
eine Spiegelung des Lichts wie an Metall, Schatten in den Rillen und ein
weicher Schlagschatten.

DAS FORMAT: 128 x 128, ZWEI TEXEL JE EINHEIT (Kern/Aussehen.ZIER_FEIN).
Der Client kann den Schnittrand nicht skalieren (kein
SetTextureSliceScale in SimpleTextureBaseAPIDocumentation.lua, forever);
Rahmen/Indikator zeichnet die Kette darum auf einem halb skalierten
Unterrahmen, mit Schnittrand 40 Texel = 20 Einheiten wie bei den
anderen.

DIE KANTE WIRD GEKACHELT (SetTextureSliceMode, Tiled). Damit das
nahtlos geht, macht die Kette auf dem Kantenstueck (24 Einheiten) und
um jede Ecke eine GANZE Zahl von Windungen: Windung 6 -> 4 je
Kantenstueck; um die Ecke 5, daraus folgt der Abstand der Mittellinie
vom Rand (siehe rendern).
"""
import math
import os
import struct

import numpy as np
from PIL import Image, ImageFilter

HIER = os.path.dirname(os.path.abspath(__file__))
K = 2            # Texel je Einheit
RANDU = 20.0     # Schnittrand in Einheiten
NU = 64.0        # Kantenlaenge in Einheiten

def linie(x, y, c, r):
    n = NU; m = n / 2
    ex = c + r; gerade = n - 2 * ex; bogen = math.pi / 2 * r
    fx = np.where(x > m, n - x, x); fy = np.where(y > m, n - y, y)
    in_ecke = (fx < ex) & (fy < ex)
    d_ecke = r - np.hypot(fx - ex, fy - ex)
    d_w = fy - c; d_s = fx - c
    waag = (~in_ecke) & (d_w <= d_s)
    d = np.where(in_ecke, d_ecke, np.where(waag, d_w, d_s))
    rechts, unten = x > m, y > m
    mx = np.where(rechts, n - ex, ex); my = np.where(unten, n - ex, ex)
    w = np.arctan2(y - my, x - mx)
    start = np.where(rechts & ~unten, -math.pi / 2, np.where(rechts & unten, 0.0,
            np.where(~rechts & unten, math.pi / 2, math.pi)))
    dw = np.mod(w - start, 2 * math.pi)
    nr = np.where(rechts & ~unten, 0, np.where(rechts & unten, 1, np.where(~rechts & unten, 2, 3)))
    s_ecke = gerade + nr * (gerade + bogen) + dw * r
    s_g = np.where(waag, np.where(unten, 2 * (gerade + bogen) + (n - ex - x), x - ex),
                   np.where(rechts, (gerade + bogen) + (y - ex), 3 * (gerade + bogen) + (n - ex - y)))
    return d, np.where(in_ecke, s_ecke, s_g)

def rendern(P, R, r_ecke, m, K=2, UE=6, schraeg=0.62, rille=0.42, draht=0.16):
    # Mittellinie so legen, dass die Ecke genau m Windungen fasst.
    c = RANDU - (m * P + (2 - math.pi / 2) * r_ecke) / 2
    assert abs(24 / P - round(24 / P)) < 1e-9 and c - R > 0.3, (c, R)
    N = int(NU * K * UE)
    q = (np.arange(N) + 0.5) / (K * UE)
    x, y = np.meshgrid(q, q)
    t, s = linie(x, y, c, r_ecke)
    tt = np.clip(t / R, -1, 1)
    th = np.arcsin(tt)
    u = s / P + schraeg * th / math.pi * 2
    f = u - np.floor(u)
    b = np.sqrt(np.clip(1 - (2 * f - 1) ** 2, 0, 1))          # Strang
    f2 = 2 * u - np.floor(2 * u)
    b2 = np.sqrt(np.clip(1 - (2 * f2 - 1) ** 2, 0, 1))        # zwei Draehte je Strang
    rad = R * (1 - rille * (1 - b) - draht * (1 - b2) * b)
    innen = np.abs(t) < rad
    H = np.where(innen, np.sqrt(np.clip(rad ** 2 - t ** 2, 0, None)), 0.0)
    h = 1.0 / (K * UE)
    Hy, Hx = np.gradient(H, h)
    nz = 1 / np.sqrt(Hx ** 2 + Hy ** 2 + 1)
    nx, ny = -Hx * nz, -Hy * nz
    # Spiegelung der Blickrichtung (0,0,1)
    rx, ry, rz = 2 * nz * nx, 2 * nz * ny, 2 * nz * nz - 1
    def lobe(L, p):
        L = np.array(L, float); L /= np.linalg.norm(L)
        return np.clip(rx * L[0] + ry * L[1] + rz * L[2], 0, 1) ** p
    haupt = (-0.50, -0.62, 0.60)
    I = 0.30 + 0.75 * lobe(haupt, 1.4) + 1.10 * lobe(haupt, 7) \
        + 0.45 * lobe((0.7, 0.3, 0.5), 3) + 0.25 * np.clip(-ry, 0, 1)
    glanz = lobe(haupt, 60)
    ao = (0.30 + 0.70 * b ** 1.5) * (0.60 + 0.40 * b2) * (0.50 + 0.50 * np.sqrt(np.clip(1 - tt ** 2, 0, 1)))
    gold = np.array([1.00, 0.80, 0.34]); tief = np.array([0.36, 0.19, 0.03])
    Ia = np.clip(I * ao, 0, 1.4)[..., None]
    farbe = tief * (1 - np.clip(Ia, 0, 1)) * 0.7 + gold * np.clip(Ia, 0, 1) + np.array([1.0, 0.93, 0.62]) * np.clip(Ia - 1, 0, 1) * 0.6
    farbe += np.array([1.0, 0.96, 0.82]) * (glanz * ao)[..., None] * 0.85
    farbe = np.clip(farbe, 0, 1)
    a = innen.astype(float)
    # Schatten: weich, nach rechts unten
    sch = Image.fromarray((a * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.55 * K * UE))
    v = int(round(0.6 * K * UE))
    sch = np.roll(np.roll(np.asarray(sch) / 255.0, v, 0), v, 1) * 0.55
    aus_a = a + sch * (1 - a)
    aus = np.where(aus_a[..., None] > 0, farbe * a[..., None] / np.maximum(aus_a, 1e-6)[..., None], 0)
    bild = np.dstack([aus, aus_a])
    im = Image.fromarray((np.clip(bild, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA")
    return im.resize((int(NU * K), int(NU * K)), Image.LANCZOS), c


def schreiben(name, im):
    b8 = np.asarray(im)
    n = b8.shape[0]
    bgra = b8[::-1, :, [2, 1, 0, 3]]
    with open(os.path.join(HIER, name + ".tga"), "wb") as fh:
        fh.write(struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, n, n, 32, 8))
        fh.write(bgra.tobytes())
    return b8


if __name__ == "__main__":
    WINDUNG = 6.0
    im, c = rendern(P=WINDUNG, R=1.95, r_ecke=2.6, m=5, K=K, schraeg=0.9, draht=0.22)
    b8 = schreiben("Goldkette", im).astype(int)
    print("Goldkette.tga %d x %d, Mittellinie %.2f Einheiten vom Rand" % (b8.shape[1], b8.shape[0], c))
    # Naht pruefen: das Kantenstueck muss nach einer Windung wiederkehren.
    r, p = int(RANDU * K), int(WINDUNG * K)
    oben = b8[0:r, r:b8.shape[1] - r]
    naht = np.abs(oben[:, :p] - oben[:, p:2 * p]).max()
    links = b8[r:b8.shape[0] - r, 0:r]
    naht2 = np.abs(links[:p] - links[p:2 * p]).max()
    print("Naht: groesste Abweichung nach einer Windung oben %d, links %d (von 255)" % (naht, naht2))
