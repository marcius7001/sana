"""Rendert sechs weitere Balkentexturen mit Blender (0.109.0).

Aufruf (im Ordner Media/Balken):  python3 Grafiken_rendern.py
Braucht bpy (Blender als Python-Modul, pip install bpy), numpy, scipy.

Die zwoelf aelteren Texturen rechnet Grafiken_erzeugen.py aus Formeln.
Diese sechs sind HOEHENFELDER, die Cycles mit einer Sonne von oben
links beleuchtet -- daher Schlagschatten und Glanz, die eine Formel
ueber die Zeile nicht hergibt. Format und Regeln sind dieselben:
256 x 32, TGA 32 Bit, graustufig, deckend, hellster Wert nahe Weiss.

  Rohr, Rillen           aendern sich nur von oben nach unten. Nach
                         dem Rendern wird je Zeile gemittelt, damit
                         sie sich verzerrungsfrei strecken lassen.
  Segmente (32), Schuppen (16), Diamant (8), Sand (256)
                         kacheln. Das gerenderte Bild wird auf EINE
                         Periode gefaltet und daraus neu gelegt -- die
                         Naht stimmt damit Texel fuer Texel.

"Sand" ist nach einem Foto von Fliesssand NACHEMPFUNDEN, nicht daraus
gemacht: periodisches Rauschen, verzogen, als Relief gerendert.
"""
import struct, math, os
import numpy as np
import bpy, addon_utils
from scipy.ndimage import map_coordinates

HIER = os.path.dirname(os.path.abspath(__file__))
TMP = os.path.join(HIER, "_render.png")
W, H = 256, 32


def leeren():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    addon_utils.enable("cycles", default_set=True)


def welt(staerke):
    w = bpy.data.worlds.new("W"); bpy.context.scene.world = w
    w.use_nodes = True
    nt = w.node_tree; nt.nodes.clear()
    tc = nt.nodes.new("ShaderNodeTexCoord")
    dot = nt.nodes.new("ShaderNodeVectorMath"); dot.operation = 'DOT_PRODUCT'
    dot.inputs[1].default_value = (-0.25, 0.55, 0.80)
    mr = nt.nodes.new("ShaderNodeMapRange")
    mr.inputs[1].default_value = -1; mr.inputs[2].default_value = 1
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    e = ramp.color_ramp.elements
    e[0].position = 0.55; e[0].color = (0.015, 0.015, 0.02, 1)
    e[1].position = 0.97; e[1].color = (1, 1, 1, 1)
    ramp.color_ramp.interpolation = 'EASE'
    m = e.new(0.80); m.color = (0.22, 0.22, 0.24, 1)
    bg = nt.nodes.new("ShaderNodeBackground"); bg.inputs[1].default_value = staerke
    out = nt.nodes.new("ShaderNodeOutputWorld")
    nt.links.new(tc.outputs["Generated"], dot.inputs[0])
    nt.links.new(dot.outputs["Value"], mr.inputs[0])
    nt.links.new(mr.outputs[0], ramp.inputs[0])
    nt.links.new(ramp.outputs[0], bg.inputs[0])
    nt.links.new(bg.outputs[0], out.inputs[0])


def sonne(staerke, winkel):
    l = bpy.data.lights.new("S", 'SUN'); l.energy = staerke
    l.angle = math.radians(8)
    o = bpy.data.objects.new("S", l); bpy.context.scene.collection.objects.link(o)
    o.rotation_euler = [math.radians(a) for a in winkel]


def feld(h, x0, x1, y0, y1, rauh):
    """Ein Netz aus dem Hoehenfeld h (Zeile 0 liegt oben)."""
    ny, nx = h.shape
    X, Y = np.meshgrid(np.linspace(x0, x1, nx), np.linspace(y1, y0, ny))
    v = np.stack([X, Y, h], -1).reshape(-1, 3)
    i = np.arange(ny * nx).reshape(ny, nx)
    f = np.stack([i[:-1, :-1], i[1:, :-1], i[1:, 1:], i[:-1, 1:]], -1).reshape(-1, 4)
    me = bpy.data.meshes.new("F")
    me.vertices.add(len(v)); me.vertices.foreach_set("co", v.ravel())
    me.loops.add(len(f) * 4); me.loops.foreach_set("vertex_index", f.ravel())
    me.polygons.add(len(f))
    me.polygons.foreach_set("loop_start", np.arange(0, len(f) * 4, 4))
    me.polygons.foreach_set("loop_total", np.full(len(f), 4))
    me.polygons.foreach_set("use_smooth", np.ones(len(f), bool))
    me.update(); me.validate()
    o = bpy.data.objects.new("F", me); bpy.context.scene.collection.objects.link(o)
    m = bpy.data.materials.new("M"); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (0.85, 0.85, 0.85, 1)
    b.inputs["Roughness"].default_value = rauh
    me.materials.append(m)


def rendern():
    """8 x 1 Einheiten von oben, 1024 x 128; gibt Grau 0..1 in 256 x 32."""
    s = bpy.context.scene
    cam = bpy.data.cameras.new("C"); cam.type = 'ORTHO'; cam.ortho_scale = 8
    o = bpy.data.objects.new("C", cam); s.collection.objects.link(o)
    o.location = (4, 0.5, 10); s.camera = o
    s.render.engine = 'CYCLES'; s.cycles.device = 'CPU'
    s.cycles.samples = 96; s.cycles.seed = 1; s.cycles.use_denoising = True
    s.render.resolution_x = 1024; s.render.resolution_y = 128
    s.view_settings.view_transform = 'Standard'
    s.render.image_settings.file_format = 'PNG'
    s.render.filepath = TMP
    bpy.ops.render.render(write_still=True)
    bild = bpy.data.images.load(TMP)
    px = np.array(bild.pixels[:]).reshape(128, 1024, 4)[::-1, :, 0]   # oben zuerst
    os.remove(TMP)
    return px.reshape(32, 4, 256, 4).mean(axis=(1, 3))


