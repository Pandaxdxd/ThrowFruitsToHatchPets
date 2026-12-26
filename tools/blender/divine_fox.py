"""
Raposa de Nove Caudas: Divino do Bosque das Cerejeiras, em voxel articulado (mesmo padrão do Leviatã).
Rode dentro do Blender: exec(compile(open(caminho).read(), caminho, "exec"), {"FOX_DIR": pasta}). Cria a
cena "Raposa_Divina".

O corpo inteiro é desenhado numa grade só (W, em voxels do mundo) e cada voxel pertence a um osso; as
caudas e o halo têm grade própria. Eixos: +X direita, -Y frente, +Z cima, sola em z = 0.
"""
import math
import os
import bpy
from mathutils import Matrix, Vector

HERE = globals().get("FOX_DIR") or os.path.dirname(os.path.abspath(__file__))
LEV = {"__name__": "lev", "LEV_NO_BUILD": True}
_p = os.path.join(HERE, "divine_leviathan.py")
exec(compile(open(_p, encoding="utf-8").read(), _p, "exec"), LEV)
Grid, greedy, catmull, lin, VOX = (LEV[k] for k in ("Grid", "greedy", "catmull", "lin", "VOX"))
SCENE = "Raposa_Divina"

PALETTE = {  # chave: (cor, brilho)
    "white": ("#FFF8FC", 0), "cream": ("#E6D9F4", 0), "lilacL": ("#CBB6FF", 0), "lilac": ("#A98CF2", 0),
    "lilacD": ("#8063D6", 0), "purple": ("#5238A3", 0), "pinkL": ("#FFC2E0", 0), "pink": ("#FF8AC4", 0),
    "hot": ("#FF4C9F", 0), "magenta": ("#C9156B", 0), "gold": ("#FFB727", 0), "goldD": ("#C67A12", 0),
    "goldL": ("#FFE08A", 0), "glow": ("#3DF0D8", 1.6), "gem": ("#18B5A6", 0), "ruby": ("#E3123F", 0),
    "eye": ("#FF2E55", 2.0), "black": ("#1B0F2B", 0), "cloth": ("#2FB4C4", 0), "mouth": ("#6B1238", 0),
    "tongue": ("#FF7FA0", 0),
}


class Bones(Grid):
    """Grade em que cada voxel lembra a que osso pertence (self.on = osso atual)."""

    def __init__(self):
        super().__init__()
        self.bone, self.on = {}, "Chest"

    def __setitem__(self, p, c):
        super().__setitem__(p, c)
        self.bone[p] = self.on


def tri(t):
    """Onda triangular 0..1..0 com período 1."""
    return 1 - abs(2 * (t % 1) - 1)


def curve(keys, u):
    for (a, va), (b, vb) in zip(keys, keys[1:]):
        if u <= b:
            t = max(0, (u - a) / (b - a))
            return va + (vb - va) * t
    return keys[-1][1]


def sweep(g, pts, radius, color, squash=(1, 1, 1), n=16, power=2, step=(1, 1, 1)):
    """Volume ao longo da curva. radius = [(u, r)]; color(u, deslocamento, d, p) devolve a cor ou None.
    power > 2 achata os lados e step repete a forma a cada k voxels no eixo: menos degraus e triângulos."""
    pts = catmull([Vector(p) for p in pts], n)
    best = {}
    if not globals().get("EXPORT"):  # o modelo do Blender fica com o detalhe todo
        power, step = 2, (1, 1, 1)

    def snap(v, k):
        return v // k * k + (k - 1) / 2
    for i, c in enumerate(pts):
        u = i / (len(pts) - 1)
        r = max(.5, curve(radius, u))
        e = [math.ceil(r / k) + m - 1 for k, m in zip(squash, step)]
        o = [round(k) for k in c]
        for x in range(o[0] - e[0], o[0] + e[0] + 1):
            for y in range(o[1] - e[1], o[1] + e[1] + 1):
                for z in range(o[2] - e[2], o[2] + e[2] + 1):
                    q = ((snap(x, step[0]) - c.x) * squash[0], (snap(y, step[1]) - c.y) * squash[1],
                         (snap(z, step[2]) - c.z) * squash[2])
                    d = sum(abs(k) ** power for k in q) ** (1 / power) / r
                    if d <= 1.02 and d < best.get((x, y, z), (9,))[0]:
                        best[(x, y, z)] = (d, u, q)
        if r < 1:
            best.setdefault(tuple(o), (0, u, (0, 0, 0)))
    for p, (d, u, q) in best.items():
        c = color(u, q, d, p)
        if c:
            g[p] = c


def leaf(g, p0, p1, p2, r, cols):
    """Mecha em forma de pétala: engorda no meio e termina em ponta."""
    sweep(g, (p0, p1, p2), [(0, r * .75), (.4, r), (.75, r * .7), (1, .8)],
          lambda u, q, d, p: [c for lim, c in cols if u >= lim][-1], n=12, step=(1, 1, 2))


