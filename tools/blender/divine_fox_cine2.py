"""
Teste: segundo roteiro da captura, "Amaterasu, a Imperatriz das Cerejeiras" (só prévia, não está no jogo).
Silêncio → reflexo impossível → nove aparições → a imperatriz → captura → revelação.
  blender.exe --background --python tools/blender/divine_fox_cine2.py -- <pasta> [passo] [escala] [início] [fim]
A água é um espelho falso: tudo que reflete tem uma cópia de cabeça para baixo sob uma lâmina translúcida.
"""
import os

HERE = os.path.dirname(os.path.abspath(__file__))
_p = os.path.join(HERE, "divine_cine_lib.py")
exec(compile(open(_p, encoding="utf-8").read(), _p, "exec"))
import numpy as np

REST, ORDER, PARENT, LEGS, MANE = A["REST"], A["ORDER"], A["PARENT"], A["LEGS"], F["MANE"]
FLIP = Matrix.Diagonal((1, 1, -1, 1))
for n, h, g in (("water", "#46B7E8", 0), ("flameA", "#FF5FB4", .75), ("flameB", "#8F6BFF", .75), ("flameC", "#FFE9F6", .55),
                ("bloomP", "#FF9AD2", .9), ("bloomW", "#FFE3F2", .9), ("bark", "#4B3486", .15), ("skin", "#F2C9A5", 0),
                ("hair", "#F4F4FA", 0), ("shirt", "#23202B", 0), ("pants", "#F29AC6", 0), ("plank", "#9C6B42", 0),
                ("plank2", "#8A5A34", 0), ("goldG", "#FFC94A", .9), ("eyeG", "#FF2E55", 3.0)):
    mat(n, h, g)


# ------------------------------------------------------------------ tempos (quadros a 30 por segundo)
SPLASH, STILL, PETAL = 24, 92, 118
S2, EYES, UP, BACK, FULL, WINK, VANISH = 150, 178, 212, 250, 256, 296, 308
S3, ORBIT, RUN, JUMP, BLAST = 332, 345, 392, 456, 474
S4, GROW, OPEN, FAN, HALO, STORM, DOWN = 480, 492, 566, 582, 606, 628, 664
S5, SNIFF, STARE, GRAB, PULL2, LEAP5 = 692, 772, 806, 832, 872, 908
OVER, FINAL, TITLE, END = 946, 970, 996, 1090
START = args[3:] and int(args[3]) or 0
STOP = int(args[4]) if len(args) > 4 else END

FRUIT0 = Vector((0, 0, .25))       # onde a fruta boia nas cenas 1 a 3
FRUIT5 = Vector((1.5, -10.6, .25))  # e na captura
BRANCH = Vector((600, 0, 0))       # palco da revelação


def back(t):
    u = min(max(t, 0), 1) - 1
    return 1 + 2.2 * u ** 3 + 1.2 * u * u


def mixc(a, b, k):
    return tuple(x + (y - x) * k for x, y in zip(F["lin"](a), F["lin"](b)))


# ------------------------------------------------------------------ cenário com reflexo
mirrors = []  # (original, cópia espelhada)


def mirrored(ob):
    c = ob.copy()
    sc.collection.objects.link(c)
    mirrors.append((ob, c))
    return ob


def tree_grid(seed, big=False):
    r = random.Random(seed)
    g = Grid()
    if not big:
        g.tube([(0, 0, 0), (1, 0, 5), (-1, 1, 10), (1, 0, 14)], 1.6, .8, [(0, "trunk")])
        for _ in range(8):
            g.tube([(0, 0, 9), (r.uniform(-6, 6), r.uniform(-6, 6), r.uniform(12, 19))], .7, .5, [(0, "trunk")])
        for _ in range(12):
            g.ball((r.uniform(-7, 7), r.uniform(-7, 7), r.uniform(13, 21)), r.uniform(2.2, 3.8),
                   r.choice(("leaf", "leaf", "leaf2", "leaf3")))
        return g
    g.tube([(0, 0, 0), (-3, 0, 12), (3, 0, 24), (0, 0, 36)], 6, 3.2, [(0, "bark")])
    for a in range(9):
        t = a / 9 * math.tau
        g.tube([(0, 0, 3), (C(t) * 7, S(t) * 5, 1), (C(t) * 13, S(t) * 8, -1)], 2.4, .6, [(0, "bark")])
    tips = []
    for a in range(13):
        t = -.25 + a / 12 * (math.pi + .5)
        ln = r.uniform(24, 36)
        p = (C(t) * ln, r.uniform(-7, 7), 33 + S(t) * ln * .75)
        g.tube([(0, 0, 26), (p[0] * .45, p[1] * .5, 30 + (p[2] - 30) * .55), p], 2.4, .7, [(0, "bark")])
        tips += [p, (p[0] * .62, p[1], 31 + (p[2] - 31) * .68)]
    for p in tips:
        for _ in range(5):
            g.ball((p[0] + r.uniform(-8, 8), p[1] + r.uniform(-5, 5), p[2] + r.uniform(-4, 6)), r.uniform(3.5, 6),
                   r.choice(("bloomP", "bloomP", "bloomW")))
    return g


trees = []
for i, (x, y, k) in enumerate(((-37, 6, 1.2), (-43, 24, 1.5), (-38, 44, 1.3), (38, 14, 1.3), (42, 34, 1.5), (37, -6, 1.1),
                               (-39, -14, 1.2), (30, 60, 1.6), (-26, 66, 1.7), (4, 76, 1.8))):
    trees.append(mirrored(mesh(f"arv{i}", tree_grid(i), .6 * k, (x, y, 1.6))))
g = Grid()
for y in range(-34, 90):
    e = round(33 - max(0, y - 40) * .7 + 1.5 * S(y * .35) + 1.2 * S(y * .15))
    for x in range(max(e, 0), 62):
        for s in (-1, 1):
            g.box(s * x, s * x, y, y, 0, 0, "dirt")
            g[(s * x, y, 1)] = "grass"
