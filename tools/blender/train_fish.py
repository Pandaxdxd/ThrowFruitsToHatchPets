"""
Os 14 peixes dos lagos de treino, em voxels finos (0,1 stud). Frente para -Y (vira -Z no Roblox), origem no
meio do corpo. O corpo, a cauda (abana) e o anel (gira) são malhas separadas; o que brilha também.
Usa a grade de voxels do Leviatã (divine_leviathan.py) e o atlas de cores de map_pieces.py.
"""
import math
import os
from mathutils import Vector

VOX = .1
LEV = {"__name__": "lev", "LEV_NO_BUILD": True}
_p = os.path.join(os.path.dirname(os.path.abspath(__file__)), "divine_leviathan.py")
exec(compile(open(_p, encoding="utf-8").read(), _p, "exec"), LEV)
Grid, greedy = LEV["Grid"], LEV["greedy"]

COLORS = {k: [v] for k, v in {
    "f1a": "#8A9A4C", "f1b": "#A3B45E", "f1c": "#66763A", "f1d": "#E4E2B4", "f1e": "#CFCB95", "f1f": "#B98A4C",
    "f2a": "#2F7F74", "f2b": "#47A596", "f2c": "#7CCBB8", "f2d": "#FFE3C2", "f2e": "#FF8A5C", "f2f": "#F2711C", "f2g": "#1E5B54",
    "f3a": "#FFFAF6", "f3b": "#FFE1EC", "f3c": "#FF7FB4", "f3d": "#F0477F", "f3e": "#FFB6D3",
    "f4a": "#1FA88F", "f4b": "#2CC4A6", "f4c": "#13806E", "f4d": "#B4F3DF", "f4e": "#0E6557", "f4f": "#7FE3C6",
    "f5a": "#FF6B5C", "f5b": "#F04E48", "f5c": "#FFF1E0", "f5d": "#2EC5D6", "f5e": "#1A9DB8", "f5f": "#FFD24D", "f5g": "#C93A3E",
    "f6a": "#F7BE2B", "f6b": "#E2A017", "f6c": "#FFE28A", "f6d": "#2C5FD0", "f6e": "#1E479F", "f6f": "#2CC5BE", "f6g": "#B97A10",
    "f7a": "#7E3FA6", "f7b": "#9A57C2", "f7c": "#E7CDF3", "f7d": "#5F2B82", "f7e": "#C28BE0",
    "f8a": "#FF7DBB", "f8b": "#FFFFFF", "f8c": "#5AC8FF", "f8d": "#FFD9EA", "f8e": "#7FEAC5", "f8f": "#E8483C",
    "f9a": "#352C2F", "f9b": "#463A3D", "f9c": "#241D20", "f9d": "#6B4A3E",
    "f10a": "#5AB4EE", "f10b": "#3F93D6", "f10c": "#F2FAFF", "f10d": "#8FD2F8", "f10e": "#2C6FB4", "f10f": "#FFB3C7",
    "f11a": "#2E2360", "f11b": "#43358C", "f11c": "#201845", "f11d": "#6A58BE", "f11e": "#8F84C8",
    "f12a": "#2450AE", "f12b": "#3468D0", "f12c": "#1A3A86", "f12d": "#7FAEF0", "f12e": "#7A1F4A", "f12f": "#EFFBFF",
    "f13a": "#4A2BB0", "f13b": "#6A45D8", "f13c": "#9468F2", "f13d": "#D2B4FF", "f13e": "#34208A", "f13f": "#F48BD2",
    "f14a": "#FFFDF8", "f14b": "#FFF0CC", "f14c": "#FFC73D", "f14d": "#EFA31E", "f14e": "#7FD6FF", "f14f": "#FF8E5E", "f14g": "#C9EDFF",
    "fk": "#12131C", "fw": "#FFFFFF",
}.items()}


def setup(P):
    globals().update({k: P[k] for k in ("GLOW", "make_mesh", "tile_uv", "INDEX")})


class Fish:
    def __init__(self, level, name, L):
        self.level, self.name, self.L = level, name, L
        self.body, self.tail, self.ring = Grid(), Grid(), Grid()
        self.tilt = (0, 0, 0)      # inclinação do anel (graus, eixos do Roblox)
        self.ring_at = (0, 0, 0)   # centro do anel, em voxels
        self.mouth = (0, -L / 2, 0)

    @property
    def tail_y(self):
        return self.L / 2 - .5

    @property
    def length(self):
        ys = [p[1] for g in (self.body, self.tail) for p in g]
        return (max(ys) - min(ys) + 1) * VOX

    @property
    def scale(self):
        """Tamanho no jogo: de 4,7 studs (nível 1) a 6,7 (nível 14), para caber no lago."""
        return (4.7 + (self.level - 1) * .15) / self.length


def lerp_keys(keys, t):
    for a, b in zip(keys, keys[1:]):
        if t <= b[0]:
            u = (t - a[0]) / (b[0] - a[0])
            u = u * u * (3 - 2 * u) * .5 + u * .5
            return [p + (q - p) * u for p, q in zip(a[1:], b[1:])]
    return list(keys[-1][1:])


def trunk(f, keys, col, p=2.3, extra=2):
    """Corpo: (t, meia largura, topo, fundo) da boca à cauda. col(t, v, s, x, y, z): v = -1 (barriga) a 1 (dorso)."""
    g, L = f.body, f.L
    for i in range(L + extra):
        t = min(1, i / (L - 1))
        w, top, bot = lerp_keys(keys, t)
        c, h = (top + bot) / 2, (top - bot) / 2
        y = i - L // 2
        for x in range(-math.ceil(w), math.ceil(w) + 1):
            for z in range(math.floor(bot), math.ceil(top) + 1):
                v = (z - c) / h
                if abs(x / w) ** p + abs(v) ** p <= 1.02:
                    g[(x, y, z)] = col(t, v, abs(x) / w, x, y, z)
    return g


def noise(x, y, z=0):
    return (math.sin(x * .9 + 1.7 * math.sin(y * .37)) + math.sin(y * .61 + 1.3 * math.sin(z * .5 + 2)) + math.sin(z * .83 + x * .3 + y * .21)) / 3


