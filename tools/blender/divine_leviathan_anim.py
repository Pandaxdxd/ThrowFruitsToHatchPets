"""
Animações do Leviatã Divino: Lev_Andar (loop) e Lev_Grito. Rode depois de divine_leviathan.py, na cena
"Leviata_Divino". O corpo é procedural (ondas pela coluna) e as pernas usam IK de dois ossos, então a
pata em apoio não escorrega. Tudo é gravado quadro a quadro nos ossos do "Leviata_Rig".
"""
import math
import bpy
from mathutils import Matrix, Quaternion, Vector

FPS = 30
WALK = 40            # quadros por ciclo (4 passos)
STANCE = 0.64        # fração do ciclo com a pata no chão
STRIDE = 1.5         # quanto a pata recua em apoio
WALK_DIST = STRIDE / STANCE  # distância andada por ciclo
ROAR = 105
ROAR_HIT = 32        # quadro em que a pata bate e o rugido explode
CHEST, HIP, NSEG = 7, 13, 30

sc = bpy.data.scenes["Leviata_Divino"]
rig = next(o for o in sc.objects if o.type == "ARMATURE")
REST = {b.name: b.matrix_local.copy() for b in rig.data.bones}
PARENT = {b.name: (b.parent.name if b.parent else None) for b in rig.data.bones}
ORDER = [b.name for b in rig.data.bones[f"Seg{CHEST:02d}"].children_recursive]
ORDER = [f"Seg{CHEST:02d}"] + ORDER
LEGS = [(p, s) for p in ("Front", "Hind") for s in ("R", "L")]
PHASE = {("Hind", "L"): 0.0, ("Front", "L"): .25, ("Hind", "R"): .5, ("Front", "R"): .75}
S = math.sin
TAU = 2 * math.pi


def rot(x=0.0, y=0.0, z=0.0):
    r = math.radians
    return (Matrix.Rotation(r(z), 4, "Z") @ Matrix.Rotation(r(y), 4, "Y") @ Matrix.Rotation(r(x), 4, "X"))


def smooth(t):
    t = min(max(t, 0), 1)
    return t * t * (3 - 2 * t)


def keys(t, pts):
    """Curva suave por pontos (tempo, valor)."""
    if t <= pts[0][0]:
        return pts[0][1]
    for (a, va), (b, vb) in zip(pts, pts[1:]):
        if t <= b:
            return va + (vb - va) * smooth((t - a) / (b - a))
    return pts[-1][1]


def basis(d, pole):
    d = d.normalized()
    n = d.cross(pole).normalized()
    return Matrix((d, n, d.cross(n))).transposed()


def solve(root, local, feet):
    """root = deslocamento do peito; local = {osso: rotação}; feet = {perna: (deslocamento, rotação)}."""
    P = {}
    chest = ORDER[0]
    P[chest] = root @ REST[chest] @ local.get(chest, Matrix())
    for b in ORDER[1:]:
        if "Upper" in b or "Lower" in b or "Foot" in b:
            continue
        p = PARENT[b]
        P[b] = P[p] @ (REST[p].inverted() @ REST[b]) @ local.get(b, Matrix())
        i = int(b[3:]) if b.startswith("Seg") else 0
        if CHEST < i < 24:  # a parte deitada da cauda acompanha a altura do chão
            nx = seg(i + 1)
            rel = REST[b].inverted() @ REST[nx]
            err = (P[b] @ rel).translation.z - REST[nx].translation.z
            want = .7 * (P[b].translation.z - REST[b].translation.z)
            P[b] = P[b] @ Matrix.Rotation(math.asin((want - err) / rel.translation.length), 4, "X")
    for leg in LEGS:
        up, lo, ft = (f"{leg[0]}{k}{leg[1]}" for k in ("Upper", "Lower", "Foot"))
        body = PARENT[up]
        delta = P[body] @ REST[body].inverted()
        s0, e0, w0 = (REST[k].translation for k in (up, lo, ft))
        sh = delta @ s0
        off, turn = feet[leg]
        w = w0 + off
        a, b = (e0 - s0).length, (w0 - e0).length
        d = w - sh
        reach = min(d.length, (a + b) * .998)
        if d.length > a + b:
            solve.over = max(solve.over, d.length - a - b)
        pole = e0 - s0.lerp(w0, .5)
        dn = d.normalized()
        side = (pole - dn * pole.dot(dn)).normalized()
        c = (a * a + reach * reach - b * b) / (2 * reach)
        e = sh + dn * c + side * math.sqrt(max(a * a - c * c, 0))
        wr = sh + dn * reach
        q1 = basis(e - sh, side) @ basis(e0 - s0, pole).transposed()
        q2 = basis(wr - e, side) @ basis(w0 - e0, pole).transposed()
        for bone, q, pos in ((up, q1, sh), (lo, q2, e)):
            m = (q @ REST[bone].to_3x3()).to_4x4()
            m.translation = pos
            P[bone] = m
        m = (turn.to_3x3() @ REST[ft].to_3x3()).to_4x4()
        m.translation = wr
        P[ft] = m
    return P


