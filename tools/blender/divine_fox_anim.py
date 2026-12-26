"""
Animações da Raposa Divina: Fox_Andar e Fox_Parado (loops), Fox_Salto, Fox_Virar e Fox_Uivo (captura). Rode depois de divine_fox.py, com as variáveis dele em FOX.
As pernas usam IK de dois ossos (a pata em apoio não escorrega); caudas, mechas da gola, pingentes e
orelhas são movimento secundário, com atraso em relação ao passo.
"""
import math
import bpy
from mathutils import Matrix, Vector

FPS = 30
STEP = 32              # quadros por ciclo de passos
WALK = 2 * STEP        # o clipe tem dois ciclos: as caudas balançam mais devagar que as pernas
STANCE = .62           # fração do ciclo com a pata no chão
STRIDE = 1.35          # quanto a pata recua em apoio
WALK_DIST = 2 * STRIDE / STANCE  # distância andada por clipe
TAU = 2 * math.pi
S, C = math.sin, math.cos

sc = bpy.data.scenes[FOX["SCENE"]]
rig = next(o for o in sc.objects if o.type == "ARMATURE")
REST = {b.name: b.matrix_local.copy() for b in rig.data.bones}
PARENT = {b.name: (b.parent.name if b.parent else None) for b in rig.data.bones}
ORDER = ["Chest"] + [b.name for b in rig.data.bones["Chest"].children_recursive]
LEGS = [(p, s) for p in ("Front", "Hind") for s in ("R", "L")]
PHASE = {("Hind", "L"): 0.0, ("Front", "L"): .25, ("Hind", "R"): .5, ("Front", "R"): .75}
TOE = {"Front": Vector((0, -.8, -1.05)), "Hind": Vector((0, -1.0, -1.35))}  # do tornozelo à ponta da pata


def rot(x=0.0, y=0.0, z=0.0):
    r = math.radians
    return Matrix.Rotation(r(z), 4, "Z") @ Matrix.Rotation(r(y), 4, "Y") @ Matrix.Rotation(r(x), 4, "X")


def smooth(t):
    t = min(max(t, 0), 1)
    return t * t * (3 - 2 * t)


def basis(d, pole):
    d = d.normalized()
    n = d.cross(pole).normalized()
    return Matrix((d, n, d.cross(n))).transposed()


def solve(root, local, feet):
    """root = deslocamento do peito; local = {osso: rotação}; feet = {perna: (deslocamento, rotação)}."""
    P = {}
    for b in ORDER:
        if b.startswith(("Front", "Hind")):
            continue
        p = PARENT[b]
        P[b] = (P[p] @ (REST[p].inverted() @ REST[b]) if p else root @ REST[b]) @ local.get(b, Matrix())
    for leg in LEGS:
        up, lo, ft = (f"{leg[0]}{k}{leg[1]}" for k in ("Upper", "Lower", "Foot"))
        body = PARENT[up]
        s0, e0, w0 = (REST[k].translation for k in (up, lo, ft))
        sh = P[body] @ REST[body].inverted() @ s0
        off, turn = feet[leg]
        toe = TOE[leg[0]]
        d = w0 + off + toe - turn.to_3x3() @ toe - sh  # gira em torno da ponta da pata
        a, b = (e0 - s0).length, (w0 - e0).length
        solve.over = max(solve.over, d.length - a - b)
        reach = min(d.length, (a + b) * .999)
        pole = e0 - s0.lerp(w0, .5)
        dn = d.normalized()
        aim = root.to_3x3() @ pole  # o joelho acompanha o giro do corpo
        side = (aim - dn * aim.dot(dn)).normalized()
        c = (a * a + reach * reach - b * b) / (2 * reach)
        e = sh + dn * c + side * math.sqrt(max(a * a - c * c, 0))
        wr = sh + dn * reach
        for bone, q, pos in ((up, basis(e - sh, side) @ basis(e0 - s0, pole).transposed(), sh),
                             (lo, basis(wr - e, side) @ basis(w0 - e0, pole).transposed(), e),
                             (ft, turn.to_3x3(), wr)):
            m = (q @ REST[bone].to_3x3()).to_4x4()
            m.translation = pos
            P[bone] = m
    return P


solve.over = -9.0


