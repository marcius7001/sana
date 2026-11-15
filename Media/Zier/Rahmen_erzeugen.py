"""Erzeugt drei Zierrahmen (0.122.0): Holzleisten, Messingprofil, Bronzefries.

Aufruf (im Ordner Media/Zier):  python3 Rahmen_erzeugen.py
Braucht numpy und Pillow.

Vorlagen waren drei Fotos des Nutzers ("ein paar Anregungen fuer Rahmen,
hochaufloesend"): ein dunkler Holzrahmen mit ueberkreuzten Ecken und
Messingnaegeln, ein schmales gebuerstetes Messingprofil auf Gehrung, ein
geschnitzter Bronzerahmen mit Zickzack und Nieten. NACHEMPFUNDEN und
gerechnet, nichts davon ist aus den Fotos ausgeschnitten.

DAS FORMAT: 256 x 256 fuer 64 Einheiten, vier Texel je Einheit
(Kern/Aussehen.ZIER_FEIN). Schnittrand 20 Einheiten wie bei allen.

STRECKEN ODER KACHELN:
  Holzleisten, Messingprofil -- GESTRECKT. Im Kantenstueck (20..44)
      haengt alles nur von der Lage QUER zur Leiste ab; Maserung und
      Buerststriche laufen laengs und vertragen das. Die Maserung wellt
      erst zur Ecke hin.
  Bronzefries -- GEKACHELT. Das Zickzack wiederholt sich alle 4
      Einheiten, sechsmal je Kantenstueck.

DIE HOLZLEISTEN STEHEN UEBER: ihre Enden reichen bis an den Rand der
Datei, die Leistenmitte liegt 6 Einheiten davon. Rahmen/Indikator
zeichnet sie darum 3 Einheiten ueber den Indikator hinaus
(Kern/Aussehen.ZIER_UEBERSTAND) -- so liegt die Leiste auf seinem Rand.
"""
import math
import os
import struct

import numpy as np
from PIL import Image, ImageFilter

HIER = os.path.dirname(os.path.abspath(__file__))
NU, RANDU, K, UE = 64.0, 20.0, 4, 3
N = int(NU * K * UE); h = 1.0 / (K * UE)
q = (np.arange(N) + 0.5) * h
X, Y = np.meshgrid(q, q)
FX = np.minimum(X, NU - X); FY = np.minimum(Y, NU - Y)

def rausch1(n, saat, glatt):
    r = np.random.default_rng(saat).normal(size=n)
    k = np.exp(-0.5 * (np.arange(-int(4 * glatt) - 1, int(4 * glatt) + 2) / glatt) ** 2)
    r = np.convolve(np.concatenate([r, r, r]), k / k.sum(), "same")[n:2 * n]
    return (r - r.min()) / (r.max() - r.min() + 1e-9)

