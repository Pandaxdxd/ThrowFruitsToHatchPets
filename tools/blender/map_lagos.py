"""
Lagos de treino e peixes: prévia e exportação.
  prévia:   blender.exe --background --python tools/blender/map_lagos.py -- previa <pasta> [lagos|peixes|tudo] [níveis] [escala]
  exporta:  blender.exe --background --python tools/blender/map_lagos.py -- exporta
"""
import json
import math
import os
import sys
import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
args = sys.argv[sys.argv.index("--") + 1:]


def load(name):
    env = {"__name__": name, "__file__": os.path.join(HERE, name + ".py")}
    exec(compile(open(env["__file__"], encoding="utf-8").read(), env["__file__"], "exec"), env)
    return env


P, L = load("map_pieces"), load("map_ponds")
F = load("train_fish") if os.path.exists(os.path.join(HERE, "train_fish.py")) else None
P["extend"]({**L["COLORS"], **(F["COLORS"] if F else {})}, L["GLOWS"])
L["setup"](P)
if F:
    F["setup"](P)
Piece = P["Piece"]
sc = bpy.data.scenes.new("Lagos")
bpy.context.window.scene = sc


def put(me, name, m=Matrix()):
    ob = bpy.data.objects.new(name, me)
    ob.matrix_world = m
    sc.collection.objects.link(ob)
    return ob


def studio():
    sun = bpy.data.objects.new("Sol", bpy.data.lights.new("Sol", "SUN"))
    sun.data.energy, sun.data.color, sun.data.angle = 3.4, (1, .87, .68), .025
    sun.rotation_euler = Vector((.5, .62, -.8)).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(sun)
    w = bpy.data.worlds.new("Ceu")
    w.use_nodes = True
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value, bg.inputs[1].default_value = (.32, .6, .98, 1), .75
    sc.world = w
    sc.view_settings.view_transform = "Standard"
    sc.eevee.use_raytracing = False
    sc.eevee.taa_render_samples = 24
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    return cam


def shoot(cam, at, target, lens, path):
    a, b = Vector((-at[0], at[1], at[2])), Vector((-target[0], target[1], target[2]))
    cam.location, cam.data.lens = a, lens
    cam.rotation_euler = (b - a).to_track_quat("-Z", "Y").to_euler()
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


def to_roblox(c, h, rot):
    """Caixa do Blender -> (x, y, z, sx, sy, sz, 9 números da rotação) no Roblox."""
    m = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0)))
    r = m @ rot @ m.transposed()
    p = m @ c
    return [round(k, 3) for k in (*p, h.x * 2, h.z * 2, h.y * 2, *r[0], *r[1], *r[2])]


def export():
    objs, info = [], {"ponds": [], "fish": [], "colors": {k: v[0] for k, v in P["PALETTE"].items()}, "glow": sorted(P["GLOW"]), "signs": L["SIGNS"]}

    def link(name, me):
        n = len(me.polygons) * 2
        assert 0 < n <= 20000, (name, n)
        objs.append(put(me, name))
        return name

    def split(piece, name):
        return [link(name + ("__" + g if g else ""), piece.mesh(b, name + "__" + g)) for g, b in sorted(piece.groups().items())]
    for lv in range(1, 15):
        d = L["pond"](lv)
        name = f"Lago{lv:02d}"
        movers = []
        for i, (mname, kind, idx, (x, z, y), m, anchor) in enumerate(d.movers):
            e = {"name": mname, "kind": kind, "idx": idx, "at": (x, y, z), "anchor": anchor and (anchor[0], anchor[2], anchor[1])}
            if len(m.boxes) <= 3:  # pecinha simples: vira Part, sem gastar malha
                e["boxes"] = [[b[3]] + to_roblox(b[0], b[1], b[2]) for b in m.boxes]
            else:
                e["parts"] = split(m, f"{name}_m{i + 1:02d}")
            movers.append(e)
        info["ponds"].append({"parts": split(d.p, name), "solid": d.p.solid, "movers": movers})
        f = F["fish"](lv)
        k = F["VOX"] * f.scale
        mx, my, mz = f.mouth
        rx, ry, rz = f.ring_at
        info["fish"].append({"name": f.name, "parts": [link(n, me) for n, me in F["meshes"](f, True)], "mouth": (-mx * k, mz * k, my * k), "tail": f.tail_y * k,
                             "ring": (-rx * k, rz * k, ry * k), "tilt": f.tilt, "length": f.length * f.scale})
    for name, at in (("Marco0", (0, 0, 0)), ("MarcoX", (50, 0, 0)), ("MarcoY", (0, 50, 0))):  # para achar origem e eixos no Studio
        link(name, Piece(name).b(*at, 1, 1, 1, "white").mesh())
    for ob in objs:
        ob.select_set(True)
    folder = os.path.join(ROOT, "assets", "map")
    bpy.ops.export_scene.gltf(filepath=os.path.join(folder, "lagos.glb"), export_format="GLB", use_selection=True, use_active_scene=True,
                              export_yup=True, export_animations=False)
    json.dump(info, open(os.path.join(folder, "lagos.json"), "w"))
    print("EXPORTADO malhas", len(objs), "tris", sum(len(o.data.polygons) * 2 for o in objs), "MB", round(os.path.getsize(os.path.join(folder, "lagos.glb")) / 1e6, 2))


