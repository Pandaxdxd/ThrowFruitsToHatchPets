"""
Leviatã Divino: dragão-serpente voxel articulado (teste de estilo das raridades Secreto/Divino).
Rode dentro do Blender: exec(compile(open(caminho).read(), caminho, "exec")). Cria a cena "Leviata_Divino".

Cada peça é uma grade de voxels própria (VOX = 0.1), presa a um osso do armature "Leviata_Rig".
Eixos da grade local: +X direita, -Y frente (rumo à cabeça), +Z cima/dorso.
"""
import math
import bpy
from mathutils import Matrix, Vector

VOX = 0.1
SCENE = "Leviata_Divino"

PALETTE = {  # chave: (cor, brilho)
    "navy": ("#0B1C4D", 0), "deep": ("#12348C", 0), "blue": ("#1F5FD6", 0), "sky": ("#3F8CF2", 0),
    "cream": ("#EEF4FF", 0), "belly": ("#B9CDF2", 0), "ice": ("#9FE8FF", 0), "glow": ("#35E4FF", 2.2),
    "white": ("#FFFFFF", 0), "gold": ("#FFB727", 0), "goldD": ("#C67A12", 0), "goldL": ("#FFE08A", 0),
    "mouth": ("#5A0F2C", 0), "tongue": ("#E8436B", 0), "eye": ("#FFD83A", 3.0), "black": ("#070B1C", 0),
    "tooth": ("#FFFDF0", 0),
}


# ------------------------------------------------------------------ voxels
class Grid(dict):
    def put(self, x, y, z, c):
        self[(round(x), round(y), round(z))] = c

    def box(self, x0, x1, y0, y1, z0, z1, c):
        for x in range(x0, x1 + 1):
            for y in range(y0, y1 + 1):
                for z in range(z0, z1 + 1):
                    self[(x, y, z)] = c

    def ball(self, p, r, c):
        r = max(r, 0.5)
        n = math.ceil(r)
        cx, cy, cz = p
        bx, by, bz = round(cx), round(cy), round(cz)
        for x in range(bx - n, bx + n + 1):
            for y in range(by - n, by + n + 1):
                for z in range(bz - n, bz + n + 1):
                    if (x - cx) ** 2 + (y - cy) ** 2 + (z - cz) ** 2 <= r * r + 0.05:
                        self[(x, y, z)] = c
        self[(bx, by, bz)] = c

    def tube(self, pts, r0, r1, cols):
        """Tubo afinando por uma curva; cols = [(u, cor)] em ordem crescente."""
        pts = catmull([Vector(p) for p in pts], 24)
        for i, p in enumerate(pts):
            u = i / (len(pts) - 1)
            col = [c for lim, c in cols if u >= lim][-1]
            self.ball(p, r0 + (r1 - r0) * u, col)

    def mirror(self):
        for (x, y, z), c in list(self.items()):
            self[(-x, y, z)] = c

    def flipped(self):
        g = Grid()
        for (x, y, z), c in self.items():
            g[(-x, y, z)] = c
        return g


def catmull(pts, n):
    if len(pts) == 2:
        return [pts[0].lerp(pts[1], i / n) for i in range(n + 1)]
    ext = [2 * pts[0] - pts[1]] + pts + [2 * pts[-1] - pts[-2]]
    out = []
    for k in range(len(pts) - 1):
        a, b, c, d = ext[k:k + 4]
        for i in range(n):
            t = i / n
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t
                              + (3 * b - a - 3 * c + d) * t ** 3))
    out.append(pts[-1])
    return out


def greedy(grid):
    """Faces externas com retângulos da mesma cor unidos: (vértices, faces, cores)."""
    verts, faces, cols, idx = [], [], [], {}

    def vid(p):
        if p not in idx:
            idx[p] = len(verts)
            verts.append(p)
        return idx[p]

    for ax in range(3):
        u, v = (ax + 1) % 3, (ax + 2) % 3
        for sgn in (1, -1):
            layers = {}
            for p, c in grid.items():
                q = list(p)
                q[ax] += sgn
                if tuple(q) not in grid:
                    layers.setdefault(p[ax], {})[(p[u], p[v])] = c
            for lv, m in layers.items():
                for (a, b) in sorted(m):
                    if (a, b) not in m:
                        continue
                    c, w, h = m[(a, b)], 1, 1
                    while m.get((a, b + w)) == c:
                        w += 1
                    while all(m.get((a + h, b + k)) == c for k in range(w)):
                        h += 1
                    for i in range(h):
                        for k in range(w):
                            del m[(a + i, b + k)]
                    quad = []
                    for da, db in ((0, 0), (h, 0), (h, w), (0, w)):
                        q = [0, 0, 0]
                        q[ax], q[u], q[v] = lv + (sgn > 0), a + da, b + db
                        quad.append(vid(tuple(q)))
                    faces.append(quad if sgn > 0 else quad[::-1])
                    cols.append(c)
    return [tuple((k - 0.5) * VOX for k in p) for p in verts], faces, cols


