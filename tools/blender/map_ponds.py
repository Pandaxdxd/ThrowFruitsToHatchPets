"""
Os 14 lagos de treino (um por nível), no estilo da vila. Usa as peças de map_pieces.py.
Tudo aqui está em coordenadas do Roblox: x, z e altura y, com a frente (rua) em -Z. O portal do santuário fica
em x = 0: |x| < 4,8 tem que ficar livre. Limites: z de -2,3 a 6,3 (atrás começa o santuário, na frente a rua).
Lugares fixos do jogo: TrainPad (7.4, 3.2), PondSign (7.4, -1.2, altura 2.85) e o centro da água (CX, CZ).
"""
import math
from mathutils import Vector

CX, CZ, AX, AZ = 17.2, 2.1, 6.4, 3.6  # lago: centro e metade da largura e do fundo da água
GX, GZ = -14.0, 2.0                   # canteiro do tema, do outro lado do portal

COLORS = {
    "mud": ["#74593A", "#684E31", "#806645"], "mudD": ["#4A3725", "#42301F"], "bog": ["#6F8138", "#647532", "#7A8D40"], "bogL": ["#A3B552"],
    "olive": ["#7D9A3C", "#6F8C34", "#8BA847"], "oliveD": ["#51692A"], "oliveL": ["#A9C25A"],
    "brook": ["#37A7A8", "#43B4B3", "#2E9A9D"], "brookL": ["#A9ECE0"],
    "bam": ["#86C552", "#77B848", "#95D160"], "bamD": ["#4F8F3A", "#478434"], "jadeW": ["#1FAE98", "#2ABBA4", "#1AA08B"], "jadeWL": ["#92EFDD"],
    "lagoon": ["#22BEDA", "#33CBE5", "#1BB0CD"], "lagoonL": ["#A9F4FC"], "corR": ["#FF5D62", "#F54E55"], "corV": ["#C77BE8", "#B96BDC"],
    "shell": ["#FFB9AB", "#FFC8BC"], "shellD": ["#F28B7C", "#EA7E70"], "pearl": ["#FFF6F0"],
    "dune": ["#E4B868", "#DAAC5A", "#EDC67E"], "duneD": ["#B98640", "#AD7A36"], "duneL": ["#F6DC9F"], "lapis": ["#2C5FD0", "#2553BB"], "turq": ["#2CC5BE"],
    "spor": ["#7A5596", "#6E4A89", "#8761A4"], "sporD": ["#4C3163", "#442A59"], "sporL": ["#B08CCB"], "gloop": ["#B5418C", "#C44E9A", "#A6377F"], "gloopL": ["#F5A3D5"],
    "cap": ["#E5463F", "#DA3B36", "#EF5851"], "capD": ["#A92B2D"], "stem": ["#FBECD6", "#F3E1C6"], "stemD": ["#D9C1A0"],
    "cook": ["#DDA064", "#D39457", "#E7AE75"], "cookD": ["#AA6A33"], "choc": ["#6D3D27", "#603421"], "pink": ["#FF7DBB", "#FF8CC4", "#F76EB0"], "pinkL": ["#FFC9E3", "#FFD7EA"],
    "mint": ["#7FEAC5", "#94F0D1"], "candB": ["#5AC4FF"],
    "obs": ["#443A3E", "#3A3135", "#4E4448"], "obsD": ["#2A2326", "#241E21"], "ash": ["#6B5E5C", "#756866"],
    "ice": ["#A6DCF7", "#B8E6FB", "#95D0F0"], "iceL": ["#E2F6FF"], "iceD": ["#5EA8DD", "#549DD2"], "snow": ["#F5FBFF", "#EAF5FC"], "frost": ["#1F6CC0", "#2A7ACF", "#1A5FAD"],
    "cyb": ["#33275F", "#3B2E6C", "#2B2052"], "cybD": ["#1B1338", "#170F30"], "cybL": ["#5A48A0"], "volt": ["#4B27BA", "#5932CD", "#401FA5"],
    "deep": ["#2A4A7E", "#31548C", "#234070"], "deepD": ["#152A50", "#112344"], "deepL": ["#4C78B5"], "tren": ["#0D2263", "#122B75", "#0A1B52"],
    "void": ["#41309A", "#4B39A8", "#372788"], "voidD": ["#22164F", "#1D1245"], "voidL": ["#7A62D6"], "neb": ["#2C1479", "#3A1D93", "#220E63"], "nebL": ["#9A6BFF"],
    "marb": ["#FFF8EA", "#F8F0DE", "#FFFDF6"], "marbD": ["#DDCEB0", "#D3C3A3"], "heav": ["#4CC8FA", "#61D3FF", "#3BB9EE"], "heavL": ["#C9F2FF"],
    "gL": ["#B8FF5A"], "gO": ["#FF7420"], "gY": ["#FFC229"], "gC": ["#28E0FF"], "gM": ["#F04BFF"], "gI": ["#C6F2FF"],
}
GLOWS = ("gL", "gO", "gY", "gC", "gM", "gI")


def setup(P):
    globals().update({k: P[k] for k in ("Piece", "crown", "palm", "pine", "bush", "rock", "flowers", "tuft", "toro", "crystal", "cluster", "barrel")})


class Pond:
    """Junta a peça parada (p) com as peças que se mexem no jogo (movers)."""

    def __init__(self, level):
        self.level = level
        self.p = Piece(f"Lago{level:02d}", 300 + level)
        self.r = self.p.r
        self.movers = []  # (nome, movimento, número, (x, z, y), peça, âncora ou None)

    def q(self, x, z, y, sx, sz, h, col, yaw=0, pitch=0, roll=0):
        self.p.b(-x, z, y, sx, sz, h, col, yaw, pitch, roll)

    def bar(self, a, b, w, col, w2=None):
        self.p.beam((-a[0], a[1], a[2]), (-b[0], b[1], b[2]), w, col, w2)

    def add(self, piece, x, z, y, yaw=0, s=1.0):
        self.p.add(piece, -x, z, y, yaw, s)

    def wall(self, x, z, y, sx, sz, h, yaw=0):
        self.p.wall(-x, z, y, sx, sz, h, yaw)

    def move(self, name, kind, at, idx=1, anchor=None):
        m = Piece(f"{self.p.name}_{name}", 900 + len(self.movers))
        self.movers.append((name, kind, idx, at, m, anchor))
        return m

    @property
    def detail(self):
        return self.p.detail

    @detail.setter
    def detail(self, on):
        self.p.detail = on


def edge(a, grow=0.0):
    """Ponto na borda do lago (oval meio quadrada)."""
    c, s = math.cos(a), math.sin(a)
    e = .72
    return (CX + (AX + grow) * math.copysign(abs(c) ** e, c), CZ + (AZ + grow * .8) * math.copysign(abs(s) ** e, s))


def rim(d, cols, dark, n=24, h=(.95, 1.5), w=1.5, cap=None):
    r = d.r
    for i in range(n):
        a0, a1 = (i - .5) / n * math.tau, (i + .5) / n * math.tau
        (x0, z0), (x1, z1) = edge(a0, .55), edge(a1, .55)
        yaw = math.degrees(math.atan2(z1 - z0, -(x1 - x0)))
        ln = math.hypot(x1 - x0, z1 - z0)
        k = r.uniform(*h)
        d.q((x0 + x1) / 2, (z0 + z1) / 2, 0, ln * 1.12, w * r.uniform(.9, 1.15), k, r.choice(cols), yaw + r.uniform(-5, 5))
        if cap and i % 2 == 0:
            d.q((x0 + x1) / 2, (z0 + z1) / 2, k - .08, ln * .8, w * .75, .24, cap, yaw + r.uniform(-8, 8))
        d.detail = True
        if i % 2:  # pedra menor do lado de fora
            x, z = edge(a0, 1.45)
            if z < 6.3 and z > -2.3 and x > 10.2:
                d.q(x, z, 0, r.uniform(.8, 1.3), r.uniform(.7, 1.1), r.uniform(.45, .8), r.choice(dark), r.uniform(0, 90))
        d.detail = False
    d.wall(CX, CZ + AZ + .5, 0, AX * 2 + 1.6, 1.4, 1.2)
    d.wall(CX, CZ - AZ - .5, 0, AX * 2 + 1.6, 1.4, 1.2)
    d.wall(CX + AX + .5, CZ, 0, 1.4, AZ * 2, 1.2)
    d.wall(CX - AX - .4, CZ, 0, 1.2, AZ * 2, 1.2)
    d.wall(CX, CZ, 0, AX * 2, AZ * 2, .45)


def water(d, col, light, top=.95, spark=9):
    """Água em faixas de tons diferentes; as ondas claras que correm são peças que se mexem."""
    r = d.r
    rows = 8
    dz = (AZ * 2 + .5) / rows
    for i in range(rows):
        z = CZ - AZ - .25 + dz * (i + .5)
        k = min(1, abs(z - CZ) / (AZ + .3))
        half = (AX + .2) * (1 - k ** 2.6) ** (1 / 2.6)
        x = -half
        while x < half - .05:
            ln = min(r.uniform(1.4, 4.4), half - x)
            if half - x - ln < .6:
                ln = half - x
            d.q(CX + x + ln / 2, z, .1, ln, dz, top - .1 - r.uniform(0, .05), col)
            x += ln
    d.detail = True
    for _ in range(spark):  # reflexos parados
        a, k = r.uniform(0, math.tau), r.uniform(.3, .82)
        d.q(CX + math.cos(a) * AX * k, CZ + math.sin(a) * AZ * k, top - .04, r.uniform(.5, 1.5), .2, .07, light)
    d.detail = False
    for i in range(4):
        m = d.move(f"WaterWave{i + 1}", "waterWave", (CX - 3 + i * 2, CZ - 2.3 + i * 1.55, top + .03), i + 1, (CX, CZ, top))
        m.b(0, 0, -.04, 2.0, .3, .08, light)
        m.b(.5, .3, -.04, 1.0, .22, .08, light)


def deck(d, col, dark, post, trim=None, lamp=None, tiles=False):
    """Plataforma do treino: 5 x 5,8, topo em 0,64 (quem segura o jogador é a TrainPad do jogo)."""
    x0, z0 = 7.4, 3.2
    for z in (z0 - 2.3, z0 + 2.3):
        d.q(x0, z, 0, 4.7, .6, .4, dark)
    if tiles:
        d.q(x0, z0, .1, 4.9, 5.7, .46, dark)
        for i in range(3):
            for j in range(4):
                d.q(x0 - 1.62 + i * 1.62, z0 - 2.1 + j * 1.4, .4, 1.52, 1.3, .24, col)
    else:
        for i in range(7):
            d.q(x0, z0 - 2.46 + i * .82, .36, 5.0 + d.r.uniform(-.25, .15), .76, .28, col)
    if trim:
        for s in (-1, 1):
            d.q(x0, z0 + s * 2.98, .3, 5.1, .22, .4, trim)
    x = x0 + 2.3
    for s in (-1, 1):
        d.q(x, z0 + s * 2.6, 0, .62, .62, 2.3, post)
        d.q(x, z0 + s * 2.6, 2.3, .86, .86, .24, trim or dark)
        if lamp:
            d.q(x, z0 + s * 2.6, 2.54, .52, .52, .55, lamp)
            d.q(x, z0 + s * 2.6, 3.09, .72, .72, .18, trim or dark)
    d.wall(x, z0, 0, .4, 5.6, 2.3)


