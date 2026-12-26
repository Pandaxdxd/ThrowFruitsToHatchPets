"""
Prévia da cinemática de captura da Raposa Divina (roteiro; a versão do jogo é feita em Luau).
Rode num Blender separado:
  blender.exe --background --python tools/blender/divine_fox_cine.py -- <pasta dos quadros> [passo] [escala]
"""
import math
import os
import random
import sys
import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
args = sys.argv[sys.argv.index("--") + 1:]
OUT, EVERY, SCALE = args[0], int(args[1]) if len(args) > 1 else 1, int(args[2]) if len(args) > 2 else 100
F = {"__name__": "fox", "FOX_DIR": HERE}
A = {"__name__": "anim", "FOX": F}
for ns, f in ((F, "divine_fox.py"), (A, "divine_fox_anim.py")):
    p = os.path.join(HERE, f)
    exec(compile(open(p, encoding="utf-8").read(), p, "exec"), ns)
Grid, greedy, VOX = F["Grid"], F["greedy"], F["VOX"]
keys, smooth, rot, rig, sc = (A[k] for k in ("keys", "smooth", "rot", "rig", "sc"))
S, C = math.sin, math.cos
rng = random.Random(7)
rig.animation_data_clear()
for o in list(sc.objects):
    if o.type == "LIGHT":
        bpy.data.objects.remove(o)

mats = {}


def mat(name, hx, glow=0.0):
    m = bpy.data.materials.new("Cine_" + name)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = b.inputs["Emission Color"].default_value = F["lin"](hx)
    b.inputs["Emission Strength"].default_value = glow
    b.inputs["Roughness"].default_value = .7
    mats[name] = m
    return m


for n, h, g in (("moon", "#FFE9B8", .5), ("moon2", "#E9C98A", .42), ("sea", "#2A2170", .1), ("sea2", "#372C8A", .12), ("wave", "#6E5BD0", .25),
                ("grass", "#4E3B8F", 0), ("dirt", "#2E2458", 0), ("trunk", "#3B2140", 0), ("leaf", "#FF8AC4", .12),
                ("leaf2", "#FFC2E0", .15), ("leaf3", "#E85BA8", .1), ("wood", "#A3182F", 0), ("beam", "#5A1226", 0),
                ("tile", "#3A2A78", 0), ("tile2", "#4E3A9A", 0), ("gold", "#FFB727", .15), ("stone", "#6B5F99", 0),
                ("lamp", "#FFC45A", 2.2), ("wall", "#F3E3D2", 0), ("red", "#FF2E3E", .25), ("green", "#57C84D", 0),
                ("line", "#FFFFFF", .8), ("ring", "#FF8AD0", 1.6), ("star", "#E7DCFF", 1.0), ("fx", "#FFF8FC", .8),
                ("lilac", "#A98CF2", 0), ("lilacL", "#CBB6FF", 0), ("lilacD", "#8063D6", 0), ("white", "#FFF8FC", 0),
                ("black", "#140A22", 0), ("eye", "#FF2E55", 1.3), ("ruby", "#A80F35", .5), ("eyeL", "#FF7A8E", 1.6),
                ("shine", "#FFFFFF", 1.5)):
    mat(n, h, g)


def mesh(name, grid, unit, at=(0, 0, 0)):
    vs, fs, cs = greedy(grid)
    k = unit / VOX
    me = bpy.data.meshes.new("Cine_" + name)
    me.from_pydata([[c * k for c in v] for v in vs], [], fs)
    used = sorted(set(cs))
    for c in used:
        me.materials.append(mats[c])
    me.polygons.foreach_set("material_index", [used.index(c) for c in cs])
    ob = bpy.data.objects.new("Cine_" + name, me)
    ob.location = at
    sc.collection.objects.link(ob)
    return ob


# ------------------------------------------------------------------ cenário
ROOF = Vector((34, 0, 15.5))   # onde ela pousa
START = Vector((-44, 0, 3.0))  # margem de onde salta
APEX = Vector((-4, 0, 30))