def tails(L, slow, bounce):
    """Leque de caudas: slow = fase lenta (1 volta por clipe); bounce = tremor extra de cada passo, por fase."""
    for i in range(5):  # caudas: onda que nasce na base e chega atrasada na ponta
        for s, tag in (((1, "C"),) if i == 0 else ((1, f"R{i}"), (-1, f"L{i}"))):
            ph = s * i * .45  # vizinhas quase juntas: o leque ondula sem uma atravessar a outra
            for k in range(5):
                a = slow - ph - .75 * k
                L[f"Tail{tag}_{k}"] = rot(x=(1.2 + .9 * k) * S(a - 1.2) + bounce(ph + .8 * k), y=(2.0 + 1.9 * k) * S(a))


def follow(L, slow, beat, wind):
    """Movimento secundário do andar. beat = fase dos passos do corpo."""
    tails(L, slow, lambda lag: .9 * S(beat - lag))
    for n, (_, _, ang) in FOX["MANE"].items():  # gola: as mechas sobem e caem a cada passo
        front = max(0, C(ang))  # a da frente mexe menos, para não atravessar o peitoral
        low = n[4] == "A"
        amp = (13 if low else 9) * (1 - .75 * front)
        lag = .9 if low else .3
        lift = amp * (.55 + .7 * S(beat - lag - .35 * abs(S(ang)))) + wind * max(0, -C(ang))
        swing = (6 if low else 4) * S(slow * 2 - lag - ang * .5)
        axis = Vector((S(ang), -C(ang), 0)).cross(Vector((0, 0, 1)))
        L[n] = Matrix.Rotation(math.radians(swing), 4, "Z") @ Matrix.Rotation(math.radians(lift), 4, axis)
    for s, tag in ((1, "R"), (-1, "L")):
        for k in (0, 1):
            L[f"Dangle{tag}{k}"] = rot(x=9 * S(slow * 2 - 1 - k * .7), y=s * -5 * (.6 + S(beat - 1.3 - k)))
        L[f"Ear{tag}"] = rot(x=3.5 * S(beat - .9), y=s * 2 * S(slow * 2 - .6))
    L["Halo"] = rot(x=1.2 * S(slow * 2 - 1)) @ Matrix.Translation((0, 0, .07 * S(slow * 2 - 1.6)))


def walk_pose(f):
    t = f / STEP
    feet = {}
    for leg in LEGS:
        u = (t + PHASE[leg]) % 1.0
        if u < STANCE:
            y, z, pitch = -STRIDE / 2 + STRIDE * u / STANCE, 0, 22 * smooth((u - STANCE + .12) / .12)
        else:
            k = (u - STANCE) / (1 - STANCE)
            y = STRIDE / 2 - STRIDE * smooth(k)
            z = .62 * S(math.pi * k) ** 1.2
            pitch = 22 + 20 * S(math.pi * min(1, k * 1.6)) if k < .3 else (22 + 20 * S(math.pi * .48)) * (1 - smooth((k - .3) / .6))
        feet[leg] = (Vector((0, y, z)), rot(x=pitch))
    a = (t + PHASE[("Front", "L")]) * TAU
    beat = 2 * a
    root = Matrix.Translation((.07 * S(a - .6), 0, -.13 + .08 * C(beat)))
    L = {"Chest": rot(x=1.0 * S(beat), y=1.8 * S(a - .6), z=2.2 * S(a)),
         "Waist": rot(x=-.8 * S(beat - .5), z=-2.6 * S(a)), "Hip": rot(y=-2.4 * S(a - .6), z=-1.8 * S(a - .3)),
         "Neck": rot(x=1.8 * S(beat - .7), z=-1.6 * S(a - .3)),
         "Head": rot(x=-1.9 * S(beat - 1.2), y=1.4 * S(a - 1), z=-1.2 * S(a - .8))}
    follow(L, f / WALK * TAU, beat, 5)
    return root, L, feet


IDLE = 120


def idle_pose(f):
    """Parada: só as caudas ondulam, mais devagar que no andar; o corpo fica imóvel."""
    L = {}
    tails(L, f / IDLE * TAU, lambda lag: 0)
    return Matrix(), L, {leg: (Vector(), Matrix()) for leg in LEGS}


def keys(t, pts):
    """Curva suave por pontos (tempo, valor)."""
    if t <= pts[0][0]:
        return pts[0][1]
    for (a, va), (b, vb) in zip(pts, pts[1:]):
        if t <= b:
            return va + (vb - va) * smooth((t - a) / (b - a))
    return pts[-1][1]