def licht(H, alb, maske, ao, glanzstaerke, satin=False, stauch=0.6):
    Hy, Hx = np.gradient(H * stauch, h)
    Hx = np.clip(Hx, -3, 3); Hy = np.clip(Hy, -3, 3)
    nz = 1 / np.sqrt(Hx ** 2 + Hy ** 2 + 1); nx, ny = -Hx * nz, -Hy * nz
    rx, ry, rz = 2 * nz * nx, 2 * nz * ny, 2 * nz * nz - 1
    def lobe(Lv, p):
        Lv = np.array(Lv, float); Lv /= np.linalg.norm(Lv)
        return np.clip(rx * Lv[0] + ry * Lv[1] + rz * Lv[2], 0, 1) ** p
    haupt = (-0.50, -0.62, 0.60)
    diff = np.clip(nx * haupt[0] + ny * haupt[1] + nz * haupt[2], 0, 1) / np.linalg.norm(haupt)
    met = glanzstaerke[..., None] if isinstance(glanzstaerke, np.ndarray) else glanzstaerke
    Imet = 0.34 + 0.70 * lobe(haupt, 1.4) + (0.5 if satin else 1.0) * lobe(haupt, 3 if satin else 6) \
        + 0.40 * lobe((0.7, 0.3, 0.5), 3) + 0.22 * np.clip(-ry, 0, 1)
    Imatt = 0.42 + 0.75 * diff
    hb = np.asarray(Image.fromarray(np.clip(H * 60, 0, 255).astype(np.uint8)).filter(
        ImageFilter.GaussianBlur(0.45 * K * UE))) / 60.0
    vv = int(round(0.35 * K * UE))
    lage = np.clip(1 - 0.6 * np.clip(np.roll(np.roll(hb, vv, 0), vv, 1) - H - 0.05, 0, 1), 0.42, 1)
    I = (Imatt[..., None] * (1 - met) + Imet[..., None] * met) * (ao * lage)[..., None]
    farbe = alb * 0.24 * (1 - np.clip(I, 0, 1)) + alb * np.clip(I, 0, 1) \
        + np.array([1.0, 0.93, 0.62]) * np.clip(I - 1, 0, 1) * 0.6 * met
    farbe += np.array([1.0, 0.96, 0.84]) * (lobe(haupt, 50) * ao * lage)[..., None] * 0.9 * met
    farbe = np.clip(farbe, 0, 1)
    al = maske.astype(float)
    sch = Image.fromarray((al * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.5 * K * UE))
    v2 = int(round(0.5 * K * UE))
    sch = np.roll(np.roll(np.asarray(sch) / 255.0, v2, 0), v2, 1) * 0.5
    aa = al + sch * (1 - al)
    aus = np.where(aa[..., None] > 0, farbe * al[..., None] / np.maximum(aa, 1e-6)[..., None], 0)
    im = Image.fromarray((np.clip(np.dstack([aus, aa]), 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA")
    return im.resize((int(NU * K), int(NU * K)), Image.LANCZOS)

def holz():
    """Dunkles Holz, die Leisten ueberkreuzen sich an den Ecken, Messingnagel darauf."""
    c, w = 6.0, 4.6
    H = np.zeros((N, N)); alb = np.zeros((N, N, 3)); maske = np.zeros((N, N), bool)
    met = np.zeros((N, N)); ao = np.ones((N, N))
    maser = rausch1(4096, 3, 6.0); fein = rausch1(4096, 8, 1.2)
    def leiste(quer, laengs, hoehe, saat):
        nonlocal H, alb, maske, met
        d = np.abs(quer)
        ende = np.minimum(laengs - 0.5, NU - 0.5 - laengs)
        kante = np.minimum((w / 2 - d) / 0.55, ende / 0.55)
        innen = kante > 0
        hl = hoehe + 0.75 * np.clip(kante, 0, 1) ** 0.7
        # Maserung: Streifen laengs. Im Kantenstueck (20..44) haengt sie NUR von
        # quer ab, damit Strecken wie Kacheln nichts verzieht; zur Ecke hin wellt sie.
        fern = np.clip(np.abs(laengs - NU / 2) - 12.5, 0, None)
        welle = 0.35 * np.sin(fern * 0.55 + saat) * np.clip(fern / 6, 0, 1)
        u = ((quer + welle + w / 2) / w * 900 + saat * 517).astype(int) % 4096
        m = 0.62 * maser[u] + 0.38 * fein[(u * 3) % 4096]
        ton = np.array([0.46, 0.25, 0.12])[None, None, :] * (0.45 + 1.15 * m ** 1.4)[..., None]
        hl = hl + 0.05 * m
        neu = innen & (hl > H)
        H = np.where(neu, hl, H); alb[neu] = ton[neu]; met[neu] = 0.12; maske |= innen
    leiste(X - c, Y, 0.0, 1); leiste(X - (NU - c), Y, 0.0, 2)          # senkrecht, unten
    leiste(Y - c, X, 0.55, 3); leiste(Y - (NU - c), X, 0.55, 4)        # waagerecht, darueber
    for cx in (c, NU - c):                                             # Messingnaegel
        for cy in (c, NU - c):
            m = np.maximum(np.abs(X - cx), np.abs(Y - cy)); r = 1.55
            inn = m < r
            hn = 1.45 + 0.95 * (1 - m / r)
            H = np.where(inn, hn, H); alb[inn] = (0.95, 0.76, 0.34); met[inn] = 1.0; maske |= inn
    return licht(H, alb, maske, ao, met)

def messing():
    """Schmales Profil aus gebuerstetem Messing, auf Gehrung."""
    d = np.minimum(FX, FY)
    a0, a1, a2 = 0.5, 1.9, 5.0
    innen = (d > a0) & (d < a2)
    lippe = np.clip((d - a0) / 0.35, 0, 1) * (d <= a1)
    v = np.clip((d - a1) / (a2 - a1), 0, 1)
    kehle = (1 - v) ** 1.6 * 0.85 + 0.15                                # hohl nach innen abfallend
    H = np.where(d <= a1, 1.25 * np.clip(lippe, 0, 1) ** 0.5, 1.25 * kehle) * innen
    H = H * np.clip((a2 - d) / 0.25, 0, 1)
    strich = rausch1(4096, 21, 0.8); breit = rausch1(4096, 5, 12)
    u = (d * 420).astype(int) % 4096                                    # Buerststriche laengs
    m = 0.6 * strich[u] + 0.4 * breit[u]
    alb = np.array([0.96, 0.80, 0.42])[None, None, :] * (0.86 + 0.20 * m)[..., None]
    H = H + 0.035 * strich[u] * innen
    ao = np.ones((N, N))
    gehrung = innen & (np.abs(FX - FY) < 0.07)
    ao = np.where(gehrung, 0.55, ao)
    return licht(H, alb, innen, ao, np.ones((N, N)), satin=True, stauch=0.8)

def bronze():
    """Dunkle Bronze, zwischen zwei Stegen ein geschnitztes Zickzack mit Punkten, Nieten in den Ecken."""
    d = np.minimum(FX, FY)
    a0, s0, s1, a1, P = 0.5, 1.5, 6.3, 7.3, 4.0
    innen = (d > a0) & (d < a1)
    oben = FY <= FX
    a = np.where(oben, X, Y)                                            # laengs
    steg = ((d < s0) | (d > s1)) & innen
    v = np.clip((d - s0) / (s1 - s0), 0, 1)
    ph = a / P - np.floor(a / P)
    tri = np.abs(2 * ph - 1)                                            # 0..1 Dreieckwelle
    zick = np.clip(1 - np.abs(v - (0.12 + 0.76 * tri)) * (s1 - s0) / 0.42, 0, 1)
    def punkt(pa, pv, r=0.42):
        da = (ph - pa + 0.5) % 1.0 - 0.5
        rr = np.hypot(da * P, (v - pv) * (s1 - s0))
        return np.sqrt(np.clip(1 - (rr / r) ** 2, 0, 1))
    pk = np.maximum(punkt(0.0, 0.30), punkt(0.5, 0.70))
    H = np.where(steg, 1.0, 0.45 + 0.55 * zick ** 0.8 + 0.45 * pk) * innen
    H = H * np.clip(np.minimum(d - a0, a1 - d) / 0.25, 0, 1)
    # Patina nur in den Ecken und quer: im Kantenstueck darf sie laengs nicht wandern
    alb = np.array([0.50, 0.36, 0.20])[None, None, :] * np.ones((N, N, 1))
    hoch = np.clip((H - 0.45) / 0.55, 0, 1)
    alb = alb * (0.42 + 1.05 * hoch)[..., None]                         # Hoehen blank, Tiefen dunkel
    ao = 0.50 + 0.50 * hoch
    maske = innen.copy(); met = np.full((N, N), 0.85)
    eck = (FX < a1 + 0.6) & (FY < a1 + 0.6) & (FX > a0) & (FY > a0)     # Eckplatte
    H = np.where(eck, 1.0 * np.clip(np.minimum(np.minimum(FX, FY) - a0, a1 + 0.6 - np.maximum(FX, FY)) / 0.3, 0, 1), H)
    alb[eck] = np.array([0.50, 0.36, 0.20]) * 0.95; ao = np.where(eck, 1.0, ao); maske |= eck
    mm = (a0 + a1 + 0.6) / 2; rk = np.hypot(FX - mm, FY - mm); rn = 2.0
    niet = rk < rn
    H = np.where(niet, 1.0 + 1.0 * np.sqrt(np.clip(1 - (rk / rn) ** 2, 0, 1)), H)
    alb[niet] = (0.93, 0.78, 0.40); met = np.where(niet, 1.0, met)
    return licht(H, alb, maske, ao, met)


def schreiben(name, im):
    b8 = np.asarray(im)
    n = b8.shape[0]
    bgra = b8[::-1, :, [2, 1, 0, 3]]
    with open(os.path.join(HIER, name + ".tga"), "wb") as fh:
        fh.write(struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, n, n, 32, 8))
        fh.write(bgra.tobytes())
    return b8.astype(int)


if __name__ == "__main__":
    g0, g1 = int(RANDU * K), int((NU - RANDU) * K)
    for name, fn in (("Holzleisten", holz), ("Messingprofil", messing), ("Bronzefries", bronze)):
        b8 = schreiben(name, fn())
        naht = max(np.abs(b8[:g0, g0] - b8[:g0, g1]).max(), np.abs(b8[g0, :g0] - b8[g1, :g0]).max())
        laengs = np.abs(b8[:g0, g0:g1] - b8[:g0, g0:g0 + 1]).max()
        print("%s.tga %d x %d, Naht %d, laengs ungleich %d (von 255)" % (name, b8.shape[1], b8.shape[0], naht, laengs))
