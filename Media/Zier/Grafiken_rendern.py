"""Rendert die sechs Zierrahmen mit Blender (0.109.0).

Aufruf (im Ordner Media/Zier):  python3 Grafiken_rendern.py
Braucht bpy (pip install bpy) und numpy.

Format: 64 x 64 Texel, TGA unkomprimiert, 32 Bit MIT ALPHA, Ursprung
unten links. Die Mitte ist durchsichtig. Jede Datei ist ein Rahmen in
NEUN TEILEN: die vier Ecken (je 20 x 20 Texel) bleiben, wie sie sind,
die Kanten dazwischen werden gestreckt
(Texture:SetTextureSliceMargins, Rand in Rahmen/Indikator.ZIER_RAND).
Das Band ist darum ueber seine Laenge gleichfoermig -- Nieten sitzen
nur in den Ecken.

Anders als die Balkentexturen sind diese FARBIG: das Material ist Teil
des Bildes. Die "Farbe" des Indikators toent sie (Weiss = unveraendert).
"""
import struct, math, os, sys
import numpy as np
import bpy, addon_utils

HIER = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HIER, "..", "Balken"))
from Grafiken_rendern import leeren, welt, sonne      # dieselbe Beleuchtung

TMP = os.path.join(HIER, "_render.png")
N = 769


def p_wulst(t):  return 0.55 * np.sqrt(np.clip(1 - (2 * t - 1) ** 2, 0, 1))
def p_fase(t):   return 0.5 * np.clip(np.minimum(t, 1 - t) / 0.3, 0, 1)
def p_platte(t): return 0.30 * np.clip(np.minimum(t, 1 - t) / 0.12, 0, 1)
def p_kehle(t):  return 0.45 * (np.clip(t / 0.2, 0, 1) - 0.5 * np.exp(-((t - 0.6) / 0.18) ** 2))
def p_doppel(t):
    a = np.sqrt(np.clip(1 - ((t - 0.25) / 0.25) ** 2, 0, 1))
    b = np.sqrt(np.clip(1 - ((t - 0.75) / 0.25) ** 2, 0, 1))
    return 0.30 * np.maximum(a, 0.8 * b)