def diamond(g, at, w, h, face, depth=1):
    """Losango de cristal com moldura de ouro. face = função (a, b, saliência) -> voxel."""
    for a in range(-w, w + 1):
        for b in range(-h, h + 1):
            d = abs(a) / (w + .4) + abs(b) / (h + .4)
            if d <= 1:
                inner = d <= 1 - 1.7 / min(w, h)
                for k in range(depth + 1):
                    g[face(at, a, b, k)] = "gold"
                if inner:
                    g[face(at, a, b, depth + 1)] = "white" if a < 0 < b or (a == 0 and b == 0) else "glow"
                    if d <= .3:
                        g[face(at, a, b, depth + 2)] = "white" if a <= 0 <= b else "glow"


def on_front(at, a, b, k):
    return (at[0] + a, at[1] - k, at[2] + b)


def on_side(s):
    return lambda at, a, b, k: (at[0] + s * k, at[1] + a, at[2] + b)


def flower(g, put, r, col="pink", mid="gold"):
    """Flor de cerejeira de 5 pétalas; put(a, b, k) grava no plano escolhido."""
    for a in range(-r - 1, r + 2):
        for b in range(-r - 1, r + 2):
            ln, an = math.hypot(a, b), math.atan2(a, b)
            lobe = abs(math.cos(2.5 * an))
            if ln <= r * (.55 + .5 * lobe):
                put(a, b, 0, "white" if ln < r * .55 else col)
    for a, b in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
        put(a, b, 1, mid)


# ------------------------------------------------------------------ corpo
def body(W):
    def fur(u, q, d, p):
        x, y, z = p
        zig = 3 * tri(y / 7 + abs(x) / 9)
        if z > 45 + zig:
            return "lilacL"
        if z > 36 + zig:
            return "lilac"
        return "lilacD" if z > 28 + zig * .6 else "purple"

    sweep(W, [(0, -17, 40), (0, -8, 38), (0, 7, 40), (0, 21, 41), (0, 31, 41)],
          [(0, 11), (.25, 13), (.5, 9.6), (.75, 11), (1, 7)], fur, (1.18, 1, 1), step=(1, 3, 1))
    for p in W:
        W.bone[p] = "Chest" if p[1] < 0 else "Waist" if p[1] < 14 else "Hip"

    def neck(u, q, d, p):
        return "white" if q[1] < 2 else "lilacL"
    W.on = "Neck"
    sweep(W, [(0, -14, 44), (0, -19, 53), (0, -23, 63)], [(0, 10), (1, 8)], neck, step=(1, 1, 3))


def leg(W, name, s, pts, radii, split):
    """pts: quadril/ombro -> cotovelo -> punho -> tornozelo; split = alturas que separam os ossos."""
    tag = "R" if s > 0 else "L"
    tmp = Grid()

    def fur(u, q, d, p):
        zig = 4 * tri(math.atan2(q[0], q[1]) / 6.283 * 4)
        z = p[2]
        if z < 12 + zig:
            return "white"
        if z < 16 + zig:
            return "lilacL"
        return "lilac" if z < 30 + zig else "lilacL"
    sweep(tmp, [(s * x, y, z) for x, y, z in pts], radii, fur, step=(1, 1, 3))
    for p, c in tmp.items():
        if p[2] < 3:
            continue
        W.on = name + ("Upper" if p[2] >= split[0] else "Lower" if p[2] >= split[1] else "Foot") + tag
        W[p] = c
    # pata com quatro dedos
    W.on = f"{name}Foot{tag}"
    x0, y0 = round(s * pts[-1][0]), round(pts[-1][1])
    for x in range(-4, 5):
        for y in range(-7, 4):
            for z in range(0, 5):
                if (abs(x) == 4 and (y > 2 or y < -6)) or (z == 4 and (y < -4 or abs(x) == 4)):
                    continue
                toe = y <= -4 and x in (-2, 0, 2)
                if y == -7 and (z == 3 or toe):
                    continue
                W[(x0 + x, y0 + y, z)] = "cream" if z == 0 or (toe and z < 4) else "white"
    # bracelete
    b = round(split[1])
    ring = [p for p in W if W.bone[p] == W.on and p[2] in (b - 1, b - 2)]
    cx = sum(p[0] for p in ring) / len(ring)
    cy = sum(p[1] for p in ring) / len(ring)
    for x in range(-6, 7):
        for y in range(-6, 7):
            r = math.hypot(x, y)
            if r <= 5.3:
                for z in (b - 4, b - 3, b - 2):
                    W[(round(cx) + x, round(cy) + y, z)] = "goldD" if z == b - 4 else "gold"
            if 4.4 <= r <= 5.3 and (abs(x) >= 4 or y >= 4):
                for z in range(b - 1, b + 1 + (abs(x) == 5) * 2):
                    W[(round(cx) + x, round(cy) + y, z)] = "goldL" if z > b - 1 else "gold"
    diamond(W, (round(cx), round(cy) - 5, b - 2), 3, 4, on_front, 0)
    diamond(W, (round(cx) + s * 5, round(cy), b - 2), 3, 4, on_side(s), 0)