def fan(L, at, wave=0.0, phase=0.0):
    """Leque de caudas por parâmetros: at(atraso) -> (abertura, inclinação para trás, curva por gomo)."""
    for i, (ang, tilt, _, _, _) in enumerate(FOX["TAILS"]):
        for s, tag in (((1, "C"),) if i == 0 else ((1, f"R{i}"), (-1, f"L{i}"))):
            for k in range(5):
                spread, lean, bend = at(1.6 * k + .6 * i)
                a = phase - s * i * .5 - .8 * k
                sway = rot(x=bend + wave * (.6 + .3 * k) * S(a - 1), y=wave * (.7 + .5 * k) * S(a))
                if k == 0:
                    open_ = min(ang * spread, 107) * s
                    sway = (rot(x=-tilt) @ rot(y=ang * s)).inverted() @ rot(x=-(tilt + lean)) @ rot(y=open_) @ sway
                L[f"Tail{tag}_{k}"] = sway


def ruff(L, lift, flutter=0.0, phase=0.0, drag=0.0):
    """Gola: lift abre as mechas; drag joga todas para trás (vento de frente)."""
    for n, (_, _, ang) in FOX["MANE"].items():
        front = max(0, C(ang))
        k = (1 if n[4] == "A" else .7) * (1 - .7 * front)
        up = k * (lift + flutter * S(phase + ang * 3))
        axis = Vector((S(ang), -C(ang), 0)).cross(Vector((0, 0, 1)))
        L[n] = rot(x=drag * k, z=flutter * .5 * S(phase * .8 + ang * 2)) @ Matrix.Rotation(math.radians(up), 4, axis)


def about(point, m):
    return Matrix.Translation(point) @ m @ Matrix.Translation(-Vector(point))


def with_body(root, leg, off, turn=0.0):
    """Pata solta no ar: acompanha o corpo."""
    w0 = REST[f"{leg[0]}Foot{leg[1]}"].translation
    toe = TOE[leg[0]]
    return root @ (w0 + Vector(off) + toe) - w0 - toe, root.to_3x3().to_4x4() @ rot(x=turn)


# ------------------------------------------------------------------ captura
LEAP, CATCH, LAND = 74, 30, 52      # salto: morde a isca no quadro 30 e toca o telhado no 52
TURN = 42                           # virada: começa de perfil (90 graus) e termina de frente
HOWL, HOWL_HIT = 126, 30            # uivo: as caudas abrem no quadro 30