def rail(d, col, sag=.35, w=.16):
    x, last = 9.7, None
    for i in range(7):
        u = i / 6
        at = (x, .6 + 5.2 * u, 1.9 - sag * (1 - (2 * u - 1) ** 2))
        if last:
            d.bar(last, at, w, col)
        last = at


def sign(d, post, frame, roof=None, roofL=None):
    """Moldura da placa do nível (a PondSign, 4,6 x 2,2, é peça do jogo e fica com a frente em z = -1,38)."""
    x = 7.4
    for s in (-1, 1):
        d.q(x + s * 2.55, -1.05, 0, .55, .55, 4.2, post)
        d.q(x + s * 2.55, -1.05, 0, .9, .9, .5, frame)
        d.q(x + s * 2.42, -1.2, 1.55, .28, .56, 2.6, frame)
    d.q(x, -1.2, 1.5, 5.1, .56, .26, frame)
    d.q(x, -1.2, 3.94, 5.1, .56, .26, frame)
    d.q(x, -.95, 1.6, 4.9, .2, 2.4, post)
    if roof:
        for s in (-1, 1):
            d.q(x, -1.0 + s * .34, 4.62, 6.1, .84, .26, roof, 0, s * -28)
            d.q(x + s * 2.55, -1.05, 4.2, .4, .4, .5, post)
        d.q(x, -1.0, 4.88, 6.3, .36, .24, roofL or frame)
    d.wall(x, -1.1, 0, 5.6, .8, 4.4)


def mound(d, cols, h=.42, stones=None):
    """Canteiro do tema, em placas irregulares."""
    for i, (x, z, sx, sz) in enumerate(((0, 0, 11.6, 7.8), (0, 0, 13.4, 6.2), (-1.2, .3, 12.4, 6.9), (3.0, -.4, 7, 7.2))):
        d.q(GX + x, GZ + z, 0, sx, sz, h + i * .02, cols)
    r = d.r
    if stones:
        for i in range(20):
            a = (i + r.uniform(-.2, .2)) / 20 * math.tau
            c, s = math.cos(a), math.sin(a)
            x, z = GX + 6.7 * math.copysign(abs(c) ** .6, c), GZ + 3.85 * math.copysign(abs(s) ** .6, s)
            d.q(x, z, 0, r.uniform(1.2, 1.9), r.uniform(.8, 1.1), r.uniform(.5, .85), r.choice(stones), math.degrees(math.atan2(s * 1.6, -c)) + 90 + r.uniform(-15, 15))
    d.wall(GX, GZ, 0, 13.4, 7.6, h)


def steps(d, col, y=.32):
    """Lajes soltas do tema levando ao portal; quase no nível do chão."""
    r = d.r
    d.detail = True
    for i in range(5):
        d.q(r.uniform(-.5, .5) - 1.9, -1.4 + i * 1.9, 0, r.uniform(2.2, 3.2), 1.5, y + .02 * (i % 3), col, r.uniform(-7, 7))
        d.q(r.uniform(-.5, .5) + 1.9, -.8 + i * 1.9, 0, r.uniform(2.2, 3.2), 1.5, y + .02 * ((i + 1) % 3), col, r.uniform(-7, 7))
    d.detail = False


def reed(d, i, x, z, y, h, tall=True):
    m = d.move(f"Reed{i}", "sway", (x, z, y), i)
    m.b(0, 0, 0, .24, .24, h, "olive")
    m.b(.28, .1, 0, .2, .2, h * .7, "oliveL", 0, 0, 9)
    m.b(-.26, -.1, 0, .2, .2, h * .62, "oliveD", 0, 0, -10)
    if tall:
        m.b(0, 0, h, .46, .46, 1.05, "mudD")
        m.b(0, 0, h + 1.05, .14, .14, .35, "oliveL")


def lily(m, k=1.0, col="olive", flower=None):
    for t in (0, 45):
        m.b(0, 0, -.06, 1.35 * k, 1.35 * k, .12 + t * .0004, col, t)
    m.b(.55 * k, 0, .05, .5 * k, .1, .05, "oliveD" if col == "olive" else "leafD")
    if flower:
        for i in range(6):
            a = i / 6 * math.tau
            m.b(math.cos(a) * .3 * k, math.sin(a) * .3 * k, .06, .34 * k, .22 * k, .34 * k, flower, math.degrees(a), 0, 24)
        m.b(0, 0, .1, .3 * k, .3 * k, .36 * k, "gY")


def arch(d, x, z, y, w, h, th, cols, n=12):
    """Arco de blocos em pé, de lado a lado em x."""
    last = None
    for i in range(n + 1):
        a = math.pi * i / n
        at = (x - math.cos(a) * w / 2, z, y + math.sin(a) * h)
        if last:
            d.bar(last, at, th, cols[i % len(cols)])
        last = at


# ------------------------------------------------------------------ os 14 temas
def swamp(d):  # 1 Pântano Sujo
    r = d.r
    rim(d, ["mud", "mud", "mudD"], ["mudD", "mud"], cap="oliveD")
    water(d, "bog", "bogL", spark=5)
    deck(d, "woodD", "mudD", "trunk")
    rail(d, "rope", .5)
    sign(d, "trunk", "woodD", "olive", "oliveD")
    mound(d, "mud", stones=["mudD", "mud", "stoneD"])
    d.q(GX + 2.6, GZ - 1.4, .4, 5.0, 2.6, .12, "bog")
    d.q(GX + 3.0, GZ - 1.2, .4, 3.4, 3.4, .13, "bog")
    # árvore velha de brejo, com cipós
    x, z = GX - 2.6, GZ + 1.2
    for i in range(7):
        a = i / 7 * math.tau
        d.bar((x + math.cos(a) * .7, z + math.sin(a) * .6, 2.4), (x + math.cos(a) * 2.9, z + math.sin(a) * 2.2, .2), .75, "mudD")
    pts = [(x, z, .8), (x - .7, z, 3.4), (x + .4, z - .2, 5.6), (x + .1, z, 7.2)]
    for i, (a, b) in enumerate(zip(pts, pts[1:])):
        d.bar(a, b, 1.9 - i * .35, "trunk")
    d.q(x - .35, z - 1.0, 2.6, .8, .3, 1.0, "black")
    for dx, dz, y, s in ((-3.4, 0, 6.6, .62), (3.6, -.3, 6.9, .66), (.2, .2, 8.0, .72)):
        d.bar((x, z, 5.0), (x + dx * .85, z + dz, y + .3), .7, "trunk")
        crown(d.p, -(x + dx), z + dz, y, s, "olive")
        d.detail = True
        for _ in range(6):
            ln = r.uniform(1.2, 3.0)
            d.q(x + dx + r.uniform(-2, 2), z + dz + r.uniform(-1.6, 1.4), y - ln + .3, .22, .22, ln, r.choice(("olive", "oliveD", "oliveL")))
        d.detail = False
    d.wall(x, z, 0, 2.6, 2.4, 6)
    d.bar((GX + 1.4, GZ + 2.6, .9), (GX + 6.2, GZ + 1.6, .9), 1.2, "trunk")  # tronco caído
    d.bar((GX + 6.1, GZ + 1.62, .9), (GX + 6.35, GZ + 1.57, .9), .85, "woodL")
    d.q(GX + 3.4, GZ + 2.2, 1.35, 1.8, 1.0, .25, "moss")
    d.wall(GX + 3.8, GZ + 2.1, 0, 5, 1.3, 1.5, 12)
    d.add(barrel(5), GX - 5.6, GZ - 1.8, .4, 0, .72)
    d.add(rock(70, True, 3), 24.0, 5.0, 0, 30, .75)
    for i, (x, z) in enumerate(((23.6, 4.4), (22.9, 5.3), (12.0, 5.6), (GX + 5.4, GZ - 2.4), (GX + 4.6, GZ - 2.9), (23.9, -.6))):
        reed(d, i + 1, x, z, .3, r.uniform(2.0, 3.0), i != 4)
    for i, (x, z, y) in enumerate(((GX + 2.2, GZ - 1.3, .55), (GX + 4.0, GZ - .9, .55), (CX - 2.4, CZ - 1.6, 1.0), (CX + 3.0, CZ + 1.6, 1.0))):
        m = d.move(f"SwampBubble{i + 1}", "bubble", (x, z, y), i + 1)
        m.b(0, 0, -.17, .36, .36, .36, "gL", 20)
    m = d.move("LilyFrog", "waterDrift", (CX + 3.4, CZ - 1.4, 1.0), 1)  # sapinho na vitória-régia
    lily(m, 1.25, "olive")
    m.b(0, 0, .08, .62, .7, .42, "leafL")
    m.b(0, -.3, .3, .6, .4, .34, "leafL")
    m.b(0, -.42, .14, .56, .26, .2, "goldL")
    for s in (-1, 1):
        m.b(s * .2, -.34, .6, .2, .2, .2, "leaf")
        m.b(s * .2, -.45, .64, .1, .04, .12, "black")
        m.b(s * .36, .1, .06, .24, .56, .28, "leaf", s * 12)
    lily(d.move("LilyPad2", "waterDrift", (CX - 4.0, CZ + 1.5, 1.0), 2), 1.0, "oliveD")
    for i in range(3):
        m = d.move(f"Firefly{i + 1}", "firefly", (GX + (-3.5, 1.5, 4.5)[i], GZ - 1, 3 + i * .7), i + 1)
        m.b(0, 0, -.09, .18, .18, .18, "gY")


