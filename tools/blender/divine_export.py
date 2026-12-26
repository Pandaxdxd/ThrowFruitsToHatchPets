"""
Exporta um pet Divino para o Roblox: malhas coloridas (atlas de cores) + 2 de Neon, com esqueleto.
Rode num Blender separado:
  blender.exe --background --python tools/blender/divine_export.py -- leviata|raposa
Saída em assets/characters/divine/: <pet>.glb, <pet>_atlas.png e <pet>_anim.json.
"""
import json
import math
import os
import sys
import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.abspath(os.path.join(HERE, "..", "..", "assets", "characters", "divine"))


def leviata_group(name):
    front = {f"Seg{i:02d}" for i in range(9)} | {"ChestGem", "Halo", "WingL", "WingR"}
    if name in ("Head", "Jaw"):
        return "Cabeca"
    return "Frente" if name in front or name.startswith("Front") else "Corpo"


def raposa_group(name):
    if name.startswith("Tail"):  # C = centro, L/R = lados
        return "Caudas" + name[4]
    if name.startswith(("Mane", "Dangle")):
        return "Gola"
    return "Cabeca" if name in ("Head", "Jaw", "EarL", "EarR", "Fangs", "FangsLow", "Halo") else "Corpo"


PETS = {  # poses: (clipe, quadros) em que se testa o que aparece
    "leviata": {"files": ("divine_leviathan.py", "divine_leviathan_anim.py"), "rig": "LeviataRig",
                "atlas": "LeviataAtlas", "group": leviata_group,
                "poses": (("Andar", (0, 10, 20, 30)), ("Grito", (25, 35, 55)))},
    "raposa": {"files": ("divine_fox.py", "divine_fox_anim.py"), "rig": "RaposaRig",
               "atlas": "RaposaAtlas", "group": raposa_group,
               "poses": (("Andar", (0, 16, 32, 48)), ("Salto", (15, 28, 50)), ("Uivo", (24, 40, 85)))},
}
NAME = sys.argv[sys.argv.index("--") + 1]
PET = PETS[NAME]
M = {"__name__": "pet", "FOX_DIR": HERE, "EXPORT": True}
M["FOX"] = M
for f in PET["files"]:
    p = os.path.join(HERE, f)
    exec(compile(open(p, encoding="utf-8").read(), p, "exec"), M)
VOX, PALETTE, Grid = M["VOX"], M["PALETTE"], M["Grid"]
NEON = {"glow", "eye"}
ATLAS, PX, PAD, SW = 1024, 4, 2, 32
parts = M["assemble"]()
REST = M["REST"]

# ---------------------------------------------------------------- retângulos (cor única ou padrão)
quads = []  # (peça, cantos locais, cor | matriz de cores)


def rects(cells, key):
    cells = dict(cells)
    for (a, b) in sorted(cells):
        if (a, b) not in cells:
            continue
        c, w, h = key(cells[(a, b)]), 1, 1
        while (a, b + w) in cells and key(cells[(a, b + w)]) == c:
            w += 1
        while all((a + h, b + k) in cells and key(cells[(a + h, b + k)]) == c for k in range(w)):
            h += 1
        yield a, b, h, w, [[cells.pop((a + i, b + k)) for k in range(w)] for i in range(h)]


for pi, (_, _, _, g) in enumerate(parts):
    for ax in range(3):
        u, v = (ax + 1) % 3, (ax + 2) % 3
        for sgn in (1, -1):
            layers = {}
            for p, c in g.items():
                q = list(p)
                q[ax] += sgn
                if tuple(q) not in g:
                    layers.setdefault(p[ax], {})[(p[u], p[v])] = c
            for lv, cells in layers.items():
                def corners(a, b, h, w):
                    out = []
                    for da, db in ((0, 0), (h, 0), (h, w), (0, w)):
                        q = [0, 0, 0]
                        q[ax], q[u], q[v] = lv + (sgn > 0), a + da, b + db
                        out.append(Vector(((k - .5) * VOX for k in q)))
                    return out if sgn > 0 else out[::-1]
                for a, b, h, w, col in rects(cells, lambda c: c if c in NEON else 0):
                    sub = list(rects({(i, k): col[i][k] for i in range(h) for k in range(w)}, lambda c: c))
                    if len(sub) <= 2:
                        for sa, sb, sh, sw, sc_ in sub:
                            quads.append((pi, corners(a + sa, b + sb, sh, sw), sc_[0][0]))
                    else:
                        quads.append((pi, corners(a, b, h, w), (col, sgn > 0)))