solve.over = 0.0


def bake(name, count, pose):
    old = bpy.data.actions.get(name)
    if old:
        bpy.data.actions.remove(old)
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    rig.animation_data_create().action = act
    last = {}
    for f in range(count + 1):
        P = solve(*pose(f))
        for b in ORDER:
            pb, p = rig.pose.bones[b], PARENT[b]
            if p:
                m = (REST[p].inverted() @ REST[b]).inverted() @ (P[p].inverted() @ P[b])
            else:
                m = REST[b].inverted() @ P[b]
            loc, q, _ = m.decompose()
            if b in last and last[b].dot(q) < 0:
                q = -q
            last[b] = q
            pb.rotation_mode = "QUATERNION"
            pb.location, pb.rotation_quaternion = loc, q
            pb.keyframe_insert("location", frame=f + 1, group=b)
            pb.keyframe_insert("rotation_quaternion", frame=f + 1, group=b)
    return act


def seg(i):
    return f"Seg{i:02d}"


# ------------------------------------------------------------------ andar
def walk_pose(f):
    t = (f / WALK) % 1.0
    feet = {}
    for leg in LEGS:
        u = (t + PHASE[leg]) % 1.0
        if u < STANCE:
            y, z, pitch = -STRIDE / 2 + STRIDE * u / STANCE, 0, 0
        else:
            k = (u - STANCE) / (1 - STANCE)
            y = STRIDE / 2 - STRIDE * smooth(k)
            z = .85 * S(math.pi * k) ** 1.2
            pitch = 24 * S(math.pi * k) ** 1.5 * (1 - 1.5 * k)
        feet[leg] = (Vector((0, y, z)), rot(x=pitch))
    # peito: dois balanços por ciclo, peso vai para o lado apoiado
    front = (t + PHASE[("Front", "L")]) * TAU
    root = Matrix.Translation((.10 * S(front - .6), 0, -.10 + .07 * math.cos(2 * front)))
    L = {seg(CHEST): rot(x=1.2 * S(2 * front), y=2.2 * S(front - .6), z=2.5 * S(front))}
    for i in range(CHEST):  # pescoço em onda, contra o peito
        k = (CHEST - i) / CHEST
        L[seg(i)] = rot(x=1.3 * S(2 * front - 1.8 * k), z=-1.9 * S(front - 1.4 * k))
    for i in range(CHEST + 1, NSEG):  # onda de serpente que cresce até a cauda
        k = (i - CHEST) / (NSEG - CHEST)
        amp = 1.3 + 4.6 * k ** 1.3
        L[seg(i)] = rot(z=amp * S(front - .42 * (i - CHEST)), x=.5 * k * S(2 * front - .4 * i))
    L["Head"] = rot(x=2.4 * S(2 * front - 2.4), y=2.0 * S(front - 1.2), z=5.5 * S(front - 1.5) * .5)
    L["Jaw"] = rot(x=-12 + 2.5 * S(2 * front - 1))
    flap = S(2 * front - .8)
    L["WingR"] = rot(y=-5 * flap, z=5 + 4 * flap)
    L["WingL"] = rot(y=5 * flap, z=-5 - 4 * flap)
    L["Fluke"] = rot(x=9 * S(front - .42 * 24), z=5 * S(front - .42 * 25))
    L["Halo"] = rot(x=1.5 * S(front - 1)) @ Matrix.Translation((0, 0, .08 * S(2 * front - 1.4)))
    return root, L, feet