def creek(d):  # 2 Riacho de Pedra
    r = d.r
    rim(d, ["stone", "stoneL", "stone"], ["stoneD", "stone"], h=(.9, 1.7), cap="moss")
    water(d, "brook", "brookL")
    deck(d, "woodL", "woodD", "wood")
    rail(d, "rope")
    sign(d, "wood", "woodL", "teal", "tealD")
    mound(d, "grass", stones=["stone", "stoneD", "stoneL"])
    # moinho d'água
    x, z = GX - 2.2, GZ + .9
    d.q(x, z, .3, 5.4, 4.4, 1.5, "stone")
    for i in range(9):
        d.q(x - 2.4 + i * .6, z - 2.25, .4 + (i % 2) * .7, .56, .2, .6, r.choice(("stoneL", "stoneD")))
    d.q(x, z, 1.8, 5.0, 4.0, 3.0, "wall")
    for sx in (-1, 1):
        for sz in (-1, 1):
            d.q(x + sx * 2.4, z + sz * 1.9, 1.7, .5, .5, 3.2, "woodD")
    for y in (1.75, 4.6):
        d.q(x, z - 1.98, y, 5.2, .34, .36, "woodD")
    d.q(x - 1.1, z - 2.05, .4, 1.3, .2, 2.7, "wood")
    d.q(x + 1.0, z - 2.05, 2.8, 1.3, .16, 1.2, "lamp")
    d.q(x + 1.0, z - 2.14, 2.8, .16, .16, 1.2, "woodD")
    d.q(x + 1.0, z - 2.14, 3.3, 1.3, .16, .16, "woodD")
    for i in range(4):  # telhado em degraus
        for s in (-1, 1):
            d.q(x, z + s * (2.2 - i * .62), 4.8 + i * .62, 6.4 - i * .1, .95, .66, "roof" if i % 2 else "roofD")
    d.q(x, z, 7.1, 6.3, .7, .5, "roofD")
    d.q(x - 1.5, z + .8, 6.6, .9, .9, 1.9, "stoneD")
    d.wall(x, z, 0, 5.4, 4.4, 7)
    wx = x + 3.5
    d.q(wx, z - .2, .3, 1.5, 6.0, .3, "brook")
    d.q(wx, z - 1.6, .3, 1.1, 2.0, .36, "brookL")
    d.bar((x + 2.4, z - .2, 2.7), (wx + .9, z - .2, 2.7), .4, "woodD")
    m = d.move("MillWheel", "wheel", (wx, z - .2, 2.7), 1)
    n = 10
    for i in range(n):
        a, b = i / n * math.tau, (i + 1) / n * math.tau
        for s in (-.42, .42):
            m.beam((s, math.cos(a) * 1.95, math.sin(a) * 1.95), (s, math.cos(b) * 1.95, math.sin(b) * 1.95), .26, "wood")
        m.beam((0, math.cos(a) * 1.6, math.sin(a) * 1.6), (0, math.cos(a) * 2.35, math.sin(a) * 2.35), .22, "woodL", 1.0)
        if i % 2 == 0:
            m.beam((0, 0, 0), (0, math.cos(a) * 1.9, math.sin(a) * 1.9), .24, "woodD")
    m.b(0, 0, -.3, 1.1, .6, .6, "woodD")
    d.q(wx + 1.6, z + 1.8, .3, .5, .5, 5.0, "wood")  # calha que derrama na roda
    d.bar((wx, z + 2.9, 5.4), (wx, z + .4, 5.0), .9, "wood", .3)
    d.bar((wx, z + 2.9, 5.6), (wx, z + .2, 5.2), .5, "brookL", .25)
    d.q(wx, z + .15, 4.4, .5, .3, .95, "brookL")
    d.q(wx + .8, z + 1.8, 4.9, 2.0, .4, .35, "woodD")
    d.wall(wx, z, 0, 1.6, 5, 4)
    d.add(rock(74, True, 4), 23.6, 4.6, 0, 20, .95)
    d.add(rock(75, False, 2), 12.0, -1.6, 0, 60, .5)
    d.add(pine(41, 13), 26.6, 3.8, .1, 0, .5)
    d.detail = True
    d.add(flowers("yellow", 5), GX + 5.0, GZ - 2.4, .42, 0, .8)
    d.add(flowers("white", 6), GX - 5.6, GZ - 2.4, .42, 40, .8)
    d.add(tuft(9), GX + .6, GZ - 2.7, .42)
    d.detail = False
    m = d.move("CrateFloat", "bob", (CX + 3.6, CZ + 1.3, 1.05), 1)  # caixote boiando com maçãs
    m.b(0, 0, -.5, 1.2, 1.0, .8, "woodL", 14)
    m.b(0, 0, .2, 1.0, .8, .18, "red", 14)
    m = d.move("DuckA", "waterDrift", (CX - 3.2, CZ + 1.2, 1.0), 1)
    duck(m)


def duck(m, body="white", beak="orange"):
    m.b(0, .05, 0, .62, .95, .42, body)
    m.b(0, .6, .22, .4, .4, .3, body)
    m.b(0, -.38, .3, .44, .44, .62, body)
    m.b(0, -.68, .5, .28, .3, .16, beak)
    for s in (-1, 1):
        m.b(s * .34, .12, .14, .12, .6, .26, "stoneL")
        m.b(s * .23, -.46, .66, .04, .12, .12, "black")


def sakura(d):  # 3 Lago Sakura
    r = d.r
    rim(d, ["stoneL", "stoneL", "stone"], ["stone", "stoneL"], cap="mossL")
    water(d, "water", "waterL")
    deck(d, "red", "roofD", "tori", "gold", "lamp")
    rail(d, "gold", .4)
    sign(d, "tori", "gold", "night", "gold")
    mound(d, "grassL", stones=["stoneL", "stone"])
    # riacho com ponte vermelha
    d.q(GX + 2.6, GZ - .1, .3, 2.6, 7.4, .22, "water", 14)
    d.q(GX + 2.6, GZ - .1, .3, .7, 6.0, .27, "waterL", 14)
    n = 9
    for i in range(n):
        u = (i - (n - 1) / 2) / ((n - 1) / 2)
        y = .55 + 1.35 * (1 - u * u)
        d.q(GX + 2.6 + u * 3.3, GZ - .9, y, .86, 2.5, .26, "red", 0, 0, u * 34)
        for s in (-1, 1):
            if i % 2 == 0:
                d.q(GX + 2.6 + u * 3.3, GZ - .9 + s * 1.2, y, .24, .24, 1.25, "tori")
                d.q(GX + 2.6 + u * 3.3, GZ - .9 + s * 1.2, y + 1.25, .36, .36, .18, "gold")
    for s in (-1, 1):
        last = None
        for i in range(n):
            u = (i - (n - 1) / 2) / ((n - 1) / 2)
            at = (GX + 2.6 + u * 3.3, GZ - .9 + s * 1.2, 1.55 + 1.35 * (1 - u * u))
            if last:
                d.bar(last, at, .2, "tori")
            last = at
    d.wall(GX + 2.6, GZ - .9, 0, 5.4, 2.6, 1.9)
    # cerejeira
    x, z = GX - 3.4, GZ + 1.3
    pts = [(x, z, .2), (x + .6, z, 2.6), (x - .2, z - .1, 4.8)]
    for i, (a, b) in enumerate(zip(pts, pts[1:])):
        d.bar(a, b, 1.5 - i * .3, "trunk")
    for i in range(5):
        a = i / 5 * math.tau
        d.bar((x, z, 1.2), (x + math.cos(a) * 1.9, z + math.sin(a) * 1.5, .3), .6, "trunk")
    for dx, dz, y, s in ((0, 0, 6.4, .82), (-2.9, -.4, 5.0, .62), (3.1, -.2, 5.3, .66)):
        d.bar((x, z, 3.8), (x + dx * .8, z + dz, y + .3), .55, "trunk")
        crown(d.p, -(x + dx), z + dz, y, s, "saku")
    d.wall(x, z, 0, 1.8, 1.8, 6)
    d.add(toro("G", 7), GX - 5.6, GZ - 2.1, .42, 0, .8)
    d.add(toro("G", 8), 24.7, .2, 0, 0, .85)
    d.add(bush(63, "saku"), 24.6, 4.6, .1, 20, .8)
    d.detail = True
    d.add(flowers("saku", 7), GX + 6.0, GZ + 2.2, .42, 0, .8)
    d.add(flowers("white", 8), GX - 1.2, GZ - 2.6, .42, 0, .7)
    for _ in range(16):
        d.q(GX + r.uniform(-6, 6), GZ + r.uniform(-3, 3), .5, .4, .34, .05, r.choice(("saku", "sakuL")), r.uniform(0, 90))
    d.detail = False
    for i, (x, z) in enumerate(((CX - 3.6, CZ + 1.4), (CX + 2.6, CZ - 1.9), (CX + 4.4, CZ + 1.2))):  # lanternas de papel boiando
        m = d.move(f"PaperLantern{i + 1}", "waterDrift", (x, z, 1.0), i + 1)
        m.b(0, 0, -.06, .95, .95, .14, "woodD")
        m.b(0, 0, .08, .66, .66, .7, "lamp" if i % 2 else "gP")
        for sx in (-1, 1):
            for sy in (-1, 1):
                m.b(sx * .35, sy * .35, .08, .1, .1, .78, "tori")
        m.b(0, 0, .8, .86, .86, .1, "tori")
    for i in range(4):
        m = d.move(f"FallPetal{i + 1}", "fallPetal", (GX - 2.4, GZ + .6, 5.6), i + 1)
        m.b(0, 0, -.04, .42, .34, .08, "sakuL" if i % 2 else "saku")
    m = d.move("Petal1", "waterDrift", (CX + .6, CZ + 2.3, 1.0), 4)
    m.b(0, 0, -.03, .4, .4, .07, "sakuL", 20)
    m.b(.5, .3, -.03, .34, .34, .07, "saku", 60)


def bamboo(d):  # 4 Fonte de Bambu
    r = d.r
    rim(d, ["stoneD", "stone", "stoneD"], ["stoneD"], h=(.9, 1.6), cap="moss")
    water(d, "jadeW", "jadeWL")
    deck(d, "bam", "bamD", "bam", "bamD")
    for y in (1.1, 1.8):
        d.bar((9.7, .6, y), (9.7, 5.8, y), .3, "bam")
    sign(d, "bam", "bamD", "woodL", "bamD")
    mound(d, "moss", stones=["stoneD", "stone"])

    def stalk(x, z, h, k=.55, lean=0.0):
        y = .3
        while y < h:
            ln = min(1.5, h - y)
            d.q(x + lean * y, z, y, k, k, ln, "bam", 0, 0, 0)
            d.q(x + lean * y, z, y + ln - .12, k * 1.28, k * 1.28, .16, "bamD")
            y += ln
        d.detail = True
        for i in range(5):
            a = r.uniform(0, math.tau)
            yy = h * r.uniform(.55, 1.0)
            d.q(x + lean * yy + math.cos(a) * .9, z + math.sin(a) * .7, yy, 1.7, .4, .16, r.choice(("leafL", "bam", "leaf")), -math.degrees(a), 0, r.uniform(10, 28))
        d.detail = False
    for i in range(9):
        stalk(GX - 5.8 + i * 1.05 + r.uniform(-.2, .2), GZ + 2.7 + r.uniform(-.7, .5), r.uniform(6.2, 9.6), r.uniform(.45, .62), r.uniform(-.05, .05))
    d.wall(GX - 1.6, GZ + 2.7, 0, 9.4, 1.6, 7)
    # fonte: bica de bambu, balancim (se mexe) e bacia de pedra
    x, z = GX + 3.6, GZ - .3
    for t in (0, 45):
        d.q(x, z, .3, 2.9, 2.9, 1.15, "stoneD", t)
    for i in range(12):
        a = i / 12 * math.tau
        d.q(x + math.cos(a) * 1.55, z + math.sin(a) * 1.55, 1.2, .82, .55, .5, "stone", 90 - math.degrees(a))
    d.q(x, z, 1.35, 2.5, 2.5, .16, "jadeW", 20)
    d.q(x, z, 1.45, 1.1, 1.1, .1, "jadeWL", 40)
    d.wall(x, z, 0, 3.4, 3.4, 1.7)
    d.q(x - 3.2, z + .9, .3, .5, .5, 3.8, "bam")
    d.bar((x - 3.6, z + .9, 3.8), (x - 1.3, z + .5, 3.3), .4, "bam")
    d.q(x - 1.25, z + .45, 2.5, .16, .16, .8, "jadeWL")
    for s in (-1, 1):
        d.q(x - 1.9, z + .3 + s * .5, .3, .28, .28, 2.2, "bamD")
    m = d.move("Shishi", "tip", (x - 1.9, z + .3, 2.2), 1)
    m.beam((1.3, 0, 0), (-1.5, 0, 0), .46, "bam")
    m.beam((-1.5, 0, 0), (-1.62, 0, 0), .32, "bamD")
    m.b(.2, 0, -.28, .16, .56, .56, "bamD")
    # sapo de jade guardando
    fx, fz = GX - 3.4, GZ - 1.6
    d.q(fx, fz, .3, 2.2, 1.9, .7, "stone")
    d.q(fx, fz, 1.0, 1.5, 1.3, .8, "jadeW")
    d.q(fx, fz - .35, 1.6, 1.4, 1.0, .6, "jadeW")
    d.q(fx, fz - .82, 1.55, 1.2, .16, .16, "jadeWL")
    for s in (-1, 1):
        d.q(fx + s * .45, fz - .4, 2.15, .42, .42, .36, "jadeW")
        d.q(fx + s * .45, fz - .62, 2.22, .24, .06, .22, "gG")
        d.q(fx + s * .8, fz + .1, 1.0, .42, 1.1, .5, "jadeWL", s * -14)
    d.q(fx, fz - .5, 2.2, .3, .3, .16, "gold", 45)
    d.wall(fx, fz, 0, 2.2, 1.9, 2.4)
    for i, (x, z, h) in enumerate(((25.0, 4.6, 7.4), (25.8, 3.6, 8.6), (26.4, 4.8, 6.6))):
        stalk(x, z, h, .55, .02)
    d.add(rock(76, True, 3), 24.4, .2, 0, 10, .7)
    d.detail = True
    d.add(tuft(3), GX + 6.0, GZ - 2.4, .42)
    d.add(tuft(4), GX - .4, GZ - 2.6, .42)
    d.detail = False
    lily(d.move("LilyPad1", "waterDrift", (CX - 3.4, CZ + 1.4, 1.0), 1), 1.5, "leaf", "saku")
    lily(d.move("LilyPad2", "waterDrift", (CX + 3.6, CZ - 1.5, 1.0), 2), 1.1, "leafL")
    lily(d.move("LilyPad3", "waterDrift", (CX + 4.2, CZ + 1.6, 1.0), 3), 1.3, "leaf", "white")


