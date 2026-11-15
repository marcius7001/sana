"""Erzeugt den Zierrahmen "Goldkette" (0.120.0).

Aufruf (im Ordner Media/Zier):  python3 Kette_erzeugen.py
Braucht numpy und Pillow.

Vorlage war ein Foto des Nutzers: eine fein gedrehte, duenne Goldkette.
NACHEMPFUNDEN, nicht eingebaut -- gerechnet wird ein Hoehenfeld aus zwei
umeinander gedrehten Straengen und daraus Licht und Glanz.

DAS FORMAT ist das der anderen Zierrahmen: 64 x 64, TGA mit Alpha, neun
Teile mit Schnittrand 20. ANDERS ALS DORT WIRD DIE KANTE GEKACHELT, nicht
gestreckt (Texture:SetTextureSliceMode, Tiled) -- ein gestrecktes
Kettenglied waere keines mehr. Damit das nahtlos geht, muss die Kette
auf dem Kantenstueck (24 Texel) und um jede Ecke herum eine GANZE Zahl
von Windungen machen:

    Kantenstueck: 24 Texel = 2 Windungen zu 12.
    Ecke: zwei gerade Stuecke und ein Viertelkreis der Mittellinie,
          2 * (20 - RAND_MITTE - r) + (pi / 2) * r = 24   ->   r = 13,98
          bei RAND_MITTE = 5.

Die Mittellinie ist also ein abgerundetes Quadrat mit Radius ~14, fuenf
Texel vom Rand.
"""
import math
import os
import struct
import numpy as np
from PIL import Image

HIER = os.path.dirname(os.path.abspath(__file__))
PX = 64                 # Kantenlaenge der Datei
UE = 12                 # Ueberabtastung
RAND_MITTE = 5.0        # Mittellinie der Kette, Texel vom Aussenrand
WINDUNG = 12.0          # Texel je Windung
SCHNITT = 20.0          # Schnittrand (Rahmen/Indikator.ZIER_RAND)
R_ECKE = (2 * (SCHNITT - RAND_MITTE) - 2 * WINDUNG) / (2 - math.pi / 2)
AUSSCHLAG = 1.55        # wie weit ein Strang von der Mittellinie schwingt
STRANG = 1.30           # Radius eines Strangs
LICHT = np.array([-0.45, 0.60, 0.66]); LICHT /= np.linalg.norm(LICHT)


def mittellinie(x, y):
    """Abstand zur Mittellinie (innen positiv) und Bogenlaenge entlang ihr.

    Die Laenge laeuft EINMAL IM UHRZEIGERSINN um den ganzen Rahmen und
    nicht gespiegelt je Viertel: gespiegelt kehrte sich die Drehung der
    Kette in jeder Kantenmitte um, und das Kantenstueck kachelte nicht.
    Der Umfang ist 4 * (64 - 2 * ex) + 2 * pi * r = 192 = 16 Windungen.
    """
    n = PX
    m = n / 2.0
    c = RAND_MITTE
    r = R_ECKE
    ex = c + r                                        # Beginn der Geraden
    gerade = n - 2 * ex
    bogen = math.pi / 2 * r
    fx = np.where(x > m, n - x, x)
    fy = np.where(y > m, n - y, y)
    in_ecke = (fx < ex) & (fy < ex)
    rr = np.hypot(fx - ex, fy - ex)
    d_ecke = r - rr
    d_w = fy - c                                      # zu einer waagerechten Kante
    d_s = fx - c                                      # zu einer senkrechten
    waag = (~in_ecke) & (d_w <= d_s)
    d = np.where(in_ecke, d_ecke, np.where(waag, d_w, d_s))

    rechts, unten = x > m, y > m
    # Winkel um den Mittelpunkt der jeweiligen Ecke, im Uhrzeigersinn
    # gemessen ab dem Punkt, an dem der Bogen beginnt.
    mx = np.where(rechts, n - ex, ex)
    my = np.where(unten, n - ex, ex)
    w = np.arctan2(y - my, x - mx)                    # Bild-y nach unten
    # Beginn je Ecke: OR ab -pi/2 (oben), UR ab 0, UL ab pi/2, OL ab pi.
    start = np.where(rechts & ~unten, -math.pi / 2,
            np.where(rechts & unten, 0.0,
            np.where(~rechts & unten, math.pi / 2, math.pi)))
    dw = np.mod(w - start, 2 * math.pi)
    nr = np.where(rechts & ~unten, 0, np.where(rechts & unten, 1,
         np.where(~rechts & unten, 2, 3)))
    s_ecke = gerade + nr * (gerade + bogen) + dw * r
    # Die vier Geraden: oben nach rechts, rechts nach unten, unten nach
    # links, links nach oben.
    s_oben = x - ex
    s_rechts = (gerade + bogen) + (y - ex)
    s_unten = 2 * (gerade + bogen) + (n - ex - x)
    s_links = 3 * (gerade + bogen) + (n - ex - y)
    s_gerade = np.where(waag, np.where(unten, s_unten, s_oben),
                        np.where(rechts, s_rechts, s_links))
    return d, np.where(in_ecke, s_ecke, s_gerade)


