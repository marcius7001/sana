"""Erzeugt den Zierrahmen "Blattkette" (0.121.0).

Aufruf (im Ordner Media/Zier):  python3 Blattkette_erzeugen.py
Braucht numpy und Pillow.

Vorlage war ein Foto des Nutzers: eine Goldkette aus mandelfoermigen
Gliedern, die sich wie Schuppen ueberlappen, jedes mit einem runden Knopf.
NACHEMPFUNDEN, nicht eingebaut. Aus drei Entwuerfen gewaehlt: "B",
groessere Glieder mit Knopf und Oesendraht.

WAS GERECHNET WIRD: Glieder in den Koordinaten der Rahmenlinie (entlang
und quer) -- sie biegen sich darum von selbst um die Ecken. Jedes Glied
hat einen erhabenen Saum, einen Knopf mit Rille und liegt mit dem
vorderen Ende ueber dem naechsten; abwechselnd leicht nach innen und
aussen verdreht. An beiden Raendern laeuft ein duenner Draht mit.

DAS FORMAT: 512 x 512 fuer 128 EINHEITEN, vier Texel je Einheit
(Kern/Aussehen.ZIER_FEIN und ZIER_EINHEITEN). Schnittrand 20 Einheiten
wie bei allen; das Kantenstueck ist also 88 Einheiten lang und fasst
zwoelf Glieder (eine GERADE Zahl, weil sie sich abwechseln). Um jede
Ecke liegen vier. DIE KANTE WIRD GEKACHELT.
"""
import math
import os
import struct

import numpy as np
from PIL import Image, ImageFilter

HIER = os.path.dirname(os.path.abspath(__file__))
NU = 128.0       # Kantenlaenge der Datei in Einheiten
RANDU = 20.0     # Schnittrand in Einheiten
K = 4            # Texel je Einheit


def geometrie(c, r):
    ex = c + r; g = NU - 2 * ex; bo = math.pi / 2 * r
    return ex, g, bo

def linie(x, y, c, r):
    n = NU; m = n / 2
    ex, gerade, bogen = geometrie(c, r)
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