def branchy(d, x, z, y, h, col, seed, k=.42):
    """Coral ramificado."""
    r = d.r
    d.bar((x, z, y), (x, z, y + h * .55), k * 1.3, col)
    for i in range(4):
        a = i / 4 * math.tau + seed
        o = h * .3
        p1 = (x + math.cos(a) * o, z + math.sin(a) * o * .8, y + h * r.uniform(.5, .66))
        d.bar((x, z, y + h * r.uniform(.2, .45)), p1, k, col)
        d.bar(p1, (p1[0] + math.cos(a) * .15, p1[1], y + h * r.uniform(.85, 1.05)), k * .95, col)
        d.q(p1[0] + math.cos(a) * .15, p1[1], y + h * .98, k * .6, k * .6, .2, "white")


def coral(d):  # 5 Praia de Corais
    r = d.r
    rim(d, ["sand", "stoneL", "sand"], ["sandW", "sand"], h=(.85, 1.3))
    water(d, "lagoon", "lagoonL")
    deck(d, "white", "woodL", "coral", "white")
    rail(d, "rope")
    for u in (.3, .7):  # boias na corda
        d.q(9.7, .6 + 5.2 * u, 1.35, .4, .5, .5, "red" if u < .5 else "teal")
    sign(d, "woodL", "coral")
    d.q(7.4, -1.2, 4.2, 1.7, .4, .9, "shell")
    for i in range(5):
        a = (i - 2) * 24
        d.q(7.4 + math.sin(math.radians(a)) * .55, -1.42, 4.3 + math.cos(math.radians(a)) * .1, .3, .2, 1.05, "shellD", 0, 0, a)
    mound(d, "sand", stones=["sandW", "stoneL"])
    # concha gigante com a pérola
    x, z = GX - .3, GZ + 1.0
    n = 9
    for i in range(n):
        u = (i - (n - 1) / 2) / ((n - 1) / 2)
        w = 3.4 * (1 - .5 * u * u)
        col = "shell" if i % 2 else "shellD"
        px = x + u * 2.9
        d.q(px, z - .3 + abs(u) * .5, .35, .7, w, .55, col)  # de baixo
        d.q(px, z - 1.9 + abs(u) * 1.1, .55, .7, .6, .75, col)
        hh = 3.7 * (1 - .42 * u * u)
        for k in range(4):  # tampa aberta em curva
            t = k / 3
            d.q(px * 1.0 + u * t * .5, z + 1.35 + math.sin(t * 2.2) * .55, .7 + hh * t * .8, .74, .5, hh * .3, col, 0, -14 + t * 34)
    d.q(x, z - .1, .85, 4.4, 2.2, .25, "pinkL")
    d.q(x, z + 1.1, .9, 4.6, .5, 1.6, "pinkL")
    d.wall(x, z + .1, 0, 6.2, 3.8, 1.5)
    d.wall(x, z + 1.7, 0, 5.6, .9, 4.4)
    m = d.move("GiantPearl", "spinFloat", (x, z - .2, 2.35), 1)
    for t in ((0, 0), (45, 0), (0, 45), (45, 45)):
        m.b(0, 0, -.62, 1.24, 1.24, 1.24, "gW", t[0], t[1])
    branchy(d, GX - 5.0, GZ - .4, .3, 3.2, "corR", .3)
    branchy(d, GX + 5.2, GZ + 1.4, .3, 3.8, "corV", 1.0, .46)
    branchy(d, GX + 5.6, GZ - 1.9, .3, 1.9, "yellow", .6, .34)
    branchy(d, 24.6, 4.4, .1, 3.4, "corR", .9, .44)
    branchy(d, 25.4, 2.4, .1, 2.2, "orange", .2, .38)
    for x, z, h in ((GX - 5.8, GZ + 2.0, 1.9), (GX - 4.9, GZ + 2.5, 2.7), (GX - 4.1, GZ + 2.3, 1.5)):  # esponjas tubo
        d.q(x, z, .3, .8, .8, h, "turq", 20)
        d.q(x, z, .3 + h, .98, .98, .22, "lagoonL", 20)
        d.q(x, z, .42 + h, .5, .5, .14, "deepD", 20)
    d.add(palm(5, 13), 26.6, 5.0, .1, 200, .72)

    def star(x, z, y, k, col):
        for i in range(5):
            a = i / 5 * math.tau
            d.q(x + math.cos(a) * k * .5, z + math.sin(a) * k * .5, y, k, k * .42, .2, col, -math.degrees(a))
        d.q(x, z, y + .1, k * .6, k * .6, .2, col)
    star(GX + 2.6, GZ - 2.6, .45, .8, "orange")
    d.detail = True
    star(13.4, 5.75, 1.25, .5, "corR")
    for _ in range(7):
        d.q(GX + r.uniform(-6, 6), GZ + r.uniform(-3.2, -2), .44, .4, .3, .16, r.choice(("shell", "white", "stoneL")), r.uniform(0, 90))
    d.detail = False
    m = d.move("BeachBall", "waterDrift", (CX + 3.8, CZ + 1.4, 1.35), 2)
    for i, c in enumerate(("red", "white", "blue", "yellow")):
        m.b(0, 0, -.45, .9, .62, .9, c, i * 45)
    m = d.move("DuckRing", "waterDrift", (CX - 3.8, CZ - 1.4, 1.0), 1)
    for i in range(10):
        a = i / 10 * math.tau
        m.b(math.cos(a) * .72, math.sin(a) * .72, -.12, .4, .5, .4, "yellow" if i % 2 else "white", math.degrees(a))


def desert(d):  # 6 Oásis Dourado
    r = d.r
    rim(d, ["dune", "duneL", "dune"], ["duneD", "dune"], h=(.9, 1.35), cap=None)
    water(d, "lagoon", "lagoonL")
    deck(d, "duneL", "duneD", "dune", "gold", "gT", tiles=True)
    rail(d, "gold", .4)
    sign(d, "dune", "gold", None)
    for i in range(5):  # disco solar alado
        for s in (-1, 1):
            d.q(7.4 + s * (.9 + i * .42), -1.2, 4.3 + i * .1, .4, .3, .75 - i * .08, ("lapis", "gold", "turq", "gold", "lapis")[i], 0, 0, s * 14)
    for t in (0, 45):
        d.q(7.4, -1.2, 4.2, 1.0, .5, 1.0, "gO", 0, 0, t)
    mound(d, "sand", stones=["duneD", "dune"])
    # pirâmide de degraus, com portinha e ponta dourada solta
    x, z = GX - 1.6, GZ + .8
    for i in range(6):
        w = 7.0 - i * 1.05
        d.q(x, z, .35 + i * .82, w, min(w, 5.6), .84, "dune" if i % 2 else "duneL")
        d.detail = True
        for _ in range(3):
            d.q(x + r.uniform(-w / 2 + .6, w / 2 - .6), z - min(w, 5.6) / 2 - .02, .5 + i * .82, .8, .12, .36, "duneD")
        d.detail = False
    d.q(x, z - 2.75, .4, 1.9, .5, 2.1, "duneD")
    d.q(x, z - 2.95, .4, 1.2, .3, 1.6, "black")
    d.q(x, z - 3.0, 2.3, 2.3, .4, .35, "gold")
    d.q(x, z - 3.08, 2.65, .5, .24, .5, "gT", 0, 0, 45)
    d.wall(x, z, 0, 7.0, 5.6, 2)
    d.wall(x, z, 2, 4.4, 4.4, 1.8)
    m = d.move("PyrCapstone", "spinFloat", (x, z, 6.1), 2)
    m.b(0, 0, -.5, 1.3, 1.3, .4, "gold")
    m.b(0, 0, -.12, .9, .9, .4, "gG")
    m.b(0, 0, .26, .48, .48, .4, "gG")
    # obelisco e vasos
    ox, oz = GX + 4.7, GZ + 1.0
    d.q(ox, oz, .3, 1.8, 1.8, .6, "duneD")
    d.q(ox, oz, .9, 1.2, 1.2, 4.2, "duneL")
    for i in range(4):
        d.q(ox, oz - .62, 1.4 + i * .85, .5, .08, .4, ("lapis", "turq", "cap", "lapis")[i], 0, 0, 45 if i % 2 else 0)
    d.q(ox, oz, 5.1, .9, .9, .5, "gold")
    d.q(ox, oz, 5.6, .5, .5, .5, "gold")
    d.wall(ox, oz, 0, 1.7, 1.7, 5.5)
    for x, z, k, c in ((GX + 3.3, GZ - 2.1, 1.0, "lapis"), (GX + 5.0, GZ - 2.2, .8, "turq"), (GX - 5.8, GZ - 2.0, .9, "cap")):
        for t in (0, 45):
            d.q(x, z, .4, .8 * k, .8 * k, .3 * k, "duneD", t)
            d.q(x, z, .4 + .3 * k, 1.1 * k, 1.1 * k, .8 * k, "duneD", t)
        d.q(x, z, .4 + .55 * k, 1.17 * k, 1.17 * k, .26 * k, c, 45)
        d.q(x, z, .4 + 1.1 * k, .6 * k, .6 * k, .35 * k, "duneD")
        d.q(x, z, .4 + 1.4 * k, .85 * k, .85 * k, .16 * k, "gold")
    d.add(palm(5, 13), 25.4, 4.6, .1, 30, .72)
    d.add(palm(15, 10), 26.6, 2.2, .1, 150, .6)
    cx, cz = 24.9, -.6  # cacto
    d.q(cx, cz, 0, .7, .7, 2.6, "leaf")
    d.bar((cx, cz, 1.2), (cx + .9, cz, 1.3), .45, "leaf")
    d.q(cx + .9, cz, 1.1, .45, .45, 1.1, "leafL")
    d.q(cx, cz, 2.6, .4, .4, .25, "pink", 45)
    for i, (x, z, f) in enumerate(((CX - 4, CZ + 1.5, "white"), (CX + 4, CZ - 1.3, "corV"))):
        lily(d.move(f"LilyPad{i + 1}", "waterDrift", (x, z, 1.0), i + 1), 1.3, "leaf", f)
    m = d.move("Scarab", "spinFloat", (ox, oz, 7.0), 3)
    m.b(0, 0, -.3, .8, 1.0, .4, "lapis")
    m.b(0, -.6, -.25, .5, .4, .3, "gold")
    for s in (-1, 1):
        m.b(s * .8, .1, -.12, 1.0, .7, .12, "turq", s * -14)
        m.b(s * 1.3, .2, -.1, .5, .5, .12, "gold", s * -14)