def scenery():
    g = Grid()
    for x in range(-60, 61):
        for y in range(-40, 90):
            crest = S(x * .55 + 2 * S(y * .4)) + S(y * .9 + x * .13)  # faixas de onda na água lisa
            g[(x, y, 0)] = "wave" if crest > 1.62 else "sea2" if crest > .7 else "sea"
    mesh("mar", g, 2.4, (0, 0, -.8))
    g = Grid()  # margem esquerda
    for x in range(-60, 5):
        for y in range(-30, 45):
            if x < 1.5 * S(y * .35) + 1.5 * S(y * .13 + 2):
                g.box(x, x, y, y, -3, 1, "dirt")
                g[(x, y, 2)] = "grass"
    mesh("margem", g, 1.0, (-40, 0, 0))
    g = Grid()  # ilha do templo
    for x in range(-22, 23):
        for y in range(-20, 21):
            if math.hypot(x, y) < 20 + 1.5 * S(math.atan2(y, x) * 5):
                g.box(x, x, y, y, -3, 0, "dirt")
                g[(x, y, 1)] = "grass"
    mesh("ilha", g, 1.0, (ROOF.x, 0, 0))
    # templo de dois andares; o topo do telhado é uma plataforma plana
    g = Grid()
    U = .5
    top = round(ROOF.z / U)

    def roof(z, half, rise, flat):
        for k in range(rise + 1):
            h = round(half - (half - flat) * (k / rise) ** .75)
            for x in range(-h, h + 1):
                for y in range(-h, h + 1):
                    if k == rise or max(abs(x), abs(y)) >= h - 3:
                        edge = max(abs(x), abs(y)) == h
                        g[(x, y, z + k)] = ("gold" if k == 0 and edge else "tile2" if (x if abs(y) == h else y) % 3 == 0
                                            else "tile")
        for sx in (-1, 1):  # pontas viradas para cima
            for sy in (-1, 1):
                for i in range(7):
                    q = half + i // 2
                    g.box(min(sx * q, sx * (q - 1)), max(sx * q, sx * (q - 1)), min(sy * q, sy * (q - 1)),
                          max(sy * q, sy * (q - 1)), z + i, z + i, "gold")
    g.box(-22, 22, -22, 22, 2, 5, "stone")
    g.box(-19, 19, -19, 19, 6, 6, "stone")
    for z0, z1, h in ((7, 14, 14), (20, top - 6, 10)):
        g.box(-h + 2, h - 2, -h + 2, h - 2, z0, z1, "wall")
        for a in (-h, -h // 3, h // 3, h):
            for b in (-h, h):
                g.box(a - 1, a + 1, b - 1, b + 1, z0, z1, "wood")
                g.box(b - 1, b + 1, a - 1, a + 1, z0, z1, "wood")
        g.box(-h - 1, h + 1, -h - 1, h + 1, z1, z1, "beam")
        for s in (-1, 1):
            g.box(-2, 2, s * (h - 1), s * (h - 1), z0, z1 - 2, "lamp")
    roof(15, 23, 5, 11)
    roof(top - 5, 19, 4, 14)
    for s in (-1, 1):  # lanternas penduradas na frente
        for x in (-15, 15):
            g.box(x - 1, x + 1, s * 19 - 1, s * 19 + 1, 8, 11, "lamp")
            g.box(x, x, s * 19, s * 19, 12, 15, "beam")
    for (x, y, z) in list(g):
        if z >= top:
            del g[(x, y, z)]
    mesh("templo", g, U, (ROOF.x, 0, U * .5))
    # cerejeiras
    for i, (x, y, k) in enumerate(((-52, 14, 1.2), (-60, -4, 1.4), (-47, 26, 1.0), (-66, 20, 1.5), (-56, -16, 1.1),
                                   (19, 12, .9), (49, 13, 1.0), (22, -13, .7), (47, -14, .75), (-70, 6, 1.6))):
        g = Grid()
        g.tube([(0, 0, 0), (1, 0, 5), (-1, 1, 10), (1, 0, 14)], 1.6, .8, [(0, "trunk")])
        for _ in range(9):
            c = (rng.uniform(-6, 6), rng.uniform(-6, 6), rng.uniform(12, 19))
            g.tube([(0, 0, 9), c], .7, .5, [(0, "trunk")])
        for _ in range(12):
            c = (rng.uniform(-7, 7), rng.uniform(-7, 7), rng.uniform(13, 21))
            g.ball(c, rng.uniform(2.2, 3.8), rng.choice(("leaf", "leaf", "leaf2", "leaf3")))
        mesh(f"arvore{i}", g, .55 * k, (x, y, 2 if x < 0 else 1.2))
    g = Grid()  # estrelas
    for _ in range(170):
        g[(rng.randint(-190, 190), 0, rng.randint(8, 130))] = "star"
    mesh("estrelas", g, 1.0, (0, 175, 0))


def make_moon():
    g = Grid()
    for x in range(-26, 27):
        for z in range(-26, 27):
            if math.hypot(x, z) <= 25.5:
                crater = any(math.hypot(x - a, z - b) < r for a, b, r in ((-9, 8, 5), (10, -4, 6), (3, 14, 3), (-6, -13, 4)))
                g[(x, 0, z)] = "moon2" if crater else "moon"
    return mesh("lua", g, 1.0)


scenery()
moon = make_moon()
g = Grid()
g.ball((0, 0, 0), 4.6, "red")
for q in [q for q in g if q[2] == 5]:
    del g[q]
g.box(0, 0, 0, 0, 4, 7, "trunk")
g.box(1, 3, 0, 0, 6, 6, "green")
fruit = mesh("fruta", g, .13)
bpy.ops.mesh.primitive_cube_add(size=1)
line = bpy.context.object
line.data.materials.append(mats["line"])

for name, e, col, d in (("Lua", 2.6, (.82, .78, 1), (.25, -1, -.55)), ("Frente", 2.1, (1, .9, .95), (.35, 1, -.45)),
                        ("Lado", .9, (1, .62, .85), (1, .5, -.2))):
    ld = bpy.data.lights.new("Cine_" + name, "SUN")
    ld.energy, ld.color, ld.angle = e, col, .05
    ob = bpy.data.objects.new("Cine_" + name, ld)
    ob.rotation_euler = Vector(d).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(ob)
bg = next(n for n in sc.world.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs[0].default_value = F["lin"]("#2A1C66")
bg.inputs[1].default_value = .7

# partículas
bits = []


def bit(size, color, start, pos, vel, life, grav=0.0, spin=4.0, sway=0.0):
    bpy.context.view_layer.update()
    me = bpy.data.meshes.get("Cine_bit_" + color)
    if not me:
        me = bpy.data.meshes.new("Cine_bit_" + color)
        me.from_pydata([(x, y, z) for x in (-.5, .5) for y in (-.5, .5) for z in (-.5, .5)], [],
                       [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)])
        me.materials.append(mats[color])
    ob = bpy.data.objects.new("Cine_bit", me)
    sc.collection.objects.link(ob)
    bits.append((ob, size, start, Vector(pos), Vector(vel), life, grav, spin, sway, rng.uniform(0, 6)))


rings = []


def ring(start, life, at, r0, r1, color, thick, flat):
    g = Grid()
    for i in range(64):
        a = i / 64 * math.tau
        g[(round(20 * C(a)), round(20 * S(a)), 0)] = color
    ob = mesh("anel", g, 1 / 20)
    if not flat:
        ob.rotation_euler = (math.radians(80), 0, 0)
    rings.append((ob, start, life, Vector(at), r0, r1, thick))


# ------------------------------------------------------------------ olho gigante
EYE_AT = Vector((0, 0, 600))
eye_ob = [None]


def eye(open_, pupil, gaze):
    """Um quadro do olho: pálpebras felpudas, íris vermelha e pupila em fenda."""
    if eye_ob[0]:
        me = eye_ob[0].data
        bpy.data.objects.remove(eye_ob[0])
        bpy.data.meshes.remove(me)
    g = Grid()
    for x in range(-62, 63):
        t = (x + 40) / 80  # 0 = canto de dentro (esquerda), 1 = canto de fora
        slant = (t - .5) * 17
        inside = 0 <= t <= 1
        up = slant + 19 * math.sin(math.pi * min(max(t, 0), 1)) ** .7 if inside else slant
        dn = slant - 15 * math.sin(math.pi * min(max(t, 0), 1)) ** .8 if inside else slant
        mid = slant - 3 * math.sin(math.pi * min(max(t, 0), 1)) if inside else slant
        hi, lo = mid + (up - mid) * open_, mid + (dn - mid) * open_
        for z in range(-36, 37):
            if inside and lo < z < hi:
                d = math.hypot(x - gaze, (z - 1) * .95)
                c = "black" if d > 19.5 else "ruby" if d > 16.5 else "eye" if d > 9 else "eyeL"
                if c == "eye" and (round(math.degrees(math.atan2(z - 1, x - gaze)) / 9) % 2 == 0) and d > 11:
                    c = "ruby" if d > 14 else "eye"
                if abs(x - gaze) / pupil + abs(z - 1) / 15.5 < 1:
                    c = "black"
                if math.hypot(x - gaze + 7, z - 8) < 3.4 or math.hypot(x - gaze - 6, z + 6) < 1.8:
                    c = "shine"
                g[(x, 3, z)] = c
                continue
            gap = z - hi if z >= hi else lo - z
            depth = 0
            if gap < (4.5 if z >= hi else 2.4) and -.04 < t < 1.22:
                c, depth = "black", -3 if z >= hi else -1
            else:
                tuft = 4 * abs(((x + z * .6) / 9) % 1 * 2 - 1)
                if z > hi:
                    c = "lilacD" if gap < 8 + tuft else "lilac" if gap < 19 + tuft else "lilacL"
                    depth = -2 if gap < 8 + tuft else -1
                else:
                    c = "lilacL" if gap < 5 + tuft else "white"
            for y in range(depth, 4):
                g[(x, y, z)] = c
    eye_ob[0] = mesh("olho", g, .2, EYE_AT)


# ------------------------------------------------------------------ roteiro (quadros a 30 por segundo)
T_FLY, T_LEAP, T_LAND, T_EYE, T_TURN, T_HOWL = 0, 44, 122, 168, 236, 282
END = T_HOWL + 134
BITE = T_LEAP + 42            # mordida no alto do arco
TOUCH = T_LAND + 14           # pouso no telhado


def leap_clock(f):
    """Quadro do clipe Salto: o tempo desacelera em volta da mordida."""
    return keys_lin(f, [(T_LEAP, 6), (T_LEAP + 14, 19), (BITE - 10, 26), (BITE, 30), (BITE + 14, 34), (T_LAND, 41),
                        (TOUCH, 52), (TOUCH + 22, 74)])


def keys_lin(t, pts):
    if t <= pts[0][0]:
        return pts[0][1]
    for (a, va), (b, vb) in zip(pts, pts[1:]):
        if t <= b:
            return va + (vb - va) * (t - a) / (b - a)
    return pts[-1][1]


def arc(c):
    """Posição da raposa pelo quadro do clipe (solta o chão em 10, pousa em 52)."""
    u = min(max((c - 10) / 42, 0), 1)
    a, b = START, ROOF
    m = 2 * APEX - (a + b) / 2
    p = a * (1 - u) ** 2 + m * 2 * u * (1 - u) + b * u * u
    return p


def mouth_at(f):
    P = pose(f)
    return rig.matrix_world @ P["Jaw"] @ Vector((0, -1.35, .25))


def pose(f):
    if f < T_LAND + 38:
        c = max(0, min(leap_clock(f), A["LEAP"]))
        at, yaw, args_ = arc(c), 90, A["leap_pose"](c)
    elif f < T_HOWL:
        at, yaw, args_ = ROOF, 0, A["turn_pose"](min(max(f - T_TURN, 0), A["TURN"]))
    else:
        at, yaw, args_ = ROOF, 0, A["howl_pose"](min(f - T_HOWL, A["HOWL"]))
    rig.matrix_world = Matrix.Translation(at) @ rot(z=yaw)
    return A["solve"](*args_)


def apply(P):
    for b in A["ORDER"]:
        pb, p = rig.pose.bones[b], A["PARENT"][b]
        R = A["REST"]
        m = (R[p].inverted() @ R[b]).inverted() @ (P[p].inverted() @ P[b]) if p else R[b].inverted() @ P[b]
        loc, q, _ = m.decompose()
        pb.rotation_mode = "QUATERNION"
        pb.location, pb.rotation_quaternion = loc, q


CATCH_AT = mouth_at(BITE)
ROAR = T_HOWL + A["HOWL_HIT"]
SKY = T_HOWL + 78
for _ in range(110):  # pétalas soltas no ar o tempo todo
    x, z = rng.uniform(-60, 60), rng.uniform(4, 44)
    bit(rng.uniform(.18, .42), rng.choice(("leaf", "leaf2")), -200, (x, rng.uniform(-16, 40), z), (1.6, -.3, -.7), 999,
        0, 2, 1.2)
for _ in range(46):  # isca estoura na mordida
    v = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(.3, 1))).normalized() * rng.uniform(4, 13)
    bit(rng.uniform(.15, .45), rng.choice(("red", "red", "fx")), BITE, CATCH_AT, v, 1.5, -9)
