"""
Peças do mapa (vila de pescadores entre cerejeiras), feitas de blocos com cor em textura.
Cada função devolve uma Piece. 1 unidade = 1 stud, base em z = 0, frente para -Y (vira -Z no Roblox).

Cada cor vira um quadradinho no atlas com um degradê (embaixo mais escuro, borda de cima mais clara): dá
volume a cada bloco sem gastar triângulos.
"""
import math
import random
import bpy
import numpy as np
from mathutils import Euler, Matrix, Vector

PALETTE = {  # nome: tons usados ao acaso
    "stone": ["#A39C90", "#958E83", "#B0A99C", "#8A847B"], "stoneD": ["#777169", "#6B665F"],
    "stoneL": ["#D9D1C1", "#CBC2B0", "#E4DDCF"], "cliff": ["#9C8F7E", "#8B7F70", "#AD9F8C", "#7D7266", "#968876", "#A39480"],
    "cliffD": ["#6F665B", "#645C52"], "moss": ["#529A35", "#5DA83C", "#488C2F"], "mossL": ["#6FB847", "#7AC250"],
    "mossD": ["#3F7F2C", "#478A31"], "grass": ["#4F9C38", "#569F3C", "#4A9535"], "grassL": ["#68B446", "#72BC4C"],
    "grassD": ["#3F842F", "#478C33"], "path": ["#D2B98A", "#CBB181", "#D8C194", "#C6AB7B"],
    "cobble": ["#94897A", "#877D6F", "#A09585"], "sand": ["#E3CB92", "#DDC488", "#E9D39E"], "sandW": ["#C4A871", "#BC9F68"],
    "wood": ["#9A6338", "#8C5831", "#A66D40"], "woodD": ["#6B4227", "#5F3A22"], "woodL": ["#C4905A", "#BB864F", "#CD9B66"],
    "trunk": ["#7A4F31", "#6E462B", "#865938"], "leaf": ["#418F33", "#4A9B39", "#3A832E", "#53A43F"], "leafL": ["#66B445", "#72BF4D"],
    "leafD": ["#33752A", "#2D6A26"], "pine": ["#2F7D4A", "#2A7143", "#378A53"], "pineL": ["#4FA566", "#58AE6E"],
    "pineD": ["#1F5A37", "#1B5031"], "saku": ["#FF9EC9", "#F98FBE", "#FFABD1"], "sakuL": ["#FFC8E1", "#FFD5E8"],
    "sakuD": ["#E46FA4", "#DB6399"], "wall": ["#FBF1DC", "#F5E9D0"], "roof": ["#E9573F", "#DD4B35", "#F1654B"],
    "roofD": ["#B93A2A", "#AD3324"], "teal": ["#2FA39A", "#27968D", "#3AAFA5"], "tealD": ["#1C746D", "#186A64"],
    "white": ["#FFF9EE"], "red": ["#E8483C"], "blue": ["#2F86D8"], "blueD": ["#22609E"], "yellow": ["#FFC93C"],
    "gold": ["#FFC23A", "#FFCE52"], "goldL": ["#FFE48F"], "water": ["#2E9BE6", "#3BAAF0", "#2589D2"],
    "waterL": ["#77CCF9", "#94DAFC"], "foam": ["#EAF8FF", "#D8F1FF"], "lamp": ["#FFD873"], "iron": ["#3E434D", "#353A43"],
    "purple": ["#A583E8", "#9673DC"], "orange": ["#FF9440"], "lime": ["#A8D94A"], "rope": ["#D8BE8C"], "black": ["#2A2A33"],
    "coral": ["#FF7F6B"], "sky": ["#8FD8F5"], "glass": ["#8FD0EE"],
    # santuário: pedra lunar, relva encantada e cristais (g* brilham)
    "moon": ["#C9CCDD", "#BCC0D4", "#D6D9E6", "#B0B5CB"], "moonL": ["#E9EBF5", "#DFE2EF"], "moonD": ["#8E94B0", "#8389A6"],
    "herb": ["#4FA877", "#57B07F", "#489E6F"], "herbL": ["#6CC593", "#77CE9C"], "tori": ["#D8443C", "#CF3B35"], "toriD": ["#8F2530"],
    "night": ["#3B3566", "#443D73"], "cryT": ["#2FB7B5"], "cryP": ["#E0609F"], "cryV": ["#8D63DB"], "cryG": ["#E0A530"],
    "gT": ["#2FE0D2"], "gP": ["#FF6DB8"], "gV": ["#A06BFF"], "gG": ["#FFC03A"], "gW": ["#FFDF9A"],
    "wist": ["#A98BE0", "#9C7DD8", "#B498E6"], "wistL": ["#CDB8F4", "#D8C6F8"], "wistD": ["#7A5CBB", "#7153B0"],
    "sun": ["#F2B544", "#EBA936", "#F7C158"], "sunL": ["#FFD983", "#FFE29A"], "sunD": ["#C98428", "#BD7A22"],
    "aqua": ["#5CC4B8", "#4FB8AC", "#6ACDC2"], "aquaL": ["#9BE5DA", "#ABECE2"], "aquaD": ["#348C84", "#2E827A"],
}
GLOW = {"lamp", "gT", "gP", "gV", "gG", "gW"}
SLOTS = [(n, i) for n, tones in PALETTE.items() for i in range(len(tones))]
COLS = 21
CELL = 48
ROWS = math.ceil(len(SLOTS) * 2 / COLS)  # cada tom: lateral (degradê) e topo (liso)
SIZE = 1024
INDEX = {k: i for i, k in enumerate(SLOTS)}


def extend(colors, glow=()):
    """Cores a mais (lagos e peixes). Chame antes da primeira malha: o atlas passa a ter quadradinhos menores."""
    global SLOTS, INDEX, COLS, CELL
    PALETTE.update(colors)
    GLOW.update(glow)
    COLS, CELL = 32, 32
    SLOTS = [(n, i) for n, tones in PALETTE.items() for i in range(len(tones))]
    INDEX = {k: i for i, k in enumerate(SLOTS)}
    assert len(SLOTS) * 2 <= COLS * COLS, len(SLOTS)


def rgb(h):
    return np.array([int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)])