def leap_pose(f):
    """O deslocamento pelo ar é de quem toca o clipe; aqui ficam só as poses."""
    pitch = keys(f, [(0, 0), (8, 5), (14, -30), (24, -20), (CATCH, -6), (40, 12), (LAND - 3, 24), (LAND + 1, 9),
                     (LAND + 7, 5), (LEAP, 0)])
    z = keys(f, [(0, 0), (8, -.85), (13, 0), (LAND - 1, 0), (LAND + 4, -1.05), (LAND + 14, -.12), (LEAP, 0)])
    air = keys(f, [(9, 0), (13, 1), (LAND - 2, 1), (LAND, 0)])
    root = Matrix.Translation((0, 0, z)) @ about((0, .5, 3.9), rot(x=pitch))
    fy = keys(f, [(9, 0), (15, -1.7), (CATCH, -.7), (40, -.5), (LAND - 3, -1.3), (LAND, 0)])
    fz = keys(f, [(9, 0), (15, 1.7), (CATCH, 1.5), (40, 1.2), (LAND - 3, .5), (LAND, 0)])
    hy = keys(f, [(9, 0), (15, 1.9), (24, 1.7), (40, -.4), (LAND - 3, -.5), (LAND, 0)])
    hz = keys(f, [(9, 0), (15, .5), (24, 1.0), (40, 1.5), (LAND - 3, 1.2), (LAND, 0)])
    feet = {}
    for leg in LEGS:
        o = .18 * (1 if leg[1] == "R" else -1) * air  # um lado um pouco à frente do outro
        off = (0, fy + o, fz + o) if leg[0] == "Front" else (0, hy + o, hz)
        spin = keys(f, [(9, 0), (15, 40), (40, 25), (LAND - 3, -10), (LAND, 0)])
        a, b = with_body(root, leg, off, spin)
        feet[leg] = (a, b)
        if air < 1:
            feet[leg] = (a * air, b.to_quaternion().slerp(Matrix().to_quaternion(), 1 - air).to_matrix().to_4x4())
    snap = keys(f, [(CATCH - 5, 0), (CATCH, 1), (CATCH + 6, .2), (CATCH + 14, 0)])
    L = {"Neck": rot(x=-.45 * pitch + 10 * snap + keys(f, [(LAND, 0), (LAND + 5, 14), (LEAP, 0)])),
         "Head": rot(x=-.4 * pitch - keys(f, [(16, 0), (CATCH - 4, 16), (CATCH + 1, -6), (CATCH + 9, 0)])
                     - keys(f, [(LAND, 0), (LAND + 5, 8), (LEAP, 0)])),
         "Jaw": rot(x=keys(f, [(15, 0), (CATCH - 5, 34), (CATCH - 1, 36), (CATCH, 3), (CATCH + 3, 0)])),
         "Waist": rot(x=-6 * air * S(f / 10)), "Hip": rot(x=keys(f, [(10, 0), (16, -12), (36, 10), (LAND, 6), (LEAP, 0)]))}
    for s, tag in ((1, "R"), (-1, "L")):
        L["Ear" + tag] = rot(x=-22 * air, y=s * 4 * air)
        for k in (0, 1):
            L[f"Dangle{tag}{k}"] = rot(x=35 * air + 8 * S(f * .3 + k))

    def at(lag):
        g = f - lag
        return (keys(g, [(6, 1), (14, .5), (38, .62), (LAND, .8), (LAND + 8, 1.05), (LEAP, 1)]),
                keys(g, [(4, 0), (13, 58), (26, 40), (LAND - 4, -14), (LAND + 5, 16), (LAND + 14, -4), (LEAP, 0)]),
                keys(g, [(4, 0), (12, -5), (24, -3), (LAND - 4, 4), (LAND + 5, -4), (LEAP, 0)]))
    fan(L, at, 2.2 * keys(f, [(0, 0), (16, 1), (LEAP, 0)]), f * .22)
    ruff(L, 5 * air + keys(f, [(LAND, 0), (LAND + 4, 16), (LEAP, 0)]), 5 * air, f * .5, 14 * air)
    L["Halo"] = Matrix.Translation((0, .25 * air, keys(f, [(8, 0), (14, -.35), (40, .2), (LAND + 4, -.3), (LEAP, 0)])))
    return root, L, feet


def turn_pose(f):
    """A cabeça vira primeiro, depois o corpo gira num pulinho e as caudas chegam atrasadas."""
    yaw = 90 * (1 - keys(f, [(13, 0), (28, 1)]))
    hop = S(math.pi * min(max((f - 13) / 15, 0), 1))
    z = .55 * hop - keys(f, [(4, 0), (12, .3), (15, 0), (27, 0), (31, .42), (TURN, 0)])
    root = Matrix.Translation((0, 0, z)) @ rot(z=yaw)
    feet = {}
    for leg in LEGS:
        w0 = REST[f"{leg[0]}Foot{leg[1]}"].translation
        toe = TOE[leg[0]]
        spin = rot(z=yaw)
        feet[leg] = (spin @ (w0 + toe) - w0 - toe + Vector((0, 0, (.6 if leg[0] == "Front" else .45) * hop)), spin)
    lead = keys(f, [(1, 0), (11, 1), (18, .7), (30, 0)])
    L = {"Neck": rot(z=-34 * lead, x=4 * lead), "Head": rot(z=-32 * lead, y=5 * lead, x=5 * lead),
         "Waist": rot(z=-8 * keys(f, [(12, 0), (19, 1), (30, 0)]))}
    drag = keys(f, [(12, 0), (20, 1), (30, -.35), (TURN, 0)])
    fan(L, lambda lag: (1 - .25 * abs(keys(f - lag, [(12, 0), (20, 1), (32, 0)])), 0, 0), 2, f * .15)
    for n in L:
        if n.startswith("Tail"):
            L[n] = L[n] @ rot(y=7 * drag)
    ruff(L, 14 * hop, 3 * hop, f * .4)
    for s, tag in ((1, "R"), (-1, "L")):
        for k in (0, 1):
            L[f"Dangle{tag}{k}"] = rot(y=-18 * drag)
    return root, L, feet