def hoehe(d, s):
    """Zwei umeinander gedrehte Straenge. Rueckgabe: Hoehe, Maske."""
    phase = 2 * math.pi * s / WINDUNG
    beste = np.full(d.shape, -9.0)
    for k in (0.0, math.pi):
        t0 = AUSSCHLAG * np.cos(phase + k)            # quer zur Mittellinie
        z0 = AUSSCHLAG * 0.8 * np.sin(phase + k)      # hoch und tief
        q = STRANG ** 2 - (d - t0) ** 2
        z = np.where(q > 0, z0 + np.sqrt(np.clip(q, 0, None)), -9.0)
        beste = np.maximum(beste, z)
    return beste, beste > -8.0


def rendern():
    m = PX * UE
    k = (np.arange(m) + 0.5) / UE
    x, y = np.meshgrid(k, k)                          # Zeile 0 = oben
    d, s = mittellinie(x, y)
    h, maske = hoehe(d, s)
    hh = np.where(maske, h, 0.0)
    gy, gx = np.gradient(hh, 1.0 / UE)
    nrm = np.stack([-gx, gy, np.ones_like(hh)], -1)   # y im Bild zeigt nach unten
    nrm /= np.linalg.norm(nrm, axis=-1, keepdims=True)
    diffus = np.clip((nrm * LICHT).sum(-1), 0, 1)
    halb = LICHT + np.array([0, 0, 1.0]); halb /= np.linalg.norm(halb)
    glanz = np.clip((nrm * halb).sum(-1), 0, 1) ** 26
    tief = np.array([0.52, 0.31, 0.04])
    gold = np.array([0.98, 0.74, 0.16])
    hell = np.array([1.00, 0.97, 0.72])
    t = diffus[..., None]
    farbe = tief + (gold - tief) * np.clip(t * 1.35, 0, 1)
    farbe = farbe + (hell - farbe) * np.clip(glanz * 1.6, 0, 1)[..., None]
    # Ein Hauch Umgebungsverdunklung, wo ein Strang unter dem anderen liegt
    farbe *= (0.80 + 0.20 * np.clip((hh + AUSSCHLAG) / (2 * AUSSCHLAG + STRANG), 0, 1))[..., None]
    a = maske.astype(float)
    # Vormultipliziert mitteln
    def klein(v): return v.reshape(PX, UE, PX, UE, -1).mean(axis=(1, 3))
    al = klein(a[..., None])[..., 0]
    fa = klein(farbe * a[..., None])
    rgb = np.where(al[..., None] > 0, fa / np.maximum(al[..., None], 1e-9), 0)
    return np.clip(rgb, 0, 1), np.clip(al, 0, 1)


def schreiben(name, rgb, al):
    bild = np.dstack([rgb, al])
    b8 = np.round(bild * 255).astype(np.uint8)
    bgra = b8[::-1, :, [2, 1, 0, 3]]
    with open(os.path.join(HIER, name + ".tga"), "wb") as fh:
        fh.write(struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, PX, PX, 32, 8))
        fh.write(bgra.tobytes())
    return b8


if __name__ == "__main__":
    rgb, al = rendern()
    b8 = schreiben("Goldkette", rgb, al)
    print("Goldkette.tga  Eckradius der Mittellinie: %.2f" % R_ECKE)
    # Naht pruefen: das Kantenstueck (Texel 20..43) muss kacheln.
    oben = b8[0:20, 20:44].astype(int)
    naht = np.abs(oben[:, 0] - oben[:, -1]).mean()
    nachbar = np.abs(oben[:, 0] - oben[:, 1]).mean()
    print("Naht: Sprung ueber die Kachelgrenze %.1f, zwischen Nachbarn %.1f" % (naht, nachbar))