# ------------------------------------------------------------------ peças
def body_segment(w, h, L, band=False, fin=6, chest=False):
    g = Grid()
    half = L // 2
    n = math.ceil(max(w, h)) + 3
    teeth = max(10, round((w + h) * 0.9) // 2 * 2)
    for x in range(-n, n + 1):
        for z in range(-n, n + 1):
            d = (abs(x / w) ** 2.4 + abs(z / h) ** 2.4) ** (1 / 2.4)
            d1 = (abs(x / (w + 1.1)) ** 2.4 + abs(z / (h + 1.1)) ** 2.4) ** (1 / 2.4)
            is_belly = z < -0.42 * h and abs(x) < 0.74 * w
            ang = (math.atan2(x, z) / (2 * math.pi)) % 1.0
            f = (ang * teeth) % 1.0
            zig = round(2 * abs(2 * f - 1))  # escamas em V
            if d <= 0.9:  # miolo que tampa as frestas das curvas
                for y in range(-half - 2, half + 3):
                    g[(x, y, z)] = "belly" if is_belly else "navy"
            if d <= 1.0:
                for y in range(-half, half + 1):
                    if is_belly:
                        c = "cream"
                    elif y == -half + 1 + zig:
                        c = "navy"
                    else:
                        c = "sky" if z > 0.6 * h else "blue"
                        if y > 0 and z < 0.25 * h:
                            c = "deep"
                    g[(x, y, z)] = c
            if d1 <= 1.0:  # borda de trás levantada, como escamas sobrepostas
                if is_belly:
                    for y in range(half - 2, half + 1):
                        g[(x, y, z)] = "cream" if y < half else "belly"
                else:
                    for y in range(half - 3, half + zig):
                        g[(x, y, z)] = "navy" if y >= half - 1 + zig else ("sky" if z > 0.3 * h else "blue")
                if band and not (d <= 0.9):
                    for y in range(-2, 1):
                        g[(x, y, z)] = "gold" if y != 0 else "goldD"
    # linha de luz lateral
    zl = round(-0.2 * h)
    for y in range(-half, half + 1):
        xs = [x for (x, yy, z) in g if yy == y and z == zl]
        if xs and not (band and -2 <= y <= 0):
            for x in (max(xs), min(xs)):
                g[(x, y, zl)] = "glow"
    # barbatana dorsal de cristal, inclinada para trás
    if fin:
        for i in range(fin + 1):
            u = i / fin
            y0 = round(-half + 1 + u ** .8 * (L + 1))
            y1 = max(y0, round(half + u * 3))
            c = "deep" if u < 0.25 else "blue" if u < 0.45 else "ice" if u < 0.8 else "glow"
            for y in range(y0, y1 + 1):
                for x in ((-1, 0, 1) if u < 0.3 and fin > 4 else (0,)):
                    g[(x, y, h + i)] = c
        s = max(2, fin // 2)  # duas fileiras laterais menores
        if w >= 5:
            for sx in (-1, 1):
                bx, bz = 0.62 * w, 0.8 * h
                g.tube([(sx * bx, 0, bz), (sx * (bx + s * 0.55), s * 0.8 + 1, bz + s)], 1.0, 0.5,
                       [(0, "deep"), (0.45, "ice")])
    return g


def chest_gem(w, h):
    """Losango de cristal com moldura e asas de ouro, no peito."""
    g = Grid()
    z0 = -round(h) - 1
    R = 8
    for x in range(-R, R + 1):
        for y in range(-R, R + 1):
            d = abs(x) * 1.25 + abs(y)
            if d <= R:
                g[(x, y, z0)] = "gold"
                g[(x, y, z0 - 1)] = "gold" if d > R - 2.3 else "ice"
                if d <= R - 2.3:
                    g[(x, y, z0 - 2)] = "white" if d <= 1.3 or (x < 0 and y < 0) else "glow"
                if d <= 2.6:
                    g[(x, y, z0 - 3)] = "white" if d <= 1.3 else "glow"
    for s in (-1, 1):
        for k, (ly, ln) in enumerate(((-4, 9), (0, 10), (4, 7))):
            g.tube([(s * 4, ly * 0.5, z0), (s * (4 + ln * 0.6), ly * 0.8 - 1, z0 + 1),
                    (s * (4 + ln), ly - 4, z0 + 4)], 1.5, 0.5, [(0, "gold"), (0.6, "goldL")])
    return g


def head_upper():
    g = Grid()

    def section(y, hw, z0, z1, top, side, chamfer):
        for x in range(-hw, hw + 1):
            for z in range(z0, z1 + 1):
                if abs(x) + z - (hw + z1) > -chamfer:
                    continue
                g[(x, y, z)] = top if z >= z1 - 1 else side

    # crânio -> focinho
    for y in range(-24, 11):
        if y >= -3:
            u = (y + 3) / 13
            hw = round(9 - 3.0 * max(0, u - 0.45) / 0.55)
            section(y, hw, 0 if y < 5 else 1, round(12 - 4 * max(0, u - 0.5)), "sky", "blue", 5)
        else:
            u = (-3 - y) / 21
            hw = round(8 - 2.6 * u)
            section(y, hw, 0, round(9 - 3.2 * min(1, u * 1.4)), "sky", "blue", 3)
    # nariz erguido, narinas acesas
    for y in range(-26, -20):
        section(y, 5 if y > -26 else 4, 1, 8 if y > -25 else 7, "sky", "deep", 3)
    for s in (-1, 1):
        g.ball((s * 3, -25, 7), 1.6, "deep")
        g.put(s * 3, -27, 6, "glow")
        g.put(s * 3, -26, 6, "glow")
        g.put(s * 4, -26, 6, "glow")
    # lábio escuro e filete dourado
    for y in range(-26, 3):
        xs = [x for (x, yy, z) in list(g) if yy == y and z == 1]
        if xs:
            for x in (max(xs), min(xs)):
                g[(x, y, 0)] = "navy"
                g[(x, y, 1)] = "navy"
                g[(x + (1 if x > 0 else -1), y, 2)] = "gold"
    # céu da boca
    for x in range(-6, 7):
        for y in range(-22, 4):
            if (x, y, 0) in g and abs(x) < 6:
                g[(x, y, 0)] = "mouth"
    # placas do focinho
    for k, y in enumerate((-20, -15, -10)):
        for d in range(4):
            for x in range(-d, d + 1):
                zt = max((z for (xx, yy, z) in g if xx == x and yy == y + d), default=None)
                if zt is not None and abs(x) == d:
                    g[(x, y + d, zt + 1)] = "deep"
    for i, y in enumerate((-21, -16, -11, -6)):
        zt = max(z for (xx, yy, z) in g if xx == 0 and yy == y)
        g.tube([(0, y, zt), (0, y + 3, zt + 2 + i)], 1.0, 0.5, [(0, "blue"), (0.5, "ice")])
    # olhos e sobrancelhas bravas
    for s in (-1, 1):
        for y in range(-9, -2):
            for z in range(4, 8):
                xs = [abs(x) for (x, yy, zz) in g if yy == y and zz == z and x * s > 0]
                m = max(xs) if xs else 7
                g[(s * m, y, z)] = "black"
                slant = z <= 5 + (y + 9) // 3
                if -8 <= y <= -3 and 5 <= z and slant:
                    g[(s * m, y, z)] = "eye"
                    g[(s * (m + 1), y, z)] = "eye"
                    if y == -6:
                        g[(s * (m + 1), y, z)] = "black"
        for i in range(15):
            y = -13 + i
            z = 6 + i * 0.42
            x = 7.2 + min(i, 8) * 0.38
            g.ball((s * x, y, z + 1), 1.5, "navy")
            g.put(s * (x + 1), y, z + 2.4, "gold")
            g.put(s * x, y, z + 2.6, "gold")
        # placa da bochecha
        g.tube([(s * 9, -4, 2), (s * 11, 3, 1), (s * 13, 9, -2)], 2.2, 0.6, [(0, "deep"), (0.6, "ice")])
        # orelha-barbatana
        ribs = [(30, 17), (4, 15), (-24, 11)]
        for x in range(0, 18):
            for z in range(-8, 13):
                a, ln = math.degrees(math.atan2(z, x)), math.hypot(x, z)
                for (a1, l1), (a0, l0) in zip(ribs, ribs[1:]):
                    if a0 <= a <= a1:
                        t = (a - a0) / (a1 - a0)
                        lim = (l0 + (l1 - l0) * t) * (1 - .32 * math.sin(math.pi * t))
                        if ln <= lim:
                            g[(s * (8 + x), round(4 + x * .5), 5 + z)] = "ice" if ln > lim - 2 else "sky"
        for a, ln in ribs:
            ca, sa = math.cos(math.radians(a)) * ln, math.sin(math.radians(a)) * ln
            g.tube([(s * 8, 3, 5), (s * (8 + ca), 4 + ca * .5, 5 + sa)], 1.1, 0.5, [(0, "navy"), (.75, "ice")])
        # chifre principal: sai para o lado, vai para trás e sobe
        g.tube([(s * 6, 4, 10), (s * 11, 7, 13), (s * 17, 11, 15), (s * 21, 13, 20), (s * 21, 11, 28)],
               3.3, 0.6, [(0, "goldD"), (.12, "gold"), (.3, "goldD"), (.34, "gold"), (.5, "goldD"),
                          (.54, "gold"), (.66, "goldL"), (.76, "ice"), (.88, "glow")])
        # ponta do chifre e chifre menor
        g.tube([(s * 15, 10, 15), (s * 18, 17, 17), (s * 19, 21, 21)], 1.7, 0.5, [(0, "gold"), (.6, "goldL")])
        g.tube([(s * 4, 7, 11), (s * 6, 13, 16), (s * 8, 17, 24)], 2.0, 0.5,
               [(0, "goldD"), (.15, "gold"), (.7, "goldL")])
        # bigodes longos
        g.tube([(s * 5, -23, 4), (s * 11, -26, 3), (s * 15, -20, -4), (s * 17, -13, -12), (s * 21, -12, -17)],
               1.0, 0.5, [(0, "sky"), (.45, "ice"), (.75, "glow")])
        # dentes de cima
        for y, ln in ((-24, 6), (-20, 3), (-17, 4), (-14, 3), (-11, 4), (-8, 3), (-5, 2)):
            xs = [x for (x, yy, z) in g if yy == y and z == 0 and x > 0]
            xx = max(xs) - 1
            for k in range(1, ln + 1):
                th = 1 if (ln >= 4 and k <= ln // 2) else 0
                g.box(min(s * xx, s * (xx - th)), max(s * xx, s * (xx - th)), y, y + th, -k, -k, "tooth")
        g.box(min(s * 2, s), max(s * 2, s), -25, -25, -2, -1, "tooth")
    # juba: camada azul atrás, branca na frente
    for lay, (n, ln0, base, y0, cols) in enumerate((
            (8, 19, 7, 10, [(0, "navy"), (.3, "deep"), (.7, "sky")]),
            (8, 15, 7.5, 6, [(0, "belly"), (.2, "cream"), (.85, "ice")]))):
        for i in range(n):
            a = math.radians(-62 + i * 150 / (n - 1))
            ln = ln0 + (3 if i % 2 else 0)
            for s in (-1, 1):
                ca, sa = math.cos(a) * s, math.sin(a)
                p0 = (ca * base, y0, 5 + sa * base * .8)
                p1 = (ca * (base + ln * .55), y0 + ln * .3, 5 + sa * (base * .8 + ln * .5))
                p2 = (ca * (base + ln * .85), y0 + ln * .85, 5 + sa * (base * .8 + ln * .8))
                g.tube([p0, p1, p2], 2.3, 0.5, cols)
    # crista central e joia da testa
    for i, (y, ln) in enumerate(((1, 6), (5, 9), (9, 11))):
        g.tube([(0, y, 11), (0, y + ln * .5, 11 + ln * .6), (0, y + ln * .75, 11 + ln)], 1.6, 0.5,
               [(0, "blue"), (.35, "ice"), (.7, "glow")])
    for x in range(-3, 4):
        for k in range(-4, 5):
            d = abs(x) * 1.3 + abs(k)
            if d <= 4.2:
                y = -4 + k
                zt = max(z for (xx, yy, z) in g if xx == x and yy == y and z < 13) if (x, y, 8) in g else 9
                g[(x, y, zt + 1)] = "gold" if d > 2.6 else "glow"
                if d <= 1.4:
                    g[(x, y, zt + 2)] = "white"
    return g


def head_jaw():
    """Pivô na articulação: y=0 é o fundo da boca."""
    g = Grid()
    for y in range(-25, 5):
        u = max(0, -y) / 25
        hw = round(7.4 - 2.8 * u)
        z0 = -round(5 - 2 * u)
        for x in range(-hw, hw + 1):
            for z in range(z0, 0):
                if abs(x) - z - (hw - z0) > -2:
                    continue
                g[(x, y, z)] = "cream" if z == z0 else ("navy" if z == -1 else "deep")
        for x in range(-hw + 2, hw - 1):
            g[(x, y, -1)] = "mouth"
        g[(hw + 1, y, -2)] = g[(-hw - 1, y, -2)] = "gold"
    for y in range(-19, 3):  # língua
        w = 3 if y > -15 else 2 if y > -18 else 1
        z = 0 if y > -14 else 1
        g.box(-w, w, y, y, 0, z, "tongue")
    g.box(-3, 3, 2, 4, 0, 3, "glow")  # brilho do sopro na garganta
    for s in (-1, 1):
        for y, ln in ((-24, 5), (-20, 2), (-17, 3), (-14, 2), (-11, 3), (-8, 2)):
            xx = round(7.4 - 2.8 * (-y / 25)) - 1
            for k in range(ln):
                th = 1 if (ln >= 5 and k < 2) else 0
                g.box(min(s * xx, s * (xx - th)), max(s * xx, s * (xx - th)), y, y + th, k, k, "tooth")
        for i, (y, ln) in enumerate(((-15, 5), (-9, 7), (-3, 9))):  # barba
            g.tube([(s * 5, y, -4), (s * (6 + ln * .3), y + ln * .7, -4 - ln * .5),
                    (s * (6 + ln * .4), y + ln * 1.1, -4 - ln * .9)], 1.5, 0.5,
                   [(0, "cream"), (.7, "ice")])
    g.tube([(0, -22, -3), (0, -20, -8), (0, -16, -12)], 1.7, 0.5, [(0, "blue"), (.4, "ice"), (.75, "glow")])
    return g


def leg_upper(d, r):
    """Do ombro (origem) ao cotovelo d."""
    g = Grid()
    g.tube([(0, 0, 0), (d[0] * .75, d[1] * .4, d[2] * .4), d], r, r * .66,
           [(0, "blue"), (.3, "navy"), (.36, "blue"), (.6, "navy"), (.66, "deep")])
    for k in (2, 1, 0):  # ombreira em três lâminas
        R = r + 2.2 - k * .6
        cx, cz = r * .5 + k * .9, 1.5 - k * 2.6
        for x in range(-1, round(R + r) + 2):
            for y in range(-round(R) - 1, round(R) + 2):
                for z in range(-round(R), round(R) + 2):
                    e = ((x - cx) / R) ** 2 + (y / R) ** 2 + ((z - cz) / R) ** 2
                    if .62 < e <= 1 and x > cx - 1 and z >= cz - 1:
                        g[(x, y, z)] = "gold" if k == 0 and z <= cz else ("sky" if k == 0 else "blue")
    g.ball((r * 1.55 + 1, 0, 3), 1.8, "glow")
    return g


def leg_lower(d, r):
    """Do cotovelo (origem) ao punho d."""
    g = Grid()
    g.tube([(0, 0, 0), (d[0] * .5, d[1] * .4, d[2] * .5), d], r, r * .78,
           [(0, "deep"), (.25, "navy"), (.32, "blue"), (.58, "goldD"), (.62, "gold"), (.8, "goldD"), (.85, "deep")])
    for k in range(3):
        t = k * .28
        p = Vector(d) * t
        g.tube([p, (p.x + 1, p.y + 4, p.z + 1), (p.x + 2, p.y + 8 - k, p.z + 4 - k)], 1.4, 0.5,
               [(0, "blue"), (.4, "ice"), (.75, "glow")])
    return g


def foot():
    """Origem no punho; a sola fica 5 voxels abaixo."""
    g = Grid()
    g.box(-3, 3, -4, 3, -4, -1, "blue")
    g.box(-2, 2, -2, 2, 0, 1, "deep")
    g.box(-3, 3, -4, 3, -5, -5, "navy")
    for x, y1, sp in ((-4, -7, -1.4), (0, -9, 0), (4, -7, 1.4)):
        g.box(x - 1, x + 1, y1, -2, -5, -2, "deep")
        g.box(x - 1, x + 1, y1, y1 + 1, -4, -1, "gold")
        g.tube([(x, y1 - 1, -2.6), (x + sp, y1 - 4, -2.4), (x + sp * 1.3, y1 - 7, -5)], 1.35, 0.5,
               [(0, "tooth"), (.6, "ice")])
    g.tube([(0, 4, -3), (0, 7, -2.5), (0, 10, -5)], 1.3, 0.5, [(0, "tooth"), (.6, "ice")])
    return g


def wing():
    """Asa-barbatana no plano XZ, para +X."""
    g = Grid()
    bones = [(68, 34), (42, 37), (16, 33), (-10, 25), (-36, 15)]
    for x in range(0, 40):
        for z in range(-24, 38):
            a, r = math.degrees(math.atan2(z, x)), math.hypot(x, z)
            for (a1, l1), (a0, l0) in zip(bones, bones[1:]):
                if a0 <= a <= a1:
                    t = (a - a0) / (a1 - a0)
                    lim = (l0 + (l1 - l0) * t) * (1 - .30 * math.sin(math.pi * t))
                    if r <= lim:
                        g[(x, 0, z)] = "glow" if r > lim - 1.6 else "ice" if r > lim * .72 \
                            else "sky" if r > lim * .42 else "blue"
    for a, ln in bones:
        e = (math.cos(math.radians(a)) * ln, math.sin(math.radians(a)) * ln)
        g.tube([(0, 0, 0), (e[0] * .5, 0, e[1] * .5 + 1.5), (e[0], 0, e[1])],
               1.8 if a > 40 else 1.3, 0.5, [(0, "gold"), (.8, "goldL")])
    g.ball((1, 0, 1), 3, "gold")
    return g


def fluke():
    """Cauda de baleia no plano XY; a origem é o fim da cauda."""
    g = Grid()
    for x in range(0, 24):
        front = round(1 + x * .55 + (x / 23) ** 2 * 8)
        back = round(13 - 6 * math.exp(-x / 3) + x * .55 + (x / 23) ** 2 * 1.5)
        for y in range(front, max(front, back) + 1):
            e = back - y
            c = "gold" if y <= front + 1 else "glow" if e == 2 else "deep" if e < 2 else "blue" if x % 6 else "navy"
            for z in ((-1, 0, 1) if y <= front + 1 or x < 5 else (0,)):
                g[(x, y, z)] = c
    g.mirror()
    g.box(-3, 3, -2, 2, -3, 3, "gold")
    for s in (-1, 1):
        g.tube([(s * 3, 0, 0), (s * 6, -3, 0), (s * 8, -7, 0)], 1.4, .5, [(0, "gold"), (.6, "goldL")])
    return g


def halo():
    g = Grid()
    R = 27
    for x in range(-R - 2, R + 3):
        for z in range(-R - 2, R + 3):
            r = math.hypot(x, z)
            if R - 1.2 <= r <= R + 1.2:
                g[(x, 0, z)] = "gold"
                g[(x, 1, z)] = "goldD"
            elif R - 2.3 <= r < R - 1.2:
                g[(x, 0, z)] = "glow"
    for k in range(8):
        a = k * math.pi / 4
        cx, cz, big = math.sin(a) * R, math.cos(a) * R, k % 2 == 0
        if big:
            for x in range(-5, 6):
                for z in range(-8, 9):
                    lx, lz = (x, z) if k % 4 == 0 else (z, x)
                    d = abs(x) * 1.6 + abs(z)
                    if d <= 8:
                        p = (round(cx) + lx, round(cz) + lz)
                        for y in (-1, 0, 1):
                            g[(p[0], y, p[1])] = "gold"
                        if d <= 5:
                            g[(p[0], -2, p[1])] = "glow" if d > 1.6 else "white"
        else:
            g.tube([(cx, 0, cz), (cx * 1.2, 0, cz * 1.2)], 1.7, .5, [(0, "gold"), (.6, "goldL")])
    return g


# ------------------------------------------------------------------ montagem
def make_scene():
    old = bpy.data.scenes.get(SCENE)
    if old:
        for ob in list(old.objects):
            bpy.data.objects.remove(ob, do_unlink=True)
        sc = old
    else:
        sc = bpy.data.scenes.new(SCENE)
    bpy.context.window.scene = sc
    for block in (bpy.data.meshes, bpy.data.armatures, bpy.data.lights, bpy.data.cameras):
        for d in [d for d in block if d.users == 0 and d.name.startswith("Lev_")]:
            block.remove(d)
    return sc


def lin(h):
    v = [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    return tuple(c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4 for c in v) + (1,)


def materials():
    mats = {}
    for k, (hx, glow) in PALETTE.items():
        m = bpy.data.materials.get("Lev_" + k) or bpy.data.materials.new("Lev_" + k)
        m.use_nodes = True
        b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        b.inputs["Base Color"].default_value = lin(hx)
        gold = k.startswith("gold")
        b.inputs["Metallic"].default_value = .1 if gold else 0
        b.inputs["Roughness"].default_value = .35 if gold else .5
        b.inputs["Emission Color"].default_value = lin(hx)
        b.inputs["Emission Strength"].default_value = glow * .55
        m.diffuse_color = lin(hx)
        mats[k] = m
    return mats


def frame(origin, tail_dir, up):
    """Matriz da peça: Y local aponta para a cauda, Z local para o dorso."""
    y = Vector(tail_dir).normalized()
    z = Vector(up)
    z = (z - y * z.dot(y)).normalized()
    x = y.cross(z)
    m = Matrix((x, y, z)).transposed().to_4x4()
    m.translation = Vector(origin)
    return m


# (ponto da coluna, direção de referência do dorso); da cabeça à ponta da cauda
Z, NECK, TIP = (0, 0, 1), (0, 1, .25), (0, 1, 1)
SPINE = [
    ((0, -1.9, 7.35), NECK), ((0, -0.9, 7.0), NECK), ((0, -0.35, 5.9), NECK), ((0, -0.75, 4.6), NECK),
    ((0, -0.65, 3.4), NECK), ((0.05, 0.5, 2.45), NECK), ((0.45, 2.1, 2.05), Z), ((1.2, 3.8, 1.95), Z),
    ((1.7, 5.5, 1.6), Z), ((0.9, 7.1, 1.15), Z), ((-1.1, 7.7, 0.9), Z), ((-3.1, 6.9, 0.8), Z),
    ((-4.2, 5.1, 0.75), Z), ((-4.4, 3.3, 1.1), TIP), ((-4.3, 2.3, 2.4), TIP), ((-4.1, 2.35, 4.1), TIP),
    ((-3.9, 2.9, 5.6), TIP),
]


def radius(u):
    keys = [(0, 6.6), (.12, 7), (.2, 9.4), (.27, 9.6), (.42, 8.8), (.6, 7.4), (.8, 5), (1, 2.7)]
    for (a, ra), (b, rb) in zip(keys, keys[1:]):
        if u <= b:
            return ra + (rb - ra) * (u - a) / (b - a)
    return keys[-1][1]


def assemble():
    """Lista de peças: (nome, pai, matriz, grade de voxels)."""
    parts = []

    path = catmull([Vector(p) for p, _ in SPINE], 60)
    refs = catmull([Vector(r) for _, r in SPINE], 60)
    dist = [0.0]
    for a, b in zip(path, path[1:]):
        dist.append(dist[-1] + (b - a).length)
    total = dist[-1]

    def at(s):
        s = min(max(s, 0), total)
        i = next(k for k in range(1, len(dist)) if dist[k] >= s)
        t = (s - dist[i - 1]) / max(dist[i] - dist[i - 1], 1e-6)
        return path[i - 1].lerp(path[i], t), (path[i] - path[i - 1]).normalized(), refs[i]

    n = 30
    step = total / n
    L = round(step / VOX)
    segs = []
    for i in range(n):
        p, d, r = at((i + .5) * step)
        w = radius((i + .5) / n)
        m = frame(p, d, r)
        fin = max(4, round(w * 1.05))
        g = body_segment(w, w * .96, L, band=i in (3, 11, 17, 23, 27), fin=fin)
        segs.append((m, w))
        parts.append((f"Seg{i:02d}", f"Seg{i - 1:02d}" if i > 0 else None, m, g))
    CHEST, HIP = 7, 13

    # raiz da hierarquia = peito: a cabeça sobe a partir dele e a cauda desce
    parent = {f"Seg{i:02d}": (f"Seg{i + 1:02d}" if i < CHEST else f"Seg{i - 1:02d}" if i > CHEST else None)
              for i in range(n)}
    parts = [(a, parent[a], m, g) for a, _, m, g in parts]

    head_m = Matrix.Translation((0, -2.35, 7.2)) @ Matrix.Rotation(math.radians(9), 4, "X")
    parts.append(("Head", "Seg00", head_m, head_upper()))
    jaw_m = head_m @ Matrix.Translation((0, .1, -.05)) @ Matrix.Rotation(math.radians(24), 4, "X")
    parts.append(("Jaw", "Head", jaw_m, head_jaw()))

    gm, gw = segs[5]
    parts.append(("ChestGem", "Seg05", gm, chest_gem(gw, gw * .96)))
    parts.append(("Halo", "Seg03", Matrix.Translation((0, 1.35, 7.3)), halo()))
    tm = segs[-1][0]
    parts.append(("Fluke", f"Seg{n - 1:02d}", tm @ Matrix.Translation((0, L * VOX * .6, 0)), fluke()))

    # asas
    wg = wing()
    wm = segs[5][0].translation + Vector((0, .55, .35))
    for s, tag in ((1, "R"), (-1, "L")):
        m = Matrix.Translation(wm + Vector((s * .8, 0, 0))) @ Matrix.Rotation(math.radians(s * 24), 4, "Z")
        parts.append((f"Wing{tag}", "Seg05", m, wg if s > 0 else wg.flipped()))

    # pernas: ombro -> cotovelo -> punho -> pé, com a sola em z = 0
    for name, seg, r, yaw_extra in (("Front", CHEST, 4.6, 0), ("Hind", HIP, 4.8, 0)):
        sm, sw = segs[seg]
        fwd = -(sm.to_3x3() @ Vector((0, 1, 0)))
        yaw = Matrix.Rotation(math.atan2(fwd.x, -fwd.y), 4, "Z")
        for s, tag in ((1, "R"), (-1, "L")):
            sh = sm.translation + (yaw @ Vector((s * (sw * VOX * .85), 0, -.1)))
            H = sh.z / VOX - 5.5  # altura do ombro ao punho
            elbow = (6, 5, -round(H * .42))
            wrist = (1, -7, -round(H) + round(H * .42))
            base = Matrix.Translation(sh) @ yaw
            gu, gl, gf = leg_upper(elbow, r), leg_lower(wrist, r * .72), foot()
            if s < 0:
                gu, gl, gf = gu.flipped(), gl.flipped(), gf.flipped()
            e = Matrix.Translation(Vector((s * elbow[0], elbow[1], elbow[2])) * VOX)
            k = Matrix.Translation(Vector((s * wrist[0], wrist[1], wrist[2])) * VOX)
            fm = base @ e @ k
            fm.translation.z = 5.5 * VOX
            fm = fm @ Matrix.Rotation(math.radians(-s * 10), 4, "Z")
            parts += [(f"{name}Upper{tag}", f"Seg{seg:02d}", base, gu),
                      (f"{name}Lower{tag}", f"{name}Upper{tag}", base @ e, gl),
                      (f"{name}Foot{tag}", f"{name}Lower{tag}", fm, gf)]

    return parts


def build():
    sc = make_scene()
    mats = materials()
    parts = assemble()

    # armature com um osso por peça
    arm = bpy.data.armatures.new("Lev_Rig")
    rig = bpy.data.objects.new("Leviata_Rig", arm)
    sc.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for name, _, m, _ in parts:
        b = arm.edit_bones.new(name)
        b.head = m.translation
        b.tail = m.translation + m.to_3x3() @ Vector((0, .5, 0))
        b.align_roll(m.to_3x3() @ Vector((0, 0, 1)))
    for name, par, _, _ in parts:
        if par:
            arm.edit_bones[name].parent = arm.edit_bones[par]
    bpy.ops.object.mode_set(mode="OBJECT")
    arm.display_type = "STICK"
    rig.hide_render = True
    rig.hide_set(True)

    tris = solid = 0
    for name, _, m, g in parts:
        vs, fs, cs = greedy(g)
        me = bpy.data.meshes.new("Lev_" + name)
        me.from_pydata([m @ Vector(v) for v in vs], [], fs)
        used = sorted(set(cs))
        for c in used:
            me.materials.append(mats[c])
        me.polygons.foreach_set("material_index", [used.index(c) for c in cs])
        me.update()
        ob = bpy.data.objects.new("Lev_" + name, me)
        sc.collection.objects.link(ob)
        ob.parent = rig
        ob.vertex_groups.new(name=name).add(range(len(vs)), 1, "REPLACE")
        ob.modifiers.new("Rig", "ARMATURE").object = rig
        tris += len(fs) * 2
        solid += 2 * len(greedy(Grid({k: 0 for k, c in g.items()}))[1])
    print("TOTAL", len(parts), "pecas", tris, "tris;", solid, "tris com as cores em textura")
    studio(sc)


def studio(sc):
    w = bpy.data.worlds.get("Lev_World") or bpy.data.worlds.new("Lev_World")
    w.use_nodes = True
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = lin("#1B3A66")
    bg.inputs[1].default_value = .75
    sc.world = w
    sc.view_settings.view_transform = "Standard"
    for name, loc, power, size, col in (
            ("Key", (-7, -11, 14), 2600, 5, (1, .95, .87)), ("Fill", (10, -8, 6), 1500, 8, (.7, .85, 1)),
            ("Rim", (4, 13, 12), 3000, 5, (.5, .8, 1))):
        ld = bpy.data.lights.new("Lev_" + name, "AREA")
        ld.energy, ld.size, ld.color = power, size, col
        ob = bpy.data.objects.new("Lev_" + name, ld)
        ob.location = loc
        ob.rotation_euler = (Vector((0, 1, 3.5)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
        sc.collection.objects.link(ob)
    cam = bpy.data.objects.new("Lev_Cam", bpy.data.cameras.new("Lev_Cam"))
    cam.data.lens = 50
    cam.location = (-8.5, -17, 6.2)
    cam.rotation_euler = (Vector((-.8, 1.2, 4.6)) - cam.location).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(cam)
    sc.camera = cam
    sc.render.resolution_x = sc.render.resolution_y = 1400


if not globals().get("LEV_NO_BUILD"):
    build()