def rahmen(name, profil, breite, farbe, metall, rauh, radius=0.10, nieten=False,
           px=64, ziel=None):
    leeren(); welt(1.0); sonne(2.6, (50, 0, -35))
    X, Y = np.meshgrid(np.linspace(0, 2, N), np.linspace(2, 0, N))
    # Abstand vom Aussenrand eines abgerundeten Quadrats, nach innen positiv
    qx = np.abs(X - 1) - (1 - radius); qy = np.abs(Y - 1) - (1 - radius)
    d = radius - np.sqrt(np.clip(qx, 0, None) ** 2 + np.clip(qy, 0, None) ** 2) \
        - np.minimum(np.maximum(qx, qy), 0)
    h = profil(np.clip(d / breite, 0, 1)) * breite
    if nieten:
        for cx in (0.5 * breite + 0.02, 2 - 0.5 * breite - 0.02):
            for cy in (0.5 * breite + 0.02, 2 - 0.5 * breite - 0.02):
                r2 = ((X - cx) ** 2 + (Y - cy) ** 2) / (0.28 * breite) ** 2
                h = np.where(r2 < 1, h + 0.22 * breite * np.sqrt(np.clip(1 - r2, 0, 1)), h)
    maske = (d > 0) & (d < breite)
    v = np.stack([X, Y, h], -1).reshape(-1, 3)
    i = np.arange(N * N).reshape(N, N)
    f = np.stack([i[:-1, :-1], i[1:, :-1], i[1:, 1:], i[:-1, 1:]], -1).reshape(-1, 4)
    f = f[(maske[:-1, :-1] & maske[1:, :-1] & maske[1:, 1:] & maske[:-1, 1:]).reshape(-1)]
    me = bpy.data.meshes.new("R")
    me.vertices.add(len(v)); me.vertices.foreach_set("co", v.ravel())
    me.loops.add(len(f) * 4); me.loops.foreach_set("vertex_index", f.ravel())
    me.polygons.add(len(f))
    me.polygons.foreach_set("loop_start", np.arange(0, len(f) * 4, 4))
    me.polygons.foreach_set("loop_total", np.full(len(f), 4))
    me.polygons.foreach_set("use_smooth", np.ones(len(f), bool))
    me.update(); me.validate()
    o = bpy.data.objects.new("R", me); bpy.context.scene.collection.objects.link(o)
    m = bpy.data.materials.new("M"); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*farbe, 1)
    b.inputs["Metallic"].default_value = metall
    b.inputs["Roughness"].default_value = rauh
    me.materials.append(m)

    s = bpy.context.scene
    cam = bpy.data.cameras.new("C"); cam.type = 'ORTHO'; cam.ortho_scale = 2
    co = bpy.data.objects.new("C", cam); s.collection.objects.link(co)
    co.location = (1, 1, 10); s.camera = co
    s.render.engine = 'CYCLES'; s.cycles.device = 'CPU'
    s.cycles.samples = 128; s.cycles.seed = 1; s.cycles.use_denoising = True
    s.render.resolution_x = 512; s.render.resolution_y = 512
    s.render.film_transparent = True
    s.view_settings.view_transform = 'Standard'
    s.render.image_settings.file_format = 'PNG'
    s.render.image_settings.color_mode = 'RGBA'
    s.render.filepath = TMP
    bpy.ops.render.render(write_still=True)

    # Mit Pillow gelesen und verkleinert: die Werte sind dann die der
    # PNG-Datei (sRGB), also genau das, was das Spiel zeigt.
    from PIL import Image
    bild = Image.open(TMP).convert("RGBA").resize((px, px), Image.LANCZOS)
    os.remove(TMP)
    a = np.asarray(bild)
    bgra = a[::-1, :, [2, 1, 0, 3]]
    with open(os.path.join(ziel or HIER, name + ".tga"), "wb") as fh:
        fh.write(struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, px, px, 32, 8))
        fh.write(bgra.tobytes())
    print(name + ".tga")


if __name__ == "__main__":
    NUR_FEIN = "fein" in sys.argv[1:]
    if not NUR_FEIN:
        rahmen("Stahl", p_wulst, 0.30, (0.42, 0.45, 0.50), 1.0, 0.30)
        rahmen("Gold", p_doppel, 0.32, (0.95, 0.60, 0.14), 1.0, 0.26)
        rahmen("Bronze", p_platte, 0.34, (0.50, 0.27, 0.10), 1.0, 0.42, nieten=True)
        rahmen("Eisen", p_fase, 0.28, (0.09, 0.09, 0.10), 1.0, 0.50)
        rahmen("Silber", p_kehle, 0.32, (0.78, 0.78, 0.82), 1.0, 0.22)
        rahmen("Stein", p_fase, 0.34, (0.26, 0.25, 0.23), 0.0, 0.90, radius=0.04)

    # DIE FEINEN (0.110.0), fuer den Akzentrand um Leisten und Flaechen:
    # 32 x 32, das Band rund drei Texel stark, Schnittrand 6
    # (Rahmen/Indikator.FEIN_RAND). Sie liegen in Media/Fein.
    FEIN = os.path.join(HIER, "..", "Fein")
    os.makedirs(FEIN, exist_ok=True)
    for name, profil, farbe, rauh in (
            ("Stahl", p_wulst, (0.50, 0.53, 0.58), 0.30),
            ("Gold", p_wulst, (0.95, 0.62, 0.16), 0.26),
            ("Eisen", p_fase, (0.10, 0.10, 0.11), 0.50),
            ("Silber", p_wulst, (0.82, 0.82, 0.86), 0.22)):
        rahmen(name, profil, 0.20, farbe, 1.0, rauh, radius=0.06, px=32, ziel=FEIN)
