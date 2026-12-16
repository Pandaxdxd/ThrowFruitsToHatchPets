# Moldes de animais voxel no mesmo estilo dos pets do Bosque das Cerejeiras e da Floresta de Bambu.
# Requer voxel_lib.py e sakura_animals.py (função eyes) executados antes. Cada molde recebe um dicionário
# de cores/opções e devolve o Voxel pronto (chame .finish()).
import math


def setup(name, colors):
    a = Voxel(name)
    base = {'Eye': '#1C1C24', 'White': '#FFFFFF', 'Pink': '#FF9EB5', 'Nose': '#1C1C24'}
    base.update(colors)
    for key, value in base.items():
        if isinstance(value, tuple):
            a.color(key, value[0], value[1])
        else:
            a.color(key, value)
    return a


# ---------------------------------------------------------------- partes comuns

def ears(a, kind, head_z=10.5, color='Body', inner=None):
    if kind == 'round':
        for s in (1, -1):
            a.ball(color, s * 3.8, 0.4, head_z + 3.2, 1.5, 1.1, 1.5)
            if inner:
                a.front(inner, s * 4, int(head_z + 3))
    elif kind == 'pointy':
        for i, z in enumerate(range(int(head_z) + 3, int(head_z) + 7)):
            w = 2 - i // 2
            a.fill(color, 4 - w, 4, 0, 1, z, z, sym=True)
        if inner:
            a.front(inner, 3, int(head_z) + 4, sym=True)
    elif kind == 'tall':
        a.fill(color, 2, 3, 0, 1, int(head_z) + 3, int(head_z) + 9, sym=True)
        if inner:
            for z in range(int(head_z) + 4, int(head_z) + 8):
                a.front(inner, 2, z, sym=True)
                a.front(inner, 3, z, sym=True)
    elif kind == 'long':  # orelhas caídas nas laterais
        for s in (1, -1):
            a.fill(color, s * 5, s * 6, -1, 1, int(head_z) - 3, int(head_z) + 2)
    elif kind == 'small':
        a.fill(color, 3, 3, 0, 0, int(head_z) + 3, int(head_z) + 4, sym=True)


def tail(a, kind, color='Body', tip=None, base=(0, 4.5, 3)):
    x, y, z = base
    if kind == 'ball':
        a.ball(color, x, y + 0.5, z, 1.7, 1.7, 1.7)
    elif kind == 'fluffy':
        a.chain(color, [(x, y, z), (x, y + 2, z + 2), (x, y + 2.5, z + 5)], 1.9, tip=tip, tip_len=3 if tip else 0)
    elif kind == 'long':
        a.chain(color, [(x, y, z - 1), (x + 1, y + 3, z - 1), (x + 3, y + 5, z + 1)], 0.9, tip=tip, tip_len=2 if tip else 0)
    elif kind == 'ringed':
        for i in range(9):
            c = tip if (tip and i % 3 == 1) else color
            a.ball(c, x, y + i * 0.5, z - 1 + i * 0.9, 1.8, 1.6, 0.7)
    elif kind == 'curl':
        a.chain(color, [(x, y, z), (x, y + 2, z + 3), (x, y + 1, z + 5.5)], 1.5, tip=tip, tip_len=2 if tip else 0)


def face(a, s, head_z=10.5, eye_x=2):
    eyes(a, int(head_z) - 0, x=eye_x)
    if s.get('muzzle'):
        a.front_rect(s['muzzle'], -2, 2, int(head_z) - 3, int(head_z) - 1)
        a.bump(s['muzzle'], 0, int(head_z) - 2)
        a.bump(s['muzzle'], 1, int(head_z) - 2, sym=True)
    a.bump('Nose', 0, int(head_z) - 1) if s.get('nose', True) else None
    a.front('Pink', 4, int(head_z) - 2, sym=True)


def extras(a, s):
    for fn in s.get('extras', []):
        fn(a)


# ---------------------------------------------------------------- moldes

def sitter(name, s):
    """Mamífero chibi sentado (coelho, tanuki, raposa, urso, gato...)."""
    a = setup(name, s['colors'])
    hz = 10.5
    a.ball('Body', 0, 0.5, 4, 4.2 * s.get('wide', 1), 4.2, 4.1)
    a.ball('Body', 0, -0.5, hz, 4.9, 4.1, 3.9)
    if 'Belly' in s['colors']:
        a.front_rect('Belly', -2, 2, 1, 6)
    ears(a, s.get('ears', 'round'), hz, 'Body', s.get('ear_inner'))
    face(a, s, hz)
    a.fill('Body', 2, 3, -4, -3, 0, 1, sym=True)
    a.fill('Body', 4, 5, -2, -1, 4, 6, sym=True)
    tail(a, s.get('tail', 'ball'), s.get('tail_color', 'Body'), s.get('tail_tip'))
    extras(a, s)
    return a