def howl_pose(f):
    """Encolhe e fecha as caudas; grita para a frente abrindo o leque; termina uivando para o céu."""
    H = HOWL_HIT
    e = keys(f, [(0, 0), (H - 10, -1), (H - 5, -1), (H + 3, 1.12), (H + 8, 1), (100, .95), (HOWL, 0)])
    pre, op = max(-e, 0), max(e, 0)
    sky = keys(f, [(64, 0), (78, 1), (100, 1), (118, 0)])
    hold = keys(f, [(H, 0), (H + 3, 1), (96, .7), (108, 0)])
    shake, shake2 = hold * S(f * 2.35), hold * S(f * 1.7 + 1)
    root = Matrix.Translation((.012 * shake2, .28 * pre - .22 * op, -.62 * pre - .3 * op + .012 * shake))
    feet = {}
    for leg in LEGS:
        s = 1 if leg[1] == "R" else -1
        out = .22 * op if leg[0] == "Front" else .12 * op
        up = .55 * keys(f, [(H - 9, 0), (H - 5, 1), (H, 0)]) if leg == ("Front", "R") else 0
        feet[leg] = (Vector((s * out, -.22 * op if leg[0] == "Front" else 0, up)), rot(z=s * 8 * op))
    L = {"Chest": rot(x=5 * pre - 5 * op), "Hip": rot(x=-3 * pre + 4 * op),
         "Neck": rot(x=20 * pre - 5 * op - 13 * sky + .6 * shake, z=.7 * shake2),
         "Head": rot(x=12 * pre - 2 * op - 24 * sky + 1.0 * shake, y=.9 * shake2),
         "Jaw": rot(x=op * (37 - 9 * sky) + 1.8 * shake)}
    for s, tag in ((1, "R"), (-1, "L")):
        L["Ear" + tag] = rot(x=-10 * pre - 13 * op + 1.5 * shake, y=s * (3 * pre + 9 * op))
        for k in (0, 1):
            L[f"Dangle{tag}{k}"] = rot(x=8 * op * S(f * .5 + k), y=-s * (24 * op + 5 * shake2 - 6 * pre))

    def at(lag):
        g = f - lag * .75
        o = keys(g, [(0, 0), (H - 9, -1), (H - 4, -1), (H + 5, 1.25), (H + 12, .95), (H + 18, 1), (102, 1), (HOWL, 0)])
        p, q = max(-o, 0), max(o, 0)
        return 1 - .62 * p + .1 * q, 26 * p - 15 * q, 3.5 * p - 1.2 * q
    fan(L, at, 1.2 + 2.2 * hold, f / HOWL * TAU * 4)
    ruff(L, -3 * pre + 34 * op, 6 * hold, f * 1.3)
    turn = 360 * keys(f, [(H - 2, 0), (104, 1)])  # o halo dá uma volta inteira
    L["Halo"] = Matrix.Translation((0, 0, -.25 * pre + .45 * op)) @ rot(y=turn)
    return root, L, feet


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
            m = (REST[p].inverted() @ REST[b]).inverted() @ (P[p].inverted() @ P[b]) if p else REST[b].inverted() @ P[b]
            loc, q, _ = m.decompose()
            if b in last and last[b].dot(q) < 0:
                q = -q
            last[b] = q
            pb.rotation_mode = "QUATERNION"
            pb.location, pb.rotation_quaternion = loc, q
            pb.keyframe_insert("location", frame=f + 1, group=b)
            pb.keyframe_insert("rotation_quaternion", frame=f + 1, group=b)
    return act


CLIPS = {"Andar": (WALK, walk_pose, True, 2), "Parado": (IDLE, idle_pose, True, 6),
         "Salto": (LEAP, leap_pose, False, 2), "Virar": (TURN, turn_pose, False, 2), "Uivo": (HOWL, howl_pose, False, 3)}  # nome no jogo: (último quadro, pose, repete, passo da amostra)