def shroom(d, x, z, y, h, w, col, dark, spots="white", glow=None):
    r = d.r
    d.q(x, z, y, w * .34, w * .34, h * .35, "stemD", 20)
    d.q(x, z, y, w * .27, w * .27, h, "stem", 50)
    for t in (0, 45):
        d.q(x, z, y + h * .62, w * .36, w * .36, h * .07, "stem", t)
        d.q(x, z, y + h - .1, w * .82, w * .82, w * .1, glow or dark, t)
        d.q(x, z, y + h + w * .07, w, w, w * .17, col, t + 4)
        d.q(x, z, y + h + w * .23, w * .82, w * .82, w * .14, col, t + 4)
        d.q(x, z, y + h + w * .36, w * .5, w * .5, w * .09, col, t + 4)
    n = 7
    for i in range(n):
        a = i / n * math.tau + .3
        k = w * r.uniform(.1, .16)
        d.q(x + math.cos(a) * w * .5, z + math.sin(a) * w * .5, y + h + w * .1, k, k, k * .8, spots, -math.degrees(a))
        if i % 2:
            d.q(x + math.cos(a) * w * .29, z + math.sin(a) * w * .29, y + h + w * .33, k * 1.1, k * 1.1, .14, spots, 20)
    d.q(x, z, y + h + w * .43, w * .18, w * .18, .14, spots, 30)


def mushroom(d):  # 7 Lagoa Cogumelo
    r = d.r
    rim(d, ["spor", "spor", "sporD"], ["sporD", "spor"], cap="sporL")
    water(d, "gloop", "gloopL")
    deck(d, "stemD", "sporD", "stem", "capD")
    for s in (-1, 1):  # postes são cogumelinhos acesos
        d.q(9.7, 3.2 + s * 2.6, 2.4, 1.3, 1.3, .32, "gM", 45)
        d.q(9.7, 3.2 + s * 2.6, 2.5, 1.2, 1.2, .5, "cap")
        d.q(9.7, 3.2 + s * 2.6, 2.95, .8, .8, .25, "cap", 45)
    rail(d, "sporL", .5)
    sign(d, "stem", "sporD")
    for i in range(7):
        u = (i - 3) / 3
        d.q(7.4 + u * 2.9, -1.15, 4.15 + .9 * (1 - u * u), 1.12, 1.5, .5, "cap", 0, 0, u * 26)
        if i % 2:
            d.q(7.4 + u * 2.9, -1.9, 4.25 + .9 * (1 - u * u), .42, .16, .3, "white")
    mound(d, "herb", stones=["sporD", "spor"])
    shroom(d, GX - 1.8, GZ + 1.0, .3, 4.6, 5.4, "cap", "stemD")
    d.wall(GX - 1.8, GZ + 1.0, 0, 2, 2, 7)
    shroom(d, GX + 3.6, GZ + 1.4, .3, 2.7, 3.2, "corV", "sporD", "pinkL", "gM")
    d.wall(GX + 3.6, GZ + 1.4, 0, 1.3, 1.3, 4)
    shroom(d, GX + 5.6, GZ - 1.4, .3, 1.4, 1.9, "orange", "stemD", "white", "gY")
    shroom(d, GX - 5.4, GZ - 1.2, .3, 1.7, 2.2, "gloop", "sporD", "pinkL", "gM")
    shroom(d, GX + 1.0, GZ - 2.0, .3, .8, 1.3, "cap", "stemD")
    shroom(d, 24.9, 4.2, .1, 3.0, 3.4, "gloop", "sporD", "pinkL", "gM")
    shroom(d, 25.7, .4, .1, 1.4, 1.9, "cap", "stemD", "white", None)
    d.q(GX - 1.8, GZ - .35, .4, .95, .2, 1.5, "wood")  # portinha de duende
    d.q(GX - 1.8, GZ - .45, 1.0, .16, .1, .16, "gold")
    d.q(GX - 1.8, GZ - .3, 2.7, .7, .2, .7, "lamp")
    d.detail = True
    for x, z in ((GX - 3.6, GZ - 2.4), (GX + 3.2, GZ - 2.6), (GX - .6, GZ - 2.9)):
        d.add(tuft(int(x * -3)), x, z, .42)
    for i in range(8):
        x, z = GX + r.uniform(-6, 6), GZ + r.uniform(-3, 2.5)
        d.q(x, z, .4, .26, .26, .4, "gM" if i % 2 else "gT", 45)
    d.detail = False
    for i in range(6):
        m = d.move(f"Spore{i + 1}", "spore", ((GX - 1.8, GZ + 1.0, 1.6) if i < 4 else (24.9, 4.2, 1.0)), i + 1)
        m.b(0, 0, -.14, .28, .28, .28, "gY" if i % 2 else "gM", 45, 0, 45)
    m = d.move("LilyPad1", "waterDrift", (CX - 3.6, CZ - 1.4, 1.0), 1)  # chapéu boiando
    for t in (0, 45):
        m.b(0, 0, -.1, 1.2, 1.2, .3, "cap", t)
        m.b(0, 0, .2, .7, .7, .22, "cap", t)
    for a in (0, 2, 4):
        m.b(math.cos(a) * .42, math.sin(a) * .42, .17, .22, .22, .12, "white")
    lily(d.move("LilyPad2", "waterDrift", (CX + 3.8, CZ + 1.5, 1.0), 2), 1.2, "herb", "corV")


def candy(d):  # 8 Fonte Doce
    r = d.r
    rim(d, ["cook", "cook", "cookD"], ["pink", "mint", "candB", "yellow"], h=(.95, 1.35), cap="pinkL")
    d.detail = True
    for i in range(14):  # cobertura escorrendo
        x, z = edge((i + .3) / 14 * math.tau, 1.3)
        if -2.3 < z < 6.3:
            d.q(x, z, r.uniform(.45, .75), .5, .3, .6, "pinkL", r.uniform(0, 40))
    d.detail = False
    water(d, "pink", "pinkL")
    deck(d, "choc", "cookD", "white", "pink", None, tiles=True)
    for s in (-1, 1):
        for i in range(4):
            d.q(9.7, 3.2 + s * 2.6, .7 + i * .5, .7, .7, .24, "red" if i % 2 else "pink", 0, 0, 12)
        for t in (0, 45):
            d.q(9.7, 3.2 + s * 2.6, 2.5, .85, .85, .8, "mint" if s > 0 else "candB", t)
    rail(d, "pink", .4, .24)
    sign(d, "white", "pink")
    for i in range(7):  # chantilly com cereja
        u = (i - 3) / 3
        d.q(7.4 + u * 2.5, -1.15, 4.12, 1.0, 1.1, .7 + .3 * (1 - abs(u)), "white" if i % 2 else "pinkL", 8 * i)
    d.q(7.4, -1.15, 5.0, .75, .75, .7, "red", 45)
    d.q(7.5, -1.15, 5.65, .14, .14, .5, "leaf", 0, 0, 14)
    mound(d, "pinkL", stones=["mint", "pink", "white", "candB"])
    # arco de bengala doce
    n, w, x, z = 16, 7.6, GX, GZ + 1.6
    for s in (-1, 1):
        for i in range(5):
            d.q(x + s * w / 2, z, .3 + i * .8, 1.0, 1.0, .82, "red" if i % 2 else "white")
        d.wall(x + s * w / 2, z, 0, 1.1, 1.1, 4.4)
    last = None
    for i in range(n + 1):
        a = math.pi * i / n
        at = (x - math.cos(a) * w / 2, z, 4.2 + math.sin(a) * 2.9)
        if last:
            d.bar(last, at, .98, "red" if i % 2 else "white")
        last = at
    d.q(x, z - .1, 6.4, 1.7, 1.2, 1.4, "gY", 0, 0, 45)
    # bolo de andares com cobertura, embaixo do arco
    for i, (w, c, t) in enumerate(((4.4, "pink", "white"), (3.2, "mint", "white"), (2.0, "candB", "pinkL"))):
        for a in (0, 45):
            d.q(x, z - .4, .35 + i * 1.15, w * .92, w * .92, 1.0, c, a)
            d.q(x, z - .4, 1.2 + i * 1.15, w * .98, w * .98, .32, t, a)
        for k in range(8):
            a = k / 8 * math.tau
            d.q(x + math.cos(a) * w * .5, z - .4 + math.sin(a) * w * .5, .85 + i * 1.15, .4, .3, .5, t, 90 - math.degrees(a))
    d.q(x, z - .4, 3.8, .7, .7, .65, "red", 45)
    d.wall(x, z - .4, 0, 4.2, 4.2, 3.8)
    # pirulitos: cabo parado, espiral que gira
    for i, (px, pz, h, k, c) in enumerate(((GX + 5.7, GZ - .6, 3.4, 1.0, "candB"), (GX - 5.7, GZ - .8, 2.7, .85, "mint"), (25.2, 4.4, 5.0, 1.45, "pink"))):
        d.q(px, pz, .2, .3, .3, h, "white")
        m = d.move(f"Lollipop{i + 1}", "lollipop", (px, pz, h + .2 + k), i + 1)
        for t in range(0, 90, 30):
            m.b(0, 0, -k * .9, k * 1.8, .5, k * 1.8, c, 0, 0, t)
        for j in range(15):
            a, rr = j * .62, k * (.12 + j * .055)
            m.b(math.cos(a) * rr, 0, math.sin(a) * rr - .14 * k, .3 * k, .62, .3 * k, "white", 0, 0, -math.degrees(a))
    for gx, gz, c in ((25.0, .2, "mint"), (GX + 3.4, GZ - 2.5, "orange"), (GX - 3.2, GZ - 2.7, "purple"), (25.9, 1.9, "red")):  # balas de goma
        d.q(gx, gz, .3, 1.0, 1.0, .75, c, 20)
        d.q(gx, gz, 1.0, .74, .74, .25, c, 20)
    d.detail = True
    for _ in range(26):
        d.q(GX + r.uniform(-6.2, 6.2), GZ + r.uniform(-3.4, 3), .47, .42, .14, .1, r.choice(("red", "yellow", "candB", "mint", "white")), r.uniform(0, 180))
    d.detail = False
    m = d.move("DonutFloat", "waterDrift", (CX - 3.7, CZ + 1.4, 1.0), 1)
    for i in range(10):
        a = i / 10 * math.tau
        m.b(math.cos(a) * .7, math.sin(a) * .7, -.16, .62, .5, .34, "cook", math.degrees(a))
        m.b(math.cos(a) * .7, math.sin(a) * .7, .16, .56, .5, .14, "pink" if i % 5 else "yellow", math.degrees(a))
    m = d.move("MarshFloat", "waterDrift", (CX + 3.9, CZ - 1.5, 1.05), 2)
    m.b(0, 0, -.3, .8, .8, .6, "white", 15)
    m.b(.8, .4, -.3, .7, .7, .55, "pinkL", 50)