# ------------------------------------------------------------------ grito
def roar_pose(f):
    H = ROAR_HIT
    # -1 = encolhido (preparo), +1 = rugido aberto
    e = keys(f, [(0, 0), (H - 8, -1), (H - 5, -1), (H + 3, 1.1), (H + 8, 1), (80, .95), (ROAR, 0)])
    pre, op = max(-e, 0), max(e, 0)
    hold = keys(f, [(H, 0), (H + 3, 1), (74, .8), (86, 0)])
    shake = hold * S(f * 2.35)
    shake2 = hold * S(f * 1.7 + 1)
    slow = S(f / ROAR * TAU * 2)
    feet = {leg: (Vector(), Matrix()) for leg in LEGS}
    lift = keys(f, [(8, 0), (H - 8, 1), (H - 5, 1), (H, 0)])
    if f >= H:
        lift = 0
    feet[("Front", "R")] = (Vector((0, -.45 * lift, 1.0 * lift)), rot(x=16 * lift))
    root = Matrix.Translation((-.12 * lift + .012 * shake, .16 * pre - .28 * op,
                               -.16 * pre + .10 * op + .014 * shake2 - .10 * keys(f, [(H - 2, 0), (H + 1, 1), (H + 7, 0)])))
    L = {seg(CHEST): rot(x=3.5 * pre - 3.0 * op, y=2.5 * lift)}
    for i in range(CHEST):
        k = (CHEST - i) / CHEST  # 0 = base do pescoço, 1 = cabeça
        x = pre * (-8.0 if k < .6 else 9.0) + op * (4.4 if k < .55 else -6.0)
        L[seg(i)] = rot(x=x + .5 * shake * k, z=.35 * shake2 * k + op * 1.6 * S(f * .11) * k)
    L["Head"] = rot(x=11 * pre - 8 * op + 1.1 * shake, y=1.6 * shake2, z=op * 4 * S(f * .11 + .5))
    L["Jaw"] = rot(x=-20 * pre + 21 * op - 9 * (1 - min(abs(e), 1)) + 1.6 * shake)
    for s, tag in ((1, "R"), (-1, "L")):  # asas fecham e abrem com força
        L["Wing" + tag] = rot(y=s * (10 * pre - 20 * op + 1.8 * shake), z=s * (30 * pre - 16 * op))
    for i in range(CHEST + 1, NSEG):
        k = (i - CHEST) / (NSEG - CHEST)
        lash = keys(f - 5 * k, [(0, 0), (H - 7, -1), (H + 7, 1), (H + 22, -.6), (H + 38, .4), (ROAR - 6, 0)])
        L[seg(i)] = rot(z=3.4 * k ** 1.2 * lash + .6 * k * S(f / ROAR * TAU * 3 - .4 * i) * hold,
                        x=-1.6 * max(k - .62, 0) * op)
    L["Fluke"] = rot(x=-16 * op + 10 * pre + 3 * shake)
    L["Halo"] = rot(x=2 * slow * hold) @ Matrix.Translation((0, 0, .1 * pre + .28 * op))
    return root, L, feet


# ------------------------------------------------------------------ pesca: emergir e morder
RISE, BITE, BITE_HIT = 54, 74, 30


def swim_feet(root):
    """Patas soltas na água: acompanham o corpo em vez de ficar presas no chão."""
    return {leg: (root.translation + Vector((0, .35 if leg[0] == "Hind" else .2, .15)), rot(x=28)) for leg in LEGS}


def rise_pose(f):
    # up = pescoço esticado para o céu; burst = asas abrindo no auge; look = encara a presa lá embaixo
    up = keys(f, [(0, 1), (20, 1), (38, -.12), (46, 0)])
    burst = keys(f, [(14, 0), (24, 1.15), (32, 1)])
    look = keys(f, [(24, 0), (44, 1)])
    sway = S(f * .16)
    root = Matrix.Translation((0, .25 * up, .06 * S(f * .2)))
    L = {seg(CHEST): rot(x=-9 * up)}
    for i in range(CHEST):
        k = (CHEST - i) / CHEST
        L[seg(i)] = rot(x=-6.5 * up + look * (-1.5 if k < .55 else 3.5), z=1.2 * sway * k * look)
    L["Head"] = rot(x=-24 * up + 12 * look, z=2 * sway * look)
    L["Jaw"] = rot(x=8 * up - 8 * look + 6 * burst * (1 - look))
    for s, tag in ((1, "R"), (-1, "L")):
        flap = S((f - 14) * .42) * keys(f, [(14, 0), (22, 1), (46, .25)])
        L["Wing" + tag] = rot(y=s * (26 * (1 - burst) - 18 * burst + 10 * flap), z=s * (42 * (1 - burst) - 12 * burst))
    for i in range(CHEST + 1, NSEG):
        k = (i - CHEST) / (NSEG - CHEST)
        L[seg(i)] = rot(z=(1.2 + 2.4 * k) * S(f * .2 - .4 * (i - CHEST)))
    L["Halo"] = Matrix.Translation((0, 0, -.5 * (1 - burst)))
    return root, L, swim_feet(root)