def bird(name, s):
    """Passarinho/coruja/pinguim redondinho."""
    a = setup(name, s['colors'])
    a.ball('Body', 0, 0.5, 6, 4.6, 4.4, 5.6)
    if 'Belly' in s['colors']:
        a.ball('Belly', 0, -1.2, 5, 3.2, 3.2, 4.2, only_existing=True)
    eyes(a, 8, x=1)
    a.bump('Beak', 0, 6, out=2)
    a.bump('Beak', 0, 7)
    a.front('Pink', 3, 6, sym=True)
    for sgn in (1, -1):
        a.ball('Wing', sgn * 4.6, 1, 6, 1.2, 3, 3.2)
    a.fill('Leg', 1, 2, -1, 0, 0, 0, sym=True)
    if s.get('crest'):
        a.fill('Crest', 0, 0, -1, 1, 12, 13)
        a.set('Crest', 0, 0, 14)
    if s.get('tufts'):
        a.fill('Wing', 3, 3, 0, 0, 11, 12, sym=True)
    a.fill('Wing', -1, 1, 4, 6, 3, 4)
    extras(a, s)
    return a


def fish(name, s):
    """Peixe gordinho em pé na cauda, com barbatanas."""
    a = setup(name, s['colors'])
    a.ball('Body', 0, 0.5, 7, 4.2, 4.5, 5.5)
    if 'Belly' in s['colors']:
        a.front_rect('Belly', -2, 2, 3, 6)
    eyes(a, 8, x=2)
    a.front('Pink', 4, 6, sym=True)
    a.front_rect('Mouth', -1, 1, 5, 5)
    for sgn in (1, -1):
        a.fill('Fin', sgn * 5, sgn * 6, 0, 2, 5, 7)
    a.fill('Fin', 0, 0, 0, 3, 12, 14)
    a.fill('Fin', -2, 2, 4, 6, 0, 2)
    a.fill('Fin', -3, 3, 6, 7, 0, 1)
    extras(a, s)
    return a


def reptile(name, s):
    """Lagarto/jacaré/salamandra: corpo baixo, cabeça grande, rabo comprido."""
    a = setup(name, s['colors'])
    a.ball('Body', 0, 1.5, 3, 3.6, 5, 2.8)
    a.ball('Body', 0, -3.5, 6, 4.2, 3.8, 3.6)
    if s.get('snout'):
        a.fill('Body', -2, 2, -9, -6, 4, 5)
        a.fill('Belly' if 'Belly' in s['colors'] else 'Body', -2, 2, -9, -6, 3, 3)
        a.front('Nose', 1, 5, sym=True)
    eyes(a, 6, x=2)
    a.front('Pink', 4, 5, sym=True)
    for y in (-1, 4):
        a.fill('Body', 3, 4, y, y + 1, 0, 1, sym=True)
    a.chain('Body', [(0, 6, 3), (0, 9, 2.5), (1, 12, 2), (2, 14, 2.5)], [1.8, 1.4, 1.0, 0.7], tip=s.get('tail_tip'), tip_len=3 if s.get('tail_tip') else 0)
    if 'Belly' in s['colors']:
        a.front_rect('Belly', -2, 2, 2, 4)
    if s.get('spikes'):
        for y in range(-1, 9, 2):
            a.set('Spike', 0, y, 6 if y < 3 else 5)
    extras(a, s)
    return a