# Das Netz reicht links und rechts eine Einheit ueber die acht hinaus:
# ein Schatten, der am rechten Rand faellt, kommt so auch links an.
NX, NY = 1281, 129


def gitter():
    return np.meshgrid(np.linspace(-1, 9, NX), np.linspace(1, 0, NY))


def rohr(X, Y):
    return 0.5 * np.sqrt(np.clip(1 - ((Y - 0.5) / 0.5) ** 2, 0, 1))


def rillen(X, Y):
    t = (Y * 4) % 1.0
    return 0.13 * np.sqrt(np.clip(1 - ((t - 0.5) / 0.5) ** 2, 0, 1))


def segmente(X, Y):         # Periode 1 Einheit = 32 Texel
    t = X % 1.0
    d = np.minimum(np.minimum(t, 1 - t) - 0.04, np.minimum(Y, 1 - Y))
    return 0.16 * np.clip(d / 0.16, 0, 1) ** 0.7


def schuppen(X, Y):         # Periode 0.5 = 16 Texel, Reihen versetzt
    h = np.zeros_like(X)
    for r in range(-1, 4):
        cy = 1.0 - r * 0.34
        t = ((X - (0.25 if r % 2 else 0.0)) % 0.5) - 0.25
        dy = cy - Y
        d2 = (t / 0.27) ** 2 + ((dy - 0.1) / 0.42) ** 2
        s = np.where((d2 < 1) & (dy > -0.32),
                     0.10 * np.sqrt(np.clip(1 - d2, 0, 1)) + 0.10 * np.clip(dy, 0, 1), 0)
        h = np.maximum(h, s)
    return h


def diamant(X, Y):          # Periode 0.25 = 8 Texel
    a = np.abs(((X + Y) % 0.25) / 0.25 - 0.5) * 2
    b = np.abs(((X - Y) % 0.25) / 0.25 - 0.5) * 2
    return 0.07 * np.minimum(a, b)


def rauschen(rng, ny, nx, fx, fy):
    """Periodisches Rauschen ueber die ganze Kachel."""
    ky = np.fft.fftfreq(ny)[:, None] * ny
    kx = np.fft.rfftfreq(nx)[None, :] * nx
    k = np.sqrt((kx / fx) ** 2 + (ky / fy) ** 2)
    f = np.fft.rfft2(rng.standard_normal((ny, nx))) / (1.0 + k ** 1.8) * np.exp(-(k / 6.0) ** 2)
    g = np.fft.irfft2(f, s=(ny, nx)); g -= g.mean()
    return g / np.abs(g).max()


def sandfeld():
    ny, nx = 256, 2048
    rng = np.random.default_rng(11)
    yy, xx = np.mgrid[0:ny, 0:nx].astype(float)
    wx = rauschen(rng, ny, nx, 2, 2); wy = rauschen(rng, ny, nx, 1.2, 3)
    h = np.zeros((ny, nx))
    for fx, fy, amp, warp in ((1.2, 3.15, 1.0, 0.20), (2.4, 6.75, 0.35, 0.12), (4.2, 12.6, 0.10, 0.06)):
        n = rauschen(rng, ny, nx, fx, fy)
        s = map_coordinates(n, [yy + warp * ny * wy * 0.6, xx + warp * nx * wx], order=1, mode='wrap')
        s = np.clip(1.0 - np.abs(s) * 2.2, -0.6, 1)
        h += amp * s ** 2 * np.sign(s)
    glatt = np.clip(rauschen(rng, ny, nx, 1.5, 1.5) * 2.2 + 0.05, 0, 1) ** 1.5
    h = h * (0.10 + 0.90 * glatt) + 0.5 * rauschen(rng, ny, nx, 2, 2)
    h = 0.05 * h / np.abs(h).max() + 0.0012 * rng.standard_normal((ny, nx))
    iy = np.arange(-64, ny + 64) % ny; ix = np.arange(-256, nx + 256) % nx
    return h[np.ix_(iy, ix)]


def schreibe(pfad, grau):
    g = (np.clip(grau, 0.0, 1.0) * 255 + 0.5).astype(np.uint8)
    h, w = g.shape
    bgra = np.dstack([g, g, g, np.full_like(g, 255)])[::-1]
    with open(pfad, "wb") as f:
        f.write(struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, w, h, 32, 8))
        f.write(bgra.tobytes())


def fertigen(name, grau, periode):
    if periode == 0:
        grau = np.repeat(grau.mean(axis=1, keepdims=True), W, axis=1)
    elif periode < W:
        grau = np.tile(grau.reshape(H, W // periode, periode).mean(axis=1), (1, W // periode))
    grau = grau / grau.max()
    schreibe(os.path.join(HIER, name + ".tga"), grau)
    print(name + ".tga")


FORMEN = [
    ("Rohr", rohr, 0.22, 0), ("Rillen", rillen, 0.28, 0),
    ("Segmente", segmente, 0.30, 32), ("Schuppen", schuppen, 0.35, 16),
    ("Diamant", diamant, 0.25, 8),
]

if __name__ == "__main__":
    for name, form, rauh, periode in FORMEN:
        leeren(); welt(0.55); sonne(2.2, (55, 0, -30))
        X, Y = gitter()
        feld(form(X, Y), -1, 9, 0, 1, rauh)
        fertigen(name, rendern(), periode)
    leeren(); welt(0.45); sonne(2.6, (60, 0, -40))
    feld(sandfeld(), -1, 9, -0.25, 1.25, 0.75)
    fertigen("Sand", rendern(), W)