for _ in range(90):  # poeira e pétalas no pouso
    a = rng.uniform(0, math.tau)
    v = Vector((C(a), S(a), 0)) * rng.uniform(6, 17) + Vector((0, 0, rng.uniform(2, 11)))
    bit(rng.uniform(.25, .7), rng.choice(("leaf", "leaf2", "fx", "tile2")), TOUCH, ROOF + v * .12, v, 1.3, -16)
for w in range(150):  # rajada de pétalas no grito
    a, b = rng.uniform(0, math.tau), rng.uniform(-.25, 1.2)
    v = Vector((C(a) * C(b) * 1.2, -abs(S(a) * C(b)) * .9 + .15, S(b))) * rng.uniform(9, 26)
    bit(rng.uniform(.2, .6), rng.choice(("leaf", "leaf2", "leaf3")), ROAR + rng.uniform(0, 45),
        ROOF + Vector((0, .5, 4)), v, 2.0, -3, 6, .8)
ring(TOUCH, .7, ROOF + Vector((0, 0, .5)), 2, 17, "ring", 9, True)
for k in range(6):
    ring(ROAR + k * 8, .75, ROOF + Vector((0, -3.5, 7.2)), 1.5, 21, "ring", 10, False)


def look(cam, at, to, lens, roll=0.0):
    m = (Vector(to) - Vector(at)).to_track_quat("-Z", "Y").to_matrix().to_4x4()
    cam.matrix_world = Matrix.Translation(at) @ m @ rot(z=roll)
    cam.data.lens = lens