def atlas():
    im = bpy.data.images.get("MapaAtlas")
    if im:
        return im
    a = np.zeros((SIZE, SIZE, 4), np.float32)
    a[..., 3] = 1
    for i, (n, t) in enumerate(SLOTS):
        c = rgb(PALETTE[n][t])
        for k in range(2):
            j = i * 2 + k
            x, y = (j % COLS) * CELL, (j // COLS) * CELL
            v = np.linspace(0, 1, CELL)[:, None, None]
            if n in GLOW:
                tile = np.ones((CELL, CELL, 3)) * c
            elif k == 0:  # lateral: escuro embaixo, filete claro em cima
                tile = np.ones((CELL, CELL, 3)) * c * (.78 + .24 * v)
                tile[-round(CELL * .146):] = np.minimum(1, c * 1.13)
            else:  # topo: liso, com borda um pouco mais clara
                tile = np.ones((CELL, CELL, 3)) * c * 1.03
                e = CELL // 8
                for s in (slice(0, e), slice(-e, None)):
                    tile[s] = c * 1.12
                    tile[:, s] = c * 1.12
            a[y:y + CELL, x:x + CELL, :3] = np.clip(tile, 0, 1)
    im = bpy.data.images.new("MapaAtlas", SIZE, SIZE)
    im.pixels.foreach_set(a.ravel())
    im.update()
    im.pack()
    return im


def material():
    m = bpy.data.materials.get("Mapa")
    if m:
        return m
    m = bpy.data.materials.new("Mapa")
    m.use_nodes = True
    nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = atlas()
    nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = .8
    b.inputs["Specular IOR Level"].default_value = .2
    return m


def glow_material():
    m = bpy.data.materials.get("MapaLuz")
    if m:
        return m
    m = bpy.data.materials.new("MapaLuz")
    m.use_nodes = True
    nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = atlas()
    for k in ("Base Color", "Emission Color"):
        nt.links.new(t.outputs["Color"], b.inputs[k])
    b.inputs["Emission Strength"].default_value = .75
    return m


FACES = (  # cantos (x, y, z) no sentido certo, e se é topo
    (((-1, -1, -1), (1, -1, -1), (1, -1, 1), (-1, -1, 1)), 0), (((1, 1, -1), (-1, 1, -1), (-1, 1, 1), (1, 1, 1)), 0),
    (((1, -1, -1), (1, 1, -1), (1, 1, 1), (1, -1, 1)), 0), (((-1, 1, -1), (-1, -1, -1), (-1, -1, 1), (-1, 1, 1)), 0),
    (((-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)), 1), (((-1, 1, -1), (1, 1, -1), (1, -1, -1), (-1, -1, -1)), 2))


class Piece:
    def __init__(self, name, seed=1):
        self.name, self.boxes, self.r = name, [], random.Random(seed)
        self.detail = False  # True: o que for criado é enfeite e some no modo desempenho
        self.solid = []      # caixas de colisão: (x, y, z da base, largura, fundo, altura, giro)

    def wall(self, x, y, z, sx, sy, h, yaw=0.0):
        self.solid.append((x, y, z, sx, sy, h, yaw))
        return self

    def b(self, x, y, z, sx, sy, h, col, yaw=0.0, pitch=0.0, roll=0.0):
        """Bloco com a base em z; pitch inclina em X, roll em Y, yaw gira em Z (graus)."""
        tone = self.r.randrange(len(PALETTE[col]))
        rot = Euler([math.radians(k) for k in (pitch, roll, yaw)], "XYZ").to_matrix()
        self.boxes.append((Vector((x, y, z + h / 2)), Vector((sx, sy, h)) / 2, rot, col, tone, self.detail))
        return self

    def beam(self, a, b, w, col, w2=None):
        """Viga de a até b."""
        a, b = Vector(a), Vector(b)
        d = b - a
        rot = d.to_track_quat("Z", "Y").to_matrix()
        tone = self.r.randrange(len(PALETTE[col]))
        self.boxes.append(((a + b) / 2, Vector((w, w2 or w, d.length)) / 2, rot, col, tone, self.detail))
        return self

    def add(self, other, x=0, y=0, z=0, yaw=0.0, s=1.0):
        m = Matrix.Rotation(math.radians(yaw), 3, "Z")
        for c, h, rot, col, tone, det in other.boxes:
            self.boxes.append((m @ (c * s) + Vector((x, y, z)), h * s, m @ rot, col, tone, det or self.detail))
        return self

    def groups(self):
        """Caixas por malha: '' (base), 'd' (enfeite) e uma por cor que brilha ('gT', 'd_gT'...)."""
        out = {}
        for b in self.boxes:
            col, det = b[3], b[5]
            key = "_".join(k for k in ("d" if det else "", col if col in GLOW else "") if k)
            out.setdefault(key, []).append(b)
        return out

    def mesh(self, boxes=None, name=None):
        vs, fs, uv, mi = [], [], [], []
        for c, h, rot, col, tone, _ in (self.boxes if boxes is None else boxes):
            flat = abs(rot[2][2]) > .999
            for corners, kind in FACES:
                if kind == 2 and flat and c.z - h.z <= .02:
                    continue  # embaixo de quem está no chão ninguém vê
                k = len(vs)
                vs += [c + rot @ Vector((p[0] * h.x, p[1] * h.y, p[2] * h.z)) for p in corners]
                fs.append((k, k + 1, k + 2, k + 3))
                uv += tile_uv(col, tone, kind == 1)
                mi.append(1 if col in GLOW else 0)
        return make_mesh(name or self.name, vs, fs, uv, mi)


def tile_uv(col, tone, top):
    j = INDEX[(col, tone)] * 2 + (1 if top else 0)
    x0, y0, e = (j % COLS) * CELL + 2.5, (j // COLS) * CELL + 2.5, CELL - 5
    return [((x0 + a * e) / SIZE, (y0 + b * e) / SIZE) for a, b in ((0, 0), (1, 0), (1, 1), (0, 1))]


def make_mesh(name, vs, fs, uv, mi=None):
    me = bpy.data.meshes.new("Mapa_" + name)
    me.from_pydata(vs, [], fs)
    me.uv_layers.new(name="UVMap").data.foreach_set("uv", [k for p in uv for k in p])
    me.materials.append(material())
    me.materials.append(glow_material())
    if mi:
        me.polygons.foreach_set("material_index", mi)
    me.update()
    return me


# ------------------------------------------------------------------ natureza
def cliff(w=36, h=50, seed=1, name="Paredao"):
    """Paredão de rocha em colunas quebradas, com musgo nos degraus e plantas caindo."""
    p = Piece(name, seed)
    p.wall(0, 2.5, 0, w, 13, h)
    r = p.r
    x = -w / 2
    while x < w / 2 - .5:
        cw = min(r.choice((3, 4, 5, 6, 7)), w / 2 - x)
        z, lean = 0, r.uniform(-1.5, 1.5)
        top = h * r.uniform(.86, 1.04)
        while z < top:
            ch = min(r.uniform(5, 15), top - z + .01)
            f = -4.5 + lean + r.uniform(-1.6, 1.6) + z * .07  # frente da rocha, recuando com a altura
            p.b(x + cw / 2, f + 6, z, cw + .12, 12, ch, "cliff" if r.random() < .82 else "cliffD")
            p.detail = True
            if r.random() < .3:  # lasca saliente
                sw = cw * r.uniform(.35, .7)
                p.b(x + r.uniform(sw / 2, cw - sw / 2), f - .3, z + r.uniform(0, ch * .3), sw, 1.6, ch * r.uniform(.3, .65), "cliff")
            if z + ch < top - 1 and r.random() < .42:  # degrau com musgo
                p.b(x + cw / 2, f + .6, z + ch - .35, cw + .9, 3.4, .95, "moss")
                p.b(x + cw / 2 + r.uniform(-.6, .6), f + .2, z + ch + .5, cw * .55, 2.0, .45, "mossL")
                for _ in range(r.randint(1, 3)):
                    ln = r.uniform(1, 4.5)
                    p.b(x + r.uniform(.6, max(cw - .6, .7)), f - 1.15, z + ch - ln, .8, .5, ln, r.choice(("moss", "mossD")))
            z += ch
            p.detail = False
        p.b(x + cw / 2, 1.6 + top * .07, top - .2, cw + .7, 13.5, 1.5, "grass")
        if r.random() < .6:
            p.b(x + cw / 2, -4.6 + top * .07 + lean, top - r.uniform(1.4, 3), cw * .6, 1.0, 3, "mossD")
        x += cw
    return p


def waterfall(w=20, h=50, seed=3):
    """Queda d'água em faixas de vários azuis, com pedras no meio do caminho e espuma no pé."""
    p = Piece("Cascata", seed)
    r = p.r
    x = -w / 2
    while x < w / 2 - .1:
        s = min(r.choice((.7, 1.0, 1.4, 1.8)), w / 2 - x)
        edge = abs(x + s / 2) / (w / 2)
        z = 0
        while z < h:
            ln = min(r.uniform(5, 16), h - z)
            col = r.choice(("water", "water", "waterL")) if edge < .8 else r.choice(("waterL", "foam"))
            p.b(x + s / 2, r.uniform(-.5, .5) + edge * .8, z, s, 1.6, ln, col)
            z += ln
        for _ in range(r.randint(0, 2)):
            p.b(x + s / 2, -.95, r.uniform(3, h - 9), s * .45, .5, r.uniform(3, 9), "foam")
        x += s
    for z, side in ((h * .62, -1), (h * .34, 1)):  # degraus de pedra que dividem a água
        p.b(side * w * .26, -1.2, z, w * .34, 4.0, 2.2, "cliffD")
        p.b(side * w * .26, -1.6, z + 2.0, w * .3, 3.4, .7, "moss")
        p.b(side * w * .02, -2.0, z + 1.6, w * .22, 1.5, 1.1, "foam")
    p.b(0, .6, h - .4, w + .4, 6, 1.0, "waterL")
    for _ in range(46):
        k = r.uniform(.8, 2.4)
        p.b(r.uniform(-w / 2 - 1.5, w / 2 + 1.5), r.uniform(-5, .5), 0, k, k, k * r.uniform(.5, 1), r.choice(("foam", "foam", "waterL")),
            r.uniform(0, 90))
    return p


def crown(p, x, y, z, s, kind):
    """Tufo de folhas: sombra embaixo e uma cúpula de blocos médios, mais claros no alto."""
    r = p.r
    dark, light = kind + "D", kind + "L"
    p.b(x, y, z, 7.0 * s, 7.0 * s, 1.4 * s, dark, r.uniform(-14, 14))
    p.b(x, y, z + 1.0 * s, 6.6 * s, 6.4 * s, 2.0 * s, kind, r.uniform(-14, 14))
    for ring, n in ((0, 1), (2.3, 6), (4.1, 10)):
        for i in range(n):
            a = i / n * math.tau + r.uniform(-.2, .2)
            d = ring * s * r.uniform(.9, 1.1)
            k = r.uniform(2.1, 2.9) * s
            top = 3.0 - ring * .46 + r.uniform(-.25, .35)
            col = light if top > 2.55 or r.random() < .16 else kind if r.random() < .86 else dark
            p.b(x + math.cos(a) * d, y + math.sin(a) * d, z + (top - 1.0) * s, k, k, r.uniform(1.4, 2.0) * s, col, r.uniform(-22, 22))
    was, p.detail = p.detail, True
    for i in range(5):  # pontas caindo
        a = r.uniform(0, math.tau)
        p.b(x + math.cos(a) * 3.9 * s, y + math.sin(a) * 3.9 * s, z - .7 * s, 1.5 * s, 1.5 * s, 1.5 * s, dark if i % 2 else kind, r.uniform(0, 90))
    p.detail = was


def tree(kind="leaf", seed=2, h=13, name=None):
    p = Piece(name or ("Cerejeira" if kind == "saku" else "Carvalho"), seed)
    p.wall(0, 0, 0, 3.2, 3.2, h)
    r = p.r
    bend = r.uniform(-.8, .8)
    z, w = 0, 3.6
    while z < h:  # tronco em tábuas torcidas
        ln = r.uniform(2.6, 4)
        k = z / h
        for dx, dy in ((-.28, -.25), (.3, -.2), (0, .3)):
            p.b(bend * math.sin(k * 3) + dx * w, dy * w, z - .2, w * .56, w * .56, ln + .5, "trunk", r.uniform(-12, 12))
        z += ln
        w *= .86
    for i in range(6):  # raízes
        a = i / 6 * math.tau + r.uniform(-.3, .3)
        p.beam((math.cos(a) * .8, math.sin(a) * .8, 1.9), (math.cos(a) * 3.6, math.sin(a) * 3.6, -.3), 1.1, "trunk")
    tips = [(0, 0, h - 1, 1.15)]
    for i in range(5):
        a = i / 5 * math.tau + r.uniform(-.3, .3)
        d = r.uniform(5.2, 7)
        tips.append((math.cos(a) * d, math.sin(a) * d * .9, h - r.uniform(2.4, 4.4), r.uniform(.78, .98)))
    tips.append((r.uniform(-2, 2), r.uniform(-2, 2), h + 3, .85))
    for x, y, tz, s in tips:
        p.beam((bend * .4, 0, h * .62), (x * .8, y * .8, tz + .5), 1.1, "trunk")
        crown(p, x, y, tz, s, kind)
    p.detail = True
    if kind == "saku":
        for _ in range(14):
            a, d = r.uniform(0, math.tau), r.uniform(2, 10)
            p.b(math.cos(a) * d, math.sin(a) * d, 0, .55, .45, .1, "sakuL", r.uniform(0, 90))
    return p


def pine(seed=4, h=20, name="Pinheiro"):
    p = Piece(name, seed)
    p.wall(0, 0, 0, 2.2, 2.2, 18)
    r = p.r
    p.b(0, 0, 0, 1.7, 1.7, 5, "trunk")
    n = 6
    for i in range(n):
        k = i / n
        w = 10.5 * (1 - k) ** .85 + 1.4
        z = 2.6 + k * (h - 4)
        for a in (0, 45):
            t = r.uniform(-6, 6)
            p.b(0, 0, z, w, w, 1.2, "pineD", a + t)
            p.b(0, 0, z + 1.0, w * .84, w * .84, 1.5, "pine", a + t)
        p.b(0, 0, z + 2.3, w * .58, w * .58, .8, "pineL", r.uniform(0, 45))
        for j in range(8):
            a = j / 8 * math.tau + k
            p.b(math.cos(a) * w * .52, math.sin(a) * w * .52, z - .5, 1.3, 1.3, 1.2, "pineD" if j % 2 else "pine", math.degrees(a))
    p.b(0, 0, h - .6, 1.0, 1.0, 2.2, "pineL", 45)
    return p


def palm(seed=5, h=17):
    p = Piece("Coqueiro", seed)
    p.wall(0, 0, 0, 1.8, 1.8, 14)
    r = p.r
    a = Vector((0, 0, 0))
    for i in range(9):
        k = (i + 1) / 9
        b = Vector((4.6 * k ** 1.7, .5 * math.sin(k * 3), h * k))
        p.beam(a, b, 1.75 - .7 * k, "woodL" if i % 2 else "wood")
        a = b
    for i in range(8):
        t = i / 8 * math.tau + r.uniform(-.15, .15)
        q, ang = a.copy(), .5
        for j in range(5):
            d = Vector((math.cos(t) * math.cos(ang), math.sin(t) * math.cos(ang), math.sin(ang))) * 1.9
            p.beam(q, q + d, (2.3, 2.7, 2.4, 1.7, .9)[j], ("leaf", "leafL", "leaf", "leafL", "leaf")[j], .45)
            q, ang = q + d, ang - .42
    for t in (0.4, 2.4, 4.4):
        p.b(a.x + math.cos(t) * .9, a.y + math.sin(t) * .9, a.z - 1.4, 1.15, 1.15, 1.15, "woodD", 30)
    return p


def bush(seed=6, flowers=None, kind="leaf"):
    p = Piece("Arbusto", seed)
    r = p.r
    p.b(0, 0, 0, 5.2, 4.2, 2.4, kind + "D", 8)
    for _ in range(7):
        a, d, k = r.uniform(0, math.tau), r.uniform(.7, 2.3), r.uniform(1.8, 3.0)
        p.b(math.cos(a) * d, math.sin(a) * d * .8, r.uniform(0, 1.3), k, k, k * .85, r.choice((kind, kind, kind + "L")), r.uniform(0, 90))
    p.b(.2, 0, 2.5, 2.8, 2.4, .8, kind + "L", 20)
    if flowers:
        for _ in range(9):
            a, d = r.uniform(0, math.tau), r.uniform(.8, 2.9)
            p.b(math.cos(a) * d, math.sin(a) * d * .8, 1.6 + (2.9 - d) * .75, .62, .62, .5, flowers, r.uniform(0, 90))
    return p


def rock(seed=7, moss=True, n=3):
    p = Piece("Pedra", seed)
    p.wall(0, 0, 0, 4.4, 4.2, 3.4)
    r = p.r
    for i in range(n):
        s = (3.6, 2.4, 1.7, 1.4)[i]
        a, d = r.uniform(0, math.tau), 0 if i == 0 else 2.6
        x, y = math.cos(a) * d, math.sin(a) * d
        for t in (0, 45):
            p.b(x, y, 0, s * 1.15, s, s * .78, "stone", t + r.uniform(-8, 8))
        p.b(x, y, s * .7, s * .86, s * .8, s * .2, "stone", 20)
        if moss and i < 2:
            p.b(x, y, s * .86, s * .8, s * .72, .32, "moss", 20)
            p.b(x + s * .1, y - s * .42, s * .5, s * .35, .3, s * .42, "mossD", 12)
    return p


def flowers(col="red", seed=8, n=6):
    p = Piece("Flores", seed)
    r = p.r
    for _ in range(n):
        x, y, h = r.uniform(-1.7, 1.7), r.uniform(-1.3, 1.3), r.uniform(1.0, 1.9)
        p.b(x, y, 0, .2, .2, h, "leafD")
        p.b(x + .25, y, .1, .7, .16, .28, "leafL", r.uniform(0, 180), 0, -28)
        t = r.uniform(0, 90)
        p.b(x, y, h, .95, .36, .34, col, t)
        p.b(x, y, h, .36, .95, .34, col, t)
        p.b(x, y, h + .22, .34, .34, .24, "yellow" if col != "yellow" else "orange", t)
    return p


def tuft(seed=9):
    p = Piece("Capim", seed)
    r = p.r
    for _ in range(6):
        p.b(r.uniform(-.8, .8), r.uniform(-.6, .6), 0, .26, .2, r.uniform(.8, 1.7), r.choice(("grassL", "grass", "grassD")),
            r.uniform(0, 90), r.uniform(-16, 16), r.uniform(-16, 16))
    return p


# ------------------------------------------------------------------ vila
def barrel(seed=10, fill=None):
    p = Piece("Barril", seed)
    p.wall(0, 0, 0, 2, 2, 2.5)
    for a in (0, 45):
        p.b(0, 0, 0, 1.75, 1.75, .7, "wood", a)
        p.b(0, 0, .7, 2.0, 2.0, 1.1, "wood", a)
        p.b(0, 0, 1.8, 1.75, 1.75, .7, "wood", a)
        p.b(0, 0, .55, 2.05, 2.05, .22, "iron", a)
        p.b(0, 0, 1.75, 2.05, 2.05, .22, "iron", a)
    p.b(0, 0, 2.45, 1.4, 1.4, .1, fill or "woodL", 22)
    return p


def crate(fruit="red", seed=11):
    p = Piece("Caixote", seed)
    p.wall(0, 0, 0, 2.6, 1.9, 1.3)
    r = p.r
    p.b(0, 0, .1, 2.3, 1.7, .9, "woodD")
    for y in (-.9, .9):
        for z in (.05, .55):
            p.b(0, y, z, 2.6, .16, .4, "woodL")
    for x in (-1.25, 1.25):
        p.b(x, 0, 0, .18, 1.9, 1.05, "wood")
    for i in range(4):
        for j in range(3):
            k = r.uniform(.5, .62)
            p.b(-.8 + i * .53, -.5 + j * .5, .82 + r.uniform(0, .16), k, k, k * .85, fruit, r.uniform(0, 90))
    return p


def stall(col="red", fruits=("red", "orange", "lime", "purple"), seed=12, name="BarracaFrutas", rods=False):
    """Barraca de feira. Balcão, placa e área de exposição ficam nas medidas da Stand do jogo."""
    p = Piece(name, seed)
    r = p.r
    W, D = 13, 7.5
    for i in range(13):
        p.b(-6 + i, 0, 0, .94, D + 1, .35, r.choice(("wood", "woodL")))
    for x in (-W / 2 + .5, W / 2 - .5):
        for y, h in ((-D / 2 + .4, 8.6), (D / 2 - .4, 10.2)):
            p.b(x, y, 0, .75, .75, h, "wood")
            p.b(x, y, 0, 1.05, 1.05, .8, "woodD")
    p.b(0, -D / 2 + 1.3, .3, W - .6, 2.0, 2.7, "woodD")  # balcão
    for i in range(12):
        p.b(-5.5 + i, -D / 2 + .25, .35, .9, .24, 2.6, r.choice(("wood", "woodL")))
    p.b(0, -D / 2 + 1.2, 2.95, W + .3, 2.7, .4, "woodL")
    if rods:
        for i in range(6):
            x = -4.6 + i * 1.85
            p.beam((x, .9, .4), (x + .3, 1.8, 7.6), .2, ("woodL", "teal", "red", "purple", "blue", "gold")[i])
            p.b(x, .8, 1.3, .55, .45, .6, "iron")
        p.b(0, 1.5, 3.1, 11.4, .3, .35, "woodD")
        for i, c in enumerate(("coral", "sky", "yellow")):  # peixes no gelo
            p.b(-3.6 + i * 3.4, -2.6, 3.35, 2.4, 1.5, .5, "white")
            p.b(-3.7 + i * 3.4, -2.6, 3.8, 1.3, .55, .42, c, 14)
            p.b(-2.8 + i * 3.4, -2.4, 3.8, .4, .75, .4, c, 40)
    else:
        for i, f in enumerate(fruits):
            p.add(crate(f, seed + i), -4.6 + i * 3.05, -2.55, 3.35, 0, .95)
        for i, f in enumerate(reversed(fruits)):
            p.add(crate(f, seed + 9 + i), -4.6 + i * 3.05, 1.9, 2.6, 0, .95)
        p.b(0, 1.9, .35, 12, 2, 2.3, "wood")
    n = 11  # toldo listrado com babado
    sw = (W + 2.2) / n
    ang = 17
    for i in range(n):
        x = -(W + 2.2) / 2 + sw * (i + .5)
        c = col if i % 2 == 0 else "white"
        p.b(x, -.3, 9.15, sw + .02, D + 3.2, .42, c, 0, ang)
        p.b(x, -D / 2 - 1.75, 6.95, sw + .02, .32, 1.25, c)
        p.b(x, -D / 2 - 1.75, 6.6, sw * .6, .32, .4, c)
    p.b(0, -D / 2 - 2.0, 8.3, 9.4, .5, 2.9, "woodD")  # moldura: a placa com o texto (8,6 x 2,1) é peça do jogo
    for x in (-4.4, 4.4):
        p.b(x, -D / 2 - 2.1, 8.1, .6, .6, 3.3, "gold")
    p.wall(0, -D / 2 + 1.2, 0, W, 2.8, 3.4)
    p.wall(0, 2.0, 0, W, 2.6, 3.0)
    for x in (-W / 2 + .5, W / 2 - .5):
        p.wall(x, 0, 0, 1, D, 8)
    return p


def house(roof="roof", seed=13, W=17, D=13, name="Casa"):
    p = Piece(name, seed)
    p.wall(0, 0, 0, W + 1, D + 1, 11)
    p.wall(0, 0, 11, W + 2, D * .55, 6)
    r = p.r
    H = 9.5
    for t in range(16):  # base de pedra
        for s in (-1, 1):
            p.b(-W / 2 + (t + .5) * W / 16, s * (D / 2 + .15), 0, W / 16 + .04, .9, r.choice((1.5, 1.8, 2.1)), "stone")
    for t in range(12):
        for s in (-1, 1):
            p.b(s * (W / 2 + .15), -D / 2 + (t + .5) * D / 12, 0, .9, D / 12 + .04, r.choice((1.5, 1.8, 2.1)), "stone")
    p.b(0, 0, 0, W, D, H, "wall")
    for x in (-W / 2, -W / 6, W / 6, W / 2):  # madeirame
        for s in (-1, 1):
            p.b(x, s * (D / 2 + .05), 1.4, .8, .5, H - 1.4, "woodD")
    for y in (-D / 2, 0, D / 2):
        for s in (-1, 1):
            p.b(s * (W / 2 + .05), y, 1.4, .5, .8, H - 1.4, "woodD")
    for s in (-1, 1):
        p.b(0, s * (D / 2 + .1), H - .8, W + .8, .55, .9, "woodD")
        p.b(s * (W / 2 + .1), 0, H - .8, .55, D + .8, .9, "woodD")
    for x0 in (-W / 3, W / 3):  # travas em diagonal
        p.beam((x0 - 2.2, -D / 2 - .1, 6.6), (x0 + 2.2, -D / 2 - .1, H - .6), .5, "woodD")
    p.b(0, -D / 2 - .2, 0, 3.6, .6, 6.2, "woodD")  # porta
    p.b(0, -D / 2 - .45, .2, 2.8, .4, 5.5, "teal" if roof == "roof" else "red")
    p.b(.9, -D / 2 - .75, 2.8, .35, .3, .35, "gold")
    p.b(0, -D / 2 - 1.4, 0, 4.6, 2.2, .5, "stoneL")
    for x in (-W / 3, W / 3):  # janelas com floreira
        p.b(x, -D / 2 - .15, 3.4, 3.0, .5, 3.0, "woodL")
        p.b(x, -D / 2 - .35, 3.7, 2.4, .35, 2.4, "glass")
        p.b(x, -D / 2 - .5, 3.7, .25, .3, 2.4, "woodL")
        p.b(x, -D / 2 - .5, 4.8, 2.4, .3, .25, "woodL")
        for s in (-1, 1):
            p.b(x + s * 1.95, -D / 2 - .35, 3.5, .85, .3, 2.8, "teal" if roof == "roof" else "roof")
        p.b(x, -D / 2 - .95, 2.5, 3.2, 1.1, .8, "wood")
        for i in range(5):
            p.b(x - 1.2 + i * .6, -D / 2 - .95, 3.2, .6, .6, r.uniform(.4, .8), r.choice(("coral", "yellow", "saku", "leaf")), 20)
    # telhado de duas águas em fileiras de telhas (cumeeira no eixo X)
    over, rows, ang = 2.0, 8, 44
    run = D / 2 + over
    rise = run * math.tan(math.radians(ang))
    for s in (-1, 1):
        for i in range(rows):
            k = (i + .5) / rows
            y, z = s * run * (1 - k), H - over * .75 + rise * k
            ln = run / rows / math.cos(math.radians(ang)) + .75
            x = -W / 2 - 1.6
            while x < W / 2 + 1.55:
                tw = min(r.choice((1.7, 2.1, 2.6)), W / 2 + 1.6 - x)
                p.b(x + tw / 2, y, z - .3, tw - .05, ln, .62 + r.uniform(0, .12), roof if r.random() < .8 else roof + "D", 0, -s * (ang - 7))
                x += tw
    p.b(0, 0, H - over * .75 + rise - .2, W + 3.6, 1.5, 1.0, roof + "D")
    for s in (-1, 1):  # empena
        for i in range(7):
            k = i / 7
            p.b(s * (W / 2 - .3), 0, H + k * (rise - 2.2), .7, D * (1 - k) + .1, (rise - 2) / 7 + .1, "wall")
        p.b(s * (W / 2 + .1), 0, H, .5, .7, rise - 2.6, "woodD")
        p.b(s * (W / 2 + .15), 0, H + 1.6, .5, 2.2, 2.2, "glass")
    p.b(W / 4, 2.6, H + 3.5, 2.6, 2.4, 6.6, "stone")  # chaminé
    p.b(W / 4, 2.6, H + 10, 3.1, 2.9, .8, "stoneL")
    # água-furtada
    p.b(-W / 4 + .6, -3.2, H + 1.3, 3.8, 4.4, 3.3, "wall")
    p.b(-W / 4 + .6, -5.45, H + 1.9, 2.0, .3, 2.0, "glass")
    for s in (-1, 1):
        p.b(-W / 4 + .6 + s * 1.35, -3.6, H + 4.5, 3.5, 5.4, .6, roof, 0, 0, s * 38)
    return p


def lamp(seed=14):
    """Poste que é uma vara de pesca, com a lanterna pendurada na linha."""
    p = Piece("Poste", seed)
    p.wall(0, 0, 0, 1.6, 1.6, 12)
    for a in (0, 45):
        p.b(0, 0, 0, 2.0, 2.0, .7, "stone", a)
    p.b(0, 0, .6, 1.3, 1.3, .8, "stoneL", 20)
    pts = [(0, 0, 1), (0, 0, 5), (.15, 0, 8.6), (.8, 0, 11.2), (2.1, 0, 12.8), (3.7, 0, 13.3)]
    for i, (a, b) in enumerate(zip(pts, pts[1:])):
        p.beam(a, b, (.95, .78, .6, .46, .36)[i], ("woodD", "wood", "wood", "woodL", "woodL")[i])
    for z in (2.2, 5.0, 8.4):
        p.b(0 if z < 6 else .12, 0, z, 1.05 if z < 6 else .85, 1.05 if z < 6 else .85, .3, "gold")
    p.b(.75, 0, 3.2, .9, .7, 1.0, "iron")
    p.b(3.65, 0, 11.6, .1, .1, 1.7, "white")
    p.b(3.65, 0, 11.1, 1.5, 1.5, .4, "iron")
    p.b(3.65, 0, 11.45, .9, .9, .4, "iron", 45)
    p.b(3.65, 0, 9.5, 1.15, 1.15, 1.6, "lamp")
    for x in (-.6, .6):
        for y in (-.6, .6):
            p.b(3.65 + x, y, 9.4, .2, .2, 1.8, "iron")
    p.b(3.65, 0, 9.1, 1.5, 1.5, .35, "iron")
    return p


def fountain(seed=15):
    """Fonte do Ovo Dourado em três andares."""
    p = Piece("Fonte", seed)
    for t in (0, 45):
        p.wall(0, 0, 0, 24, 10, .75, t)
        p.wall(0, 0, 0, 24, 10, .75, t + 90)
        p.wall(0, 0, 0, 20.4, 8.6, 3.9, t)
        p.wall(0, 0, 0, 20.4, 8.6, 3.9, t + 90)
    p.wall(0, 0, 0, 8, 8, 14)
    r = p.r

    def octa(rad, z, h, th, col, n=8, jitter=0.0):
        side = 2 * rad * math.tan(math.pi / n)
        for i in range(n):
            a = (i + .5) / n * math.tau
            p.b(math.cos(a) * (rad - th / 2), math.sin(a) * (rad - th / 2), z, th, side + .12, h + r.uniform(0, jitter), col, math.degrees(a))
    octa(13, 0, .7, 4, "stoneL")
    octa(11.4, .5, .6, 3, "stone")
    for a in (0, 22.5, 45, 67.5):
        p.b(0, 0, .3, 19.5, 8.2, 1.5, "water", a)
    octa(10.4, .9, 2.4, 1.5, "stone", 16, .0)
    octa(10.9, 3.2, .7, 2.3, "stoneL", 8)
    for i in range(8):
        a = (i + .5) / 8 * math.tau
        p.b(math.cos(a + math.pi / 8) * 11, math.sin(a + math.pi / 8) * 11, .9, 1.6, 1.6, 3.3, "stoneL", math.degrees(a))
        p.b(math.cos(a + math.pi / 8) * 11, math.sin(a + math.pi / 8) * 11, 4.2, 1.1, 1.1, .5, "gold", math.degrees(a))
    for rad, z, h in ((5.6, 1.8, 4.2), (3.3, 6.0, 3.4)):
        for a in (0, 45):
            p.b(0, 0, z, rad * .95, rad * .95, h, "stone", a + 10)
        octa(rad, z + h - .2, 1.1, 1.0, "stoneL", 8)
        for a in (0, 45):
            p.b(0, 0, z + h, rad * 1.45, rad * 1.45, .7, "waterL", a)
        n = 24 if rad > 5 else 16  # cortinas de água em fios
        for i in range(n):
            if i % 4 == 3:
                continue
            a = i / n * math.tau
            top = z + h + r.uniform(.2, .6)
            low = 1.6 if rad > 5 else 6.6
            c = ("waterL", "water", "foam")[i % 4]
            p.b(math.cos(a) * (rad + .15), math.sin(a) * (rad + .15), low, .35, rad * .17, top - low, c, math.degrees(a))
            p.b(math.cos(a) * (rad + .5), math.sin(a) * (rad + .5), low - .15, 1.0, .9, r.uniform(.3, .7), "foam", math.degrees(a) + 20)
    z = 10.2
    for w, h in ((1.6, .5), (2.3, .7), (2.7, 1.0), (2.5, .8), (1.9, .7), (1.1, .5)):  # ovo
        for a in (0, 45):
            p.b(0, 0, z, w, w, h, "gold", a)
        z += h - .02
    p.b(-.5, -1.25, 12.4, .5, .3, .9, "goldL")
    for i in range(8):
        a = i / 8 * math.tau
        p.b(math.cos(a) * 1.35, math.sin(a) * 1.35, 11.5, .5, .5, .4, "coral" if i % 2 else "white", 45)
    return p


def bunting(ln=24, seed=16, h=11):
    """Varal de bandeirinhas entre dois mastros."""
    p = Piece("Bandeirinhas", seed)
    cols = ("coral", "yellow", "teal", "saku", "sky", "white")
    for s in (-1, 1):
        p.b(s * ln / 2, 0, 0, .7, .7, h + 1, "wood")
        p.b(s * ln / 2, 0, h + 1, 1.0, 1.0, .5, "gold", 45)
    n = 12
    f = lambda k: h - 2.6 * (1 - (2 * k - 1) ** 2)
    for i in range(n):
        a, b = i / n, (i + 1) / n
        p.beam((-ln / 2 + ln * a, 0, f(a)), (-ln / 2 + ln * b, 0, f(b)), .14, "rope")
        m = (a + b) / 2
        x, z = -ln / 2 + ln * m, f(m)
        c = cols[i % len(cols)]
        p.b(x, 0, z - 1.1, 1.25, .12, 1.0, c)
        p.b(x, 0, z - 1.65, .7, .12, .6, c)
    return p


def bench(seed=17):
    p = Piece("Banco", seed)
    p.wall(0, .2, 0, 6.4, 2.2, 1.9)
    for x in (-2.4, 2.4):
        p.b(x, 0, 0, .7, 2.0, 1.5, "stone")
    for i in range(3):
        p.b(0, -.7 + i * .7, 1.5, 6.4, .6, .35, "woodL")
    for z in (2.4, 3.2):
        p.b(0, 1.15, z, 6.4, .3, .6, "wood", 0, -8)
    for x in (-2.4, 2.4):
        p.b(x, 1.2, 1.6, .5, .4, 2.3, "woodD", 0, -8)
    return p


def boat(col="teal", seed=18):
    """Barquinho na areia, com remos, rede e boia. Proa em -Y."""
    p = Piece("Barco", seed)
    p.wall(0, -.5, 0, 5.6, 11.4, 2.6)
    rib = [(-6.2, .15, 1.5), (-4.6, 1.5, .8), (-2.4, 2.35, .35), (0, 2.6, .2), (2.6, 2.4, .3), (4.8, 1.9, .55)]  # y, meia largura, fundo
    for (y0, w0, b0), (y1, w1, b1) in zip(rib, rib[1:]):
        p.b(0, (y0 + y1) / 2, (b0 + b1) / 2, w0 + w1 - .3, y1 - y0 + .1, .4, "woodD")
        for s in (-1, 1):
            for k in range(3):  # três tábuas por lado, abrindo para cima
                o = k * .16
                p.beam((s * (w0 + o), y0, b0 + .4 + k * .62), (s * (w1 + o), y1, b1 + .4 + k * .62), .36, col if k < 2 else "white", .66)
    for k in range(3):
        p.b(0, 4.85, .95 + k * .62, 3.9 + k * .3, .4, .6, col if k < 2 else "white")
    p.b(0, -6.3, 1.7, .5, .6, 2.0, "woodD")
    for y in (-2.2, 1.6):
        p.b(0, y, 1.45, 4.9, 1.0, .28, "woodL")
    for s in (-1, 1):
        p.beam((s * 1.0, -3.6, 1.9), (s * 3.4, 3.4, 2.7), .26, "woodL")
        p.beam((s * 3.4, 3.4, 2.7), (s * 3.9, 4.8, 2.85), .8, "woodL", .18)
    p.b(.3, -.3, .7, 2.0, 1.8, .8, "rope", 20)
    p.b(-.8, 3.2, .8, 1.2, 1.2, 1.2, "red", 30)
    p.b(-.8, 3.2, 1.2, 1.25, 1.25, .35, "white", 30)
    return p


def net_rack(seed=19):
    p = Piece("VaralRede", seed)
    p.wall(0, 0, 0, 9.4, 1.6, 7)
    for x in (-4, 4):
        p.beam((x, -1.2, 0), (x, 0, 7), .5, "wood")
        p.beam((x, 1.2, 0), (x, 0, 7), .5, "wood")
    p.b(0, 0, 6.8, 9.4, .5, .5, "woodL")
    for i in range(10):
        p.b(-3.6 + i * .8, -.35, 2.2 + .5 * math.sin(i), .13, .13, 4.8 - .5 * math.sin(i), "rope")
    for j in range(6):
        p.b(0, -.36, 2.6 + j * .8, 7.4, .12, .13, "rope")
    for i, c in enumerate(("red", "white", "orange", "white", "red")):
        p.b(-3.2 + i * 1.6, -.5, 1.8, .8, .8, .8, c, 45)
    return p


def buoys(seed=20):
    p = Piece("Boias", seed)
    for x, y, c, t in ((0, 0, "red", 0), (2.1, .5, "yellow", 20), (1, -1.6, "teal", 50)):
        for a in (0, 45):
            p.b(x, y, 0, 1.6, 1.6, .7, c, a + t)
            p.b(x, y, .7, 1.7, 1.7, .5, "white", a + t)
            p.b(x, y, 1.2, 1.4, 1.4, .7, c, a + t)
        p.b(x, y, 1.9, .4, .4, .6, "iron")
    return p


def signpost(seed=21):
    p = Piece("Placa", seed)
    p.wall(0, 0, 0, 1.6, 1.6, 7.5)
    p.b(0, 0, 0, .8, .8, 7.5, "wood")
    for a in (0, 45):
        p.b(0, 0, 0, 1.8, 1.8, .5, "stone", a)
    for z, c, s in ((5.6, "teal", 1), (4.2, "coral", -1), (2.8, "yellow", 1)):
        p.b(s * 1.3, -.5, z, 4.2, .35, 1.05, c, 0)
        p.b(s * 3.6, -.5, z + .2, .8, .34, .65, c, 0)
    p.b(0, 0, 7.5, 1.1, 1.1, .5, "woodD", 45)
    return p


def fence(ln=12, seed=22):
    p = Piece("Cerca", seed)
    n = round(ln / 4)
    for i in range(n + 1):
        p.b(-ln / 2 + i * ln / n, 0, 0, .7, .7, 3.4, "woodL")
        p.b(-ln / 2 + i * ln / n, 0, 3.4, .95, .95, .35, "white")
    for z in (1.1, 2.4):
        p.b(0, 0, z, ln, .35, .5, "white")
    return p


# ------------------------------------------------------------------ santuário dos pets (no lugar do cercado)
def crystal(p, x, y, z, h, k, lean=(0, 0), w=None):
    """Cristal facetado: corpo na cor k e miolo aceso na ponta. k = T, P, V ou G."""
    w = w or h * .3
    a = Vector((x, y, z - .3))
    d = Vector((lean[0], lean[1], 1)).normalized()
    p.beam(a, a + d * h * .72, w, "cry" + k)
    p.beam(a + d * h * .1, a + d * h * .82, w * .72, "g" + k)
    p.beam(a + d * h * .7, a + d * h, w * .42, "g" + k)
    return p


def cluster(p, x, y, z, s, k, n=5):
    r = p.r
    crystal(p, x, y, z, 4.6 * s, k, (r.uniform(-.1, .1), -.05))
    for i in range(n):
        a = i / n * math.tau + r.uniform(-.3, .3)
        d = r.uniform(.9, 1.5) * s
        crystal(p, x + math.cos(a) * d, y + math.sin(a) * d, z, r.uniform(1.6, 3.1) * s, k, (math.cos(a) * .45, math.sin(a) * .45))
    for t in (10, 55):
        p.b(x, y, z - .1, 3.6 * s, 3.0 * s, .55, "moonD", t)
    return p


def fox_statue(seed=31):
    """Guardiã raposa sentada, com as caudas em leque, olhando para a frente (-Y)."""
    p = Piece("EstatuaRaposa", seed)
    p.b(0, 0, 0, 3.4, 3.6, 1.0, "moonD")
    p.b(0, 0, 1.0, 3.0, 3.2, .4, "gold")
    p.b(0, .55, 1.4, 1.9, 1.7, 1.3, "moonL")  # quadril
    p.beam((0, .5, 2.0), (0, -.35, 4.3), 1.35, "moonL", 1.2)  # tronco
    p.b(0, -.75, 2.9, 1.0, .7, 1.2, "moon")
    for s in (-1, 1):
        p.b(s * .42, -.85, 1.4, .42, .5, 2.0, "moonL")
        p.b(s * .42, -1.05, 1.4, .5, .75, .3, "moon")
        p.b(s * .95, .5, 1.4, .5, 1.3, 1.0, "moon")
        # bochecha pontuda e orelha triangular
        p.b(s * .85, -.35, 4.25, .7, .7, .5, "moonL", s * 20)
        for k in range(4):
            w = .62 - k * .15
            p.b(s * (.52 + k * .07), -.25, 5.3 + k * .27, w, .32, .3, "moonL")
        p.b(s * .54, -.44, 5.35, .28, .08, .5, "gP")
        p.b(s * .38, -1.0, 4.85, .36, .1, .16, "gP", 0, 0, s * -20)
    p.b(0, -.4, 4.2, 1.55, 1.2, 1.15, "moonL")  # cabeça
    p.b(0, -1.2, 4.2, .82, .7, .6, "moonL")  # focinho afinando
    p.b(0, -1.7, 4.2, .5, .6, .42, "moon")
    p.b(0, -2.05, 4.42, .26, .18, .22, "night")
    p.b(0, -.72, 3.85, 1.3, .5, .28, "gold")
    p.b(0, -1.0, 3.55, .4, .2, .4, "gP", 0, 0, 45)
    for i in range(7):  # caudas
        t = math.radians((i - 3) * 27)
        a = Vector((math.sin(t) * .4, 1.25, 1.9))
        b = Vector((math.sin(t) * 1.7, 1.75, 2.1 + math.cos(t) * 1.7))
        c = Vector((math.sin(t) * 2.65, 1.6, 2.2 + math.cos(t) * 2.9))
        p.beam(a, b, .62, "moon")
        p.beam(b - (b - a) * .1, c, .74, "moonL")
        p.beam(c - (c - b) * .12, c + (c - b) * .42, .46, "gP")
    return p


def dragon_statue(seed=32):
    """Guardião dragão enrolado numa coluna, com a cabeça erguida para a frente."""
    p = Piece("EstatuaDragao", seed)
    p.b(0, 0, 0, 3.4, 3.6, 1.0, "moonD")
    p.b(0, 0, 1.0, 3.0, 3.2, .4, "gold")
    for t in (0, 45):
        p.b(0, .25, 1.4, 1.1, 1.1, 2.9, "moonD", t)
    n, turns = 30, 2.1
    pts = []
    for i in range(n + 1):
        k = i / n
        a = -1.9 + k * turns * math.tau
        rad = 1.25 - .25 * k
        pts.append(Vector((math.cos(a) * rad, .25 + math.sin(a) * rad, 1.75 + k * 2.6)))
    pts.append(Vector((0, -.75, 5.0)))
    for i, (a, b) in enumerate(zip(pts, pts[1:])):
        d = (b - a).normalized() * .12
        w = .45 + .45 * min(1, i / 8)
        p.beam(a - d, b + d, w, "moonL" if i % 2 else "moon")
        if i % 3 == 1 and i < n - 1:
            out = Vector((a.x, a.y - .25, 0)).normalized()
            p.b(a.x + out.x * .5, a.y + out.y * .5, a.z + .1, .3, .3, .42, "gT", 45)
    p.b(0, -1.05, 4.75, 1.2, 1.2, 1.0, "moonL")  # cabeça
    p.b(0, -1.95, 4.85, .85, .9, .58, "moonL")
    p.b(0, -2.35, 5.3, .7, .3, .22, "moon")
    p.b(0, -1.8, 4.5, .72, .9, .26, "moonD", 0, 14)
    for s in (-1, 1):
        p.b(s * .42, -1.62, 5.4, .3, .22, .18, "gT")
        p.b(s * .42, -1.45, 5.58, .4, .5, .18, "moon", s * 12)
        p.beam((s * .4, -.85, 5.6), (s * .75, -.3, 6.3), .28, "gold")
        p.beam((s * .75, -.3, 6.3), (s * .7, -.1, 7.0), .2, "gold")
        p.beam((s * .4, -2.3, 5.0), (s * 1.0, -2.45, 4.2), .12, "gT")
        for k in range(3):
            p.beam((s * .6, -.75, 5.3 - k * .3), (s * (1.25 - k * .15), -.15, 5.7 - k * .5), .28, "moon")
    return p


def toro(k="G", seed=33):
    """Lanterna de pedra dos cantos."""
    p = Piece("LanternaPedra" + k, seed)
    for a in (0, 45):
        p.b(0, 0, 0, 2.3, 2.3, .6, "moonD", a)
        p.b(0, 0, .6, 1.1, 1.1, 2.4, "moon", a)
        p.b(0, 0, 3.0, 2.0, 2.0, .5, "moonL", a)
    p.b(0, 0, 3.5, 1.25, 1.25, 1.3, "g" + k)
    for x in (-.65, .65):
        for y in (-.65, .65):
            p.b(x, y, 3.5, .35, .35, 1.3, "moonD")
    p.b(0, 0, 4.8, 3.0, 3.0, .45, "night")
    p.b(0, 0, 5.2, 2.0, 2.0, .5, "night")
    for x in (-1.45, 1.45):
        for y in (-1.45, 1.45):
            p.b(x, y, 5.05, .5, .5, .5, "gold", 45)
    p.b(0, 0, 5.7, .7, .7, .8, "gold", 45)
    return p


def sanctuary(k="T", seed=30, name=None):
    """Santuário Celestial, 46 x 36, portal para -Y. Livre para os pets: 42 x 25 (y de -16 a 9), como no jogo."""
    p = Piece(name or "Santuario" + k, seed)
    r = p.r
    p.wall(0, 0, -.6, 46, 36, .95)
    p.wall(0, -3.5, -.6, 42, 25, 1.15)  # topo em 0,55: onde os pets andam
    for sx in (-1, 1):
        p.wall(sx * 22.4, 0, 0, 1.6, 36, 5)
        p.wall(sx * 17.9, -17.4, 0, 9.4, 1.6, 5)
        p.wall(sx * 11.0, -17.2, 0, 4.7, 4.9, 8)
        p.wall(sx * 7.3, -17.4, 0, 1.8, 1.8, 15)
        p.wall(sx * 6.8, 16.8, 0, 3.4, 2.6, 3.4)
    p.wall(0, 17.4, 0, 46, 1.6, 5)
    p.wall(0, -17.4, 8.75, 16.6, 1.4, 6.5)
    p.wall(0, 14, 0, 3.4, 3, 10)
    p.wall(12.4, 13.6, 0, 5.8, 3.1, 2.8)
    p.wall(-13.2, 13.4, 0, 3.4, 3, 4)
    p.b(0, 0, 0, 46, 36, .3, "moonD")
    for i in range(23):  # calçada de pedra lunar em volta
        for y in (-17.2, 17.2):
            p.b(-22 + i * 2, y, .05, 1.94, 1.7, .5 + r.uniform(0, .08), r.choice(("moon", "moonL")))
    for i in range(17):
        for x in (-22.2, 22.2):
            p.b(x, -16 + i * 2, .05, 1.6, 1.94, .5 + r.uniform(0, .08), r.choice(("moon", "moonL")))
    p.b(0, -3.5, .15, 42, 25, .4, "herb")
    p.b(0, 12.9, .15, 42, 8, .45, "herb")
    p.detail = True
    for _ in range(46):  # manchas na relva, quase sem relevo: os pets andam por cima
        x, y = r.uniform(-19, 19), r.uniform(-14.5, 7.5)
        p.b(x, y, .5, r.uniform(1.5, 4), r.uniform(1.2, 3), .07, r.choice(("herbL", "herb")), r.choice((0, 0, 90)))
    p.detail = False
    for rad, n, w, col in ((9.2, 30, 1.0, "moon"), (5.0, 18, .8, "moonL")):  # círculo mágico no chão
        for i in range(n):
            a = i / n * math.tau
            p.b(math.cos(a) * rad, -3.5 + math.sin(a) * rad, .5, w, rad * math.tau / n * .86, .1, col, math.degrees(a))
    for i in range(12):
        a = (i + .5) / 12 * math.tau
        p.b(math.cos(a) * 7.1, -3.5 + math.sin(a) * 7.1, .5, 1.7 if i % 3 else .6, .4, .13, "g" + k, math.degrees(a) + (90 if i % 2 else 0))
    for t in (0, 45):
        p.b(0, -3.5, .5, 2.2, 2.2, .14, "g" + k, t)
        p.b(0, -3.5, .5, 3.2, 3.2, .1, "moonL", t)
    # mureta com pilares de cristal e correntes de amuletos
    def side(ax, ay, bx, by, n):
        a, b = Vector((ax, ay, 0)), Vector((bx, by, 0))
        d = (b - a).normalized()
        yaw = math.degrees(math.atan2(d.y, d.x))
        ln = (b - a).length
        c = (a + b) / 2
        p.b(c.x, c.y, .4, ln, .95, 1.0, "moon", yaw)
        p.b(c.x, c.y, 1.4, ln, 1.25, .35, "moonL", yaw)
        for i in range(n + 1):
            q = a + d * (ln * i / n)
            p.b(q.x, q.y, .4, 1.5, 1.5, 3.0, "moon", yaw)
            p.b(q.x, q.y, 3.4, 1.9, 1.9, .4, "gold" if i % 2 else "moonL", yaw)
            crystal(p, q.x, q.y, 3.9, 1.7, k, (0, 0), .6)
            if i == n:
                continue
            p.detail = True
            e = a + d * (ln * (i + 1) / n)
            m = 5
            last = None
            for j in range(m + 1):
                u = j / m
                pt = q.lerp(e, u) + Vector((0, 0, 3.1 - 1.1 * (1 - (2 * u - 1) ** 2)))
                if last:
                    p.beam(last, pt, .2, "gold")
                if 0 < j < m:
                    p.b(pt.x, pt.y, pt.z - .75, .4, .4, .7, ("g" + k, "white", "saku", "g" + k)[j - 1], 45)
                last = pt
            p.detail = False
    side(-22.4, -17.4, -22.4, 17.4, 4)
    side(22.4, -17.4, 22.4, 17.4, 4)
    side(-22.4, 17.4, 22.4, 17.4, 6)
    side(-22.4, -17.4, -13.8, -17.4, 1)
    side(13.8, -17.4, 22.4, -17.4, 1)
    for x, y in ((-22.4, -17.4), (22.4, -17.4), (-22.4, 17.4), (22.4, 17.4)):
        p.b(x, y, 0, 3.2, 3.2, .75, "moonD")
        p.add(toro("G", seed + 5), x, y, .7)
    # portal com a placa do dono (12 x 4,4) entre as vigas
    for s in (-1, 1):
        x = s * 7.3
        for t in (0, 45):
            p.b(x, -17.4, 0, 2.5, 2.5, 1.3, "night", t)
            p.b(x, -17.4, 1.3, 1.5, 1.5, 13.6, "tori", t)
        for z in (2.6, 8.4):
            p.b(x, -17.4, z, 1.95, 1.95, .4, "gold")
        p.beam((s * 6.6, -17.4, 8.2), (s * 5.0, -17.4, 8.2), .3, "gold")
        p.b(s * 5.0, -17.4, 7.3, .12, .12, .9, "gold")
        p.b(s * 5.0, -17.4, 6.0, .95, .95, 1.2, "gG")
        p.b(s * 5.0, -17.4, 7.15, 1.3, 1.3, .3, "night")
        p.b(s * 5.0, -17.4, 5.8, 1.2, 1.2, .25, "night")
        p.b(s * 11.0, -17.2, 0, 4.7, 4.9, .9, "moon")
        p.add(fox_statue() if s > 0 else dragon_statue(), s * 11.0, -17.2, .9, 0, 1.28)
    p.b(0, -17.4, 8.75, 16.6, 1.2, .8, "tori")
    p.b(0, -17.05, 9.35, 12.8, .5, 5.0, "gold")
    p.b(0, -17.4, 14.5, 18.4, 1.7, 1.0, "tori")
    for i in range(9):  # viga de cima curvada
        u = (i - 4) / 4
        p.b(u * 9.6, -17.4, 15.4 + 1.5 * u * u, 2.6, 2.5, .8, "night", 0, 0, -u * 16)
        p.b(u * 9.6, -17.4, 16.15 + 1.5 * u * u, 2.6, 1.5, .4, "gold" if abs(u) > .9 else "toriD", 0, 0, -u * 16)
    crystal(p, 0, -17.6, 16.3, 3.2, k, (0, 0), 1.2)
    for s in (-1, 1):
        crystal(p, s * 1.1, -17.6, 16.3, 1.9, k, (s * .5, 0), .7)
    # anel da lua atrás da árvore
    cx, cz, rad = Vector((0, 17.0, 0)), 11.6, 10.6
    for i in range(28):
        a0, a1 = i / 28 * math.tau, (i + 1) / 28 * math.tau
        q0 = cx + Vector((math.sin(a0) * rad, 0, cz + math.cos(a0) * rad))
        q1 = cx + Vector((math.sin(a1) * rad, 0, cz + math.cos(a1) * rad))
        p.beam(q0, q1, 1.5, "moonL" if i % 2 else "moon", 1.25)
        f = (rad - .85) / rad
        p.beam(cx + Vector((math.sin(a0) * rad * f, -.2, cz + math.cos(a0) * rad * f)),
               cx + Vector((math.sin(a1) * rad * f, -.2, cz + math.cos(a1) * rad * f)), .45, "g" + k)
    for i in range(8):
        a = i / 8 * math.tau
        if 2 < i < 6:
            continue
        q = cx + Vector((math.sin(a) * (rad + .4), 0, cz + math.cos(a) * (rad + .4)))
        d = (math.sin(a), math.cos(a))
        p.b(q.x, q.y, q.z - .9, 1.8, 1.8, 1.8, "gold", 0, 0, math.degrees(a) + 45)
        p.beam(q, q + Vector((d[0], 0, d[1])) * (2.6 if i % 2 == 0 else 1.7), .8, "g" + k)
    for s in (-1, 1):
        p.b(s * 6.8, 16.8, .4, 3.4, 2.6, 2.2, "moonD")
        p.b(s * 6.8, 16.6, 2.6, 2.6, 2.4, .8, "moon")
    # árvore espiritual
    for i in range(7):
        a = i / 7 * math.tau
        p.beam((math.cos(a) * .8, 14 + math.sin(a) * .7, 2.8), (math.cos(a) * 4.4, 14 + math.sin(a) * 3.0, .2), 1.0, "night")
    pts = [(0, 14, .3), (-.9, 14, 3.4), (.5, 14, 6.4), (0, 13.6, 9.6)]
    for i, (a, b) in enumerate(zip(pts, pts[1:])):
        p.beam(a, b, 2.9 - i * .5, "night")
        p.beam((a[0], a[1] - 1.2 + i * .2, a[2]), (b[0], b[1] - 1.1 + i * .2, b[2]), .35, "g" + k)
    for x, y, z, sz in ((0, 13.4, 10.2, 1.1), (-6.4, 13.2, 8.6, .85), (6.3, 13.4, 8.9, .85), (-3.4, 12.4, 12.6, .85), (3.6, 12.6, 12.8, .85), (0, 13.6, 15.0, .75)):
        p.beam((0, 13.8, 7.0), (x * .8, y, z + .6), .8, "night")
        crown(p, x, y, z, sz, {"T": "aqua", "P": "saku", "V": "wist", "G": "sun"}[k])
        for _ in range(5):
            a, d = r.uniform(0, math.tau), r.uniform(2.4, 4.2) * sz
            p.b(x + math.cos(a) * d, y + math.sin(a) * d - .4, z + r.uniform(-.8, 2.6), .55, .55, .55, "g" + k, 45)
    p.detail = True
    for i in range(7):  # lanterninhas penduradas nos galhos
        x = -7.5 + i * 2.5
        z = 7.4 + (i % 3) * .5
        p.b(x, 11.4, z - 1.2, .1, .1, 1.6, "gold")
        p.b(x, 11.4, z - 2.1, .75, .75, .95, "gG" if i % 2 else "gW")
    p.detail = False
    # fundo: cristais, nascente e mesa de oferendas (fora da área dos pets)
    cluster(p, -13.2, 13.4, .5, 1.25, k)
    cluster(p, 18.4, 14.4, .5, 1.0, k)
    cluster(p, -19.2, 11.2, .5, .7, k, 4)
    for t in (0, 45):
        p.b(-17.6, 14.4, .4, 4.6, 4.2, .8, "moonD", t)
        p.b(-17.6, 14.4, .9, 3.7, 3.4, .4, "gT", t)
    p.detail = True
    for x, y in ((-18.4, 13.8), (-16.8, 15.0)):
        p.b(x, y, 1.25, 1.1, 1.1, .12, "herbL", 20)
        p.b(x, y, 1.35, .6, .6, .4, "saku", 45)
    p.b(12.4, 13.6, .5, 5.2, 2.6, 1.6, "moon")
    p.b(12.4, 13.6, 2.1, 5.8, 3.1, .45, "moonL")
    p.b(12.4, 13.6, 2.5, 4.6, 2.0, .25, "gold")
    for i, c in enumerate(("red", "orange", "lime", "purple", "yellow")):
        p.b(10.8 + i * .8, 13.5 + (i % 2) * .4, 2.7, .75, .75, .7, c, i * 20)
    for x, y, c in ((-9.6, 10.8, "gP"), (9.0, 10.6, "gV"), (-21, 14, "gW"), (20.6, 10.9, "gP"), (15.6, 11.0, "gT"), (-15.2, 10.6, "gV")):
        for _ in range(3):  # flores que brilham
            a, b_, h = x + r.uniform(-.8, .8), y + r.uniform(-.5, .5), r.uniform(.7, 1.3)
            p.b(a, b_, .5, .16, .16, h, "herb")
            p.b(a, b_, .5 + h, .62, .24, .24, c, 0)
            p.b(a, b_, .5 + h, .24, .62, .24, c, 0)
    for x, y, z, sz in ((-17.5, 14.2, 11.5, 1.0), (17.6, 14.6, 12.6, 1.15), (12.8, 15.6, 17.5, .7), (-13.4, 15.8, 17.0, .65)):  # ilhotas no ar
        p.b(x, y, z, 4.4 * sz, 3.8 * sz, 1.1 * sz, "herb", 12)
        p.b(x, y, z + 1.0 * sz, 3.0 * sz, 2.6 * sz, .35 * sz, "herbL", 30)
        p.b(x, y, z - 1.2 * sz, 3.4 * sz, 2.9 * sz, 1.4 * sz, "moonD", 20)
        p.b(x + .2, y, z - 2.6 * sz, 2.0 * sz, 1.8 * sz, 1.6 * sz, "moonD", 40)
        p.b(x, y, z - 3.6 * sz, .9 * sz, .9 * sz, 1.2 * sz, "g" + k, 45)
        crystal(p, x, y, z + 1.3 * sz, 2.4 * sz, k, (.1, 0))
    return p


# ------------------------------------------------------------------ doca e placar
def dock(W=120, D=40, seed=40):
    """Doca da largura do canal. Topo em 1,5; a ponta (-Y) fica aberta para pescar. O piso que segura o
    jogador e a linha amarela são peças do jogo."""
    p = Piece("Doca", seed)
    r = p.r
    n = 25
    for i in range(n):  # tábuas atravessadas, cortadas em tamanhos diferentes
        y = -D / 2 + (i + .5) * D / n
        x = -W / 2
        while x < W / 2 - .1:
            ln = min(r.choice((9, 12, 15, 18)), W / 2 - x)
            if W / 2 - x - ln < 4:
                ln = W / 2 - x
            p.b(x + ln / 2, y, .95, ln - .12, D / n - .1, .55 + r.choice((0, 0, .04)), r.choice(("woodL", "woodL", "wood")))
            x += ln
    p.b(0, 0, .5, W - .6, D - .6, .5, "woodD")
    p.b(0, -D / 2 - .3, .2, W + 1, 1.0, 1.35, "woodD")
    for i in range(9):  # estacas
        x = -W / 2 + 4 + i * (W - 8) / 8
        for y in (-D / 2 + 1.5, 2):
            p.b(x, y, -6, 2.0, 2.0, 7, "woodD")
        p.b(x, -D / 2 - .5, 1.2, 1.5, 1.5, .9, "wood")
        p.b(x, -D / 2 - .5, 2.1, 1.8, 1.8, .3, "white")
    for s in (-1, 1):  # guarda-corpo de corda
        x = s * (W / 2 - 1.1)
        for i in range(6):
            y = -D / 2 + 2 + i * (D - 4) / 5
            p.b(x, y, 1.4, 1.3, 1.3, 3.4, "wood")
            p.b(x, y, 4.8, 1.7, 1.7, .4, "white")
            if i:
                y0 = y - (D - 4) / 5
                m = (x, (y + y0) / 2, 3.2)
                for z, dz in ((4.3, 0), (3.0, 0)):
                    p.beam((x, y0, z), (m[0], m[1], z - .7), .3, "rope")
                    p.beam((m[0], m[1], z - .7), (x, y, z), .3, "rope")
        p.wall(x, 0, 1.4, 1.3, D, 3.8)
        p.detail = True
        for t in range(8):  # boia salva-vidas
            a = t / 8 * math.tau
            p.b(x - s * .9, math.cos(a) * 1.15, 3.2 + math.sin(a) * 1.15, .5, .95, .6, "red" if t % 2 else "white", 0, 0, 0)
        p.detail = False
        p.add(crate("red", 3), s * (W / 2 - 7), 14, 1.5, 10, 1.5)
        p.add(barrel(4, "sky"), s * (W / 2 - 11), 15, 1.5, 0, 1.2)
        p.wall(s * (W / 2 - 8.5), 14.5, 1.4, 7, 3.4, 3)
        p.add(buoys(5), s * (W / 2 - 6), -10, 1.5, 40)
        p.wall(s * (W / 2 - 5.5), -10.5, 1.4, 4, 4, 2.6)
    for i in range(3):  # escada até a areia
        p.b(0, D / 2 + .9 + i * 1.6, -.7, 30, 1.7, 1.75 - i * .6, r.choice(("wood", "woodL")))
        p.wall(0, D / 2 + .9 + i * 1.6, -.7, 30, 1.7, 1.75 - i * .6)
    return p


def scoreboard(seed=41):
    """Moldura do placar. O quadro com os nomes (16 x 18) é peça do jogo e fica em z de 3,2 a 21,2."""
    p = Piece("Placar", seed)
    p.wall(0, 0, 0, 23, 5, 24)
    for i in range(8):
        p.b(-10.5 + i * 3, 0, 0, 2.94, 6 + (i % 2) * .4, 1.5, "stone")
    p.b(0, 0, 1.5, 21, 4.6, .9, "stoneL")
    for s in (-1, 1):
        x = s * 9.5
        p.b(x, 0, 2.4, 2.2, 2.2, 19.8, "wood")
        for z in (2.4, 11.6, 20.6):
            p.b(x, 0, z, 2.6, 2.6, .7, "woodD")
        p.b(x, -1.9, 14.4, .5, 2.0, .4, "iron")
        p.b(x, -2.8, 12.6, 1.2, 1.2, 1.5, "lamp")
        p.b(x, -2.8, 14.1, 1.7, 1.7, .35, "iron")
        p.b(x, -2.8, 12.3, 1.5, 1.5, .3, "iron")
    p.b(0, .6, 2.4, 17, 1.2, 19.6, "woodD")
    p.b(0, -.2, 2.4, 17, 1.6, .8, "gold")
    p.b(0, -.2, 21.2, 17, 1.6, .8, "gold")
    for s in (-1, 1):  # telhadinho
        for i in range(5):
            k = i / 5
            p.b(0, s * (3.6 - 3.2 * k), 21.9 + 2.6 * k, 24 - (i % 2) * .3, 1.4, .7, "teal" if i % 2 else "tealD", 0, -s * 30)
    p.b(0, 0, 24.9, 24.4, 1.2, .8, "tealD")
    p.b(0, 0, 25.6, 5.4, 2.0, .8, "gold")  # troféu: o ovo dourado
    z = 26.4
    for w, h in ((1.8, .6), (2.7, .8), (3.2, 1.1), (3.0, .9), (2.3, .8), (1.3, .6)):
        for a in (0, 45):
            p.b(0, 0, z, w, w, h, "gold", a)
        z += h - .02
    for s in (-1, 1):
        p.beam((s * 1.4, 0, 26.6), (s * 2.9, 0, 28.4), .5, "goldL")
        p.beam((s * 2.9, 0, 28.4), (s * 2.6, 0, 30.2), .45, "goldL")
    for i in range(6):  # costas: tábuas e um peixe entalhado
        p.b(0, 1.35, 3.4 + i * 3.0, 16.4, .4, 2.8, "wood" if i % 2 else "woodL")
    for x, z, w, h, c in ((-.6, 10.4, 8.4, 4.4, "teal"), (-.6, 9.6, 6.0, 6.0, "teal"), (-.8, 10.2, 5.0, 1.6, "sky"), (4.6, 11.4, 2.0, 2.0, "tealD"),
                          (5.8, 13.0, 1.8, 2.2, "tealD"), (5.8, 9.4, 1.8, 2.2, "tealD"), (-3.4, 12.8, .9, .9, "white"), (-.4, 15.4, 3.0, 1.2, "tealD")):
        p.b(x, 1.75, z, w, .5, h, c)
    p.b(-3.5, 2.05, 13.0, .5, .2, .5, "black")
    for x, z in ((-6.4, 14.4), (-6.9, 16.4), (-6.0, 17.8)):
        p.b(x, 1.75, z, .8, .4, .8, "sky", 0, 0, 45)
    p.b(0, -.2, 29, 1.6, .8, .8, "gold", 0, 0, 30)
    return p
