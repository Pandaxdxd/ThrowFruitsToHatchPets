"""
Base das prévias de cinemática dos Divinos: carrega a raposa e traz materiais, malhas em voxel, lua e curvas.
Usada por divine_fox_cine.py e divine_fox_cine2.py (exec no mesmo espaço de nomes).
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


def keys_lin(t, pts):
    if t <= pts[0][0]:
        return pts[0][1]
    for (a, va), (b, vb) in zip(pts, pts[1:]):
        if t <= b:
            return va + (vb - va) * (t - a) / (b - a)
    return pts[-1][1]


def make_moon():
    g = Grid()
    for x in range(-26, 27):
        for z in range(-26, 27):
            if math.hypot(x, z) <= 25.5:
                crater = any(math.hypot(x - a, z - b) < r for a, b, r in ((-9, 8, 5), (10, -4, 6), (3, 14, 3), (-6, -13, 4)))
                g[(x, 0, z)] = "moon2" if crater else "moon"
    return mesh("lua", g, 1.0)