def volcano(d):  # 9 Termas Vulcânicas
    r = d.r
    rim(d, ["obs", "obsD", "obs"], ["obsD", "ash"], h=(1.0, 1.9))
    for i in range(9):  # rachaduras acesas entre as pedras
        x, z = edge((i + .5) / 9 * math.tau, .55)
        d.q(x, z, .3, .34, 1.62 if 1.5 < abs(x - CX) else 1.7, .5, "gO", r.uniform(-20, 20))
    water(d, "gO", "gY", spark=12)
    d.detail = True
    for _ in range(8):  # crostas de rocha na lava
        a, k = r.uniform(0, math.tau), r.uniform(.5, .9)
        d.q(CX + math.cos(a) * AX * k, CZ + math.sin(a) * AZ * k, .88, r.uniform(.6, 1.3), r.uniform(.5, .9), .14, "obsD", r.uniform(0, 90))
    d.detail = False
    deck(d, "ash", "obsD", "obs", "obsD", "gO", tiles=True)
    rail(d, "obsD", .5, .24)
    sign(d, "obs", "obsD")
    for i in range(6):
        d.q(7.4 + (i - 2.5) * .95, -1.15, 4.15, .7, .7, (.6, 1.1, 1.7, 1.5, 1.0, .7)[i], "obs", r.uniform(-20, 20), 0, (i - 2.5) * 6)
        if i in (1, 3):
            d.q(7.4 + (i - 2.5) * .95 + .45, -1.4, 4.2, .24, .3, .8, "gO")
    mound(d, "ash", stones=["obsD", "obs"])
    # vulcão de colunas, com rios de lava
    x, z = GX - .4, GZ + .9
    for ring, n, h0 in ((3.6, 13, 1.3), (2.6, 11, 2.9), (1.7, 9, 4.6)):
        for i in range(n):
            a = i / n * math.tau + ring
            d.q(x + math.cos(a) * ring * 1.12, z + math.sin(a) * ring * .78, .3, 1.75, 1.5, h0 + r.uniform(-.4, .5), r.choice(("obs", "obs", "obsD", "ash")), r.uniform(-14, 14))
    d.q(x, z, .3, 3.6, 2.6, 4.2, "obsD")
    d.q(x, z, 4.4, 2.6, 1.9, .3, "gO")
    d.q(x, z, 4.6, 1.5, 1.1, .3, "gY")
    for dx, w in ((-.2, .8), (.9, .45)):
        for k, (dz, y, h) in enumerate(((-1.62, 3.0, 2.1), (-2.62, 1.6, 1.7), (-3.42, .4, 1.4))):
            d.q(x + dx + k * .16, z + dz * 1.0, y, w, .5, h, "gO" if k % 2 == 0 else "gY")
    d.q(x + .3, z - 3.6, .42, 3.0, 1.0, .12, "gO")
    d.q(x + .4, z - 3.6, .44, 1.6, .5, .13, "gY")
    d.wall(x, z, 0, 9.0, 6.0, 1.7)
    d.wall(x, z, 0, 6.2, 4.6, 3.3)
    d.wall(x, z, 0, 4.4, 3.4, 5)
    for px, pz, s in ((GX - 5.7, GZ - 1.8, .9), (GX + 5.4, GZ - 1.6, 1.0), (25.2, 4.2, 1.5), (25.8, 1.2, .9)):  # cristais de fogo
        for lx, lz, h in ((0, 0, 2.4), (.5, .1, 1.5), (-.5, -.1, 1.3)):
            a = (px + lx * s, pz + lz * s, .2)
            b = (px + lx * s * 2, pz + lz * s * 2, .2 + h * s)
            d.bar(a, b, .55 * s, "gO")
            d.bar(b, (b[0] + lx * .2, b[1], b[2] + .35 * s), .32 * s, "gY")
        d.q(px, pz, .1, 1.7 * s, 1.5 * s, .5, "obsD", 30)
    for i in range(3):
        m = d.move(f"VolcSmoke{i + 1}", "smoke", (x, z, 5.6 + i * 1.1), i + 1)
        k = 1.3 + i * .15
        m.b(0, 0, -.4, k, k, .8, "ash", 20)
        m.b(.4, .2, -.1, k * .7, k * .7, .8, "stoneD", 50)
    for i in range(4):
        m = d.move(f"VolcEmber{i + 1}", "ember", ((x, z, 5.2) if i < 3 else (CX, CZ, 1.1)), i + 1)
        m.b(0, 0, -.13, .26, .26, .26, "gY" if i % 2 else "gO", 45)
    m = d.move("LavaRock", "waterDrift", (CX + 3.8, CZ + 1.4, 1.0), 1)
    m.b(0, 0, -.3, 1.3, 1.0, .5, "obs", 20)
    m.b(.2, .1, .15, .7, .6, .3, "obsD", 40)


def ice(d):  # 10 Poço Glacial
    r = d.r
    rim(d, ["ice", "snow", "ice"], ["snow", "iceD"], h=(.9, 1.7), cap="snow")
    water(d, "frost", "iceL")
    deck(d, "iceL", "iceD", "ice", "iceD", "gI", tiles=True)
    rail(d, "iceD", .4)
    sign(d, "ice", "iceD")
    for i in range(9):  # neve em cima da placa e pingentes
        d.q(7.4 + (i - 4) * .68, -1.12, 4.12, .72, 1.0, r.uniform(.35, .65), "snow", r.uniform(-6, 6))
        if i % 2:
            d.q(7.4 + (i - 4) * .68, -1.55, 3.75 - r.uniform(0, .3), .16, .16, .6, "iceL")
    mound(d, "snow", stones=["ice", "iceD", "snow"])
    # arco de gelo com o cristal flutuando
    x, z = GX - 1.0, GZ + 1.6
    for s in (-1, 1):
        for i, (dx, h, w) in enumerate(((0, 5.0, 1.4), (.95, 3.4, 1.05), (-.9, 2.6, .9), (.3, 1.6, 1.2))):
            zz = z - (.9 if i == 3 else 0)
            d.bar((x + s * (3.6 + dx * .8), zz, .2), (x + s * (3.3 + dx), zz, h), w, "ice" if i % 2 == 0 else "iceD")
            d.bar((x + s * (3.3 + dx), zz, h - .1), (x + s * (3.2 + dx * 1.05), zz, h + .8), w * .55, "iceL")
        d.wall(x + s * 3.7, z, 0, 2.6, 1.8, 5)
    last = None
    for i in range(9):
        u = (i - 4) / 4
        at = (x + u * 3.4, z, 5.0 + 1.5 * (1 - u * u))
        if last:
            d.bar(last, at, 1.0, "iceL" if i % 2 else "ice")
        last = at
        if i in (2, 4, 6):
            d.q(at[0], z, at[2] - 1.5, .26, .26, 1.1, "iceL")
        d.q(at[0], z, at[2] + .4, .95, 1.1, .3, "snow")
    m = d.move("IceCrystal", "spinFloat", (x, z, 3.0), 3)
    for t in (0, 45):
        m.b(0, 0, -.55, 1.05, 1.05, 1.1, "gC", t)
        m.b(0, 0, .5, .66, .66, .5, "gI", t)
        m.b(0, 0, -1.0, .66, .66, .5, "gI", t)
    d.q(x, z, .3, 2.6, 2.0, .5, "iceD", 20)
    d.q(x, z, .7, 1.8, 1.5, .4, "ice", 50)
    # pinguim e boneco de neve
    px, pz = GX + 4.6, GZ - 1.3
    d.q(px, pz, .45, 1.1, 1.0, 1.5, "night")
    d.q(px, pz - .3, .5, .8, .5, 1.2, "white")
    d.q(px, pz, 1.9, .95, .9, .75, "night")
    d.q(px, pz - .32, 1.95, .7, .35, .5, "white")
    d.q(px, pz - .62, 2.05, .3, .4, .18, "orange")
    d.q(px, pz, 1.72, 1.14, 1.06, .24, "red")
    for s in (-1, 1):
        d.q(px + s * .2, pz - .52, 2.25, .12, .06, .16, "black")
        d.q(px + s * .66, pz, .85, .22, .6, 1.0, "night", 0, 0, s * 14)
        d.q(px + s * .28, pz - .4, .42, .4, .6, .14, "orange")
    d.wall(px, pz, 0, 1.4, 1.2, 2.6)
    for k, (y, w) in enumerate(((.4, 1.7), (1.7, 1.25), (2.65, .9))):
        for t in (0, 45):
            d.q(GX - 5.6, GZ - 1.3, y, w, w, w * .84, "snow", t)
    d.q(GX - 5.6, GZ - 1.95, 2.95, .16, .5, .16, "orange")
    for s in (-1, 1):
        d.q(GX - 5.6 + s * .2, GZ - 1.78, 3.15, .13, .08, .13, "black")
        d.bar((GX - 5.6 + s * .5, GZ - 1.3, 2.2), (GX - 5.6 + s * 1.5, GZ - 1.4, 2.8), .13, "woodD")
    d.q(GX - 5.6, GZ - 1.3, 3.4, 1.2, 1.2, .14, "night")
    d.q(GX - 5.6, GZ - 1.3, 3.5, .78, .78, .6, "night")
    d.wall(GX - 5.6, GZ - 1.3, 0, 1.7, 1.7, 3.8)
    for px, pz, h in ((25.4, 4.2, 8.0), (26.6, 1.4, 5.4)):  # pinheiros nevados
        d.q(px, pz, .1, .7, .7, h * .3, "trunk")
        for i in range(4):
            w, y = 3.6 * h / 8 * (1 - i * .23), h * (.2 + i * .19)
            for t in (0, 45):
                d.q(px, pz, y, w, w, h * .11, "pineD", t + i * 9)
                d.q(px, pz, y + h * .1, w * .86, w * .86, h * .06, "snow", t + i * 9)
        d.q(px, pz, h * .95, .5, .5, .5, "snow")
    for i in range(6):
        m = d.move(f"SnowFlake{i + 1}", "snow", ((GX - 5 + i * 2.4, GZ - .5, 6.4) if i < 4 else (CX - 3 + (i - 4) * 6, CZ, 6.0)), i + 1)
        m.b(0, 0, -.1, .22, .22, .22, "white", 45)
    for i, (x, z, k) in enumerate(((CX - 3.8, CZ + 1.4, 1.0), (CX + 3.9, CZ - 1.4, 1.3))):  # placas de gelo
        m = d.move(f"IceFloe{i + 1}", "waterDrift", (x, z, 1.0), i + 1)
        m.b(0, 0, -.18, 1.3 * k, 1.0 * k, .26, "iceL", 20)
        m.b(.1, 0, .06, .8 * k, .6 * k, .14, "snow", 50)