mirrored(mesh("margens", g, 1.0, (0, 0, .5)))
g = Grid()
for i in range(0, 60):
    g.box(-6, 6, -i, -i, 0, 0, "plank" if i % 3 else "plank2")
for y in (0, -14, -28):
    for x in (-6, 6):
        g.box(x, x, y, y, -4, 2, "trunk")
DOCK_Y, DECK = -19.5, 1.6
dock = mirrored(mesh("doca", g, .8, (0, DOCK_Y, DECK - .4)))
g = Grid()
r_ = random.Random(3)
for _ in range(150):
    g[(r_.randint(-190, 190), 0, r_.randint(8, 125))] = "star"
stars = mirrored(mesh("estrelas", g, 1.0, (0, 178, 0)))
moon = mirrored(make_moon())
big = mirrored(mesh("arvorona", tree_grid(5, True), .42, (0, 11, 0)))

# lâmina d'água
bpy.ops.mesh.primitive_plane_add(size=900, location=(0, 0, 0))
water = bpy.context.object
wm = mats["water"]
wm.surface_render_method = "BLENDED"
wb = next(n for n in wm.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
wb.inputs["Roughness"].default_value = .9
wb.inputs["Specular IOR Level"].default_value = 0
water.data.materials.append(wm)
waves = []
for _ in range(150):
    bpy.ops.mesh.primitive_cube_add(size=1)
    w = bpy.context.object
    w.data.materials.append(mats["fx"] if rng.random() < .3 else mats["wave"])
    waves.append((w, rng.uniform(-32, 32), rng.uniform(-22, 60), rng.uniform(1.5, 6), rng.uniform(0, 6)))

# fruta, linha, pétala
g = Grid()
g.ball((0, 0, 0), 4.6, "red")
for q in [q for q in g if q[2] == 5]:
    del g[q]
g.box(0, 0, 0, 0, 4, 7, "trunk")
g.box(1, 3, 0, 0, 6, 6, "green")
fruit = mirrored(mesh("fruta", g, .15))
bpy.ops.mesh.primitive_cube_add(size=1)
line = bpy.context.object
line.data.materials.append(mats["line"])

# jogador (blocos no tamanho do avatar) com a vara
g = Grid()
g.box(-5, 5, -2, 2, 10, 19, "shirt")
g.box(-5, -1, -2, 2, 0, 9, "pants")
g.box(1, 5, -2, 2, 0, 9, "pants")
g.box(-3, 3, -3, 3, 20, 25, "skin")
g.box(-4, 4, -4, 2, 23, 27, "hair")
g.box(-4, 4, -4, -3, 17, 25, "hair")
g.box(-8, -6, -1, 9, 14, 17, "skin")
g.box(6, 8, -1, 9, 14, 17, "skin")
g.tube([(0, 6, 14), (0, 14, 22), (0, 30, 40)], 1.0, .5, [(0, "wood"), (.25, "plank"), (.9, "gold")])
g.box(-6, 6, 8, 9, 15, 16, "skin")
hero = mesh("jogador", g, .2)
ROD_TIP = Vector((0, 6.0, 8.0))

suns = []
for name, e, d in (("Sol", 3.0, (.3, 1, -1.1)), ("Frente", 1.0, (-.4, 1, -.3)), ("Fundo", 2.0, (-.25, -1, -.6))):
    ld = bpy.data.lights.new("Cine_" + name, "SUN")
    ld.energy, ld.angle = e, .05
    ld.use_shadow = name == "Sol"
    ob = bpy.data.objects.new("Cine_" + name, ld)
    ob.rotation_euler = Vector(d).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(ob)
    suns.append(ld)
bg = next(n for n in sc.world.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs[1].default_value = .85

# ------------------------------------------------------------------ raposa, reflexo dela e pálpebras
body = [o for o in sc.objects if o.type == "MESH" and o.parent == rig]
rig2 = rig.copy()
sc.collection.objects.link(rig2)
body2 = []
for o in body:
    c = o.copy()
    c.parent = rig2
    c.modifiers[0].object = rig2
    sc.collection.objects.link(c)
    body2.append(c)
head = next(g for n, _, _, g in F["assemble"]() if n == "Head")
EYE = ("........##", ".....####.", "...##rrr#.", ".##wrprr#.", "##owopoo#.", ".#ooopo#..", "..#####...")
lids = {"half": Grid(), "closed": Grid(), "eyes": Grid()}
for r_i, row in enumerate(EYE):
    for k, ch in enumerate(row):
        if ch == ".":
            continue
        for s in (1, -1):
            x, z = s * (4 + k), 7 - r_i + 7
            ys = [y for y in range(-22, 6) if (x, y, z) in head and y > -18]
            y = min([y for y in ys if head[(x, y, z)] in ("eye", "ruby", "black", "white")] or ys)
            low = r_i >= 5 or (r_i == 4 and ch == "#")
            if ch in "orpw":
                lids["eyes"][(x, y, z)] = "eyeG"
                lids["closed"][(x, y - 1, z)] = "black" if r_i == 5 else "lilac"
                if r_i <= 3:
                    lids["half"][(x, y - 1, z)] = "black" if r_i == 3 else "lilac"
lid_ob = {k: mirrored(mesh("palpebra_" + k, g, VOX)) for k, g in lids.items()}


def show(objs, on):
    for o in objs:
        o.hide_render = not on


# ------------------------------------------------------------------ poses próprias deste roteiro
with_body, about, idle, walk_pose, leap_pose = (A[k] for k in ("with_body", "about", "idle_pose", "walk_pose", "leap_pose"))


def fan9(L, at, wave=1.5, phase=0.0, own=0.0):
    """Cada cauda por si. at(idx 0..8 da esquerda para a direita) -> (abertura, inclinação, curva)."""
    for i, (ang, tilt, _, _, _) in enumerate(F["TAILS"]):
        for s, tag in (((1, "C"),) if i == 0 else ((1, f"R{i}"), (-1, f"L{i}"))):
            idx = 4 + s * i
            spread, lean, bend = at(idx)
            speed = 1 + own * ((idx * 37) % 7 - 3) / 6  # own > 0: ritmos diferentes
            for k in range(5):
                a = phase * speed - s * i * .5 - .8 * k + own * idx * 1.7
                m = rot(x=bend + wave * (.6 + .3 * k) * S(a - 1), y=wave * (.7 + .5 * k) * S(a))
                if k == 0:
                    m = (rot(x=-tilt) @ rot(y=ang * s)).inverted() @ rot(x=-(tilt + lean)) @ rot(
                        y=min(ang * spread, 107) * s) @ m
                L[f"Tail{tag}_{k}"] = m


def blend(a, b, k):
    if k <= 0:
        return a
    if k >= 1:
        return b

    def mx(p, q):
        (lp, rp, _), (lq, rq, _) = p.decompose(), q.decompose()
        return Matrix.Translation(lp.lerp(lq, k)) @ rp.slerp(rq, k).to_matrix().to_4x4()
    one = Matrix()
    return (mx(a[0], b[0]), {n: mx(a[1].get(n, one), b[1].get(n, one)) for n in set(a[1]) | set(b[1])},
            {g_: (a[2][g_][0].lerp(b[2][g_][0], k), mx(a[2][g_][1], b[2][g_][1])) for g_ in a[2]})


def float_pose(f):
    """Flutuando, patas da frente cruzadas; as caudas abrem em sequência a partir de FAN."""
    root = Matrix.Translation((0, 0, .75 + .16 * S(f * .09))) @ about((0, .5, 3.9), rot(x=-13))
    feet = {}
    for leg in LEGS:
        s = 1 if leg[1] == "R" else -1
        feet[leg] = with_body(root, leg, (-s * 1.3, -.75 - .35 * s, 1.55), -20) if leg[0] == "Front" else \
            with_body(root, leg, (0, -.7, 1.35), 25)
    up = keys(f, [(OPEN - 6, 0), (OPEN + 6, 1)])
    L = {"Neck": rot(x=15 - 9 * up), "Head": rot(x=13 - 8 * up)}

    def at(i):
        k = (f - FAN - i * 4.5) / 9
        o = back(k) if k > 0 else 0
        return .16 + .9 * o, 14 - 20 * o, 2.5 * (1 - o)
    fan9(L, at, 1.2, f * .1)
    A["ruff"](L, 2 + 9 * keys(f, [(FAN, 0), (HALO, 1), (S5, .2)]), 2, f * .12)
    return root, L, feet


def sit_pose(f):
    root = Matrix.Translation((0, .3, -1.35)) @ about((0, 3, 3.6), rot(x=-22))
    feet = {}
    for leg in LEGS:
        feet[leg] = (Vector((0, .75 if leg[0] == "Front" else -1.0, 0)), Matrix())
    L = {"Neck": rot(x=9), "Head": rot(x=9 + 1.5 * S(f * .05), z=5 * S(f * .03))}
    fan9(L, lambda i: (.84, -2, 0), 1.8, f * .07)
    A["ruff"](L, 4, 2.5, f * .09)
    return root, L, feet


def gallop_pose(p):
    root = Matrix.Translation((0, 0, .5 + .4 * S(p))) @ about((0, .5, 3.9), rot(x=11 * C(p)))
    feet = {}
    for leg in LEGS:
        q = p + (.35 if leg[1] == "R" else 0) + (0 if leg[0] == "Front" else math.pi * .9)
        feet[leg] = with_body(root, leg, (0, -1.7 * C(q), .8 + .8 * S(q)), 25 * S(q))
    L = {"Neck": rot(x=8 - 6 * C(p)), "Head": rot(x=-6 * C(p))}
    fan9(L, lambda i: (.5, 46, -2), 4, p)
    return root, L, feet


def still(f):
    return idle(f % A["IDLE"])


FOX5 = (S5, 0.0)
SPEED = A["WALK_DIST"] / A["WALK"]


def capture_pose(f):
    """Cena 5: anda até a fruta, cheira, encara, agarra com a cauda, disputa e salta."""
    w = min(max(f - S5, 0), SNIFF - S5)
    base = blend(still(f), walk_pose(w), keys(f, [(S5 - 2, 0), (S5 + 6, 1), (SNIFF - 8, 1), (SNIFF + 2, 0)]))
    root, L, feet = base
    L = dict(L)
    sniff = keys(f, [(SNIFF - 6, 0), (SNIFF + 8, 1), (STARE - 5, 1), (STARE + 5, 0)])
    puff = sniff * S((f - SNIFF) * .8)
    L["Neck"] = L.get("Neck", Matrix()) @ rot(x=50 * sniff, z=-9 * sniff)
    L["Head"] = L.get("Head", Matrix()) @ rot(x=(16 + 3 * puff) * sniff, z=-6 * sniff)
    root = Matrix.Translation((0, -.25 * sniff, -.75 * sniff)) @ root
    if f >= GRAB - 4:  # disputa: as outras oito caudas cada uma no seu ritmo
        k = keys(f, [(GRAB - 4, 0), (GRAB + 8, 1)])
        T = {}
        fan9(T, lambda i: (1.02, -10, 0), 5.5, f * .24, 1.0)
        for n, m in T.items():
            q = L[n].to_quaternion().slerp(m.to_quaternion(), k)
            L[n] = q.to_matrix().to_4x4()
        tug = k * S(f * .5)
        root = root @ Matrix.Translation((0, .22 * tug + .35 * k, -.25 * k))
        L["Neck"] = rot(x=-6 * k + 3 * tug, z=6 * tug)
        L["Head"] = rot(x=5 * k, z=3 * S(f * .31) * k)
        L["Jaw"] = rot(x=10 * k * (1 + S(f * .2)) / 2)
        A["ruff"](L, 14 * k, 6 * k, f * .5)
    return root, L, feet


def tail_whip(P, k, target):
    """A cauda R3 dá a volta pelo lado e alcança a fruta; k = quanto do gesto."""
    pos = P["TailR3_0"].translation.copy()
    to = target - pos
    out = Vector((.95, -.15, .05))
    for i in range(5):
        b = f"TailR3_{i}"
        d = out.lerp((to + Vector((-1.4 * i, 0, 0))).normalized(), min(1, .25 + i * .28)).normalized()
        q = P[b].to_quaternion().slerp(d.to_track_quat("Z", "Y"), k)
        nxt = (REST[b].inverted() @ REST[f"TailR3_{i + 1}"]).translation if i < 4 else Vector((.6, 0, 1.5))
        P[b] = Matrix.Translation(pos) @ q.to_matrix().to_4x4()
        pos = P[b] @ nxt
    return pos


def place(f):
    """(matriz da raposa, poses resolvidas, ponta da cauda que segura a fruta)."""
    tip = None
    if f < S3:
        at, yaw, a = Vector((0, 5.5, 0)), 0, still(f)
        tilt = keys(f, [(270, 0), (286, 1)])
        a[1]["Head"] = rot(y=17 * tilt, x=4 * tilt)
        a[1]["Neck"] = rot(y=5 * tilt)
    elif f < S5:
        at, yaw = Vector((0, 0, 0)), 0
        a = blend(float_pose(f), still(f), keys(f, [(DOWN, 0), (S5 - 4, 1)]))
    elif f < LEAP5:
        at, yaw, a = Vector((0, -SPEED * min(f - S5, SNIFF - S5), 0)), 0, capture_pose(f)
    elif f < FINAL:
        c = min((f - LEAP5) * 1.0, 48)  # clipe do salto, sem a parte do pouso
        u = min(max((c - 10) / 34, 0), 1.25)
        y0 = -SPEED * (SNIFF - S5)
        at, yaw = Vector((0, y0 - 31 * u, 13.5 * math.sin(math.pi * min(u * .62, 1)))), 0
        a = blend(capture_pose(LEAP5), leap_pose(c), keys(f, [(LEAP5, 0), (LEAP5 + 7, 1)]))
    else:
        at, yaw, a = BRANCH, 0, sit_pose(f)
    m = Matrix.Translation(at) @ rot(z=yaw)
    P = A["solve"](*a)
    if GRAB - 6 <= f < LEAP5 + 8:
        k = keys(f, [(GRAB - 6, 0), (GRAB, 1), (LEAP5, 1), (LEAP5 + 8, .2)])
        tip = m @ tail_whip(P, k, m.inverted() @ (FRUIT5 + Vector((0, 0, .8 + .4 * S(f * .5)))))
    return m, P, tip


def apply(P, halo):
    for b in ORDER:
        p = PARENT[b]
        m = (REST[p].inverted() @ REST[b]).inverted() @ (P[p].inverted() @ P[b]) if p else REST[b].inverted() @ P[b]
        loc, q, _ = m.decompose()
        for r in (rig, rig2):
            pb = r.pose.bones[b]
            pb.rotation_mode = "QUATERNION"
            pb.location, pb.rotation_quaternion = loc, q
            if b == "Halo":
                pb.scale = (max(halo, .001),) * 3


# ------------------------------------------------------------------ nove aparições
def flame():
    g = Grid()
    for z in range(0, 14):
        r = 3.4 * math.sin(math.pi * min(1, (z + 1.5) / 14) ** .6)
        for x in range(-4, 5):
            for y in range(-4, 5):
                if math.hypot(x - S(z * .5) * .8, y) <= r:
                    g[(x, y, z)] = "white"
    return g


tints = ("flameA", "flameB", "flameC")
flames, sils = [], []
base = mesh("chama", flame(), .13)


def tinted(ob, me, m):
    ob.data = me
    ob.material_slots[0].link = "OBJECT"
    ob.material_slots[0].material = mats[m]


for i in range(9):
    o = base.copy()
    sc.collection.objects.link(o)
    tinted(o, base.data, tints[i % 3])
    flames.append(mirrored(o))
base.hide_render = True


def freeze(P):
    """Uma malha só com a raposa inteira na pose dada (silhueta)."""
    apply(P, 1)
    rig.matrix_world = Matrix()
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    co, idx, n = [], [], 0
    for o in body:
        ev = o.evaluated_get(dg)
        me = ev.to_mesh()
        c = np.empty(len(me.vertices) * 3, np.float32)
        me.vertices.foreach_get("co", c)
        q = np.empty(len(me.loops), np.int32)
        me.loops.foreach_get("vertex_index", q)
        co.append(c.reshape(-1, 3))
        idx.append(q + n)
        n += len(c) // 3
        ev.to_mesh_clear()
    co, idx = np.vstack(co), np.concatenate(idx)
    me = bpy.data.meshes.new("Cine_sil")
    me.vertices.add(len(co))
    me.vertices.foreach_set("co", co.ravel())
    me.loops.add(len(idx))
    me.loops.foreach_set("vertex_index", idx)
    me.polygons.add(len(idx) // 4)
    me.polygons.foreach_set("loop_start", np.arange(0, len(idx), 4, dtype=np.int32))
    me.materials.append(mats["flameA"])
    me.update()
    return me


NEED3 = START < S4 and STOP > RUN - 5
frames9 = [freeze(A["solve"](*gallop_pose(k / 8 * math.tau))) for k in range(8)] if NEED3 else []
for i in range(9 if NEED3 else 0):
    o = bpy.data.objects.new("Cine_sil", frames9[0])
    sc.collection.objects.link(o)
    tinted(o, frames9[0], tints[i % 3])
    sils.append(mirrored(o))


def ghost(i, f):
    """Posição e direção da aparição i no quadro f."""
    d = f - ORBIT
    th = .0021 * d * d if f < RUN else .0021 * (RUN - ORBIT) ** 2 + .047 * (f - RUN)
    a = i / 9 * math.tau + th
    rad = keys(f, [(RUN - 6, 3.6), (RUN + 16, 16), (JUMP, 16), (BLAST, 1.5)])
    z = 7 * math.sin(math.pi * keys_lin(f, [(JUMP, 0), (BLAST + 4, 1)]) * .8) if f > JUMP else 0
    p = Vector((C(a) * rad, S(a) * rad, z))
    t = Vector((-S(a), C(a), 0)).lerp(Vector((-C(a), -S(a), 0)), keys(f, [(JUMP - 4, 0), (JUMP + 5, 1)]))
    return p, math.atan2(t.x, -t.y)


# ------------------------------------------------------------------ partículas, anéis e flores
bits, rings, blooms = [], [], []
box = {}


def bit(size, color, start, pos, vel, life, grav=0.0, spin=6.0):
    if start > STOP or start + min(life, 60) * 30 < START:
        return
    if color not in box:
        me = bpy.data.meshes.new("Cine_bit")
        me.from_pydata([(x, y, z) for x in (-.5, .5) for y in (-.5, .5) for z in (-.5, .5)], [],
                       [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)])
        me.materials.append(mats[color])
        box[color] = me
    ob = bpy.data.objects.new("Cine_bit", box[color])
    sc.collection.objects.link(ob)
    bits.append((ob, size, start, Vector(pos), Vector(vel), life, grav, spin, rng.uniform(0, 6)))


PINKS = ("leaf", "leaf2", "leaf3", "bloomP", "bloomW")


def ring(start, life, at, r0, r1, color, thick):
    g = Grid()
    for i in range(80):
        a = i / 80 * math.tau
        g[(round(26 * C(a)), round(26 * S(a)), 0)] = color
    rings.append((mesh("anel", g, 1 / 26), start, life, Vector(at), r0, r1, thick))


def unit(r=rng):
    return Vector((r.gauss(0, 1), r.gauss(0, 1), r.gauss(0, 1))).normalized()


for _ in range(40):  # respingo da fruta
    a = rng.uniform(0, math.tau)
    bit(rng.uniform(.15, .4), "fx", SPLASH, FRUIT0, (C(a) * rng.uniform(1, 5), S(a) * rng.uniform(1, 5), rng.uniform(4, 10)),
        1.2, -16)
for k in range(3):
    ring(SPLASH + k * 7, 1.6, (0, 0, .06), .5, 9, "fx", 2)
ring(PETAL, 1.9, (0, 0, .07), .4, 34, "ring", 5)
ring(PETAL + 8, 1.9, (0, 0, .07), .4, 24, "ring", 3)
for _ in range(40):  # brisa do começo, que para
    bit(.3, rng.choice(PINKS[:3]), -90, (rng.uniform(-34, 20), rng.uniform(-10, 40), rng.uniform(5, 18)), (3.2, 0, -.8), 5.4)
for _ in range(260):  # o reflexo se desfaz (dentro do espelho e logo acima)
    p = Vector((rng.uniform(-3, 3), rng.uniform(1.5, 9), -rng.uniform(.5, 11)))
    bit(rng.uniform(.18, .45), rng.choice(PINKS), VANISH + rng.uniform(0, 5), p, unit() * rng.uniform(2, 8) + Vector((0, 0, 3)),
        1.6, 0)
for _ in range(130):  # ventania da cena 3 em diante
    t = rng.uniform(S3, S5 + 150)
    bit(rng.uniform(.18, .4), rng.choice(PINKS), t, (-36, rng.uniform(-16, 34), rng.uniform(1, 18)),
        (rng.uniform(20, 32), rng.uniform(-3, 3), rng.uniform(-1, 2)), 4.5)
for i in range(9):  # rastros das aparições
    for f in range(RUN + 6, BLAST, 3):
        p, _ = ghost(i, f)
        for _ in range(2):
            bit(rng.uniform(.2, .45), rng.choice(("bloomP", "bloomW", "flameB")), f, p + Vector((0, 0, rng.uniform(1, 5))),
                unit() * 1.4 + Vector((0, 0, .8)), 1.0, -1)
for _ in range(170):  # explosão no centro
    bit(rng.uniform(.3, .8), rng.choice(PINKS), BLAST, (0, 0, 4), unit() * rng.uniform(10, 34), 1.8, -4)
for _ in range(330):  # a árvore solta uma tempestade
    a = rng.uniform(0, math.pi)
    p = Vector((C(a) * rng.uniform(4, 17), 11 + rng.uniform(-4, 3), 15 + S(a) * rng.uniform(0, 14)))
    v = Vector((rng.uniform(-9, 9), -rng.uniform(8, 30), rng.uniform(-6, 5)))
    bit(rng.uniform(.22, .55), rng.choice(PINKS), STORM + rng.uniform(0, 34), p, v, 2.4, -3)


def bloom(start, at, size):
    g = Grid()

    def put(a, b, k, c):
        g[(a, b, k)] = {"pink": "bloomP", "white": "bloomW", "gold": "goldG"}.get(c, c)
    F["flower"](g, put, 6, "pink")
    blooms.append((mesh("flor", g, size / 12), start, Vector(at)))


for leg in LEGS:  # uma flor de luz em cada passo
    w0 = REST[f"{leg[0]}Foot{leg[1]}"].translation
    for f in range(S5 + 4, SNIFF - 4):
        u0, u1 = (((k - S5) / A["STEP"] + A["PHASE"][leg]) % 1 for k in (f - 1, f))
        if u1 < u0:
            at = Vector((w0.x, w0.y - .5 - A["STRIDE"] / 2 - SPEED * (f - S5), .08))
            bloom(f, at, 2.4)
            ring(f, .8, at, .3, 3, "ring", 1.2)
for f in range(GRAB, LEAP5, 9):  # ondas de energia da disputa
    ring(f, .9, (0, -4, .1), 2, 24, "ring" if (f // 9) % 2 else "flameB", 7)
for f in range(GRAB, LEAP5):
    if f % 2 == 0:
        a = rng.uniform(0, math.tau)
        bit(rng.uniform(.2, .5), rng.choice(PINKS), f, (C(a) * 6, -3 + S(a) * 6, .3), (C(a) * 5, S(a) * 5, rng.uniform(4, 12)), 1.3, -5)
for _ in range(420):  # ela vira pétalas, que passam pela câmera e cobrem a tela
    p = Vector((rng.uniform(-3, 3), -35 + rng.uniform(-5, 4), 13 + rng.uniform(-3, 4)))
    v = Vector((rng.uniform(-9, 9), rng.uniform(-9, 5), -rng.uniform(4, 17)))
    bit(rng.uniform(.25, .6), rng.choice(PINKS), OVER + rng.uniform(0, 7), p, v, 1.3, -3, 8)
for _ in range(120):  # pétalas na revelação
    bit(rng.uniform(.2, .45), rng.choice(PINKS), FINAL - 90 + rng.uniform(0, 90),
        BRANCH + Vector((rng.uniform(-26, 18), rng.uniform(-14, 12), rng.uniform(6, 24))), (2.4, -.4, -1.6), 9, 0, 2)

# galho gigante da revelação
g = Grid()
g.tube([(-70, 6, -16), (-34, 2, -8), (0, 1, -5), (34, 2, -9), (62, 8, 2)], 5.2, 2.4, [(0, "bark")])
g.tube([(-30, 2, -8), (-46, 6, 14), (-60, 4, 36)], 3.0, .9, [(0, "bark")])
g.tube([(30, 2, -9), (48, 4, 10), (54, 6, 30)], 2.6, .8, [(0, "bark")])
r_ = random.Random(11)
for c in ((-60, 4, 38), (-50, 6, 24), (-68, 8, 20), (54, 6, 32), (62, 8, 14), (46, 4, 18), (-66, 8, -14), (64, 8, 2), (-38, 2, -14),
          (30, 0, -17), (-26, -2, -2), (24, -3, -3), (-14, -2, -14), (15, -2, -15)):
    for _ in range(6):
        g.ball((c[0] + r_.uniform(-8, 8), c[1] + r_.uniform(-6, 6), c[2] + r_.uniform(-6, 6)), r_.uniform(3, 5.5),
               r_.choice(("bloomP", "bloomP", "bloomW", "leaf3")))
for x in range(-7, 8):  # apoio plano para as patas
    for y in range(-9, 13):
        for z in range(-3, 1):
            if math.hypot(x / 7, (y - 1.5) / 9) <= 1:
                g[(x, y, z)] = "bark"
for q in [q for q in g if q[2] > 0 and math.hypot(q[0] / 25, (q[1] - 2) / 16) < 1]:
    del g[q]
branch = mesh("galho", g, .42, BRANCH + Vector((0, 0, -.25)))


# ------------------------------------------------------------------ câmera e quadro
def look(at, to, lens, roll=0.0):
    m = (Vector(to) - Vector(at)).to_track_quat("-Z", "Y").to_matrix().to_4x4()
    sc.camera.matrix_world = Matrix.Translation(at) @ m @ rot(z=roll)
    sc.camera.data.lens = lens


def moon_at(eye, through, size):
    d = (Vector(through) - Vector(eye)).normalized()
    moon.location = Vector(eye) + d * 165
    moon.rotation_euler = d.to_track_quat("Y", "Z").to_euler()
    moon.scale = (size,) * 3


def V(*k):
    return Vector(k)


def camera(f):
    """Devolve (tremor, clarão)."""
    moon.location, moon.rotation_euler, moon.scale = V(34, 160, 62), (0, 0, 0), (1,) * 3
    if f < S2:  # 1) o silêncio
        k = smooth(f / S2)
        look(V(-9 + 7 * k, -21 + 9 * k, 7 - 3.4 * k), V(0, 2 - 1.5 * k, 1.8 - 1.6 * k), 32 + 4 * k)
        return 0, 0
    if f < S3:  # 2) o reflexo: desce, sobe (nada), volta
        up = keys(f, [(UP, 0), (UP + 9, 1), (BACK, 1), (BACK + 8, 0)])
        k = smooth((f - S2) / 26)
        wide = keys(f, [(BACK, 0), (BACK + 1, 1)])
        at = V(-2, -12, 3.6).lerp(V(0, -11 - 3.5 * wide, 5.6 + 1.6 * wide), k)
        low = V(0, .5, .2).lerp(V(0, 2.4, -4.4 - 1.2 * wide), k)
        close = keys(f, [(FULL + 8, 0), (WINK - 8, 1)])
        at, low = at.lerp(V(0, -9.5, 3.4), close), low.lerp(V(0, 3.2, -6.6), close)
        look(at, low.lerp(V(0, 14, 6.5), up), 34 - 3 * wide + 3 * close)
        return .1 * keys(f, [(UP, 0), (UP + 5, 1), (UP + 14, 0)]), 0
    if f < S4:  # 3) gira junto com as aparições
        k = (f - S3) / (S4 - S3)
        a = -math.pi / 2 - .3 + 1.05 * smooth(k)
        d = keys(f, [(S3, 14), (RUN - 8, 16), (RUN + 14, 37), (JUMP, 36), (S4, 30)])
        look(V(C(a) * d, S(a) * d, 2.5 + d * .3), V(0, 0, 1.4 + 1.2 * k), 30)
        return .35 * keys(f, [(JUMP, 0), (BLAST, 1)]), keys_lin(f, [(BLAST - 5, 0), (BLAST + 1, 1), (S4, 1)])
    if f < S5:  # 4) das patas ao rosto; abre para as caudas
        k = smooth((f - S4) / (OPEN - 12 - S4))
        w = keys(f, [(FAN - 6, 0), (FAN + 26, 1)])
        at = V(-3.2 + 1.4 * k, -10.5 - .5 * k, 1.6 + 6.6 * k).lerp(V(0, -29, 6.0), w)
        to = V(0, -2.4, 2.0 + 6.0 * k).lerp(V(0, 2, 8.6), w)
        look(at, to, 38 - 9 * w)
        return .16 * keys(f, [(STORM, 0), (STORM + 5, 1), (STORM + 30, 0)]), keys_lin(f, [(S4, 1), (S4 + 16, 0)]) + \
            .5 * keys_lin(f, [(STORM - 1, 0), (STORM, 1), (STORM + 8, 0)])
    if f < SNIFF:  # 5) os passos
        k = (f - S5) / (SNIFF - S5)
        look(V(-15 + 3 * k, -19 + 1.5 * k, 3.2), V(0, -4.5 - 3 * k, 4.2), 32)
        return 0, 0
    if f < GRAB - 2:  # cheira e encara
        k = keys(f, [(STARE - 4, 0), (STARE + 8, 1)])
        look(V(-10.5, -19, 3.4).lerp(V(.2, -18.5, 5.8), k), V(-.6, -8.6, 3.0).lerp(V(0, -8.5, 7.3), k), 36 + 5 * k)
        return 0, 0
    if f < PULL2:  # disputa vista de trás do jogador
        k = (f - GRAB) / (PULL2 - GRAB)
        look(V(6.5 - 2 * k, -37, 6.8), V(0, -8, 6.0), 32, 2 * S(k * 4))
        return .16, .6 * keys_lin(f, [(GRAB - 1, 0), (GRAB, 1), (GRAB + 6, 0)])
    if f < LEAP5:  # de lado: a linha esticada e o jogador arrastado
        k = (f - PULL2) / (LEAP5 - PULL2)
        look(V(27, -20 + 2 * k, 5.2), V(0, -14, 4.6), 30)
        return .14, 0
    if f < FINAL:  # salta por cima da câmera e se desfaz em pétalas
        at = V(1.5, -37.5, 4.4)
        fly = rig.matrix_world.translation + V(0, -1, 4) if f < OVER else V(0, -36.5, 14)
        look(at, V(0, -8, 6).lerp(fly, keys(f, [(LEAP5 + 6, 0), (LEAP5 + 20, 1)])), 28)
        return .3 * keys(f, [(OVER - 8, 0), (OVER, 1), (OVER + 12, 0)]), keys_lin(f, [(FINAL - 9, 0), (FINAL, 1)])
    k = smooth((f - FINAL) / (END - FINAL))
    at = BRANCH + V(-6 + 6 * k, -37 + 4 * k, .5)
    look(at, BRANCH + V(0, 0, 4.4), 31)
    moon_at(at, BRANCH + V(0, 0, 8.5), 1.55)
    return 0, keys_lin(f, [(FINAL, 1), (FINAL + 12, 0)])


def set_frame(f):
    m, P, tip = place(f)
    rig.matrix_world, rig2.matrix_world = m, FLIP @ m
    apply(P, back((f - HALO) / 14) if S4 <= f and f < HALO + 16 and f >= HALO else 0 if S4 <= f < HALO else 1)
    night = smooth((f - PETAL) / 34)
    bg.inputs[0].default_value = mixc("#8CCBF5", "#2A1C66", night) if f < S3 else F["lin"]("#2A1C66")
    wb.inputs["Base Color"].default_value = mixc("#3FB2E6", "#2B2080", night)
    calm = smooth((f - SPLASH - 14) / (STILL - SPLASH - 14))
    wb.inputs["Alpha"].default_value = .93 - .4 * calm - .28 * night
    for ld, day, dark, c in zip(suns, (3.2, 1.2, .6), (1.5, 1.7, 2.3), ((.85, .8, 1), (1, .88, .97), (.85, .75, 1))):
        ld.energy = day + (dark - day) * night
        ld.color = tuple(1 + (q - 1) * night for q in c)

    # quem aparece
    in_mirror = FULL <= f < VANISH + 1
    real = S4 <= f < OVER or f >= FINAL
    show(body, real)
    show(body2, in_mirror or (real and f < OVER))
    lid = None
    if in_mirror:
        lid = "closed" if f >= WINK + 3 else "half" if f >= WINK else None
    elif S4 <= f < OPEN + 4:
        lid = "closed" if f < OPEN else "half"
    hm = m @ P["Head"]
    only_eyes = EYES <= f < BACK and f % 200 >= 0
    for k_, ob in lid_ob.items():
        ob.matrix_world = hm
        ob.hide_render = not (real and lid == k_)

    # fruta, linha e jogador
    drag = keys(f, [(GRAB, 0), (GRAB + 10, .8), (PULL2 - 6, 1.1), (PULL2 + 24, 2.6)])
    hero.matrix_world = Matrix.Translation((0, -24.5 + drag, DECK)) @ rot(x=-9 * keys(f, [(GRAB, 0), (GRAB + 5, 1)]) + (
        2.5 * S(f * .9) if GRAB < f < LEAP5 else 0))
    hero.hide_render = f >= OVER + 4 or S3 <= f < SNIFF or STARE - 6 <= f < GRAB - 2
    rod = hero.matrix_world @ ROD_TIP
    if f < SPLASH:
        u = f / SPLASH
        pos = V(-2, -16, 9).lerp(FRUIT0, u) + V(0, 0, 4 * S(math.pi * u))
    elif f < S4:
        pos = FRUIT0 + V(0, 0, .1 * S(f * .12) * (1 - calm))
    else:
        pos = FRUIT5.copy()
    if tip is not None:
        pos = pos.lerp(tip, keys(f, [(GRAB - 1, 0), (GRAB + 4, 1)]))
    fruit.location = pos
    fruit.rotation_euler = (.3, .2, f * .15 if f < SPLASH else 3.6)
    fruit.hide_render = f >= LEAP5 + 18 or S4 <= f < DOWN
    line.hide_render = fruit.hide_render or S2 + 6 <= f < S5
    d = pos - rod
    line.matrix_world = Matrix.Translation(rod + d / 2) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4() @ Matrix.Diagonal(
        (.05, .05, d.length, 1))
    dock.hide_render = f >= FINAL

    # água, árvores e pétala solitária
    for w, x, y, ln, ph in waves:
        amp = (1 - calm) * (.6 + .4 * S(f * .13 + ph))
        w.hide_render = amp < .03 or f >= S3
        w.location = (x + .5 * S(f * .05 + ph), y, .03)
        w.scale = (ln * amp, .3, .06)
    for i, t in enumerate(trees):
        t.rotation_euler = (0, .035 * (1 - calm) * S(f * .12 + i), i)
    k = min(max((f - 70) / (PETAL - 70), 0), 1)
    lone.hide_render = not 70 <= f < S3 - 2
    lone.location = V(-2.2 * (1 - k) + .8 * S(k * 9) * (1 - k), -.3, .25 + .75 + 7.5 * (1 - k))
    lone.rotation_euler = (S(k * 11) * .8 * (1 - k), S(k * 8) * .7 * (1 - k), k * 3)
    stars.hide_render = night < .5
    moon.hide_render = night < .75

    # árvore espiritual
    k = (f - GROW) / 46
    big.hide_render = not (GROW <= f < FINAL)
    if k > 0:
        up = max(back(k * .95), .02)
        w_ = max(back((k - .18) / .82), .05) if k > .18 else .05 + .2 * k
        big.scale = (w_, w_, up)

    # aparições
    for i, o in enumerate(flames):
        p, _ = ghost(i, f)
        s = back((f - ORBIT + 8 - i) / 9) if f >= ORBIT - 8 + i else 0
        s *= 1 - smooth((f - RUN) / 10)
        o.hide_render = s < .02 or not S3 <= f < S4
        o.location = p + V(0, 0, .7 + .25 * S(f * .3 + i * 2))
        o.scale = (s, s, s * (1 + .18 * S(f * .9 + i * 1.3)))
        o.rotation_euler = (0, 0, f * .2)
    for i, o in enumerate(sils):
        p, yaw = ghost(i, f)
        s = .55 * back((f - RUN) / 12) if f >= RUN else 0
        o.hide_render = s < .02 or f >= S4
        o.data = frames9[(f // 2 + i * 3) % 8]
        o.matrix_world = Matrix.Translation(p) @ rot(z=math.degrees(yaw)) @ Matrix.Diagonal((max(s, .01),) * 3 + (1,))

    # partículas
    for ob, size, start, p, v, life, grav, spin, ph in bits:
        t = (f - start) / 30
        ob.hide_render = not 0 <= t < life
        if ob.hide_render:
            continue
        travel = (1 - math.exp(-1.5 * t)) / 1.5 if life < 3 else t
        q = p + v * travel + V(.3 * S(t * 2 + ph), 0, grav * t * t / 2 + .3 * C(t * 2.3 + ph))
        k = size * min(1, 3 * (1 - t / life))
        ob.location = q
        ob.rotation_euler = (t * spin + ph, t * spin * .7, ph)
        ob.scale = (k, k, k * .35)
    for ob, start, life, at, r0, r1, thick in rings:
        t = (f - start) / 30 / life
        ob.hide_render = not 0 <= t < 1
        if not ob.hide_render:
            r = r0 + (r1 - r0) * (1 - (1 - t) ** 2)
            ob.location, ob.scale = at, (r, r, thick * (1 - t))
    for ob, start, at in blooms:
        s = back((f - start) / 9) if f >= start else 0
        s *= 1 - smooth((f - start - 70) / 20)
        ob.hide_render = s < .02
        ob.location, ob.scale, ob.rotation_euler = at, (max(s, .01),) * 3, (0, 0, start)
    branch.hide_render = f < FINAL

    shake, flash = camera(f)
    if shake:
        r = random.Random(f)
        sc.camera.location += V(r.uniform(-1, 1), 0, r.uniform(-1, 1)) * shake
    sc.view_settings.exposure = 3.2 * min(flash, 1)
    # reflexos copiam os originais
    bpy.context.view_layer.update()
    for a, b in mirrors:
        b.matrix_world = FLIP @ a.matrix_world
        b.hide_render = a.hide_render or f >= FINAL
        if a in sils:
            b.data = a.data
    for k_, ob in lid_ob.items():  # no espelho os olhos aparecem sozinhos primeiro
        c = next(b for a, b in mirrors if a is ob)
        c.hide_render = not ((k_ == "eyes" and only_eyes) or (lid == k_ and (in_mirror or real)) and f < FINAL)
    water.hide_render = f >= FINAL


g = Grid()
g.box(-2, 2, -1, 1, 0, 0, "leaf")
g.box(-1, 1, -2, 2, 0, 0, "leaf")
g[(0, -3, 0)] = "leaf2"
lone = mirrored(mesh("petala", g, .13))

sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = 1280, 720, SCALE
sc.camera.data.clip_end = 1500
sc.eevee.taa_render_samples = 16
sc.eevee.shadow_pool_size = "1024"
sc.render.image_settings.file_format = "PNG"
os.makedirs(OUT, exist_ok=True)
for f in ([int(k) for k in args[5].split(",")] if len(args) > 5 else range(START, STOP, EVERY)):
    set_frame(f)
    sc.render.filepath = os.path.join(OUT, f"{f:04d}.png")
    bpy.ops.render.render(write_still=True)
print("quadros", START, STOP)