def legs(W):
    for s in (1, -1):
        leg(W, "Front", s, [(7, -13, 38), (8, -10, 25), (8, -13, 11), (8, -14, 2)],
            [(0, 7), (.33, 5.2), (.66, 3.7), (1, 3.4)], (23, 10))
        leg(W, "Hind", s, [(6.5, 24, 39), (8.5, 18, 27), (8.5, 30, 15), (8.5, 27, 2)],
            [(0, 9.5), (.33, 7), (.6, 3.9), (1, 3.4)], (24, 12))


# ------------------------------------------------------------------ gola de pétalas
MANE = {}  # osso da mecha: (pai, junta, ângulo em volta do pescoço); A = camada de baixo, B = de cima
for _k, (_par, _n, _r, _c) in {"A": ("Chest", 8, 8, (0, -14, 46)), "B": ("Neck", 6, 6, (0, -18, 56))}.items():
    for _i in range(_n):
        _a = _i / _n * 2 * math.pi
        MANE[f"Mane{_k}{_i}"] = (_par, (round(_c[0] + math.sin(_a) * _r), round(_c[1] - math.cos(_a) * _r), _c[2]), _a)


def mane(W):
    """Cada mecha é um osso, para balançar no andar. W.under guarda o corpo que fica por baixo."""
    W.under = {p: (c, W.bone[p]) for p, c in W.items()}
    W.locks = {n: Grid() for n in MANE}
    rows = (  # osso, centro, raio, quantidade, comprimento, queda, grossura, cores
        ("Chest", (0, -13, 43), 11, 13, 16, 10, 4.2, [(0, "magenta"), (.3, "hot"), (.5, "pink"), (.86, "pinkL")]),
        ("Chest", (0, -15, 48), 10, 12, 15, 8, 4.2, [(0, "hot"), (.3, "pink"), (.52, "pinkL"), (.88, "white")]),
        ("Neck", (0, -17, 53), 9, 11, 14, 7, 4.0, [(0, "pink"), (.3, "pinkL"), (.55, "white")]),
        ("Neck", (0, -19, 57), 8, 10, 11, 5, 3.6, [(0, "pinkL"), (.35, "cream"), (.5, "white")]),
    )
    for k, (_, c, r, n, ln, drop, w, cols) in enumerate(rows):
        layer, sectors = ("A", 8) if k < 2 else ("B", 6)
        for i in range(n):
            a = (i + (k % 2) * .5) / n * 2 * math.pi
            dx, dy = math.sin(a), -math.cos(a)
            front = max(0, -dy)
            l2 = ln * (1 + .12 * (i % 2)) * (1 - .3 * front)
            dr = drop * (1 + .4 * front)
            p0 = (c[0] + dx * r * .7, c[1] + dy * r * .7, c[2])
            p1 = (c[0] + dx * (r + l2 * .5), c[1] + dy * (r * .95 + l2 * .42), c[2] - dr * .35)
            p2 = (c[0] + dx * (r + l2), c[1] + dy * (r + l2 * .75), c[2] - dr * 1.3)
            W.on = f"Mane{layer}{round(a / (2 * math.pi) * sectors) % sectors}"
            leaf(W, p0, p1, p2, w, cols)
            leaf(W.locks[W.on], p0, p1, p2, w, cols)


# ------------------------------------------------------------------ cabeça de raposa
HX, HY, HZ = 0, -28, 70  # centro do crânio