print("retangulos", len(quads), "tris", 2 * len(quads))

# ---------------------------------------------------------------- tira o que nunca aparece
dirs = []
for i in range(56):
    z = 1 - 2 * (i + .5) / 56
    if z > -.45:
        r, t = math.sqrt(1 - z * z), i * math.pi * (3 - math.sqrt(5))
        dirs.append(Vector((r * math.cos(t), r * math.sin(t), z)))
poses = [{b: REST[b] for b in REST}]
poses += [M["solve"](*M["CLIPS"][c][1](f)) for c, fs in PET["poses"] for f in fs]
seen = [False] * len(quads)
for P in poses:
    mats = [P[n] @ REST[n].inverted() @ m for n, _, m, _ in parts]
    vs, fs = [], []
    for pi, cs, _ in quads:
        fs.append(tuple(range(len(vs), len(vs) + 4)))
        vs += [mats[pi] @ c for c in cs]
    tree = BVHTree.FromPolygons(vs, fs)
    for qi, f in enumerate(fs):
        if seen[qi]:
            continue
        a, b, c, d = (vs[k] for k in f)
        n = (b - a).cross(d - a).normalized()
        mid = (a + c) / 2
        for p in [mid] + [mid.lerp(k, .85) for k in (a, b, c, d)]:
            p = p + n * .004
            if any(dv.dot(n) > .05 and tree.ray_cast(p, dv)[0] is None for dv in dirs):
                seen[qi] = True
                break
quads = [q for q, s in zip(quads, seen) if s]
print("visiveis", len(quads), "tris", 2 * len(quads))

# ---------------------------------------------------------------- atlas
img = np.zeros((ATLAS, ATLAS, 3), np.float32)
rgb = {k: [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)] for k, (h, _) in PALETTE.items()}
swatch = {}
for i, k in enumerate(PALETTE):
    img[0:SW, i * SW:(i + 1) * SW] = rgb[k]
    swatch[k] = ((i + .5) * SW / ATLAS, .5 * SW / ATLAS)
cache, todo = {}, {}
for _, _, c in quads:
    if not isinstance(c, str):
        todo[json.dumps(c[0])] = c[0]
x, y, row = 0, SW + 2, 0
for key, col in sorted(todo.items(), key=lambda t: (-len(t[1]), t[0])):
    h, w = len(col) * PX, len(col[0]) * PX
    if x + w + 2 * PAD > ATLAS:
        x, y, row = 0, y + row, 0
    assert y + h + 2 * PAD <= ATLAS, "atlas cheio"
    tile = np.array([[rgb[c] for c in r] for r in col], np.float32).repeat(PX, 0).repeat(PX, 1)
    img[y:y + h + 2 * PAD, x:x + w + 2 * PAD] = np.pad(tile, ((PAD, PAD), (PAD, PAD), (0, 0)), "edge")
    cache[key] = (x + PAD, y + PAD, w, h)
    x, row = x + w + 2 * PAD, max(row, h + 2 * PAD)
print("atlas: padroes", len(todo), "altura usada", y + row)
im = bpy.data.images.new(PET["atlas"], ATLAS, ATLAS)
im.pixels.foreach_set(np.dstack([img, np.ones((ATLAS, ATLAS, 1), np.float32)]).ravel())
im.filepath_raw, im.file_format = os.path.join(OUT, NAME + "_atlas.png"), "PNG"
im.save()

# ---------------------------------------------------------------- malhas com pesos
sc = bpy.data.scenes.new("Export")
bpy.context.window.scene = sc
arm = bpy.data.armatures.new(PET["rig"])
rig = bpy.data.objects.new(PET["rig"], arm)
sc.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")
root = arm.edit_bones.new("Root")
root.head, root.tail = (0, 0, 0), (0, .5, 0)
for n, _, m, _ in parts:
    b = arm.edit_bones.new(n)
    b.head = m.translation
    b.tail = m.translation + Vector((0, .5, 0))
for n, par, _, _ in parts:
    arm.edit_bones[n].parent = arm.edit_bones[par] if par else root