def neon(d):  # 11 Fonte Neon Cyber
    r = d.r
    n = 20
    rim(d, ["cyb", "cybD", "cyb"], ["cybD", "cyb"], n=n, h=(1.05, 1.25), w=1.4)
    for i in range(n):  # fita de luz por dentro da borda
        (x0, z0), (x1, z1) = edge((i - .5) / n * math.tau, .55), edge((i + .5) / n * math.tau, .55)
        d.bar((x0, z0, 1.3), (x1, z1, 1.3), .24, "gC" if i % 4 < 2 else "gM")
    water(d, "volt", "gC", spark=0)
    for i in range(-3, 4):  # grade na água
        d.q(CX + i * 1.7, CZ, .9, .08, 6.6 - abs(i) * .5, .07, "gM")
        if abs(i) < 3:
            d.q(CX, CZ + i * 1.25, .9, 12.0 - abs(i) * .9, .08, .07, "gM")
    deck(d, "cyb", "cybD", "cybL", "gC", "gM", tiles=True)
    for y in (1.0, 1.7):
        d.bar((9.7, .6, y), (9.7, 5.8, y), .14, "gC")
    sign(d, "cybL", "gM")
    d.q(7.4, -1.2, 4.3, 3.4, .5, .5, "cyb")
    d.q(7.4, -1.46, 4.42, 2.8, .1, .24, "gC")
    for s in (-1, 1):
        d.q(7.4 + s * 2.55, -1.05, 4.2, .2, .2, 1.4, "cybL")
        d.q(7.4 + s * 2.55, -1.05, 5.6, .34, .34, .34, "gM", 45)
    mound(d, "cybD", stones=None)
    for i in range(5):  # trilhas de circuito no chão
        d.q(GX - 5.6 + i * 2.8, GZ - 1.6, .44, .14, 3.6, .06, "gC" if i % 2 else "gM")
        d.q(GX - 5.6 + i * 2.8, GZ - 3.2, .44, .5, .5, .1, "gC" if i % 2 else "gM", 45)
    d.q(GX, GZ - .6, .44, 11.4, .14, .06, "gC")
    # torres de servidores e o portal do cubo
    x, z = GX, GZ + 1.7
    for s in (-1, 1):
        for i, (dx, h, w) in enumerate(((3.4, 6.2, 1.6), (5.2, 4.0, 1.5))):
            tx = x + s * dx
            d.q(tx, z, .3, w, 1.8, h, "cyb")
            d.q(tx, z, h + .3, w + .3, 2.1, .3, "cybL")
            d.q(tx - s * w * .32, z - .93, .6, .16, .1, h - .6, "gC" if s < 0 else "gM")
            for k in range(int(h / .62) - 1):
                d.q(tx + s * w * .12, z - .92, .75 + k * .62, w * .55, .08, .16, r.choice(("gC", "gM", "gL", "cybL", "cybL")))
            if i == 0:
                d.q(tx, z, h + .6, .16, .16, 1.6, "cybL")
                d.q(tx, z, h + 2.1, .34, .34, .34, "gC" if s < 0 else "gM", 45)
        d.wall(x + s * 4.2, z, 0, 3.4, 1.9, 5.5)
    n = 12
    for i in range(n):
        a, b = i / n * math.tau, (i + 1) / n * math.tau
        for rad, c, w in ((2.35, "cybL", .34), (2.05, "gM" if i % 2 else "gC", .18)):
            d.bar((x + math.cos(a) * rad, z, 3.4 + math.sin(a) * rad), (x + math.cos(b) * rad, z, 3.4 + math.sin(b) * rad), w, c)
    d.q(x, z, .3, 2.6, 2.0, .8, "cyb")
    d.q(x, z, 1.05, 1.8, 1.4, .14, "gC")
    d.wall(x, z, 0, 2.6, 2.0, 1.2)
    m = d.move("HoloCube", "tumbleFloat", (x, z - .2, 3.4), 1)
    k = .72
    for a in (-1, 1):  # arestas acesas em volta de um miolo escuro
        for b in (-1, 1):
            m.b(a * k, b * k, -k, .16, .16, 2 * k, "gM")
            m.b(0, a * k, b * k - .08, 2 * k + .16, .16, .16, "gM")
            m.b(a * k, 0, b * k - .08, .16, 2 * k + .16, .16, "gM")
    m.b(0, 0, -.42, .84, .84, .84, "gC")
    for i in range(3):
        m = d.move(f"HoloOrb{i + 1}", "orbit", (x + 1.9, z, 3.4), i + 1, (x, z - .2, 3.4))
        m.b(0, 0, -.16, .32, .32, .32, "gC" if i % 2 else "gL")
    # poste holográfico do outro lado
    d.q(25.2, 4.2, .1, 1.6, 1.6, .7, "cyb")
    d.q(25.2, 4.2, .8, .7, .7, 4.6, "cybL")
    for i in range(4):
        d.q(25.2, 4.2, 1.4 + i * 1.0, .9, .9, .2, "gC" if i % 2 else "gM")
    m = d.move("HoloSign", "yaw", (25.2, 4.2, 6.6), 1)
    m.b(0, 0, -.8, 2.0, .14, 1.6, "volt")
    for a in (-1, 1):
        m.b(a * 1.0, 0, -.8, .16, .24, 1.76, "gC")
        m.b(0, 0, a * .8 - .08, 2.1, .24, .16, "gC")
    for (u, v) in ((0, -.45), (0, -.15), (0, .15), (-.3, .15), (.3, .15), (-.15, .4), (.15, .4)):  # seta para cima
        m.b(u, 0, v - .1, .24, .3, .24, "gM")
    d.q(25.6, .6, .1, 1.2, 1.2, 1.5, "cyb", 20)
    d.q(25.6, .6, 1.6, .8, .8, .3, "gM", 20)
    for i in range(2):
        m = d.move(f"Drone{i + 1}", "waterDrift", (CX - 3.7 + i * 7.4, CZ + 1.4 - i * 2.8, 1.05), i + 1)
        m.b(0, 0, -.14, .9, .9, .28, "cybL", 45)
        m.b(0, 0, .14, .5, .5, .2, "gC" if i else "gM", 45)


def abyss(d):  # 12 Santuário Abissal
    r = d.r
    rim(d, ["deep", "deepL", "deep"], ["deepD", "deep"], h=(1.0, 1.7))
    for i in range(8):  # cogumelos-coral acesos na borda
        x, z = edge((i + .5) / 8 * math.tau, .7)
        d.q(x, z, 1.1, .22, .22, .7, "deepL")
        d.q(x, z, 1.75, .5, .5, .3, "gC" if i % 2 else "gT", 45)
    water(d, "tren", "gC", spark=7)
    deck(d, "deepL", "deepD", "deep", "gold", "gC", tiles=True)
    rail(d, "gold", .4)
    sign(d, "deep", "gold")
    for i in range(5):  # coroa de coral
        h = (1.0, 1.5, 2.0, 1.5, 1.0)[i]
        d.q(7.4 + (i - 2) * 1.05, -1.15, 4.15, .4, .4, h, "deepL")
        d.q(7.4 + (i - 2) * 1.05, -1.15, 4.1 + h, .5, .5, .4, "gC", 45)
    mound(d, "deep", stones=["deepD", "deepL"])
    x, z = GX, GZ + 1.4
    # templo de Atlântida em ruínas
    d.q(x, z, .35, 10.4, 4.0, .55, "deepL")
    d.q(x, z + .1, .9, 9.4, 3.4, .5, "deep")

    def column(cx, h, broken=False):
        d.q(cx, z, 1.35, 1.7, 1.7, .4, "deepL")
        for t in (0, 45):
            d.q(cx, z, 1.7, 1.1, 1.1, h, "deepL", t)
        for k in range(int(h / 1.3)):
            d.q(cx, z, 2.3 + k * 1.3, 1.62, 1.62, .16, "gC" if k % 2 else "gold", 22)
        if not broken:
            d.q(cx, z, 1.7 + h, 1.9, 1.9, .5, "gold")
        else:
            d.q(cx + .2, z, 1.7 + h, .8, .9, .5, "deepL", 20)
        d.wall(cx, z, 0, 1.7, 1.7, h + 1.7)
    column(x - 4.0, 4.0)
    column(x + 4.0, 4.0)
    column(x - 2.1, 4.0)
    column(x + 2.1, 2.0, True)
    d.q(x - 2.6, z, 6.2, 5.4, 2.0, .7, "deepL")
    d.q(x - 2.6, z, 6.9, 4.6, 1.7, .45, "deep")
    d.q(x - 2.6, z, 7.35, 3.0, 1.4, .45, "deepL")
    d.q(x - 2.6, z - 1.05, 6.4, 3.8, .12, .3, "gC")
    d.q(x + 4.1, z, 6.2, 2.2, 2.0, .6, "deepL", 0, 0, -8)
    d.bar((x + 1.6, z - 2.6, .9), (x + 4.4, z - 3.2, .8), 1.1, "deepL")  # pedaço caído
    m = d.move("Trident", "trident", (x, z - 1.4, 3.4), 1)
    m.b(0, 0, -2.0, .34, .34, 4.2, "gold")
    m.b(0, 0, 2.0, .3, .3, 1.7, "gC")
    m.b(0, 0, 3.6, .5, .3, .4, "gC", 0, 0, 45)
    m.b(0, 0, 1.75, 2.0, .36, .34, "gold")
    for s in (-1, 1):
        m.b(s * .9, 0, 1.9, .28, .28, 1.4, "gC")
        m.b(s * .9, 0, 3.15, .42, .28, .36, "gC", 0, 0, 45)
    m.b(0, -.02, 1.5, .62, .5, .62, "gC", 0, 0, 45)
    for px, pz, s in ((GX - 6.0, GZ - 1.6, 1.0), (GX + 6.0, GZ - .8, .9), (25.0, 4.4, 1.7), (25.8, 1.4, 1.0)):  # algas e corais do fundo
        for i in range(5):
            a = i / 5 * math.tau
            h = r.uniform(1.4, 2.4) * s
            b = (px + math.cos(a) * .7 * s, pz + math.sin(a) * .5 * s, .2 + h)
            d.bar((px + math.cos(a) * .25 * s, pz + math.sin(a) * .2 * s, .1), b, .3 * s, "deepL" if i % 2 else "tren")
            d.q(b[0], b[1], b[2] - .1, .42 * s, .42 * s, .42 * s, "gC" if i % 2 else "gT", 45)
    for i, (px, pz, py) in enumerate(((GX + 4.6, GZ - 1.8, 4.4), (GX - 5.2, GZ - 1.2, 3.6), (24.2, 3.4, 5.4))):  # águas-vivas
        m = d.move(f"Jelly{i + 1}", "jelly", (px, pz, py), i + 1)
        for t in (0, 45):
            m.b(0, 0, 0, 1.0, 1.0, .35, "gC" if i % 2 else "gT", t)
            m.b(0, 0, .35, .7, .7, .25, "gC" if i % 2 else "gT", t)
        for k in range(5):
            a = k / 5 * math.tau
            m.b(math.cos(a) * .33, math.sin(a) * .33, -.9 - (k % 2) * .3, .12, .12, .95 + (k % 2) * .3, "deepL")
    lily(d.move("LilyPad1", "waterDrift", (CX - 3.9, CZ + 1.4, 1.0), 1), 1.2, "deepL", "gT")