def moon_behind(eye_, through, dist, size):
    """A lua sempre atrás do ponto pedido, visto da câmera."""
    d = (Vector(through) - Vector(eye_)).normalized()
    moon.location = Vector(eye_) + d * dist
    moon.rotation_euler = d.to_track_quat("Y", "Z").to_euler()
    moon.scale = (size,) * 3


def set_frame(f):
    cam = sc.camera
    P = pose(f)
    apply(P)
    body = rig.matrix_world.translation + Vector((0, 0, 4))
    # isca em arco até a boca dela
    u = min(f / BITE, 1)
    rod = Vector((-10, -62, 7))
    a, b = Vector((-8, -48, 9)), CATCH_AT
    fruit.location = a.lerp(b, u) + Vector((0, 0, 6 * math.sin(math.pi * u)))
    fruit.rotation_euler = (f * .16, f * .1, 0)
    fruit.hide_render = line.hide_render = f >= BITE
    d = fruit.location - rod
    line.matrix_world = Matrix.Translation(rod + d / 2) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4() \
        @ Matrix.Diagonal((.05, .05, d.length, 1))
    in_eye = T_EYE <= f < T_TURN - 4
    shake = 0
    flash = 0
    if f < T_LEAP:  # 1) a isca voa em direção à lua
        k = smooth(f / T_LEAP)
        at = fruit.location + Vector((1.5 - 2 * k, -13 - 3 * k, 1.2 - 2.5 * k))
        look(cam, at, fruit.location + Vector((0, 0, .8)), 34)
        moon_behind(at, fruit.location + Vector((3.5, 0, 3.0)), 165, 1.0)
    elif f < T_LAND:  # 2) salto de uma margem à outra, com a lua atrás
        k = (f - T_LEAP) / (T_LAND - T_LEAP)
        near = keys(f, [(T_LEAP, 0), (BITE - 6, 1), (BITE + 10, 1), (T_LAND, .2)])
        wide = Vector((-7, -66, 15))
        close = Vector((CATCH_AT.x - 4, -30, CATCH_AT.z - 5))
        at = wide.lerp(close, near)
        to = Vector((-7, 0, 18)).lerp(body.lerp(CATCH_AT, .35), .25 + .7 * near)
        look(cam, at, to, 33, 3 * S(k * 3))
        moon_behind(at, Vector((-5, 0, 28)).lerp(CATCH_AT - Vector((2.5, 0, .5)), near), 165, 1.25)
        flash = keys_lin(f, [(BITE - 1, 0), (BITE, 1), (BITE + 5, 0)])
        shake = .35 * keys_lin(f, [(BITE - 1, 0), (BITE, 1), (BITE + 12, 0)])
    elif f < T_EYE:  # 3) pouso no templo, de perfil contra a lua
        k = (f - T_LAND) / (T_EYE - T_LAND)
        at = Vector((ROOF.x - 7 + 3 * k, -34 + 5 * k, 14.5))
        look(cam, at, Vector((ROOF.x, 0, ROOF.z + 5.2)), 32)
        moon_behind(at, ROOF + Vector((0, 0, 7.5)), 165, 1.35)
        shake = .8 * keys_lin(f, [(TOUCH - 1, 0), (TOUCH, 1), (TOUCH + 14, 0)])
    elif in_eye:  # 4) o olho abre
        t = (f - T_EYE) / 30
        o = .1 * smooth((t - .45) / .25) + (0 if t < 1.1 else .9 * (1 + 2.2 * (min((t - 1.1) / .2, 1) - 1) ** 3
                                                                 + 1.2 * (min((t - 1.1) / .2, 1) - 1) ** 2))
        pup = 11 - 7.5 * smooth((t - 1.35) / .16)
        gaze = -9 + 9 * smooth((t - 1.7) / .12)
        eye(max(o, .02), pup, gaze)
        at = EYE_AT + Vector((0, -27 + 2.5 * smooth(t / 1.1) + (3 if t > 1.1 else 0), 0))
        look(cam, at, EYE_AT, 40)
        flash = .7 * keys_lin(t, [(1.09, 0), (1.12, 1), (1.3, 0)])
        shake = .25 * keys_lin(t, [(1.09, 0), (1.12, 1), (1.5, 0)])
    elif f < T_HOWL:  # 5) vira para a câmera
        k = smooth((f - T_TURN + 4) / 46)
        at = Vector((ROOF.x - 5 + 3 * k, -27 + 1 * k, ROOF.z + 1.5))
        look(cam, at, ROOF + Vector((-1.5 + 1.5 * k, 0, 6.0)), 32)
        moon_behind(at, ROOF + Vector((0, 0, 9)), 165, 1.35)
    else:  # 6) grito com as caudas abrindo e uivo para a lua
        g_ = f - T_HOWL
        push = keys(f, [(T_HOWL, 0), (ROAR - 4, 1), (ROAR + 4, -.55), (SKY, -.75), (END, -1.1)])
        side = keys(f, [(ROAR + 20, 0), (SKY + 6, 1)])
        at = Vector((ROOF.x - 2 - 13 * side, -26 + 5 * push + 1.5 * side, ROOF.z + 1.5 - 1.0 * side))
        look(cam, at, ROOF + Vector((0, 0, 6.2 + .5 * side)), 32, 2.5 * side)
        moon_behind(at, ROOF + Vector((0, 0, 9)), 165, 1.45)
        flash = .8 * keys_lin(f, [(ROAR - 1, 0), (ROAR, 1), (ROAR + 6, 0)])
        shake = .55 * keys_lin(f, [(ROAR - 1, 0), (ROAR, 1), (ROAR + 40, .45), (ROAR + 66, 0)])
    if shake:
        r = random.Random(f)
        cam.location += Vector((r.uniform(-1, 1), 0, r.uniform(-1, 1))) * shake
    sc.view_settings.exposure = 2.6 * flash
    for ob, size, start, p, v, life, grav, spin, sway, ph in bits:
        t = (f - start) / 30
        ob.hide_render = not 0 <= t < life or in_eye
        if ob.hide_render:
            continue
        drag = (1 - math.exp(-1.6 * t)) / 1.6 if life < 100 else t
        q = p + v * drag + Vector((sway * S(t * 1.7 + ph), 0, grav * t * t / 2 + sway * .4 * C(t * 2.3 + ph)))
        if life > 100:
            q.z = 3 + (q.z - 3) % 42
            q.x = -60 + (q.x + 60) % 120
        ob.location = q
        ob.rotation_euler = (t * spin + ph, t * spin * .7, ph)
        k = size * (1 if life > 100 else min(1, 3 * (1 - t / life)))
        ob.scale = (k, k * .35 if spin != 4 else k, k)
    for ob, start, life, at, r0, r1, thick in rings:
        t = (f - start) / 30 / life
        ob.hide_render = not 0 <= t < 1
        if not ob.hide_render:
            r = r0 + (r1 - r0) * (1 - (1 - t) ** 2)
            ob.location = at
            ob.scale = (r, r, thick * (1 - t))


sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = 1280, 720, SCALE
sc.camera.data.clip_end = 1000
sc.eevee.taa_render_samples = 16
sc.render.image_settings.file_format = "PNG"
os.makedirs(OUT, exist_ok=True)
for i, f in enumerate(range(0, END, EVERY)):
    set_frame(f)
    sc.render.filepath = os.path.join(OUT, f"{i:04d}.png")
    bpy.ops.render.render(write_still=True)
print("quadros", END)