def bite_pose(f):
    H = BITE_HIT
    wind = keys(f, [(0, 0), (H - 8, 1), (H - 5, 1.05), (H, 0)])
    lunge = keys(f, [(H - 5, 0), (H, 1.06), (H + 5, 1)])
    opened = keys(f, [(4, 0), (H - 10, 1), (H - 2, 1.1), (H, 0)])
    shut = keys(f, [(H - 2, 0), (H, 1)])
    tug = keys(f, [(H + 8, 0), (H + 16, 1)])
    side, jerk = S((f - H) * TAU / 22), S((f - H) * TAU / 11)
    root = Matrix.Translation((.12 * tug * side, .5 * wind - 1.5 * lunge + .25 * tug * jerk,
                               .35 * wind - 1.15 * lunge + .1 * tug * jerk))
    L = {seg(CHEST): rot(x=-7 * wind + 9 * lunge, z=2 * tug * side)}
    for i in range(CHEST):
        k = (CHEST - i) / CHEST
        rest = -1.5 if k < .55 else 3.5  # começa na pose final do emergir
        x = rest * (1 - max(wind, lunge) if max(wind, lunge) < 1 else 0)
        x += wind * (-6.5 if k < .55 else 3.0) + lunge * (8.5 if k < .55 else -1.5)
        L[seg(i)] = rot(x=x + .9 * tug * jerk, z=3.2 * tug * side * k)
    L["Head"] = rot(x=12 * (1 - min(1, max(wind, lunge))) - 14 * wind - 9 * lunge + 3 * tug * jerk,
                    y=7 * tug * side, z=5 * tug * side)
    L["Jaw"] = rot(x=-8 * (1 - opened) + 22 * opened - 13 * shut + 1.5 * tug * jerk)
    for s, tag in ((1, "R"), (-1, "L")):
        L["Wing" + tag] = rot(y=s * (-18 - 14 * wind + 30 * lunge - 8 * tug * jerk), z=s * (-12 + 24 * lunge))
    for i in range(CHEST + 1, NSEG):
        k = (i - CHEST) / (NSEG - CHEST)
        L[seg(i)] = rot(z=(1.2 + 2.4 * k) * S(f * .26 - .4 * (i - CHEST)), x=-1.2 * max(k - .62, 0) * lunge)
    L["Halo"] = Matrix.Translation((0, 0, .15 * wind))
    return root, L, swim_feet(root)


IDLE = 90


def idle_pose(f):
    """Parado: respira, a cabeça observa em volta e a cauda balança; as patas ficam no lugar."""
    a = f / IDLE * TAU
    feet = {leg: (Vector(), Matrix()) for leg in LEGS}
    root = Matrix.Translation((0, 0, -.06 + .05 * S(a)))
    L = {seg(CHEST): rot(x=.8 * S(a))}
    for i in range(CHEST):
        k = (CHEST - i) / CHEST
        L[seg(i)] = rot(x=.8 * S(a - k), z=1.3 * S(a - k) * k)
    L["Head"] = rot(x=1.5 * S(a - 1.4), z=4 * S(a - 1.2))
    L["Jaw"] = rot(x=-14 + 2 * S(a - .8))
    for s, tag in ((1, "R"), (-1, "L")):
        L["Wing" + tag] = rot(y=-s * 4 * S(a - .5), z=s * (6 + 3 * S(a - .5)))
    for i in range(CHEST + 1, NSEG):
        k = (i - CHEST) / (NSEG - CHEST)
        L[seg(i)] = rot(z=2.2 * k ** 1.3 * S(a - .3 * (i - CHEST)))
    L["Halo"] = Matrix.Translation((0, 0, .1 * S(a - 1)))
    return root, L, feet


# nome no jogo: (último quadro, pose, repete, passo da amostra)
CLIPS = {"Andar": (WALK, walk_pose, True, 2), "Grito": (ROAR, roar_pose, False, 2),
         "Parado": (IDLE, idle_pose, True, 3),
         "Emergir": (RISE, rise_pose, False, 2), "Morder": (BITE, bite_pose, False, 1)}

walk = bake("Lev_Andar", WALK, walk_pose)
over_walk, solve.over = solve.over, 0.0
roar = bake("Lev_Grito", ROAR, roar_pose)
rise = bake("Lev_Emergir", RISE, rise_pose)
bite = bake("Lev_Morder", BITE, bite_pose)
for act, marks in ((roar, (("Prepara", 1), ("PataBate", ROAR_HIT + 1), ("Rugido", ROAR_HIT + 2), ("FimRugido", 82))),):
    for n, fr in marks:
        act.pose_markers.new(n).frame = fr