bpy.ops.object.mode_set(mode="OBJECT")


def group(name, c):
    if c in NEON:
        return "Neon_Olhos" if c == "eye" else "Neon_Luz"
    return PET["group"](name)


tex = bpy.data.materials.new("Atlas")
tex.use_nodes = True
nt = tex.node_tree
bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
tn = nt.nodes.new("ShaderNodeTexImage")
tn.image = im
nt.links.new(tn.outputs["Color"], bsdf.inputs["Base Color"])
groups = {}
for q in quads:
    groups.setdefault(group(parts[q[0]][0], q[2] if isinstance(q[2], str) else ""), []).append(q)
objs = [rig]
for gname, qs in sorted(groups.items()):
    vs, fs, uv, own = [], [], [], {}
    for pi, cs, c in qs:
        n, _, m, _ = parts[pi]
        k = len(vs)
        fs.append((k, k + 1, k + 2, k + 3))
        vs += [m @ p for p in cs]
        own.setdefault(n, []).extend(range(k, k + 4))
        if isinstance(c, str):
            uv += [swatch[c]] * 4
        else:
            x0, y0, w, h = cache[json.dumps(c[0])]
            # cantos: (0,0) (h,0) (h,w) (0,w) = (linha, coluna) do padrão
            pts = [(x0, y0), (x0, y0 + h), (x0 + w, y0 + h), (x0 + w, y0)]
            uv += [(px / ATLAS, py / ATLAS) for px, py in (pts if c[1] else pts[::-1])]
    me = bpy.data.meshes.new(gname)
    me.from_pydata(vs, [], fs)
    me.uv_layers.new(name="UVMap").data.foreach_set("uv", [k for p in uv for k in p])
    if gname.startswith("Neon"):
        mt = bpy.data.materials.new(gname)
        mt.use_nodes = True
        next(n for n in mt.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs[
            "Base Color"].default_value = M["lin"](PALETTE["eye" if "Olhos" in gname else "glow"][0])
        me.materials.append(mt)
    else:
        me.materials.append(tex)
    me.update()
    ob = bpy.data.objects.new(gname, me)
    sc.collection.objects.link(ob)
    ob.parent = rig
    for n, ids in own.items():
        ob.vertex_groups.new(name=n).add(ids, 1, "REPLACE")
    ob.modifiers.new("Rig", "ARMATURE").object = rig
    objs.append(ob)
    print("malha", gname, "tris", len(fs) * 2, "ossos", len(own))
    assert len(fs) * 2 <= 20000
bpy.ops.object.select_all(action="DESELECT")
for o in objs:
    o.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, NAME + ".glb"), export_format="GLB", use_selection=True,
                          use_active_scene=True, export_yup=True, export_animations=False, export_skins=True)

# ---------------------------------------------------------------- animação: giro de cada osso em torno da
# junta, relativo ao pai, em eixos do modelo (Blender); [w, x, y, z, dx, dy, dz]
data = {"bones": {n: {"parent": par, "pos": list(m.translation)} for n, par, m, _ in parts}, "clips": {}}
for cname, (count, pose, loop, step) in M["CLIPS"].items():
    frames = []
    for f in list(range(0, count, step)) + [count]:
        P = M["solve"](*pose(f))
        D = {b: P[b] @ REST[b].inverted() for b in P}
        fr = {}
        for n, par, m, _ in parts:
            E = (D[par].inverted() if par else Matrix()) @ D[n]
            t = m.translation
            q = E.to_quaternion()
            if q.w < 0:
                q = -q
            fr[n] = [round(k, 5) for k in (*q, *(E @ t - t))]
        frames.append(fr)
    times = [f / M["FPS"] for f in list(range(0, count, step)) + [count]]
    data["clips"][cname] = {"loop": loop, "times": times, "frames": frames}
data["walkSpeed"] = M["WALK_DIST"] / (M["WALK"] / M["FPS"])
data["height"] = max((parts[q[0]][2] @ c).z for q in quads for c in q[1])
json.dump(data, open(os.path.join(OUT, NAME + "_anim.json"), "w"))
print("altura", data["height"], "velocidade", data["walkSpeed"], os.path.getsize(os.path.join(OUT, NAME + ".glb")))