def cosmic(d):  # 13 Lago Cósmico
    r = d.r
    rim(d, ["void", "voidL", "void"], ["voidD", "void"], h=(1.0, 1.6))
    water(d, "neb", "nebL")
    d.detail = True
    for _ in range(16):  # estrelas no fundo
        a, k = r.uniform(0, math.tau), r.uniform(.2, .9)
        d.q(CX + math.cos(a) * AX * k, CZ + math.sin(a) * AZ * k, .91, .16, .16, .06, r.choice(("gW", "gC", "gM")), 45)
    d.detail = False
    deck(d, "voidL", "voidD", "void", "gold", "gV", tiles=True)
    rail(d, "gold", .4)
    sign(d, "void", "gold")
    for i in range(9):  # lua crescente em cima da placa
        a = math.radians(200 + i * 17.5)
        k = .3 + .32 * math.sin(math.pi * i / 8)
        d.q(7.4 + math.cos(a) * .95, -1.15, 5.2 + math.sin(a) * .95 - k / 2, k, .5, k, "gY", 0, 0, -math.degrees(a))
    mound(d, "void", stones=["voidD", "voidL"])
    x, z = GX, GZ + .9
    for t in (0, 45):
        d.q(x, z, .35, 4.4, 4.4, .5, "voidL", t)
        d.q(x, z, .85, 3.4, 3.4, .4, "voidD", t)
        d.q(x, z, 1.2, 1.9, 1.9, .14, "gV", t)
    for i in range(8):  # garras que seguram o planeta
        a = i / 8 * math.tau
        if i % 2:
            d.bar((x + math.cos(a) * 1.9, z + math.sin(a) * 1.9, .9), (x + math.cos(a) * 2.6, z + math.sin(a) * 2.6, 2.2), .42, "gold")
            d.bar((x + math.cos(a) * 2.6, z + math.sin(a) * 2.6, 2.1), (x + math.cos(a) * 2.2, z + math.sin(a) * 2.2, 3.0), .3, "gold")
    d.wall(x, z, 0, 4.6, 4.6, 2.2)
    m = d.move("CosmicPlanet", "planet", (x, z, 4.7), 1)
    rad = 1.55
    for i in range(9):  # planeta em fatias coloridas
        v = (i - 4) / 4.5
        w = 2 * rad * math.sqrt(1 - v * v)
        for t in (0, 30, 60):
            m.b(0, 0, v * rad - rad / 9, w * .96, w * .96, rad * 2 / 9 + .01, ("corV", "purple", "nebL", "corV", "saku", "purple", "nebL", "corV", "purple")[i], t)
    n = 22
    for i in range(n):
        a = i / n * math.tau
        for rr, c, w in ((2.35, "gold", .5), (2.85, "gY", .28)):
            m.b(math.cos(a) * rr, math.sin(a) * rr, -.07, w, rr * math.tau / n * 1.05, .14, c, math.degrees(a))
    for i in range(2):
        m = d.move(f"Moon{i + 1}", "orbitWide", (x + 3.9, z, 4.7), i + 1, (x, z, 4.7))
        for t in (0, 45):
            m.b(0, 0, -.28, .56, .56, .56, "moonL" if i else "gC", t)
    # telescópio de um lado, foguete do outro
    tx, tz = GX - 5.2, GZ - 1.4
    for i in range(3):
        a = i / 3 * math.tau
        d.bar((tx, tz, 1.9), (tx + math.cos(a) * .9, tz + math.sin(a) * .8, .4), .2, "gold")
    d.bar((tx + .9, tz + .5, 1.5), (tx - .5, tz - .3, 2.8), .6, "voidL")
    d.bar((tx - .4, tz - .24, 2.7), (tx - 1.0, tz - .6, 3.25), .82, "gold")
    d.bar((tx - .98, tz - .58, 3.23), (tx - 1.06, tz - .63, 3.3), .6, "gC")
    d.wall(tx, tz, 0, 1.6, 1.6, 2.8)
    fx, fz = GX + 5.0, GZ - .3
    for t in (0, 45):
        d.q(fx, fz, 1.1, 1.15, 1.15, 2.5, "white", t)
        d.q(fx, fz, 3.6, .9, .9, .5, "red", t)
        d.q(fx, fz, 4.1, .55, .55, .5, "red", t)
    d.q(fx, fz, 4.6, .22, .22, .5, "gold")
    d.q(fx, fz - .68, 2.5, .6, .14, .6, "gC", 0, 0, 45)
    d.q(fx, fz, .7, .7, .7, .5, "obs")
    d.q(fx, fz, .45, .5, .5, .35, "gO")
    for i in range(4):
        a = i / 4 * math.tau
        d.bar((fx + math.cos(a) * .6, fz + math.sin(a) * .6, 1.9), (fx + math.cos(a) * 1.25, fz + math.sin(a) * 1.25, .4), .4, "red")
    d.wall(fx, fz, 0, 1.7, 1.7, 4.4)
    d.add(cluster(Piece("c", 3), 0, 0, 0, 1.15, "V", 5), 25.2, 4.2, .1)
    d.add(cluster(Piece("c", 4), 0, 0, 0, .7, "P", 4), 25.9, .8, .1)
    d.add(cluster(Piece("c", 5), 0, 0, 0, .55, "T", 4), GX + 2.6, GZ - 2.5, .42)
    for i in range(5):
        px, pz = ((-3.2, -1.8), (-1.2, 2.0), (.6, -2.1), (2.8, 1.2), (4.2, -1.2))[i]
        m = d.move(f"WaterStar{i + 1}", "waterStar", (CX + px, CZ + pz, 1.2), i + 1)
        for t in (0, 45):
            m.b(0, 0, -.2, .4, .12, .4, "gY" if i % 2 else "gC", 0, 0, t)
    for i in range(3):
        m = d.move(f"SkyStar{i + 1}", "firefly", (GX + (-3.4, 3.0, .4)[i], GZ - .6, 5.4 + i * .8), i + 1)
        m.b(0, 0, -.14, .28, .28, .28, "gW", 45, 0, 45)


def celestial(d):  # 14 Paraíso Celestial Dourado
    r = d.r
    n = 24
    rim(d, ["marb"], ["snow", "marb"], n=n, h=(1.12, 1.18), w=1.5)
    for i in range(n):
        (x0, z0), (x1, z1) = edge((i - .5) / n * math.tau, .55), edge((i + .5) / n * math.tau, .55)
        d.bar((x0, z0, 1.24), (x1, z1, 1.24), .5, "gold", .3)
        if i % 4 == 2:
            x, z = edge(i / n * math.tau, .55)
            d.q(x, z, 1.1, 1.2, 1.2, .5, "marb", 45)
            d.q(x, z, 1.6, .55, .55, .7, "gG", 45)
            d.q(x, z, 2.25, .3, .3, .35, "gW", 45)
    water(d, "heav", "heavL", spark=14)
    deck(d, "marb", "marbD", "marb", "gold", "gG", tiles=True)
    rail(d, "gold", .4)
    sign(d, "marb", "gold")
    for t in (0, 45):  # sol com asas
        d.q(7.4, -1.2, 4.3, 1.1, .5, 1.1, "gG", 0, 0, t)
    for s in (-1, 1):
        for i in range(5):
            d.q(7.4 + s * (1.0 + i * .46), -1.15, 4.3 + i * .22, .42, .34, 1.3 - i * .12, "white" if i % 2 else "marb", 0, 0, s * (22 + i * 7))
    mound(d, "marb", stones=["snow", "marbD", "snow"])
    x, z = GX, GZ + 1.3
    for i, (w, dz) in enumerate(((10.6, 4.6), (9.2, 3.6))):
        d.q(x, z, .4 + i * .4, w, dz, .42, "marb")
        d.q(x, z - dz / 2 - .02, .58 + i * .4, w, .14, .14, "gold")
    for s in (-1, 1):  # colunas estriadas
        for dx in (4.2, 2.7):
            cx, h = x + s * dx, 4.6 if dx > 4 else 5.2
            d.q(cx, z, 1.2, 1.3, 1.3, .35, "gold")
            for t in (0, 30, 60):
                d.q(cx, z, 1.5, .86, .86, h, "marb", t)
            d.q(cx, z, 1.5 + h, 1.35, 1.35, .4, "gold")
            d.wall(cx, z, 0, 1.2, 1.2, h + 1.6)
        d.q(x + s * 3.45, z, 6.5, 3.4, 1.5, .5, "marb", 0, 0, s * 9)
        for i in range(4):  # asas abertas dos lados
            d.bar((x + s * 4.6, z, 5.4 - i * .7), (x + s * (7.0 - i * .45), z + .2, 7.4 - i * 1.15), .62, "white" if i % 2 else "marb", .3)
            d.bar((x + s * (6.9 - i * .45), z + .2, 7.3 - i * 1.15), (x + s * (7.4 - i * .45), z + .22, 7.7 - i * 1.15), .5, "gold", .26)
    arch(d, x, z, 6.9, 5.4, 2.0, .62, ["marb", "gold"], 10)
    d.q(x, z, 8.7, .9, .7, .9, "gG", 0, 0, 45)
    d.q(x, z, 1.2, 2.4, 2.0, .7, "marb")
    d.q(x, z, 1.9, 1.8, 1.5, .2, "gold")
    m = d.move("CelestialHalo", "halo", (x, z - .1, 4.4), 1)
    n = 16
    for i in range(n):
        a, b = i / n * math.tau, (i + 1) / n * math.tau
        m.beam((math.cos(a) * 1.35, 0, math.sin(a) * 1.35), (math.cos(b) * 1.35, 0, math.sin(b) * 1.35), .22, "gold")
        if i % 2 == 0:
            m.beam((math.cos(a) * 1.4, 0, math.sin(a) * 1.4), (math.cos(a) * (2.05 if i % 4 else 1.8), 0, math.sin(a) * (2.05 if i % 4 else 1.8)), .2, "gG")
    for t in (0, 30, 60):
        m.b(0, 0, -.5, 1.0, .7, 1.0, "gW", 0, 0, t)

    def cloud(m, k):
        for dx, dy, dz, w in ((0, 0, 0, 1.5), (.95, .1, -.12, 1.05), (-.95, -.1, -.1, 1.1), (.4, -.2, .4, .95), (-.35, .15, .45, .8)):
            m.b(dx * k, dy * k, (dz - .4) * k, w * k, w * .8 * k, .8 * k * w / 1.5 + .1, "snow", 12 * dx)
    # nuvem alta que derrama água dourada no lago
    px, pz = 24.6, 3.6
    m = d.move("CloudTop", "cloudBob", (px, pz, 6.6), 1)
    cloud(m, 1.7)
    for i, (dx, w) in enumerate(((-.7, .5), (-.1, .7), (.55, .45))):
        d.q(px - 1.0 + dx, pz - .3, .9, w, .4, 5.4, "heav" if i % 2 else "heavL")
    d.q(px - 1.0, pz - .4, .9, 2.0, 1.2, .3, "snow", 10)
    for t in (0, 45):
        d.q(px + 1.2, pz + .4, 0, 2.2, 1.8, 1.0, "snow", t)
    for i, (cx, cz, cy, k) in enumerate(((GX - 5.6, GZ - 2.0, 1.1, .8), (GX + 5.6, GZ - 2.0, 1.0, .7), (25.8, .4, 1.0, .8))):
        cloud(d.move(f"CloudLow{i + 1}", "cloudBob", (cx, cz, cy), i + 2), k)
    d.detail = True
    for i in range(10):
        d.q(GX + r.uniform(-6, 6), GZ + r.uniform(-3.4, -1.4), .47, .3, .3, .07, "gold", 45)
    d.detail = False
    for i in range(5):
        px, pz = ((-3.2, -1.8), (-1.2, 2.0), (.6, -2.1), (2.8, 1.2), (4.2, -1.2))[i]
        m = d.move(f"WaterStar{i + 1}", "waterStar", (CX + px, CZ + pz, 1.2), i + 1)
        m.b(0, 0, -.18, .3, .3, .36, "gG" if i % 2 else "gW", 45, 0, 45)
    lily(d.move("LilyPad1", "waterDrift", (CX - 4.0, CZ + 1.3, 1.0), 1), 1.4, "gold", "white")


THEMES = (swamp, creek, sakura, bamboo, coral, desert, mushroom, candy, volcano, ice, neon, abyss, cosmic, celestial)
SIGNS = ("#4A3624", "#5B3A28", "#3B3566", "#3E5A2C", "#D9604E", "#8A5A22", "#4C3163", "#E0559A", "#241E21", "#2B6CA8", "#170F30", "#112344", "#1D1245", "#B8862B")


def pond(level):
    d = Pond(level)
    THEMES[level - 1](d)
    return d