sc.render.fps = FPS
print("esticou além da perna: andar", round(over_walk, 3), "grito", round(solve.over, 3))


def use(act):
    ad = rig.animation_data
    ad.action = act
    if hasattr(ad, "action_slot") and act.slots:
        ad.action_slot = act.slots[0]
    sc.frame_start, sc.frame_end = (1, WALK if act == walk else int(act.frame_range[1]))
    sc.frame_set(1)


def floor_check(act):
    """Menor altura de cada pata/corpo e escorregão da pata em apoio."""
    use(act)
    low, slip, prev = {}, 0, {}
    for f in range(sc.frame_start, sc.frame_end + 1):
        sc.frame_set(f)
        dg = bpy.context.evaluated_depsgraph_get()
        for ob in sc.objects:
            if ob.type == "MESH" and ob.name.startswith("Lev_") and ob.parent == rig:
                me = ob.evaluated_get(dg).data
                z = min(v.co.z for v in me.vertices)
                if z < low.get(ob.name, (9,))[0]:
                    low[ob.name] = (round(z, 3), f)
        for leg in LEGS:
            p = rig.pose.bones[f"{leg[0]}Foot{leg[1]}"].matrix.translation.copy()
            if leg in prev and abs(p.z - .55) < 1e-3 and abs(prev[leg].z - .55) < 1e-3:
                step = WALK_DIST / WALK if act == walk else 0
                slip = max(slip, abs((p - prev[leg]).y - step))
            prev[leg] = p
    print(act.name, "escorrega por quadro:", round(slip, 4), "abaixo do chão:",
          {k: v for k, v in low.items() if v[0] < -.03})


floor_check(roar)
floor_check(walk)


def preview(folder):
    """Grava andar.mp4 e grito.mp4 com um chão quadriculado (que corre na velocidade do passo)."""
    q = WALK_DIST / 2
    me = bpy.data.meshes.new("Demo_Chao")
    me.from_pydata([(x * q, y * q, 0) for y in range(-14, 19) for x in range(-16, 17)], [],
                   [(a + b * 33, a + 1 + b * 33, a + 34 + b * 33, a + 33 + b * 33) for b in range(32) for a in range(32)])
    for n, c in (("Demo_A", (.045, .11, .24, 1)), ("Demo_B", (.06, .15, .31, 1))):
        m = bpy.data.materials.get(n) or bpy.data.materials.new(n)
        m.use_nodes = True
        next(x for x in m.node_tree.nodes if x.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = c
        me.materials.append(m)
    me.polygons.foreach_set("material_index", [(a + b) % 2 for b in range(32) for a in range(32)])
    fl = bpy.data.objects.new("Demo_Chao", me)
    sc.collection.objects.link(fl)
    cam, r = sc.camera, sc.render
    r.resolution_x, r.resolution_y = 1080, 1080
    sc.eevee.taa_render_samples = 32
    r.image_settings.media_type = "VIDEO"
    r.image_settings.file_format = "FFMPEG"
    r.ffmpeg.format, r.ffmpeg.codec = "MPEG4", "H264"
    r.ffmpeg.constant_rate_factor = "HIGH"

    def aim(loc, tgt):
        cam.location = loc
        cam.rotation_euler = (Vector(tgt) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()

    try:
        for act, name, loops, loc, tgt in ((walk, "andar", 5, (-15, -15, 7.5), (-.9, .9, 4.6)),
                                           (roar, "grito", 1, (-10, -19, 5.5), (-.8, .4, 5.3))):
            use(act)
            if act == walk:
                for fc in act.layers[0].strips[0].channelbag(act.slots[0]).fcurves:
                    fc.modifiers.new("CYCLES")
                    for k in fc.keyframe_points:
                        k.interpolation = "LINEAR"
                sc.frame_end = WALK * loops
                d = fl.driver_add("location", 1).driver
                d.expression = f"((frame - 1) % {WALK}) * {WALK_DIST / WALK}"
            else:
                fl.driver_remove("location", 1)
                fl.location.y = 0
            aim(loc, tgt)
            r.filepath = folder + "\\leviata_" + name + ".mp4"
            bpy.ops.render.render(animation=True)
    finally:
        bpy.data.objects.remove(fl)
        r.image_settings.media_type = "IMAGE"
        r.image_settings.file_format = "PNG"
        aim((-10, -19, 6.2), (-.8, 1.2, 5.0))
        use(walk)