def head(W):
    """Rosto de raposa: testa larga, bochechas brancas em leque, focinho fino e comprido."""
    W.on = "Head"
    H = {}
    for y in range(-23, 13):
        if y >= -9:  # crânio
            t = (y + 9) / 21
            k = math.sqrt(max(0, 1 - max(0, (t - .45) / .6) ** 2))
            f = min(1, .8 + .2 * (y + 9) / 4)
            hw, z0, z1, ex = 13 * k * f, -8 * k, (12.5 * k) * min(1, .86 + .14 * (y + 9) / 5), 2.7
        else:  # focinho: afina para a frente e desce um pouco
            t = (-10 - y) / 13
            hw = 6.6 - 3.6 * t ** .8
            z0, z1, ex = -8.2 + 1.1 * t, 1.6 - 2.4 * t ** .7, 3.0
        zc, hz = (z0 + z1) / 2, (z1 - z0) / 2 + .4
        for x in range(-15, 16):
            for z in range(-10, 14):
                if (abs(x) / (hw + .4)) ** ex + (abs(z - zc) / hz) ** ex <= 1:
                    H[(x, y, z)] = 1
    for (x, y, z) in H:
        ax = abs(x)
        if y >= -9:
            # máscara: lilás em cima, branco nas bochechas subindo em ponta para o canto do olho
            edge = -1.5 + (ax - 6) * .35 + tri(y / 5) * 1.6
            c = "white" if z < edge else "lilac" if z < 8 else "lilacL"
            if y > 6 and z >= edge:
                c = "lilacD" if z < 4 else "lilac"
        else:
            t = (-10 - y) / 13
            c = "lilac" if z > .4 - 2.2 * t and ax <= 3.4 - 1.7 * t else "white"
        H[(x, y, z)] = c

    def front(x, z):
        ys = [y for (a, y, b) in H if a == x and b == z]
        return min(ys) if ys else None

    # boca: linha escura com o sorriso subindo no canto; o queixo é o osso Jaw
    for (x, y, z) in [p for p in H if p[1] < -9]:
        side = (x + 1, y, z) not in H or (x - 1, y, z) not in H
        if (z == -4 and (side or y == -23)) or (z == -3 and side and y >= -11):
            H[(x, y, z)] = "black"
        elif z < -5 and H[(x, y, z)] == "white":
            H[(x, y, z)] = "cream"
    # dentro da boca (só aparece quando o queixo desce)
    for (x, y, z) in [p for p in H if -22 <= p[1] < -8 and p[2] in (-5, -6)]:
        if (abs(x) + 1, y, z) in H:
            H[(x, y, z)] = "tongue" if z == -6 and abs(x) <= 1 and y > -20 else "mouth"
    # nariz
    for x in range(-2, 3):
        for y in range(-25, -21):
            for z in range(-3, 1):
                if (abs(x) == 2 and (z == -3 or y == -25)) or (z == 0 and y == -25):
                    continue
                H[(x, y, z)] = "black"
    H[(-1, -24, 0)] = H[(0, -24, 0)] = "cream"
    # olhos amendoados e puxados
    EYE = (  # linhas de cima para baixo; coluna 0 = canto de dentro
        "........##",
        ".....####.",
        "...##rrr#.",
        ".##wrprr#.",
        "##owopoo#.",
        ".#ooopo#..",
        "..#####...")
    for r, row in enumerate(EYE):
        for k, ch in enumerate(row):
            if ch == ".":
                continue
            x, z = 4 + k, 7 - r
            for s in (1, -1):
                y = front(s * x, z)
                if y is None:
                    continue
                y = max(y, -10)
                c = {"#": "black", "o": "eye", "r": "ruby", "p": "black", "w": "white"}[ch]
                H[(s * x, y, z)] = c
                H[(s * x, y + 1, z)] = c
                if ch == "#" and r <= 2:  # pálpebra saliente: olhar firme
                    H[(s * x, y - 1, z)] = "black"
    for s in (1, -1):  # delineado que foge para trás
        for i in range(4):
            H[(s * (13 + i // 3), -6 + i, 7 + i // 2)] = "black"
    for (x, y, z), c in H.items():
        # queixo: metade de baixo do focinho
        W.on = "Jaw" if y < -5 and z < -5 else "Head"
        W[(HX + x, HY + y, HZ + z)] = c

    def at(x, y, z):
        return (HX + x, HY + y, HZ + z)
    W.on = "Head"
    for s in (1, -1):
        # bochechas felpudas em leque
        for (x, y, z), (x2, y2, z2), r, cols in (
                ((9, 3, 4), (19, 8, 9), 2.8, [(0, "lilac"), (.6, "lilacL")]),
                ((10, 0, 0), (23, 4, 3), 3.4, [(0, "lilac"), (.4, "lilacL"), (.75, "white")]),
                ((9, -2, -4), (22, 0, -5), 3.6, [(0, "white")]),
                ((7, -3, -7), (16, -2, -13), 3.2, [(0, "white"), (.75, "cream")])):
            leaf(W, at(s * x, y, z), at(s * (x + x2) * .54, (y + y2) / 2, (z + z2) / 2 + 1), at(s * x2, y2, z2),
                 r, cols)
    # topete curto entre as orelhas
    for x, ln in ((0, 9), (3, 7), (-3, 7)):
        leaf(W, at(x, 2, 10), at(x * 1.3, 6, 13), at(x * 1.8, 6 + ln, 13), 1.8, [(0, "lilacL"), (.5, "white")])
    # orelhas grandes, com concha rosa, borda branca e ponta escura
    for s in (1, -1):
        W.on = "EarR" if s > 0 else "EarL"
        for i in range(29):
            t = i / 28
            hw = 6.4 * (1 - t) ** .72 * (1 + .25 * math.sin(math.pi * t))
            cx, cy, z = 8 + i * .30 + 1.2 * math.sin(math.pi * t), 2 + i * .10, 7 + i
            for x in range(-9, 10):
                if abs(x) > hw + .3:
                    continue
                e = hw - abs(x)
                deep = 2 if e > 2 and t < .8 else 0
                for y in range(-2 + deep, 4 if e > 1 else 2):
                    c = "purple" if t > .78 else "lilac" if y > 0 else "white"
                    if deep and y == deep - 2:
                        c = "hot" if e > 3.4 else "pink"
                    W[at(s * round(cx + x), round(cy) + y, z)] = c
        W.on = "Head"
    # tiara fina com um cristal pequeno, sem esconder a testa
    for x in range(-12, 13):
        z = 10 - abs(x) // 5
        y = front(x, z)
        if y is not None:
            W[at(x, y - 1, z)] = "gold"
            if abs(x) in (6, 7):
                W[at(x, y - 1, z + 1)] = "goldL"
    diamond(W, at(0, front(0, 9) - 1, 11), 3, 5, on_front, 1)


# ------------------------------------------------------------------ joias do corpo
DANGLES = (((17, -14, 50), 9, 12), ((16, -20, 53), 7, 20))  # início do cordão, saída lateral, queda


def jewels(W):
    solid = set(W)

    def side(y, z, s):
        xs = [x for x in range(0, 40) if (s * x, y, z) in solid]
        return s * (max(xs) + 1) if xs else None

    def front(x, z):
        ys = [y for y in range(-60, 0) if (x, y, z) in solid]
        return min(ys) if ys else None

    # peitoral: cristal grande, correntes de ouro, pérolas e gota
    W.on = "Chest"
    cz = 35
    fy = min(front(x, z) for x in range(-3, 4) for z in range(cz - 2, cz + 6) if front(x, z) is not None)
    for x in range(-13, 14):
        for base, c in ((cz + 1 + abs(x) * .55, "gold"), (cz - 4 + abs(x) * .42, "white")):
            z = round(base)
            y = front(x, z)
            if y is not None and (c == "gold" or x % 2):
                W[(x, y - 1, z)] = c
                if c == "gold":
                    W[(x, y - 1, z + 1)] = "goldL"
    diamond(W, (0, fy - 1, cz), 5, 8, on_front, 1)
    for k, w in enumerate((0, 1, 2, 2, 1, 1, 0)):
        for x in range(-w, w + 1):
            for y in (0, 1):
                W[(x, fy - 1 - y, cz - 9 - k)] = "white" if x <= 0 else "cream"

    for s in (1, -1):
        # manta: placa na anca, faixa de ouro por cima do dorso, pérolas e fita
        W.on = "Hip"
        for z in range(40, 60):
            for y in (19, 20):
                for x in range(0, 16):
                    p = (s * x, y, z)
                    if p not in solid and ((s * (x - 1), y, z) in solid or (s * x, y, z - 1) in solid):
                        W[p] = "gold" if y == 19 else "goldD"
        px = side(20, 43, s)
        # penas cor-de-rosa da anca
        for i, (y, z, ln) in enumerate(((25, 45, 15), (22, 40, 16), (19, 36, 14))):
            x = side(y, z, s) or s * 10
            leaf(W, (x - s * 2, y, z), (x + s * 1.5, y + ln * .5, z - ln * .35), (x + s * 1, y + ln * .85, z - ln),
                 2.6, [(0, "magenta"), (.15, "hot"), (.45, "pink"), (.8, "pinkL")])
        diamond(W, (px, 20, 44), 4, 5, on_side(s), 1)
        for k in range(13):  # fita com pingente
            for y in ((19, 20, 21) if k < 11 else (19, 21)):
                W[(px + s, y, 38 - k)] = "cloth" if k > 1 else "gold"
        for y0, y1, z0, sag, col, bone in ((-2, 17, 46, 7, "white", "Waist"), (-2, 17, 44, 11, "white", "Waist")):
            for y in range(y0, y1):
                t = (y - y0) / (y1 - y0)
                z = round(z0 - sag * 4 * t * (1 - t))
                x = side(y, z, s)
                if x is not None and y % 2:
                    W.on = "Chest" if y < 0 else "Waist" if y < 14 else "Hip"
                    W[(x, y, z)] = col
                    W[(x, y + 1, z)] = "cream"
        W.on = "Waist"
        diamond(W, (side(7, 34, s), 7, 33), 3, 4, on_side(s), 0)
        # flor e pingentes de rubi na gola
        W.on = f"ManeA{2 if s > 0 else 6}"
        fx = side(-20, 47, s)

        def put(a, b, k, c):
            W[(fx + s * (k + 1), -20 + a, 47 + b)] = c
        flower(W, put, 4, "hot")
        for k, ((x, y, z), out, dn) in enumerate(DANGLES):
            W.on = f"Dangle{'R' if s > 0 else 'L'}{k}"
            W.tube([(s * x, y, z), (s * (x + out * .7), y - 1, z + 2), (s * (x + out), y - 1, z - 3),
                    (s * (x + out), y - 1, z - dn)], .5, .5, [(0, "magenta")])
            gx, gz = s * (x + out), z - dn - 3
            W[(gx, y - 1, gz + 3)] = "gold"
            for a in range(-2, 3):
                for b in range(-3, 4):
                    for e in range(-2, 3):
                        if abs(a) * 1.4 + abs(b) + abs(e) * 1.4 <= 3.2:
                            W[(gx + a, y - 1 + e, gz + b)] = "hot" if a * s < 0 and b > 0 else "ruby"


# ------------------------------------------------------------------ caudas e halo
TAIL_SEGS = 5
TAIL_R = [(0, 3.2), (.14, 5), (.36, 8.6), (.5, 9.6), (.6, 9), (.72, 6.6), (.84, 4), (.94, 2), (1, .5)]


def tail(length, bend, hook):
    """Cauda no plano XZ local (+Z = comprimento, +X = lado do gancho). Devolve (grades, juntas)."""
    k = length / 74
    pts = [(0, 0, 0), (-3 * bend, 0, 17 * k), (-5 * bend, 0, 36 * k), (-3 * bend, 0, 53 * k),
           (hook * .3, 0, 67 * k), (hook, 0, 74 * k)]
    g, seg = Grid(), {}

    def fur(u, q, d, p):
        a = math.atan2(q[1], q[0]) / 6.283
        zig = tri(a * 5)
        band = .565 <= u <= .605
        if band:
            return "goldD" if u > .597 else "gold" if d > .8 else "white"
        lock = (u * 7 + zig * .5) % 1  # mechas sobrepostas
        # no jogo as caudas são lisas (só cor): o relevo dobraria os triângulos
        if not globals().get("EXPORT") and d > .9 and lock < .22 and .1 < u < .8:
            return None
        v = u + zig * .07
        edge = d > .84 and lock < .34
        if v < .2:
            c = "lilacD"
        elif v < .36:
            c = "lilacD" if edge else "lilac"
        elif v < .5:
            c = "lilac" if edge else "lilacL"
        elif v < .7:
            c = "cream" if edge else "white"
        elif v < .78:
            c = "pinkL"
        elif v < .92:
            c = "pink"
        else:
            c = "hot"
        seg[p] = u
        return c
    sweep(g, pts, TAIL_R, fur, (1, 1.12, 1), n=16, power=3, step=(1, 1, 3))
    path = catmull([Vector(p) for p in pts], 16)

    # cristal na frente do bracelete (-Y)
    c = path[round(.585 * (len(path) - 1))]
    ys = [y for (x, y, z) in g if abs(x - c.x) < 3 and abs(z - c.z) < 3]
    diamond(g, (round(c.x), min(ys), round(c.z)), 4, 5, on_front, 1)
    us = [i / TAIL_SEGS for i in range(TAIL_SEGS)]
    joints = [path[round(u * (len(path) - 1))] for u in us]

    def owner(p):
        u = seg.get(p)
        if u is None:
            v = Vector(p)
            u = min(range(len(path)), key=lambda i: (path[i] - v).length) / (len(path) - 1)
        return min(TAIL_SEGS - 1, int(u * TAIL_SEGS))
    grids = [Grid() for _ in us]
    for p, col in g.items():
        grids[owner(p)][p] = col
    return grids, joints


def halo():
    g = Grid()
    R = 26
    for x in range(-R - 2, R + 3):
        for z in range(-R - 2, R + 3):
            r = math.hypot(x, z)
            if R - 1.1 <= r <= R + 1.1:
                g[(x, 0, z)] = "gold"
                g[(x, 1, z)] = "goldD"
            elif R - 2.1 <= r < R - 1.1:
                g[(x, 0, z)] = "goldL"
    for deg in (0, 90, -90):
        a = math.radians(deg)
        c = (round(math.sin(a) * R), 0, round(math.cos(a) * R))
        diamond(g, c, 4, 6 if deg == 0 else 5, on_front, 1)
        diamond(g, (c[0], 1, c[2]), 4, 6 if deg == 0 else 5, lambda at, a_, b, k: (at[0] + a_, at[1] + k, at[2] + b), 0)
    for deg, r in ((-50, 4), (-25, 5), (25, 5), (50, 4)):
        a = math.radians(deg)
        cx, cz = round(math.sin(a) * (R - 4)), round(math.cos(a) * (R - 4))

        def put(p, q, k, c):
            g[(cx + p, -1 - k, cz + q)] = c
            if k == 0:
                g[(cx + p, 1 + (abs(p) + abs(q) < 2), cz + q)] = c
        flower(g, put, r, "pink")
    return g


# ------------------------------------------------------------------ montagem
PIVOTS = {  # osso: (pai, junta em voxels)
    "Chest": (None, (0, -10, 38)), "Waist": ("Chest", (0, 0, 39)), "Hip": ("Waist", (0, 14, 41)),
    "Neck": ("Chest", (0, -14, 45)), "Head": ("Neck", (0, -23, 63)), "Jaw": ("Head", (0, -33, 65)),
    "EarR": ("Head", (8, -26, 78)), "EarL": ("Head", (-8, -26, 78)),
    "FrontUpperR": ("Chest", (7, -13, 36)), "FrontLowerR": ("FrontUpperR", (8, -10, 23)),
    "FrontFootR": ("FrontLowerR", (8, -13, 10)),
    "HindUpperR": ("Hip", (6, 24, 39)), "HindLowerR": ("HindUpperR", (8, 18, 25)),
    "HindFootR": ("HindLowerR", (8, 30, 13)),
}
for _n in [n for n in PIVOTS if n.endswith("R") and n != "EarR"]:
    _par, (_x, _y, _z) = PIVOTS[_n]
    PIVOTS[_n[:-1] + "L"] = (_par[:-1] + "L" if _par.endswith("R") else _par, (-_x, _y, _z))
for _n, (_par, _j, _) in MANE.items():
    PIVOTS[_n] = (_par, _j)
for _k, ((_x, _y, _z), _, _) in enumerate(DANGLES):
    PIVOTS[f"DangleR{_k}"], PIVOTS[f"DangleL{_k}"] = ("Chest", (_x, _y, _z)), ("Chest", (-_x, _y, _z))
TAILS = (  # ângulo no leque, inclinação para trás, comprimento, curva, gancho
    (0, 24, 92, .5, 18), (27, 31, 88, .8, 21), (51, 24, 86, 1, 21), (75, 31, 84, 1.1, 17), (107, 24, 80, -.9, -15))


def assemble():
    """Lista de peças: (nome, pai, matriz, grade de voxels)."""
    W = Bones()
    body(W)
    legs(W)
    mane(W)
    head(W)
    jewels(W)
    parts = []
    split = {n: Grid() for n in PIVOTS}
    for p, c in W.items():
        b = W.bone[p]
        if b not in MANE:
            split[b][p] = c
            continue
        if p in W.under:  # o corpo continua inteiro embaixo da mecha
            split[W.under[p][1]][p] = W.under[p][0]
        if not any(p in g for g in W.locks.values()):
            split[b][p] = c  # flor presa na mecha
    for b, g in W.locks.items():
        split[b].update({p: c for p, c in g.items() if W.bone[p] in MANE})
    # miolo repetido nas juntas, para não abrir buraco quando dobra
    for n, (par, j) in PIVOTS.items():
        if not par or n.startswith(("Ear", "Mane", "Dangle")) or n == "Jaw":
            continue
        r = 4 if "Foot" in n or "Lower" in n else 7
        for p, c in W.items():
            if sum((a - b) ** 2 for a, b in zip(p, j)) <= r * r and W.bone[p] in (n, par) and all(
                    tuple(p[i] + (d if i == ax else 0) for i in range(3)) in W for ax in range(3) for d in (1, -1)):
                split[n][p] = split[par][p] = c
    for n, (par, j) in PIVOTS.items():
        g = Grid({tuple(a - b for a, b in zip(p, j)): c for p, c in split[n].items()})
        # mechas dividem voxels entre si: um desvio mínimo evita faces piscando no mesmo plano
        i = list(MANE).index(n) + 1 if n in MANE else 0
        off = Vector((.013 * (i % 4), -.017 * (i % 3), .011 * (i % 5))) * 5 if i else Vector()
        parts.append((n, par, Matrix.Translation((Vector(j) + Vector((0, 0, .5)) + off) * VOX), g))
    parts.append(("Halo", "Neck", Matrix.Translation((0, -.9, 9.0)) @ Matrix.Rotation(math.radians(-6), 4, "X"),
                  halo()))

    # presas: ficam escondidas dentro do queixo e do focinho enquanto a boca está fechada
    for n, par, cells in (
            ("Fangs", "Head", [(2, -20, -6), (2, -20, -7), (3, -16, -6), (3, -13, -6)]),
            ("FangsLow", "Jaw", [(1, -21, -5), (1, -21, -4), (3, -17, -5), (3, -14, -5)])):
        j = PIVOTS["Jaw"][1]
        g = Grid({(s * x + HX - j[0], y + HY - j[1], z + HZ - j[2]): "white" for x, y, z in cells for s in (1, -1)})
        parts.append((n, par, Matrix.Translation((Vector(j) + Vector((0, .2, .5 + (.3 if n == "Fangs" else -.3)))) * VOX), g))

    root = Vector((0, 32, 43)) * VOX
    for i, (ang, tilt, ln, bend, hook) in enumerate(TAILS):
        grids, joints = tail(ln, bend, hook)
        for s, tag in (((1, "C"),) if i == 0 else ((1, f"R{i}"), (-1, f"L{i}"))):
            base = (Matrix.Translation(root) @ Matrix.Rotation(math.radians(-tilt), 4, "X")
                    @ Matrix.Rotation(math.radians(ang * s), 4, "Y"))
            par = "Hip"
            for k, (g, j) in enumerate(zip(grids, joints)):
                o = (round(j.x), round(j.y), round(j.z))
                loc = Grid({(s * (x - o[0]), y - o[1], z - o[2]): c for (x, y, z), c in g.items()})
                m = base @ Matrix.Translation(Vector((s * o[0], o[1], o[2])) * VOX)
                parts.append((f"Tail{tag}_{k}", par, m, loc))
                par = f"Tail{tag}_{k}"
    return parts


def build():
    old = bpy.data.scenes.get(SCENE)
    if old:
        for ob in list(old.objects):
            bpy.data.objects.remove(ob, do_unlink=True)
    sc = old or bpy.data.scenes.new(SCENE)
    bpy.context.window.scene = sc
    for block in (bpy.data.meshes, bpy.data.armatures, bpy.data.lights, bpy.data.cameras):
        for d in [d for d in block if d.users == 0 and d.name.startswith("Fox_")]:
            block.remove(d)
    mats = {}
    for k, (hx, glow) in PALETTE.items():
        m = bpy.data.materials.get("Fox_" + k) or bpy.data.materials.new("Fox_" + k)
        m.use_nodes = True
        b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        b.inputs["Base Color"].default_value = b.inputs["Emission Color"].default_value = lin(hx)
        b.inputs["Roughness"].default_value = .35 if k.startswith("gold") else .55
        b.inputs["Emission Strength"].default_value = glow * .5
        m.diffuse_color = lin(hx)
        mats[k] = m
    parts = assemble()
    arm = bpy.data.armatures.new("Fox_Rig")
    rig = bpy.data.objects.new("Raposa_Rig", arm)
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
    rig.hide_render = True
    rig.hide_set(True)
    tris = solid = 0
    lo, hi = Vector((99,) * 3), Vector((-99,) * 3)
    for name, _, m, g in parts:
        vs, fs, cs = greedy(g)
        vs = [m @ Vector(v) for v in vs]
        for v in vs:
            lo, hi = Vector(map(min, lo, v)), Vector(map(max, hi, v))
        me = bpy.data.meshes.new("Fox_" + name)
        me.from_pydata(vs, [], fs)
        used = sorted(set(cs))
        for c in used:
            me.materials.append(mats[c])
        me.polygons.foreach_set("material_index", [used.index(c) for c in cs])
        me.update()
        ob = bpy.data.objects.new("Fox_" + name, me)
        sc.collection.objects.link(ob)
        ob.parent = rig
        ob.vertex_groups.new(name=name).add(range(len(vs)), 1, "REPLACE")
        ob.modifiers.new("Rig", "ARMATURE").object = rig
        tris += len(fs) * 2
        solid += 2 * len(greedy(Grid({k: 0 for k in g}))[1])
    print("TOTAL", len(parts), "pecas", tris, "tris;", solid, "com cores em textura; caixa", lo[:], hi[:])
    studio(sc)


def studio(sc):
    w = bpy.data.worlds.get("Fox_World") or bpy.data.worlds.new("Fox_World")
    w.use_nodes = True
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = lin("#33246B")
    bg.inputs[1].default_value = .8
    sc.world = w
    sc.view_settings.view_transform = "Standard"
    for name, loc, power, size, col in (
            ("Key", (-10, -17, 14), 3000, 6, (1, .96, .92)), ("Fill", (13, -13, 5), 1500, 9, (1, .82, .95)),
            ("Rim", (3, 14, 13), 2600, 5, (.8, .75, 1))):
        ld = bpy.data.lights.new("Fox_" + name, "AREA")
        ld.energy, ld.size, ld.color = power, size, col
        ob = bpy.data.objects.new("Fox_" + name, ld)
        ob.location = loc
        ob.rotation_euler = (Vector((0, 0, 5)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
        sc.collection.objects.link(ob)
    cam = bpy.data.objects.new("Fox_Cam", bpy.data.cameras.new("Fox_Cam"))
    cam.data.lens = 50
    sc.collection.objects.link(cam)
    sc.camera = cam
    shot(cam, "tres_quartos")
    sc.render.resolution_x = sc.render.resolution_y = 1000


VIEWS = {  # nome: (posição, alvo)
    "tres_quartos": ((-14, -23, 8), (0, 1.2, 6.2)), "frente": ((0, -28, 6.5), (0, 0, 6.4)),
    "rosto": ((-4.5, -13, 8.4), (0, -2.8, 7.6)), "perfil": ((-26, -5, 7), (0, 1, 6.2)),
    "costas": ((10, 27, 9), (0, 0, 6.2)), "cima": ((-13, -19, 20), (0, 0, 5.6)),
}


def shot(cam, name):
    loc, at = (Vector(k) for k in VIEWS[name])
    cam.location = loc
    cam.rotation_euler = (at - loc).to_track_quat("-Z", "Y").to_euler()


if not globals().get("FOX_NO_BUILD"):
    build()