if not globals().get("EXPORT"):  # a exportação só usa as poses
    walk = bake("Fox_Andar", WALK, walk_pose)
    idle = bake("Fox_Parado", IDLE, idle_pose)
    for _n, _c, _p, _marks in (("Fox_Salto", LEAP, leap_pose, (("Mordida", CATCH), ("Pouso", LAND))),
                               ("Fox_Virar", TURN, turn_pose, ()),
                               ("Fox_Uivo", HOWL, howl_pose, (("Grito", HOWL_HIT), ("Ceu", 78), ("FimGrito", 104)))):
        solve.over = -9.0
        _act = bake(_n, _c, _p)
        print(_n, "folga da perna:", round(-solve.over, 3))
        for _m, _f in _marks:
            _act.pose_markers.new(_m).frame = _f + 1
    sc.render.fps = FPS


def use(act):
    ad = rig.animation_data
    ad.action = act
    ad.action_slot = act.slots[0]
    sc.frame_start, sc.frame_end = 1, WALK if act == walk else IDLE if act == idle else int(act.frame_range[1])
    sc.frame_set(1)


print("folga da perna:", round(-solve.over, 3))


def low_points():
    """Peças que passam do chão na ação em uso."""
    low = {}
    for f in range(1, sc.frame_end + 1, 2):
        sc.frame_set(f)
        dg = bpy.context.evaluated_depsgraph_get()
        for ob in sc.objects:
            if ob.type == "MESH" and ob.parent == rig:
                low[ob.name] = min(low.get(ob.name, 9), min(v.co.z for v in ob.evaluated_get(dg).data.vertices))
    return {k: round(v, 3) for k, v in low.items() if v < -.03}


def check():
    """Escorregão da pata em apoio e peças abaixo do chão."""
    slip = 0
    speed = WALK_DIST / WALK
    for f in range(WALK):
        A, B = solve(*walk_pose(f)), solve(*walk_pose(f + 1))
        for leg in LEGS:
            u0, u1 = ((k / STEP + PHASE[leg]) % 1 for k in (f, f + 1))
            if u0 < u1 < STANCE - .12:
                n = f"{leg[0]}Foot{leg[1]}"
                slip = max(slip, ((B[n].translation - A[n].translation) - Vector((0, speed, 0))).length)
    print("escorrega por quadro:", round(slip, 4))
    for act in (bpy.data.actions["Fox_Uivo"], idle, walk):
        use(act)
        print(act.name, "abaixo do chão:", low_points())


def preview(path, act, loc, tgt, loops=3, res=1080):
    """Grava o vídeo com um chão quadriculado, que corre na velocidade do passo no andar."""
    q = WALK_DIST / 2
    me = bpy.data.meshes.new("Demo_Chao")
    me.from_pydata([(x * q, y * q, 0) for y in range(-16, 17) for x in range(-16, 17)], [],
                   [(a + b * 33, a + 1 + b * 33, a + 34 + b * 33, a + 33 + b * 33) for b in range(32) for a in range(32)])
    for n, c in (("Demo_FoxA", (.075, .045, .2, 1)), ("Demo_FoxB", (.1, .062, .26, 1))):
        m = bpy.data.materials.get(n) or bpy.data.materials.new(n)
        m.use_nodes = True
        next(x for x in m.node_tree.nodes if x.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = c
        me.materials.append(m)
    me.polygons.foreach_set("material_index", [(a + b) % 2 for b in range(32) for a in range(32)])
    fl = bpy.data.objects.new("Demo_Chao", me)
    sc.collection.objects.link(fl)
    cam, r = sc.camera, sc.render
    old = cam.matrix_world.copy()
    r.resolution_x = r.resolution_y = res
    r.image_settings.media_type = "VIDEO"
    r.image_settings.file_format = "FFMPEG"
    r.ffmpeg.format, r.ffmpeg.codec, r.ffmpeg.constant_rate_factor = "MPEG4", "H264", "HIGH"
    try:
        use(act)
        for fc in act.layers[0].strips[0].channelbag(act.slots[0]).fcurves:
            if not fc.modifiers:
                fc.modifiers.new("CYCLES")
        sc.frame_end *= loops
        if act == walk:
            fl.driver_add("location", 1).driver.expression = f"((frame - 1) % {WALK}) * {WALK_DIST / WALK}"
        cam.location = loc
        cam.rotation_euler = (Vector(tgt) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
        r.filepath = path
        bpy.ops.render.render(animation=True)
    finally:
        bpy.data.objects.remove(fl)
        r.image_settings.media_type = "IMAGE"
        r.image_settings.file_format = "PNG"
        cam.matrix_world = old
        use(act)


if not globals().get("EXPORT"):
    check()