def spot(x, y, z, k=2, seed=0):
    return ((x // k) * 73856093 ^ (y // k) * 19349663 ^ (z // k) * 83492791 ^ seed * 7919) % 100 / 100


def scale_edge(y, z):
    """Verdadeiro na borda das escamas (meias luas desencontradas)."""
    row = z // 3
    u = (y + (2 if row % 2 else 0)) % 4
    return (u == 0) or (z % 3 == 0 and u in (1, 3))


def inside(poly, u, v):
    r = False
    for (a, b), (c, d) in zip(poly, poly[1:] + poly[:1]):
        if (b > v) != (d > v) and u < (c - a) * (v - b) / (d - b) + a:
            r = not r
    return r


def plate(g, o, e1, e2, poly, col, thick=1, over=False):
    """Nadadeira: polígono (u, v) no plano o + u*e1 + v*e2. col(u, v) dá a cor."""
    o, e1, e2 = Vector(o), Vector(e1).normalized(), Vector(e2).normalized()
    n = e1.cross(e2)
    us, vs = [p[0] for p in poly], [p[1] for p in poly]
    u = min(us)
    while u <= max(us):
        v = min(vs)
        while v <= max(vs):
            if inside(poly, u, v):
                for k in range(thick):
                    p = o + e1 * u + e2 * v + n * (k - (thick - 1) / 2)
                    q = (round(p.x), round(p.y), round(p.z))
                    if over or q not in g:
                        g[q] = col(u, v)
            v += .5
        u += .5


def side_fin(g, y, z, poly, col, thick=1):
    """Nadadeira em pé no meio do corpo: u = para trás, v = para cima."""
    plate(g, (0, y, z), (0, 1, 0), (0, 0, 1), poly, col, thick)


def pair(g, x, y, z, poly, col, down=.35, back=.0, thick=1):
    """Par de nadadeiras: u = para fora, v = para trás."""
    for s in (-1, 1):
        plate(g, (s * x, y, z), (s, back, -down), (0, 1, 0), poly, col, thick)


def eye(g, y, z, r, iris, ring="fw", glint=True, brow=None):
    """Olho chapado dos dois lados: r = 1 dá 3 x 3 voxels, r = 2 dá 4 x 4. Pupila para a frente, com um brilho."""
    n = r + 2
    cells = [(a, b) for a in range(n) for b in range(n) if r == 1 or not (a in (0, n - 1) and b in (0, n - 1))]
    for s in (-1, 1):
        def surf(a, b):
            k = 0  # só o corpo: para na primeira fresta (bigodes e chifres não contam)
            while (s * (k + 1), y - 1 + a, z - 1 + b) in g:
                k += 1
            return k
        d = max(surf(a, b) for a, b in cells)
        for a, b in cells:
            for k in range(surf(a, b), d + 1):
                g[(s * k, y - 1 + a, z - 1 + b)] = ring
            pupil = (a < 2 and b < 2) if r == 1 else (a in (1, 2) and b in (0, 1, 2))
            c = iris if pupil else ring
            if glint and (a, b) == ((0, 1) if r == 1 else (1, 2)):
                c = "fw"
            g[(s * (d + 1), y - 1 + a, z - 1 + b)] = c
        if brow:
            for a in range(-1, n + 1):
                g[(s * (d + 1), y - 1 + a, z - 1 + n + (a > 0))] = brow


def line(g, a, b, col, r=.4):
    a, b = Vector(a), Vector(b)
    n = max(1, int((b - a).length * 2))
    for i in range(n + 1):
        g.ball(a.lerp(b, i / n), r, col(i / n) if callable(col) else col)


def whisker(g, pts, cols, r0=.6, r1=.4):
    for s in (-1, 1):
        g.tube([(s * x, y, z) for x, y, z in pts], r0, r1, cols)


def rays(cols, k=2):
    return lambda u, v: cols[int((v + 60) // k) % len(cols)]


# ------------------------------------------------------------------ os 14 peixes
def catfish():
    f = Fish(1, "Bagre", 28)

    def col(t, v, s, x, y, z):
        if v < -.45:
            return "f1d" if s < .8 else "f1e"
        if v > .55:
            return "f1c" if spot(x, y, z, 2) < .6 else "f1a"
        return "f1c" if noise(x, y * 1.3, z) > .42 else "f1b" if v < .1 else "f1a"
    g = trunk(f, [(0, 4.0, 1.4, -2.2), (.1, 5.8, 2.8, -3.2), (.28, 6.2, 4.3, -4.0), (.55, 4.4, 4.0, -3.8), (.8, 2.6, 3.0, -2.6), (1, 1.6, 2.4, -2.0)], col, 2.2)
    for x in range(-4, 5):  # boca larga
        for y in range(-15, -10):
            if (x, y, -1) in g and (x, y - 1, -1) not in g:
                g[(x, y, -1)] = "f1c"
                g[(x, y, -2)] = "f1d"
    whisker(g, [(4, -12, 0), (8, -15, 1), (12, -12, -1), (14, -7, -3)], [(0, "f1c"), (.6, "f1f")], .8, .4)
    whisker(g, [(3, -13, -2), (5, -15, -5), (7, -13, -7)], [(0, "f1f")], .5, .4)
    whisker(g, [(1.6, -13, 2), (3, -16, 5), (5, -16, 7)], [(0, "f1f")], .4, .4)
    side_fin(g, -4, 4, [(0, 0), (1, 6), (3, 6.4), (6, 3), (7, 0)], lambda u, v: "f1f" if u < 2 else ("f1c", "f1a")[int(u) % 2])
    side_fin(g, 6, 3, [(0, 0), (2, 2.6), (5, 2.4), (6, 0)], lambda u, v: "f1c")
    side_fin(g, 0, -4, [(0, 0), (3, -3.4), (10, -2.6), (13, 1)], lambda u, v: ("f1c", "f1a")[int(u) // 2 % 2])
    pair(g, 5, -5, -1.5, [(0, 0), (6, 1), (6.5, 4), (3, 6), (0, 5)], lambda u, v: "f1f" if v < 1.6 else ("f1c", "f1a")[int(v) % 2], .45)
    eye(g, -8, 2, 1, "fk", "goldL")
    plate(f.tail, (0, 13, 0), (0, 1, 0), (0, 0, 1), [(0, -2), (4, -5.5), (8, -5.6), (10, -3), (10.4, 0), (10, 3.4), (8, 6), (4, 5.8), (0, 2.4)],
          lambda u, v: "f1c" if u > 8.6 else ("f1a", "f1c", "f1b")[int(v + 30) // 2 % 3], 2)
    f.mouth = (0, -15, -1.4)
    return f


def trout():
    f = Fish(2, "Truta", 32)

    def col(t, v, s, x, y, z):
        if v < -.62:
            return "f2d"
        if t < .2:
            return "f2g" if v > .5 else "f2b" if v > -.2 else "f2c"
        if abs(v + .02) < .17:
            return "f2e"
        if v > .2 and spot(x, y, z, 1, 3) < .2:
            return "f2g"
        return "f2a" if v > .45 else "f2b" if v > .15 else "f2c"
    g = trunk(f, [(0, 1.3, 1.0, -1.2), (.14, 3.0, 3.0, -2.8), (.4, 4.0, 4.8, -4.4), (.7, 2.8, 3.4, -3.0), (1, 1.4, 2.0, -1.8)], col, 2.1)
    for z in range(-3, 4):  # guelra
        for s in (-1, 1):
            for x in range(1, 5):
                if (s * x, -9, z) in g and (s * (x + 1), -9, z) not in g:
                    g[(s * x, -9 + abs(z) // 3, z)] = "f2g"
    fin = lambda u, v: "f2d" if u < 1.4 else ("f2f", "f2e")[int(u) // 2 % 2]
    side_fin(g, -4, 4, [(0, 0), (2.5, 6.4), (5, 6), (9, 2), (10, 0)], fin)
    side_fin(g, 9, 3, [(0, 0), (2, 2.4), (3.6, 2), (4, 0)], lambda u, v: "f2f")
    side_fin(g, 5, -3, [(0, 0), (2.5, -4.4), (5, -4), (7, .6)], fin)
    pair(g, 3, -8, -2, [(0, 0), (5, 2.4), (6, 5.4), (3, 5), (0, 3)], lambda u, v: "f2d" if v < u * .5 + .8 else "f2f", .6)
    pair(g, 2, 2, -3.6, [(0, 0), (3, 1.6), (3.4, 4), (0, 3)], lambda u, v: "f2f", .9)
    eye(g, -12, 1, 1, "fk", "fw")
    plate(f.tail, (0, 15, 0), (0, 1, 0), (0, 0, 1), [(0, -2), (5, -6), (9, -7.6), (9.6, -6), (7, 0), (9.6, 6.6), (9, 8), (5, 6.4), (0, 2)],
          lambda u, v: "f2d" if abs(v) > u * .55 + 2.2 else ("f2f", "f2e")[int(v + 30) // 2 % 2], 2)
    f.mouth = (0, -16.5, -.2)
    return f


def koi_shape(f, col, fat=1.0):
    return trunk(f, [(0, 2.0, 1.2, -1.8), (.1, 3.6 * fat, 2.9, -3.0), (.35, 5.0 * fat, 5.2 * fat, -4.8), (.65, 3.8, 4.2, -3.6), (.88, 2.2, 2.6, -2.2), (1, 1.6, 2.0, -1.8)], col, 2.2)


def flowing_tail(f, y, k, cols, tip, lines=3):
    """Cauda de véu, com duas pontas compridas."""
    poly = [(0, -2.2), (5 * k, -6 * k), (11 * k, -9 * k), (17 * k, -8.4 * k), (18 * k, -6.4 * k), (12 * k, -3 * k), (10 * k, 0),
            (12 * k, 3.4 * k), (18 * k, 7.4 * k), (17 * k, 9.4 * k), (11 * k, 9.6 * k), (5 * k, 6.4 * k), (0, 2.2)]

    def c(u, v):
        if u > 14.6 * k:
            return tip
        return cols[int(abs(math.atan2(v, u + 5 * k)) * 30 // lines) % len(cols)]
    plate(f.tail, (0, y, 0), (0, 1, 0), (0, 0, 1), poly, c, 2)


def sakura_koi():
    f = Fish(3, "CarpaSakura", 34)

    def col(t, v, s, x, y, z):
        n = noise(x * .7 + 1, y * .8, z * .6)
        if v < -.5:
            return "f3a"
        if n > .34 and v > -.25:
            return "f3d" if n > .52 else "f3c"
        if .1 < t and scale_edge(y, z) and s > .3:
            return "f3b"
        return "f3a"
    g = koi_shape(f, col)
    petal = lambda u, v: "f3a" if u > 8 else ("f3e", "f3c", "f3b")[int(v + 40) // 2 % 3]
    side_fin(g, -5, 4.6, [(0, 0), (1.6, 5), (4, 6.4), (10, 4.6), (15, 4.4), (14, 1), (12, -1)], lambda u, v: "f3a" if v > 4.6 else ("f3c", "f3e")[int(u) // 2 % 2])
    pair(g, 4, -9, -2.4, [(0, 0), (6, 1.6), (10, 6), (10.6, 10), (7, 9), (3, 6), (0, 4)], petal, .4)
    pair(g, 2.4, 2, -4, [(0, 0), (4, 2), (6, 6), (3, 5.6), (0, 3)], petal, .7)
    side_fin(g, 7, -2.6, [(0, 0), (3, -5), (8, -7), (7, -2), (6, 1)], lambda u, v: "f3a" if v < -5 else ("f3c", "f3e")[int(u) // 2 % 2])
    for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):  # florzinha na testa
        top = max(z for (x, y, z) in g if x == dx and y == -10 + dy)
        g[(dx, -10 + dy, top + 1)] = "gold" if (dx, dy) == (0, 0) else "f3d"
    whisker(g, [(2, -16, -1), (4, -18, -2), (5.4, -17, -4)], [(0, "gold")], .4, .4)
    eye(g, -12, 1, 1, "fk", "fw")
    flowing_tail(f, 16, .78, ("f3c", "f3e", "f3b"), "f3a")
    f.mouth = (0, -17.5, -.6)
    return f


def jade_koi():
    f = Fish(4, "CarpaJade", 35)

    def col(t, v, s, x, y, z):
        if v < -.55:
            return "f4d"
        if t < .22:
            return "f4c" if v > .6 else "f4b"
        if scale_edge(y, z):
            return "gold" if v > -.1 else "f4f"
        return "f4e" if v > .75 else "f4a" if v > .1 else "f4b"
    g = koi_shape(f, col, 1.08)
    for i in range(7):  # crista de espinhos dourados
        y, h = -7 + i * 3, 4 + (3 - abs(i - 2)) * .9
        side_fin(g, y, 4.4 - max(0, i - 3) * .5, [(0, 0), (1.6, h * .7), (3.6, h), (3.2, 0)], lambda u, v, h=h: "gold" if v > h * .55 else "f4c")
    web = lambda u, v: "gold" if u > 7.4 else ("f4c", "f4a", "f4f")[int(v + 40) // 2 % 3]
    pair(g, 4.2, -9, -2.4, [(0, 0), (6, .6), (9, 3), (8, 5), (9, 7.6), (5, 7), (0, 5)], web, .35)
    pair(g, 2.6, 2, -4, [(0, 0), (4, 1.4), (5, 5), (0, 3.6)], web, .8)
    side_fin(g, 7, -2.6, [(0, 0), (2.4, -4.6), (7, -5), (7, 1)], lambda u, v: "gold" if v < -3.4 else "f4c")
    whisker(g, [(2.4, -17, 0), (6, -21, 1), (9, -18, -1), (11, -13, 1)], [(0, "gold"), (.75, "goldL")], .7, .4)
    whisker(g, [(1.6, -17, -2), (3, -19, -5), (4.6, -17, -6)], [(0, "gold")], .4, .4)
    for x, y, z in ((0, -13, 4), (0, -12, 5), (1, -12, 4), (-1, -12, 4), (0, -11, 5)):
        g[(x, y, z)] = "gG"
    eye(g, -13, 1, 1, "fk", "goldL", brow="gold")
    k = .8
    cloud = [(0, -2.4), (4, -6), (8, -8.6), (12, -8), (13, -5.6), (11, -4), (13.4, -1.6), (13.4, 1.8), (11, 4), (13, 6), (12, 8.6), (8, 9), (4, 6.2), (0, 2.4)]
    plate(f.tail, (0, 17, 0), (0, 1, 0), (0, 0, 1), cloud, lambda u, v: "gold" if u > 10.8 or abs(v) > u * .55 + 3.4 else ("f4c", "f4a", "f4f")[int(v + 40) // 2 % 3], 2)
    f.mouth = (0, -18, -.6)
    return f


def sailfish():
    f = Fish(5, "PeixeVela", 36)

    def col(t, v, s, x, y, z):
        if v < -.35:
            return "f5c"
        if t > .2 and int(y + 40) % 6 < 2 and v < .7:
            return "f5d"
        return "f5g" if v > .72 else "f5b" if v > .3 else "f5a"
    g = trunk(f, [(0, 1.2, .9, -1.0), (.12, 2.6, 2.6, -2.2), (.34, 4.0, 5.0, -4.6), (.62, 3.0, 3.8, -3.2), (.88, 1.7, 2.0, -1.8), (1, 1.2, 1.4, -1.4)], col, 2.1)
    for i in range(14):  # bico
        g.box(0, 0, -18 - i, -18 - i, 0, 0, "f5g" if i < 9 else "f5c")
        if i < 8:
            g.box(-1 if i < 4 else 0, 1 if i < 4 else 0, -18 - i, -18 - i, 0, 1 if i < 4 else 0, "f5b")
    sail = [(0, 0), (-1, 7), (1, 12), (5, 14.5), (10, 14), (15, 11), (19, 6), (22, 1.6), (22, -1)]

    def sc(u, v):
        if v > 13 - abs(u - 7) * .55:
            return "f5f"
        if int(u + 40) % 4 == 0:
            return "f5g"
        return "f5f" if spot(int(u) + 3, int(v), 0, 2, 5) < .16 else "f5d" if v > 5 else "f5e"
    side_fin(g, -9, 4, sail, sc)
    pair(g, 3, -8, -2, [(0, 0), (5, 3), (9, 9), (4, 6), (0, 3)], lambda u, v: "f5f" if u > 6 else ("f5e", "f5d")[int(v) // 2 % 2], .55)
    side_fin(g, -5, -4.4, [(0, 0), (4, -6), (6, -6.6), (3, 0)], lambda u, v: "f5e")
    side_fin(g, 7, -2.6, [(0, 0), (4, -4), (6, -4), (5, 1)], lambda u, v: "f5e")
    eye(g, -13, 1, 1, "fk", "fw")
    plate(f.tail, (0, 17, 0), (0, 1, 0), (0, 0, 1), [(0, -1.6), (4, -4), (10, -11), (12.6, -12), (8, -4), (6.6, 0), (8, 4), (12.6, 12), (10, 11), (4, 4), (0, 1.6)],
          lambda u, v: "f5f" if abs(v) > 8.6 else "f5b" if u < 3 else ("f5e", "f5d")[int(abs(v)) // 2 % 2], 2)
    f.mouth = (0, -20, 0)
    return f


def pharaoh():
    f = Fish(6, "PercaFarao", 32)

    def col(t, v, s, x, y, z):
        if t < .34 and v > -.1:  # nemes listrado
            return "f6d" if (z + y // 3) % 3 == 0 else "f6a"
        band = int(y + 40) % 8
        if t > .36 and band < 3 and v > -.8:
            return "f6f" if band == 1 else "f6d"
        if v < -.5:
            return "f6c"
        return "f6b" if v > .7 else "f6c" if scale_edge(y, z) and t > .36 else "f6a"
    g = trunk(f, [(0, 1.8, 1.4, -1.8), (.12, 3.4, 4.4, -3.4), (.36, 4.6, 8.0, -6.4), (.62, 3.8, 6.6, -5.4), (.86, 2.0, 3.0, -2.6), (1, 1.5, 2.2, -2.0)], col, 2.2)
    for s in (-1, 1):  # abas do nemes caindo dos lados
        for y in range(-7, -3):
            for z in range(-5, 4):
                xs = [x for x in range(0, 8) if (s * x, y, z) in g]
                if xs and y < -3 - (z < -2):
                    g[(s * (max(xs) + 1), y, z)] = "f6d" if z % 2 else "f6a"
        for y, z in ((-8, 1), (-7, 1), (-6, 2), (-9, -1), (-9, -2), (-8, -3)):  # pintura do olho de Hórus
            xs = [x for x in range(0, 8) if (s * x, y, z) in g]
            g[(s * max(xs), y, z)] = "fk"
    for y, z in ((-14, 4), (-14, 5), (-15, 6), (-15, 7), (-15, 8), (-16, 8), (-14, 6), (-14, 7)):  # naja
        for x in ((-1, 0, 1) if z in (6, 7) else (0,)):
            g[(x, y, z)] = "gold" if x or z < 8 else "f6f"
    g[(0, -16, 7)] = "f8f"
    g[(0, -14, 3)] = g[(0, -13, 3)] = g[(0, -13, 4)] = "gold"
    feather = lambda u, v: "gT" if u > 9.4 else ("f6d", "f6a", "f6f", "f6a")[int(u) // 2 % 4]
    side_fin(g, -6, 7, [(0, 0), (2, 5.6), (5, 7), (11, 5.4), (16, 5), (14, -1), (12, -3)], lambda u, v: "f6c" if v > 5 else ("f6d", "f6a", "f6f", "f6a")[int(u) // 2 % 4])
    side_fin(g, 1, -6, [(0, 0), (3, -4), (8, -6), (12, -5), (11, 2)], lambda u, v: ("f6d", "f6a", "f6f", "f6a")[int(u) // 2 % 4])
    pair(g, 4, -7, -2, [(0, 0), (6, 0), (11, 3), (11, 6), (7, 7), (0, 5)], feather, .3)
    eye(g, -10, 1, 1, "fk", "fw")
    for t in ((0, -2.2, 2.2),):
        plate(f.tail, (0, 15, 0), (0, 1, 0), (0, 0, 1), [(0, -2), (6, -8), (10, -9), (12, -5), (12.6, 0), (12, 5), (10, 9), (6, 8), (0, 2)],
              lambda u, v: "gT" if u > 11 else "f6a" if u > 9.4 or u < 2 else ("f6d", "f6a", "f6f", "f6a")[int(abs(v)) // 2 % 4], 2)
    f.mouth = (0, -16.5, -.6)
    return f


def shroom():
    f = Fish(7, "PeixeCogumelo", 30)

    def col(t, v, s, x, y, z):
        if v < -.42:
            return "f7c"
        if noise(x * 1.1, y * 1.2 + 4, z * 1.1) > .46:
            return "f7e"
        return "f7d" if v > .6 else "f7b" if v < .05 else "f7a"
    g = trunk(f, [(0, 2.6, 1.6, -2.4), (.1, 5.0, 3.8, -4.4), (.36, 7.4, 6.4, -6.6), (.62, 6.0, 5.4, -5.4), (.86, 2.8, 2.8, -2.6), (1, 1.8, 2.0, -1.8)], col, 2.1)
    R, cz = 10.5, 5.4  # chapéu
    for x in range(-12, 13):
        for y in range(-12, 13):
            d = math.hypot(x, y * .92)
            for z in range(0, 9):
                if d <= R * math.sqrt(max(0, 1 - (z / 8.4) ** 2)):
                    dot = any((x - a) ** 2 + (y - b) ** 2 + (z - c) ** 2 * 1.3 < r for a, b, c, r in (
                        (0, 0, 8, 9), (7, -4, 4, 7), (-7, -5, 4, 7), (6, 6, 4, 7), (-6, 7, 4, 7), (0, -9, 3, 5), (10, 1, 1, 4), (-10, 1, 1, 4), (0, 10, 2, 5)))
                    g[(x, y + 1, z + round(cz))] = "stem" if z == 0 and d < R - 1.4 else "white" if dot else "capD" if z < 1 else "cap"
    side = lambda u, v: "f7c" if u > 6 else ("f7d", "f7e")[int(v + 30) // 2 % 2]
    pair(g, 6, -4, -2, [(0, 0), (5, 0), (7.6, 3), (6, 6), (0, 5)], side, .3)
    side_fin(g, 3, -5, [(0, 0), (2, -4), (6, -4.6), (8, 2)], lambda u, v: ("f7d", "f7e")[int(u) // 2 % 2])
    g.tube([(0, -10, 5), (0, -15, 9), (0, -20, 8), (0, -21, 5)], .6, .5, [(0, "f7e")])  # isca luminosa
    g.ball((0, -21, 3), 1.9, "gY")
    g.box(-1, 1, -22, -20, 5, 5, "cap")
    eye(g, -11, 0, 2, "fk", "fw")
    for s in (-1, 1):  # bochechas
        for a, b in ((0, 0), (1, 0)):
            for x in range(9, 2, -1):
                if (s * x, -8 + a, -3) in g:
                    g[(s * x, -8 + a, -3)] = "f13f"
                    break
    plate(f.tail, (0, 14, 0), (0, 1, 0), (0, 0, 1), [(0, -2), (4, -6.4), (8, -8), (10.4, -4), (11, 0), (10.4, 4), (8, 8), (4, 6.4), (0, 2)],
          lambda u, v: "gM" if u > 9.6 else "cap" if u > 7.4 else ("f7d", "f7e")[int(v + 30) // 2 % 2], 2)
    f.mouth = (0, -15.5, -.8)
    return f


SHARK = [(0, 1.4, 1.2, -.4), (.1, 3.4, 3.0, -2.0), (.34, 5.4, 5.6, -4.6), (.6, 4.2, 4.6, -3.6), (.85, 2.0, 2.4, -1.8), (1, 1.4, 1.8, -1.4)]


def jaw(g, L, col="fw", inner="f12e"):
    """Boca de tubarão embaixo do focinho, com dentes."""
    y0 = -L // 2
    for y in range(y0 + 3, y0 + 9):
        for x in range(-5, 6):
            zs = [z for z in range(-6, 1) if (x, y, z) in g]
            if zs and abs(x) <= 1 + (y - y0 - 3) * .8:
                g[(x, y, min(zs))] = inner
                if abs(x) >= (y - y0 - 3) * .8 - .4 and (x + y) % 2 == 0:
                    g[(x, y, min(zs) - 1)] = col


def candy_shark():
    f = Fish(8, "TubaraoDoce", 42)

    def col(t, v, s, x, y, z):
        if v < -.35:
            return "f8b" if v < -.6 or (y + z) % 5 else "f8d"
        k = (y - z + 60) % 12
        return "f8a" if k < 5 else "f8b" if k < 7 else "f8c" if k < 10 else "f8b"
    g = trunk(f, SHARK, col, 2.2)
    jaw(g, 42)
    top = lambda u, v: "f8b" if v > 6.4 else ("f8e", "f8b")[int(u + v * .4 + 40) // 3 % 2]
    side_fin(g, -5, 4.6, [(0, 0), (4, 5), (7.6, 9.6), (9, 9.4), (9, 4), (11, -1)], top, 2)
    g.ball((0, 3.4, 16), 1.9, "f8f")  # cereja na ponta
    g[(0, 3, 18)] = g[(0, 4, 19)] = "leaf"
    pair(g, 4.4, -7, -2, [(0, 0), (5, 3), (10, 9), (8, 9.4), (4, 7), (0, 6)], lambda u, v: "f8b" if u > 8 else ("f8e", "f8b")[int(u) // 3 % 2], .4, thick=2)
    side_fin(g, 9, -2.4, [(0, 0), (3, -3.6), (5, -3.6), (4, 1)], lambda u, v: "f8e")
    side_fin(g, 10, 2.6, [(0, 0), (3, 2.8), (5, 2.6), (4, -1)], lambda u, v: "f8e")
    cols = ("f8f", "gold", "f8e", "f14e")
    for i in range(46):  # granulado
        y, z = -12 + int(spot(i, 7, 1, 1) * 28), 1 + int(spot(i, 3, 9, 1) * 5)
        for s in (-1, 1):
            xs = [x for x in range(0, 8) if (s * x, y, z) in g]
            if xs and i % 2 == (s > 0):
                g[(s * max(xs), y, z)] = cols[i % 4]
                if (s * max(xs), y + 1, z) in g:
                    g[(s * max(xs), y + 1, z)] = cols[i % 4]
    for y in (-9, -7, -5):  # guelras
        for z in (-1, 0, 1):
            for s in (-1, 1):
                xs = [x for x in range(0, 8) if (s * x, y, z) in g]
                g[(s * max(xs), y, z)] = "f3d"
    eye(g, -15, 1, 1, "fk", "fw")
    plate(f.tail, (0, 20, 0), (0, 1, 0), (0, 0, 1), [(0, -1.8), (4, -4), (8, -8), (10, -8), (8, -2), (7.4, 1), (10, 7), (14, 13), (11.6, 13), (6, 7), (0, 2.2)],
          lambda u, v: ("f8f", "f8b")[int(abs(v) + u * .3) // 2 % 2], 2)
    f.mouth = (0, -21.5, -.4)
    return f


def magma():
    f = Fish(9, "CelacantoMagma", 40)

    def crack(x, y, z):
        """Rachaduras: divisa entre células."""
        ds = []
        for a in range(-1, 2):
            for b in range(-1, 2):
                cy, cz = y // 5 + a, z // 4 + b
                px = (cy + spot(cy, cz, 1, 1)) * 5
                pz = (cz + spot(cy, cz, 2, 1, 9)) * 4
                ds.append((y - px) ** 2 + (z - pz) ** 2 * 1.3)
        ds.sort()
        return math.sqrt(ds[1]) - math.sqrt(ds[0]) < .8

    def col(t, v, s, x, y, z):
        if t > .16 and s > .35 and abs(v) < .82 and crack(x, y, z):
            return "gY" if v < -.3 else "gO"
        if v < -.6:
            return "f9d"
        return "f9c" if spot(x, y, z, 2) < .3 else "f9b" if v > .2 else "f9a"
    g = trunk(f, [(0, 3.0, 2.0, -3.2), (.1, 4.8, 4.2, -4.6), (.32, 6.2, 6.8, -6.2), (.62, 5.2, 5.6, -5.0), (.88, 3.2, 3.8, -3.4), (1, 2.6, 3.2, -3.0)], col, 2.5)
    for y in range(-21, -13):  # queixo com lava dentro
        for x in range(-5, 6):
            if (x, y, -2) in g and ((x, y - 1, -2) not in g or (x + 1, y, -2) not in g or (x - 1, y, -2) not in g):
                g[(x, y, -2)] = "gO" if (x + y) % 3 else "f14f"
    flame = lambda u, v: "gY" if v > 7 else "gO" if v > 4.4 else "f9c"
    for i in range(6):  # espinhos em brasa
        h = (7, 9, 8, 7, 5.6, 4.6)[i]
        side_fin(g, -10 + i * 5, 6 - max(0, i - 2) * .7, [(0, 0), (2.6, h), (4, h), (4.2, 0)], lambda u, v, h=h: "gY" if v > h * .74 else "gO" if v > h * .44 else "f9c", 2)

    def lobe(u, v):
        return "f9b" if u < 4.4 else "f9c" if u < 5.6 else "gY" if u > 9.2 else "gO" if int(v + 30) % 3 else "f9c"
    pair(g, 5.4, -9, -2.6, [(0, 0), (5, -.6), (10, 1), (11, 4), (9, 7.4), (4, 6), (0, 5)], lobe, .45, thick=2)
    pair(g, 3.6, 4, -5, [(0, 0), (5, 0), (8, 2), (8, 5.6), (0, 4)], lobe, .8, thick=2)
    side_fin(g, 9, -4, [(0, 0), (1, -4), (5, -6.4), (7.6, -4), (6, 1)], lambda u, v: "gO" if v < -4.4 else "f9b", 2)
    eye(g, -14, 2, 2, "gY", "f9c", False, brow="f9c")
    t = f.tail
    t.box(-2, 2, 20, 25, -3, 3, "f9a")
    for y in (21, 24):
        for z in range(-3, 4):
            t[(3, y, z)] = t[(-3, y, z)] = "gO"
    plate(t, (0, 21, 0), (0, 1, 0), (0, 0, 1), [(0, -3), (3, -8), (8, -9.4), (11, -6), (12, -2), (16, 0), (12, 2.4), (11, 6.4), (8, 9.8), (3, 8.4), (0, 3)],
          lambda u, v: "gY" if math.hypot(u - 3, v * 1.15) > 9.6 else ("gO", "f9c", "gO")[int(abs(v) + u * .2) // 2 % 3], 2)
    f.mouth = (0, -20.5, -1.6)
    return f


def narwhal():
    f = Fish(10, "NarvalGlacial", 42)

    def col(t, v, s, x, y, z):
        if v < -.3 + .1 * math.sin(y * .5):
            return "f10c"
        n = noise(x, y * 1.1, z)
        return "f10e" if v > .78 and n > 0 else "f10b" if n > .36 else "f10d" if n < -.42 else "f10a"
    g = trunk(f, [(0, 3.0, 2.0, -2.4), (.08, 5.0, 4.0, -4.2), (.3, 7.2, 6.4, -6.4), (.6, 5.8, 5.2, -5.2), (.86, 2.8, 2.8, -2.4), (1, 1.8, 1.9, -1.6)], col, 2.15)
    for i in range(20):  # presa em espiral
        r = 1.6 * (1 - i / 22)
        for x in range(-2, 3):
            for z in range(-2, 3):
                if x * x + z * z <= r * r + .3:
                    a = math.atan2(z, x) / math.tau
                    g[(x, -21 - i, z + 1)] = "gI" if (a * 1 + i / 5) % 1 < .5 else "iceL"
    for y, h, lean in ((-3, 6, 0), (0, 8.6, 1), (4, 6.6, 1), (8, 4.6, 0)):  # cristais no dorso
        for k in range(int(h)):
            w = 1 if k < h * .6 else 0
            g.box(-w, w, y + k * lean // 3 - w, y + k * lean // 3 + w, 5 + k - (1 if y > 3 else 0), 5 + k - (1 if y > 3 else 0), "gC" if k > h * .6 else "ice" if k > 2 else "f10b")
    flip = lambda u, v: "f10c" if u > 7.4 else "f10d" if v < 1.4 else "f10a"
    pair(g, 6, -9, -3, [(0, 0), (6, 2), (9.4, 6), (8, 8), (4, 6.6), (0, 5)], flip, .5, thick=2)
    eye(g, -14, 0, 1, "fk", "f10e")
    for s in (-1, 1):
        for a in (0, 1):
            for x in range(9, 2, -1):
                if (s * x, -12 + a, -2) in g:
                    g[(s * x, -12 + a, -2)] = "f10f"
                    break
    fluke(f, 20, 1.0, lambda u, v: "f10c" if u > 9 else "f10b" if v < 2 else "f10a")
    f.mouth = (0, -21.5, -.8)
    return f


def fluke(f, y, k, col, thick=2):
    """Cauda deitada de baleia."""
    f.tail.box(-1, 1, y, y + 4, -1, 1, col(0, 3))
    for s in (-1, 1):
        plate(f.tail, (0, y + 3, 0), (s, 0, .12), (0, 1, 0), [(0, -1), (4 * k, -.4), (9 * k, 3 * k), (12 * k, 8 * k), (8 * k, 7 * k), (3 * k, 5.4 * k), (0, 4 * k)], col, thick)


def cyber():
    f = Fish(11, "TubaraoCyber", 44)

    def col(t, v, s, x, y, z):
        if z == 0 and .16 < t < .94:
            return "gC"
        if t > .3 and y % 9 == 0 and -.6 < v < .7:
            return "gC" if v > 0 else "gM"
        if v < -.42:
            return "f11d" if y % 4 else "f11b"
        return "f11c" if v > .72 else "f11b" if (y // 3 + z // 3) % 2 else "f11a"
    g = trunk(f, [(k[0], k[1] * 1.08, k[2] * 1.1, k[3] * 1.05) for k in SHARK], col, 1.55)
    jaw(g, 44, "gC", "f11c")
    edge = lambda lim: (lambda u, v: "gM" if v > lim or u > 9.6 else "f11d" if int(u + v) % 4 == 0 else "f11b")
    side_fin(g, -6, 5, [(0, 0), (6, 9), (8, 11.4), (12, 11.4), (10, 5), (12, -1)], edge(9.8), 2)
    side_fin(g, 9, 3, [(0, 0), (3, 4), (6, 4), (5, -1)], lambda u, v: "gC" if v > 2.6 else "f11b", 2)
    pair(g, 4.6, -8, -2, [(0, 0), (6, 3), (12, 10), (9, 10.6), (4, 7.6), (0, 7)], lambda u, v: "gM" if v < (u * .5 if u < 6 else 3 + (u - 6) * 1.17) + 1.3 else "f11d" if int(v) % 4 == 0 else "f11b", .35, thick=2)
    for s in (-1, 1):  # propulsores
        for y in range(2, 11):
            for x in range(-1, 2):
                for z in range(-1, 2):
                    if abs(x) + abs(z) < 2:
                        g[(s * 6 + x, y, z - 2)] = "f11d" if y < 9 else "gO" if y < 10 else "gY"
    for y in range(-19, -12):  # visor
        for z in (1, 2):
            for s in (-1, 1):
                xs = [x for x in range(0, 9) if (s * x, y, z) in g]
                if xs:
                    g[(s * (max(xs) + (1 if y > -18 else 0)), y, z)] = "gM" if z == 1 or y < -14 else "fw"
    for z in (3, 4, 5, 6, 7):
        g[(0, -11, z)] = "f11e"
    g[(0, -11, 8)] = "gC"
    plate(f.tail, (0, 21, 0), (0, 1, 0), (0, 0, 1), [(0, -2), (4, -3), (10, -9.6), (13, -9.6), (9, -1), (9, 1), (14, 13), (10.6, 13), (4, 3.6), (0, 2)],
          lambda u, v: "gC" if u > 9 + abs(v) * .28 - 1.4 else "gM" if abs(v) > u * .9 + 0.6 else "f11b", 2)
    f.mouth = (0, -22.5, -.4)
    return f


def leviathan():
    f = Fish(12, "LeviataAbissal", 48)

    def col(t, v, s, x, y, z):
        if v < -.5:
            return "f12d" if y % 3 else "f12b"
        if t > .2 and abs(v - .12) < .12 and y % 5 < 2:
            return "gT"
        return "f12c" if v > .6 or noise(x, y, z) > .5 else "f12b" if scale_edge(y, z) else "f12a"
    g = trunk(f, [(0, 4.4, 4.0, -1.0), (.07, 6.0, 5.6, -2.4), (.2, 7.4, 7.0, -5.6), (.42, 6.0, 6.0, -5.4), (.68, 4.2, 4.4, -4.0), (.9, 2.6, 2.8, -2.6), (1, 2.0, 2.2, -2.0)], col, 2.3)
    # mandíbula aberta
    for y in range(-27, -14):
        w = 6.4 * math.sqrt(max(0, 1 - ((y + 14) / 13.6) ** 2)) + .6
        z0 = -7 + round((y + 14) * -.12)
        for x in range(-7, 8):
            if abs(x) <= w:
                g[(x, y, z0)] = "f12b"
                g[(x, y, z0 + 1)] = "f12e" if abs(x) < w - 1.2 else "f12a"
                if (x, y, -1) in g or (x, y, 0) in g:
                    low = min(z for z in range(-6, 3) if (x, y, z) in g)
                    if y < -17:
                        g[(x, y, low)] = "f12e" if abs(x) < 4 else "f12c"
        if y % 3 == 0:  # dentes
            e = int(w)
            for s in (-1, 1):
                for k in range(3):
                    g[(s * e, y, z0 + 2 + k)] = "f12f"
                if y > -25:
                    for k in range(1, 4):
                        g[(s * max(e - 1, 1), y, -1 - k)] = "f12f"
    for x in (-3, 0, 3):
        for k in range(3):
            g[(x, -27 + abs(x) // 3, -3 + k - 1)] = "f12f"
    g.box(-5, 5, -15, -11, -8, -5, "f12a")
    g.tube([(0, -16, 7), (0, -21, 13), (0, -28, 13), (0, -31, 9)], .8, .5, [(0, "f12b"), (.6, "f12d")])  # isca
    g.ball((0, -31, 6), 2.2, "gC")
    g.ball((0, -31, 6), 1.0, "gI")
    for i in range(9):  # leque de espinhos no dorso
        y, h = -9 + i * 4, (7, 9, 9.6, 9, 8, 7, 6, 5, 4)[i]
        z = (7, 6.6, 6, 5.6, 5, 4.4, 3.8, 3, 2.6)[i]
        side_fin(g, y, z, [(0, 0), (2.4, h), (3.2, h), (5, h * .45), (5, -1)], lambda u, v, h=h: "gC" if v > h * .78 else "f12d" if u < 1.2 + v * .3 else "f12b")
    web = lambda u, v: "gC" if u > 10.4 else "f12d" if int(v + 30) % 3 == 0 else "f12b"
    pair(g, 6, -9, -2, [(0, 0), (7, -2), (12, 0), (11, 3), (12.4, 6), (9, 7), (9, 10), (4, 8), (0, 6)], web, .25)
    pair(g, 4, 8, -3, [(0, 0), (5, 0), (7, 3), (5, 6), (0, 4)], lambda u, v: "gC" if u > 5.6 else "f12b", .5)
    eye(g, -16, 3, 2, "gC", "f12c", False, brow="f12c")
    plate(f.tail, (0, 23, 0), (0, 1, 0), (0, 0, 1), [(0, -2.4), (6, -6), (12, -11), (15, -10), (13, -5), (17, -3), (20, 0), (17, 3), (13, 5), (15, 11), (12, 12), (6, 6.4), (0, 2.4)],
          lambda u, v: "gC" if u > 13 + abs(v) * .1 and abs(v) > 0 and math.hypot(u, v) > 15.4 else "f12d" if int(math.atan2(v, u + 4) * 14 + 40) % 3 == 0 else "f12b", 2)
    f.mouth = (0, -24, -3)
    return f


def whale():
    f = Fish(13, "BaleiaEstelar", 52)

    def col(t, v, s, x, y, z):
        if v < -.36:
            return "f13d" if x % 3 else "f13c"
        if spot(x, y, z, 1, 21) < .045 and s > .2:
            return ("gW", "gC", "gM")[(x + y + z) % 3]
        n = noise(x * .6, y * .55 + 2, z * .7)
        return "f13f" if n > .6 else "f13c" if n > .34 else "f13b" if n > .02 else "f13e" if v > .6 else "f13a"
    g = trunk(f, [(0, 4.6, 3.0, -3.4), (.06, 6.8, 5.0, -5.6), (.28, 8.8, 7.6, -7.6), (.56, 7.2, 6.4, -6.2), (.82, 3.4, 3.4, -3.0), (1, 2.0, 2.2, -1.8)], col, 2.3)
    for y in range(-27, -14):  # sorriso
        for s in (-1, 1):
            z = -2 + (1 if y > -17 else 0)
            xs = [x for x in range(0, 11) if (s * x, y, z) in g]
            if xs:
                g[(s * max(xs), y, z)] = "f13e"
    side_fin(g, 9, 5, [(0, 0), (3, 5), (6, 5.4), (6, 0)], lambda u, v: "gold" if v > 4 else "f13b", 2)
    pair(g, 7.6, -12, -4, [(0, 0), (8, 3), (15, 9), (14, 12), (8, 9.6), (0, 7)], lambda u, v: "gold" if v < u * .6 + .8 or u > 13.4 else "f13c" if int(u) % 5 == 0 else "f13b", .35, thick=2)
    for i, (x, z) in enumerate(((0, 8), (0, 9), (0, 10), (1, 12), (-1, 12), (2, 13), (-2, 13), (0, 12), (3, 12), (-3, 12))):  # esguicho de estrelas
        g[(x, -14, z)] = "gC" if i < 3 else "gW"
    for a in range(12):  # tiara dourada
        q = a / 11 * math.pi
        x, z = round(math.cos(q) * 7.6), round(math.sin(q) * 6.6)
        zz = max((k for k in range(0, 10) if (x, -20, k) in g), default=z)
        g[(x, -20, zz + 1)] = "gold"
    eye(g, -18, 0, 1, "fk", "f13d")
    fluke(f, 25, 1.35, lambda u, v: "gold" if v < u * .32 - .1 and u > 3 else "gC" if u > 13 else "f13c" if int(u) % 5 == 0 else "f13b")
    n = 200
    for i in range(n):  # anel
        a = i / n * math.tau
        for rr in (15, 16, 17):
            f.ring[(round(math.cos(a) * rr), round(math.sin(a) * rr), 0)] = "gG" if rr == 16 else "gold"
    for i in range(6):
        a = i / 6 * math.tau
        f.ring.ball((math.cos(a) * 16, math.sin(a) * 16, 0), 1.7, ("gC", "gM", "gW")[i % 3])
    f.ring_at, f.tilt = (0, 0, 0), (18, 0, 14)
    f.mouth = (0, -26.5, -1.6)
    return f


def dragon_koi():
    f = Fish(14, "DragaoKoi", 52)

    def col(t, v, s, x, y, z):
        if v < -.5:
            return "f14b" if y % 3 else "f14c"
        if t > .2 and scale_edge(y, z):
            return "f14c" if v > -.05 else "f14g"
        return "f14c" if v > .82 else "f14e" if t > .2 and noise(x * .6, y * .7, z * .6) > .5 else "f14a"
    g = trunk(f, [(0, 2.6, 1.6, -1.2), (.07, 3.6, 2.6, -2.0), (.13, 5.2, 5.4, -3.6), (.24, 5.0, 5.2, -4.6), (.44, 6.2, 6.4, -6.0), (.7, 4.4, 4.8, -4.2), (.9, 2.6, 3.0, -2.6), (1, 2.2, 2.4, -2.2)], col, 2.3)
    # focinho de dragão
    g.box(-2, 2, -30, -26, -1, 1, "f14a")
    g.box(-2, 2, -30, -29, 1, 2, "f14c")
    for s in (-1, 1):
        g[(s * 1, -31, 1)] = "f14d"
        g[(s * 3, -28, 0)] = "f14a"
    for y in range(-29, -19):  # boca e dentes
        for s in (-1, 1):
            xs = [x for x in range(0, 8) if (s * x, y, -1) in g]
            if xs:
                g[(s * max(xs), y, -1)] = "f8f" if y > -28 else "f14a"
                if y in (-28, -25, -22):
                    g[(s * (max(xs) + 0), y, -2)] = "fw"
    g.box(-2, 2, -28, -22, -4, -2, "f14b")
    whisker(g, [(2, -29, 0), (8, -34, 2), (13, -30, 5), (15, -22, 3), (18, -16, 6)], [(0, "f14c"), (.55, "gG")], .9, .5)
    whisker(g, [(2, -26, -3), (4, -28, -7), (6, -25, -9)], [(0, "f14c")], .6, .4)
    for s in (-1, 1):  # chifres de galho
        g.tube([(s * 3, -19, 5), (s * 4, -16, 10), (s * 6, -11, 14)], 1.3, .7, [(0, "f14d"), (.35, "f14c"), (.8, "gG")])
        g.tube([(s * 4, -15, 10), (s * 7, -15, 13)], .8, .5, [(0, "f14c"), (.6, "gG")])
    for i, (dx, z, ln) in enumerate(((0, 6, 11), (2, 5, 10), (4, 3, 10), (5, 0, 9), (5, -3, 8))):  # juba em chamas
        for s in ((-1, 1) if dx else (1,)):
            g.tube([(s * dx, -17, z), (s * (dx + 2.4), -12, z + 2.6), (s * (dx + 4), -17 + ln, z + 1.6)], 1.7, .5, [(0, "f14c"), (.35, "f14e" if i % 2 else "f14f"), (.75, "f14b")])
    for i in range(10):  # crista
        y, h = -13 + i * 4, (6, 8, 9, 9, 8, 7, 6, 5, 4.4, 4)[i]
        z = (5.4, 6, 6.4, 6.2, 6, 5.4, 4.8, 4, 3.4, 2.8)[i]
        side_fin(g, y, z, [(0, 0), (2, h * .8), (5, h), (4.4, 0)], lambda u, v, h=h: "gG" if v > h * .72 else "f14c" if v > h * .3 else "f14f", 2 if i < 6 else 1)

    def wing(u, v):
        return "gG" if u > 14.4 else "f14c" if int(v + 40) % 4 == 0 else "f14e" if u > 10 else "f14g" if u > 5 else "f14a"
    pair(g, 5.4, -8, -2, [(0, 0), (8, -2), (15, 0), (17, 4), (14, 6), (15, 10), (10, 10), (9, 14), (4, 10), (0, 7)], wing, .12)
    pair(g, 4, 7, -4, [(0, 0), (6, 0), (9, 4), (7, 8), (0, 5)], lambda u, v: "gG" if u > 7.4 else "f14c" if int(v) % 4 == 0 else "f14e", .6)
    side_fin(g, 12, -3, [(0, 0), (3, -6), (9, -9), (8, -3), (8, 1)], lambda u, v: "gG" if v < -6.6 else ("f14c", "f14e")[int(u) // 2 % 2])
    for x, y, z in ((0, -20, 6), (0, -21, 5), (1, -20, 5), (-1, -20, 5), (0, -19, 6)):
        g[(x, y, z)] = "gC"
    eye(g, -20, 2, 1, "gC", "fk", False, brow="f14d")
    k = 1.15
    tail = [(0, -2.4), (7, -7), (15, -12), (22, -12.6), (24, -10.6), (17, -6), (15, -3.6), (21, -2.4), (25, 0), (21, 2.6), (15, 3.8), (17, 6.4), (24, 11.6), (22, 13.6), (15, 13), (7, 7.4), (0, 2.4)]
    plate(f.tail, (0, 25, 0), (0, 1, 0), (0, 0, 1), [(a * k * .82, b * k * .82) for a, b in tail],
          lambda u, v: "gG" if u > 18.4 else "f14c" if int(math.atan2(v, u + 6) * 20 + 60) % 4 == 0 else "f14e" if u > 11 else "f14g" if u > 5 else "f14a", 2)
    for i in range(120):  # auréola
        a = i / 120 * math.tau
        for rr in (6, 7):
            f.ring[(round(math.cos(a) * rr), round(math.sin(a) * rr), 0)] = "gG" if rr == 6 else "gold"
    for i in range(8):
        a = i / 8 * math.tau
        for q in (8, 9, 10 if i % 2 == 0 else 9):
            f.ring[(round(math.cos(a) * q), round(math.sin(a) * q), 0)] = "gW"
    f.ring_at, f.tilt = (0, -17, 18), (-12, 0, 0)
    f.mouth = (0, -30.5, -1)
    return f


MAKERS = (catfish, trout, sakura_koi, jade_koi, sailfish, pharaoh, shroom, candy_shark, magma, narwhal, cyber, leviathan, whale, dragon_koi)


def fish(level):
    return MAKERS[level - 1]()


def grid_mesh(g, name, only=None):
    """Malha de uma grade; only filtra as faces (None = o que não brilha, ou a cor que brilha)."""
    vs, fs, cs = greedy(g)
    nv, nf, uv, mi = [], [], [], []
    for q, c in zip(fs, cs):
        if (c in GLOW) != (only is not None) or (only and c != only):
            continue
        k = len(nv)
        nv += [Vector(vs[i]) for i in q]
        nf.append((k, k + 1, k + 2, k + 3))
        a, b, d, e = tile_uv(c, 0, True)
        m = ((a[0] + d[0]) / 2, (a[1] + d[1]) / 2)
        uv += [m] * 4
        mi.append(1 if c in GLOW else 0)
    return make_mesh(name, nv, nf, uv, mi) if nf else None


def meshes(f, raw=False):
    """[(nome, malha)]: PeixeNN, PeixeNN_cauda e PeixeNN_anel, mais __cor para o que brilha."""
    out = []
    for part, g in (("", f.body), ("_cauda", f.tail), ("_anel", f.ring)):
        if not g:
            continue
        for only in [None] + sorted({c for c in g.values() if c in GLOW}):
            name = f"Peixe{f.level:02d}{part}" + (f"__{only}" if only else "")
            me = grid_mesh(g, name, only)
            if me:
                from mathutils import Matrix
                me.transform(Matrix.Scale(f.scale, 4))
                if part == "_anel" and not raw:  # só na prévia: no jogo quem põe no lugar é o TrainingFish
                    from mathutils import Euler
                    rx, ry, rz = f.tilt
                    me.transform(Matrix.Translation(Vector(f.ring_at) * VOX * f.scale) @ Euler([math.radians(k) for k in (-rx, rz, ry)]).to_matrix().to_4x4())
                out.append((name, me))
    return out