if args[0] == "exporta":
    export()
    sys.exit()
if args[0] == "previa":
    OUT, what = args[1], args[2] if len(args) > 2 else "tudo"
    levels = [int(k) for k in args[3].split(",")] if len(args) > 3 and args[3] != "todos" else list(range(1, 15))
    os.makedirs(OUT, exist_ok=True)
    cam = studio()
    sc.render.resolution_percentage = int(args[4]) if len(args) > 4 else 100
    if what in ("lagos", "tudo"):
        sc.render.resolution_x, sc.render.resolution_y = 1280, 640
        shrines = {k: P["sanctuary"](k, 30).mesh(name="S" + k) for k in "TPVG"}
        ground = Piece("Chao", 2)
        ground.b(0, 10, -1, 140, 60, 1.2, "grass")
        ground.b(0, -8, -1, 140, 12, 1.28, "path")
        ground.b(0, 2, -1, 12, 14, 1.29, "path")
        put(ground.mesh(), "Chao")
        for lv in levels:
            d = L["pond"](lv)
            obs = [put(d.p.mesh(), "Lago")]
            tris = [len(obs[0].data.polygons) * 2, 0]
            tint = Piece("Placa")
            me = tint.b(-7.4, -1.2, 1.75, 4.6, .36, 2.2, "night").mesh()
            obs.append(put(me, "Placa"))
            for name, kind, idx, at, m, anchor in d.movers:
                me = m.mesh()
                tris[1] += len(me.polygons) * 2
                obs.append(put(me, name, Matrix.Translation((-at[0], at[1], at[2]))))
            obs.append(put(shrines["TPVG"[(lv - 1) % 4]], "S", Matrix.Translation((0, 26, 0))))
            if F:
                f = F["fish"](lv)
                for name, me in F["meshes"](f):
                    obs.append(put(me, name, Matrix.Translation((-(L["CX"] - .4), L["CZ"] - .3, 1.15)) @ Matrix.Rotation(math.radians(-70), 4, "Z")))
            print("LAGO", lv, "tris", tris, "caixas", len(d.p.boxes), "enfeite", sum(1 for b in d.p.boxes if b[5]), "moveis", len(d.movers))
            shoot(cam, (4, -33, 19), (1.6, 3, 1.6), 24, os.path.join(OUT, f"lago{lv:02d}.png"))
            for ob in obs:
                bpy.data.objects.remove(ob)
    if what in ("peixes", "tudo") and F:
        sc.render.resolution_x, sc.render.resolution_y = 800, 520
        bg = next(n for n in sc.world.node_tree.nodes if n.type == "BACKGROUND")
        bg.inputs[0].default_value, bg.inputs[1].default_value = (.5, .55, .68, 1), .8
        wall = put(Piece("Fundo").b(0, 40, -40, 300, 1, 100, "night").mesh(), "Fundo")
        for lv in levels:
            f = F["fish"](lv)
            ms = F["meshes"](f)
            obs = [put(me, name) for name, me in ms]
            print("PEIXE", lv, f.name, {n: len(me.polygons) * 2 for n, me in ms})
            k = f.length * f.scale / 4
            shoot(cam, (5.6 * k, -4.2 * k, 2.3 * k), (0, .2 * k, .1 * k), 56, os.path.join(OUT, f"peixe{lv:02d}.png"))
            for ob in obs:
                bpy.data.objects.remove(ob)
    sys.exit()