def quad(name, s):
    """Quadrúpede em pé (camelo, pônei, lobo, leão, urso grande...)."""
    a = setup(name, s['colors'])
    h = s.get('leg', 4)
    a.ball('Body', 0, 2, h + 3, 3.6 * s.get('bulk', 1), 5.6, 3.4 * s.get('bulk', 1))
    for x, y in ((2, -1.5), (-2, -1.5), (2, 5.5), (-2, 5.5)):
        a.fill('Body', x, x + (1 if x > 0 else -1), round(y), round(y) + 1, 0, h)
        a.fill('Hoof', x, x + (1 if x > 0 else -1), round(y), round(y) + 1, 0, 0)
    if 'Belly' in s['colors']:
        a.ball('Belly', 0, 2, h + 1, 2.6, 4.4, 1.2, only_existing=True)
    # Bichos pesados (rinoceronte, javali, leão) têm pescoço curto e cabeça mais à frente
    short = s.get('bulk', 1) > 1.1
    hz = h + (6 if short else 9)
    hy = -5.5 if short else -3.5
    if not short:
        a.fill('Body', -1, 1, -3, -2, h + 4, hz - 2)
    a.ball('Body', 0, hy, hz, 3.8, 3.4, 3.2)
    if s.get('muzzle'):
        a.bump(s['muzzle'], 0, hz - 2, out=2)
        a.bump(s['muzzle'], 1, hz - 2, sym=True)
        a.bump(s['muzzle'], 0, hz - 1)
    a.bump('Nose', 0, hz - 1)
    eyes(a, hz, x=1)
    ears(a, s.get('ears', 'pointy'), hz - 0.5, 'Body', s.get('ear_inner'))
    if s.get('mane'):
        a.ball('Mane', 0, hy + 1, hz + 0.5, 4.6, 3.6, 4.2)
        a.ball('Body', 0, hy - 0.4, hz, 3.6, 3.2, 3.1)
        eyes(a, hz, x=1)
        a.bump('Nose', 0, hz - 1)
    if s.get('hump'):
        a.ball('Body', 0, 2.5, h + 6.5, 2.4, 2.8, 2.2)
    if s.get('horn'):
        a.fill('Horn', 0, 0, int(hy) - 4, int(hy) - 3, int(hz) - 1, int(hz) + 1)
        a.set('Horn', 0, int(hy) - 4, int(hz) + 2)
    tail(a, s.get('tail', 'long'), s.get('tail_color', 'Body'), s.get('tail_tip'), base=(0, 7.5, h + 3))
    if s.get('wings'):
        for sgn in (1, -1):
            # asas dobradas para trás, abertas só um pouco
            a.chain('Wing', [(sgn * 3.5, 0, h + 6), (sgn * 6, 2.5, h + 8), (sgn * 7, 6, h + 8.5)], [1.6, 1.4, 1.0])
            a.ball('Wing', sgn * 6, 3.5, h + 7, 1.2, 3, 1.8)
    extras(a, s)
    return a


def octopus(name, s):
    a = setup(name, s['colors'])
    a.ball('Body', 0, 0, 9, 5, 4.6, 5)
    eyes(a, 9, x=2)
    a.front('Pink', 4, 7, sym=True)
    for i in range(8):
        ang = i / 8 * math.tau
        dx, dy = math.cos(ang), math.sin(ang)
        a.chain('Body', [(dx * 2, dy * 2, 5), (dx * 4.5, dy * 4.5, 2), (dx * 6.5, dy * 6.5, 1.5), (dx * 7.5, dy * 7.5, 3)], [1.4, 1.1, 0.9, 0.7], tip=s.get('tip'), tip_len=2 if s.get('tip') else 0)
    for x, z in ((3, 12), (-2, 13), (1, 14)):
        a.front('Spot', x, z) if 'Spot' in s['colors'] else None
    extras(a, s)
    return a