def rendern(P=88 / 12, m=4, Ll=11.4, Wl=2.9, r_ecke=4.5, UE=3, versatz=0.35, dreh=0.10, draht=True,
            knopf=1.0, feder_gravur=False):
    c = RANDU - (m * P + (2 - math.pi / 2) * r_ecke) / 2
    assert abs((NU - 2 * RANDU) / P / 2 - round((NU - 2 * RANDU) / P / 2)) < 1e-9
    assert c - Wl - versatz > 0.4, c
    N = int(NU * K * UE); h = 1.0 / (K * UE)
    q = (np.arange(N) + 0.5) * h
    x, y = np.meshgrid(q, q)
    t, s = linie(x, y, c, r_ecke)
    t = -t                                                  # aussen positiv
    H = np.zeros((N, N)); ao = np.ones((N, N)); maske = np.zeros((N, N), bool)
    ton = np.ones((N, N))
    if draht:                                               # zwei duenne Oesen-Draehte am Rand
        for sd in (1, -1):
            tm = sd * (Wl * 0.92 + 0.25 * np.sin(2 * math.pi * s / P))
            dd = np.abs(t - tm); rr = 0.34
            w = dd < rr
            H = np.where(w, np.maximum(H, np.sqrt(np.clip(rr * rr - dd * dd, 0, None)) + 0.1), H)
            maske |= w
    i0 = np.floor(s / P)
    for k in (1, 0, -1, -2):
        idx = i0 + k
        a = s - (idx + 0.5) * P                             # entlang, 0 in der Gliedmitte
        sd = np.where(np.mod(idx, 2) == 0, 1.0, -1.0)
        b = t - sd * versatz - sd * dreh * a                # leicht verdreht, abwechselnd
        v = a / (Ll / 2)                                    # -1 .. 1
        huelle = np.clip(1 - np.abs(v) ** 2.2, 0, 1) ** 0.62
        w = Wl * huelle
        innen = (np.abs(v) < 1) & (np.abs(b) < w)
        rel = np.clip(np.abs(b) / np.maximum(w, 1e-6), 0, 1)
        kante = np.clip(1 - np.maximum(rel, np.abs(v) ** 3), 0, 1)   # 0 am Rand
        rand = np.clip(1 - np.abs(kante - 0.10) / 0.10, 0, 1)        # erhabener Saum
        platte = 0.30 + 0.20 * np.sqrt(np.clip(1 - rel ** 2, 0, 1)) + 0.16 * rand
        rk = np.hypot(a, b)
        ring = np.clip(1 - np.abs(rk - knopf * 1.55) / 0.22, 0, 1)   # Rille um den Knopf
        kn = np.sqrt(np.clip(knopf ** 2 - rk ** 2, 0, None)) * 0.75
        hl = platte - 0.12 * ring + kn
        if feder_gravur:
            gr = 0.5 + 0.5 * np.cos(2 * math.pi * (a - np.abs(b) * 0.9) / 1.2)
            fern = np.clip((rk - knopf * 1.9) / 0.4, 0, 1) * np.clip(kante / 0.2, 0, 1)
            hl = hl - 0.07 * (1 - np.clip(gr * 3, 0, 1)) * fern
            mitte = np.clip(1 - np.abs(b) / 0.22, 0, 1) * fern
            hl = hl + 0.10 * mitte
        # Schuppung: das vordere Ende liegt ueber dem naechsten Glied
        hl = hl + 0.55 * (v + 1) / 2 + 0.25
        neu = innen & (hl > H)
        H = np.where(neu, hl, H)
        ao = np.where(neu, 0.80 + 0.20 * np.clip(kante / 0.15, 0, 1) - 0.25 * ring, ao)
        maske |= innen
    Hl = H * 0.6
    Hy, Hx = np.gradient(Hl, h)
    Hx = np.clip(Hx, -3, 3); Hy = np.clip(Hy, -3, 3)
    nz = 1 / np.sqrt(Hx ** 2 + Hy ** 2 + 1); nx, ny = -Hx * nz, -Hy * nz
    rx, ry, rz = 2 * nz * nx, 2 * nz * ny, 2 * nz * nz - 1
    def lobe(Lv, p):
        Lv = np.array(Lv, float); Lv /= np.linalg.norm(Lv)
        return np.clip(rx * Lv[0] + ry * Lv[1] + rz * Lv[2], 0, 1) ** p
    haupt = (-0.50, -0.62, 0.60)
    I = 0.34 + 0.70 * lobe(haupt, 1.4) + 1.0 * lobe(haupt, 6) + 0.40 * lobe((0.7, 0.3, 0.5), 3) \
        + 0.22 * np.clip(-ry, 0, 1)
    glanz = lobe(haupt, 50)
    hb = np.asarray(Image.fromarray(np.clip(H * 60, 0, 255).astype(np.uint8)).filter(
        ImageFilter.GaussianBlur(0.45 * K * UE))) / 60.0
    vv = int(round(0.35 * K * UE))
    lage = np.clip(1 - 0.6 * np.clip(np.roll(np.roll(hb, vv, 0), vv, 1) - H - 0.05, 0, 1), 0.42, 1)
    gold = np.array([1.00, 0.82, 0.30])
    Ia = (I * ao * lage)[..., None]
    farbe = gold * 0.24 * (1 - np.clip(Ia, 0, 1)) + gold * np.clip(Ia, 0, 1) \
        + np.array([1.0, 0.93, 0.62]) * np.clip(Ia - 1, 0, 1) * 0.6
    farbe += np.array([1.0, 0.96, 0.82]) * (glanz * ao * lage)[..., None] * 0.9
    farbe = np.clip(farbe, 0, 1)
    al = maske.astype(float)
    sch = Image.fromarray((al * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.5 * K * UE))
    v2 = int(round(0.5 * K * UE))
    sch = np.roll(np.roll(np.asarray(sch) / 255.0, v2, 0), v2, 1) * 0.5
    aa = al + sch * (1 - al)
    aus = np.where(aa[..., None] > 0, farbe * al[..., None] / np.maximum(aa, 1e-6)[..., None], 0)
    im = Image.fromarray((np.clip(np.dstack([aus, aa]), 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA")
    klein = im.resize((int(NU * K), int(NU * K)), Image.LANCZOS)
    b8 = np.asarray(klein).astype(int); g0, g1 = int(RANDU * K), int((NU - RANDU) * K)
    naht = max(np.abs(b8[:g0, g0] - b8[:g0, g1]).max(), np.abs(b8[g0, :g0] - b8[g1, :g0]).max())
    return klein, c, int(naht)


def schreiben(name, im):
    b8 = np.asarray(im)
    n = b8.shape[0]
    bgra = b8[::-1, :, [2, 1, 0, 3]]
    with open(os.path.join(HIER, name + ".tga"), "wb") as fh:
        fh.write(struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, n, n, 32, 8))
        fh.write(bgra.tobytes())


if __name__ == "__main__":
    im, c, naht = rendern()
    schreiben("Blattkette", im)
    print("Blattkette.tga %d x %d, Mittellinie %.2f Einheiten vom Rand" % (im.size[0], im.size[1], c))
    print("Naht: groesste Abweichung zwischen Anfang und Ende des Kantenstuecks %d (von 255)" % naht)
