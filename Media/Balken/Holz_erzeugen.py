"""Erzeugt die Balkentextur "Holz" (0.124.0).

Aufruf (im Ordner Media/Balken):  python3 Holz_erzeugen.py
Braucht numpy und Pillow.

Vorlage war ein Bild des Nutzers ("hier noch eine schoene Textur fuer
Balken"): ein Brett mit welliger Maserung und Astaugen. NACHEMPFUNDEN und
gerechnet, nicht das Bild selbst. Aus zwei Fassungen gewaehlt: "A", grau --
nur die Maserung als Hell-Dunkel, damit Klassenfarbe, Farbverlauf und eigene
Farbe sie toenen wie jede andere Balkentextur. (Braun gemalt saehe sie nur
mit weisser Balkenfarbe nach Holz aus.)

DAS FORMAT wie alle in diesem Ordner: 256 x 32, grau, deckend, der hellste
Wert nahe Weiss. Sie KACHELT mit der ganzen Breite: der Verzug der Fasern
besteht nur aus ganzen Wellen ueber 256 Texel, die Astaugen rechnen ueber
den Rand hinweg.
"""
import math
import os
import struct

import numpy as np
from PIL import Image

HIER = os.path.dirname(os.path.abspath(__file__))
B, H, UE = 256, 32, 4

def holz(saat=5, knoten=3, wellig=1.0):
    rng = np.random.default_rng(saat)
    x = (np.arange(B * UE) + 0.5) / UE
    y = (np.arange(H * UE) + 0.5) / UE
    X, Y = np.meshgrid(x, y)
    # Verzug: nur ganze Wellenzahlen ueber die Breite -> nahtlos
    v = Y.copy()
    for n in (1, 2, 3, 5):
        v += wellig * rng.uniform(0.3, 1.1) / n ** 0.6 * np.sin(2 * math.pi * n * X / B + rng.uniform(0, 6.28))
    # Astaugen: die Fasern weichen aus
    for _ in range(knoten):
        kx, ky = rng.uniform(0, B), rng.uniform(6, H - 6)
        dx = (X - kx + B / 2) % B - B / 2
        r2 = (dx / 9.0) ** 2 + ((Y - ky) / 3.0) ** 2
        v += np.sign(Y - ky + 1e-6) * 2.4 * np.exp(-r2)
    # Jahresringe: unregelmaessige Baender quer zur Faser
    prof = rng.normal(size=4096)
    k = np.exp(-0.5 * (np.arange(-60, 61) / 14.0) ** 2)
    breit = np.convolve(np.concatenate([prof] * 3), k / k.sum(), "same")[4096:8192]
    k2 = np.exp(-0.5 * (np.arange(-8, 9) / 1.6) ** 2)
    fein = np.convolve(np.concatenate([prof] * 3), k2 / k2.sum(), "same")[4096:8192]
    norm = lambda a: (a - a.min()) / (a.max() - a.min())
    breit, fein = norm(breit), norm(fein)
    idx = np.clip((v + 8) / (H + 16) * 1800, 0, 4095).astype(int)
    ring = 0.5 + 0.5 * np.sin(v * 1.05 + 5.0 * breit[idx])
    linie = np.clip(1 - np.abs(ring - 0.08) / 0.10, 0, 1)             # dunkle Ringgrenze
    wert = 0.62 + 0.20 * breit[idx] + 0.10 * fein[(idx * 5) % 4096] - 0.30 * linie
    # Fasern laengs, ganz fein
    fas = rng.normal(size=(H * UE, 1)) * 0.025
    wert = wert + fas
    # Kanten oben und unten abgedunkelt wie ein Brett
    rand = np.clip(np.minimum(Y, H - Y) / 3.5, 0, 1)
    wert = wert * (0.62 + 0.38 * rand ** 0.7)
    wert = np.clip(wert, 0, 1)
    im = Image.fromarray((wert * 255).astype(np.uint8)).resize((B, H), Image.LANCZOS)
    return np.asarray(im).astype(float) / 255


def schreibe(pfad, grau):
    g = (np.clip(grau, 0.0, 1.0) * 255).astype(np.uint8)
    h, w = g.shape
    # BGRA, und die ZEILEN UMGEDREHT: Ursprung unten links.
    bgra = np.dstack([g, g, g, np.full_like(g, 255)])[::-1]
    with open(pfad, "wb") as f:
        f.write(struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, w, h, 32, 8))
        f.write(bgra.tobytes())
    return g


if __name__ == "__main__":
    # 1,25-fach aufgehellt: die Balkenfarbe soll tragen, nicht absaufen.
    g = schreibe(os.path.join(HIER, "Holz.tga"), np.clip(holz() * 1.25, 0, 1))
    print("Holz.tga %d x %d, hellster Wert %d, dunkelster %d" % (g.shape[1], g.shape[0], g.max(), g.min()))
    print("Naht: groesster Sprung vom letzten zum ersten Texel %d (zwischen Nachbarn sonst %d)" % (
        np.abs(g[:, 0].astype(int) - g[:, -1].astype(int)).max(),
        np.abs(np.diff(g.astype(int), axis=1)).max()))