def dragon(name, s):
    a = setup(name, s['colors'])
    a.ball('Body', 0, 0.5, 4, 4, 4.2, 4)
    if 'Belly' in s['colors']:
        a.front_rect('Belly', -2, 2, 1, 6)
    a.ball('Body', 0, -0.8, 10.5, 5, 4.4, 3.9)
    a.bump('Body', 0, 8, out=2)
    a.bump('Body', 1, 8, sym=True, out=2)
    a.bump('Body', 0, 9, out=2)
    eyes(a, 11, x=2)
    a.front('Pink', 4, 9, sym=True)
    for i in range(4):
        a.set('Horn', 2 + i // 2, 0, 14 + i)
        a.set('Horn', -2 - i // 2, 0, 14 + i)
    a.fill('Body', 2, 3, -4, -3, 0, 1, sym=True)
    a.fill('Body', 4, 5, -2, -1, 4, 6, sym=True)
    a.chain('Body', [(0, 4.5, 2), (2, 7, 3), (0, 9, 5), (-2, 9, 8)], [1.8, 1.5, 1.2, 0.9], tip=s.get('tail_tip'), tip_len=3 if s.get('tail_tip') else 0)
    if s.get('wings', True):
        for sgn in (1, -1):
            a.chain('Wing', [(sgn * 3, 3, 7), (sgn * 6, 4, 10), (sgn * 8, 4.5, 13)], [1.5, 1.2, 0.8])
            a.ball('Wing', sgn * 6.5, 4, 9.5, 1.5, 0.6, 2.6)
    extras(a, s)
    return a


def bug(name, s):
    """Vaga-lume, mariposa, abelha: corpo redondo + asas + antenas."""
    a = setup(name, s['colors'])
    a.ball('Body', 0, 1.5, 6, 3.4, 4.6, 3.4)
    if 'Glow' in s['colors']:
        a.ball('Glow', 0, 4.5, 6, 2.6, 2, 2.6)
    a.ball('Body', 0, -2.5, 9, 3.6, 3.2, 3.4)
    eyes(a, 9, x=1)
    for sgn in (1, -1):
        a.chain('Antenna', [(sgn * 1, -2.5, 12), (sgn * 2, -3.5, 15)], 0.5)
        a.set('Glow' if 'Glow' in s['colors'] else 'Antenna', sgn * 2, -3, 16)
        a.ball('Wing', sgn * 5.5, 2, 9, 2.6, 0.6, 4)
        a.ball('Wing', sgn * 4.5, 3, 5, 2, 0.6, 2.6)
    for y in (-1, 2):
        a.fill('Body', 1, 1, y, y, 0, 3, sym=True)
    extras(a, s)
    return a


def whale(name, s):
    a = setup(name, s['colors'])
    a.ball('Body', 0, 1, 6, 5.4, 7, 5.6)
    if 'Belly' in s['colors']:
        a.ball('Belly', 0, -1, 3.5, 4, 6, 2.2, only_existing=True)
    eyes(a, 7, x=3)
    a.front('Pink', 5, 5, sym=True)
    a.front_rect('Mouth', -2, 2, 4, 4)
    for sgn in (1, -1):
        a.fill('Fin', sgn * 6, sgn * 7, 0, 3, 3, 4)
    a.chain('Body', [(0, 7, 5), (0, 9.5, 6), (0, 11, 8)], [2.2, 1.6, 1.2])
    a.fill('Fin', -4, 4, 11, 12, 9, 9)
    a.fill('Fin', -3, 3, 11, 11, 10, 10)
    if 'Spout' in s['colors']:
        a.set('Spout', 0, 0, 13)
        a.set('Spout', 0, 0, 14)
        a.set('Spout', 1, 0, 15)
        a.set('Spout', -1, 0, 15)
    extras(a, s)
    return a


def jelly(name, s):
    a = setup(name, s['colors'])
    a.ball('Body', 0, 0, 10, 5.2, 5.2, 4)
    a.remove(-7, 7, -7, 7, 5, 9)
    a.fill('Body', -5, 5, -5, 5, 8, 9)
    a.remove(-5, 5, -5, 5, 8, 8)
    eyes(a, 11, x=2)
    a.front('Pink', 4, 10, sym=True)
    for i in range(6):
        ang = i / 6 * math.tau
        x, y = round(math.cos(ang) * 3), round(math.sin(ang) * 3)
        for z in range(1, 8):
            a.set('Tentacle', x + (1 if z % 4 < 2 else 0), y, z)
    extras(a, s)
    return a


def crab(name, s):
    a = setup(name, s['colors'])
    a.ball('Body', 0, 0.5, 4, 5.4, 4, 3.2)
    for sgn in (1, -1):
        a.fill('Body', sgn * 1, sgn * 1, -2, -2, 7, 9)
        a.set('White', sgn * 1, -2, 10)
        a.set('Eye', sgn * 1, -3, 10)
        a.chain('Body', [(sgn * 5, -1, 4), (sgn * 7, -3, 6)], 1.0)
        a.ball('Claw', sgn * 7.5, -4.5, 7.5, 1.8, 1.6, 1.8)
        for y in (-1, 1, 3):
            a.fill('Body', sgn * 5, sgn * 6, y, y, 0, 2)
    a.front('Pink', 3, 4, sym=True)
    a.front_rect('Mouth', -1, 1, 3, 3)
    extras(a, s)
    return a


def turtle(name, s):
    a = setup(name, s['colors'])
    a.ball('Shell', 0, 1.5, 4, 5, 5.4, 4)
    a.remove(-7, 7, -8, 8, 0, 1)
    for x, y in ((3, -2), (-3, -2), (3, 4), (-3, 4)):
        a.fill('Body', x, x + (1 if x > 0 else -1), y, y + 1, 0, 2)
    a.ball('Body', 0, -4.5, 6, 3, 2.8, 2.8)
    eyes(a, 6, x=1)
    a.front('Pink', 2, 5, sym=True)
    for x, y in ((0, 0), (2, 3), (-2, 3), (0, 5)):
        a.set('Pattern', x, y, 8)
    extras(a, s)
    return a


def snail(name, s):
    a = setup(name, s['colors'])
    a.chain('Body', [(0, -4, 1.5), (0, 0, 1.5), (0, 4, 1.5)], 2)
    a.ball('Body', 0, -4.5, 5.5, 2.8, 2.4, 3)
    eyes(a, 6, x=1)
    for sgn in (1, -1):
        a.chain('Body', [(sgn * 1, -4.5, 8), (sgn * 2, -5, 11)], 0.5)
        a.set('Eye', sgn * 2, -5, 12)
    a.ball('Shell', 0, 2, 7, 3.4, 4.6, 4.6)
    a.ball('Detail', 0, 2, 7, 3.6, 2.2, 2.2)
    extras(a, s)
    return a


def star(name, s):
    a = setup(name, s['colors'])
    for i in range(5):
        ang = i / 5 * math.tau + math.pi / 2
        a.chain('Body', [(0, 0.5, 8), (math.cos(ang) * 6, 0.5, 8 + math.sin(ang) * 6)], [2.2, 1.0])
    a.ball('Body', 0, 0.5, 8, 3.2, 1.6, 3.2)
    eyes(a, 8, x=1)
    a.front('Pink', 3, 7, sym=True)
    a.fill('Body', -1, 1, -1, 1, 0, 2)
    extras(a, s)
    return a


def serpent(name, s):
    a = setup(name, s['colors'])
    pts = [(0, 6, 1.5), (4, 3, 1.5), (3, -1, 2), (-2, 0, 3.5), (-1, 3, 6), (1, 1, 9)]
    a.chain('Body', pts, [2.2, 2.2, 2.0, 1.8, 1.8, 1.8], tip=None)
    a.ball('Body', 1, -1, 12, 3.6, 3.4, 3.2)
    eyes(a, 12, x=1)
    a.front('Pink', 3, 11, sym=True)
    if s.get('frill'):
        for sgn in (1, -1):
            a.chain('Fin', [(1 + sgn * 3, 0, 13), (1 + sgn * 5, 1, 15)], 0.8)
    extras(a, s)
    return a


TEMPLATES = {
    'sitter': sitter, 'bird': bird, 'fish': fish, 'reptile': reptile, 'quad': quad, 'octopus': octopus,
    'dragon': dragon, 'bug': bug, 'whale': whale, 'jelly': jelly, 'crab': crab, 'turtle': turtle,
    'snail': snail, 'star': star, 'serpent': serpent,
}


# ---------------------------------------------------------------- acessórios reutilizáveis

def crown(color='Gold'):
    def f(a):
        top = max(k[2] for k in a.v)
        for x in (-2, 0, 2):
            a.set(color, x, 0, top + 1)
            a.set(color, x, 0, top + 2)
        a.fill(color, -2, 2, 0, 0, top + 1, top + 1)
    return f


def flame_tip(color='Flame'):
    def f(a):
        top = max(k[2] for k in a.v)
        cols = [k for k in a.v if k[2] == top]
        for (x, y, z) in cols[:3]:
            a.set(color, x, y, z + 1)
            a.set(color, x, y, z + 2)
    return f


def spots(color, points):
    def f(a):
        for (x, z) in points:
            a.front(color, x, z)
    return f


def scarf(color, z=7):
    def f(a):
        a.ball(color, 0, 0, z, 4.6, 4.6, 0.8)
    return f


def leaf_hat(color='Leaf'):
    def f(a):
        top = max(k[2] for k in a.v)
        a.fill(color, -1, 1, 0, 1, top + 1, top + 1)
        a.set(color, 0, 0, top + 2)
    return f


def side_paint(color, z_from, z_to):
    """Listras horizontais nas laterais e costas (tigre, abelha)."""
    def f(a):
        for z in range(z_from, z_to + 1, 3):
            for (x, y, zz), c in list(a.v.items()):
                if zz == z and c == 'Body' and (abs(x) >= 3 or y >= 2):
                    a.v[(x, y, zz)] = color
    return f
