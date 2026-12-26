"""
Vila inicial (praça, santuários dos pets, doca e paredões): a cena que gera a prévia e o que vai para o jogo.
  prévia:   blender.exe --background --python tools/blender/map_vila.py -- previa <pasta> [escala] [vistas]
  exporta:  blender.exe --background --python tools/blender/map_vila.py -- exporta
A exportação grava assets/map/vila.glb (uma malha por peça) e assets/map/vila.json (lugares e colisões); depois
rode tools/studio/gen_vila.py. Posições em studs do Roblox: X, Z e altura. A doca fica em -Z.
"""
import json
import math
import os
import random
import sys
import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
args = sys.argv[sys.argv.index("--") + 1:]
EXPORT = args[0] == "exporta"
P = {"__name__": "pieces"}
_p = os.path.join(HERE, "map_pieces.py")
exec(compile(open(_p, encoding="utf-8").read(), _p, "exec"), P)
Piece = P["Piece"]
sc = bpy.data.scenes.new("Vila")
bpy.context.window.scene = sc
rng = random.Random(12)

pieces = {  # nome no jogo: peça
    "ParedaoA": P["cliff"](38, 52, 1), "ParedaoB": P["cliff"](38, 46, 5), "ParedaoC": P["cliff"](38, 60, 9),
    "MuroA": P["cliff"](30, 9, 21), "MuroB": P["cliff"](30, 12, 26), "Cascata": P["waterfall"](21, 58),
    "CarvalhoA": P["tree"]("leaf", 2, 14), "CarvalhoB": P["tree"]("leaf", 31, 11), "CerejeiraA": P["tree"]("saku", 6, 13),
    "CerejeiraB": P["tree"]("saku", 17, 10), "PinheiroA": P["pine"](), "PinheiroB": P["pine"](40, 14), "Coqueiro": P["palm"](),
    "Arbusto": P["bush"](), "ArbustoRosa": P["bush"](61, "saku"), "ArbustoBranco": P["bush"](62, "white"),
    "PedraA": P["rock"](), "PedraB": P["rock"](71, True, 4), "PedraC": P["rock"](72, False, 2),
    "FlorVermelha": P["flowers"]("red", 81), "FlorBranca": P["flowers"]("white", 82), "FlorRoxa": P["flowers"]("purple", 83),
    "FlorRosa": P["flowers"]("saku", 84), "FlorAmarela": P["flowers"]("yellow", 85), "Capim": P["tuft"](), "Barril": P["barrel"](),
    "BarrilPeixe": P["barrel"](101, "sky"), "CaixoteMaca": P["crate"]("red", 1), "CaixoteLaranja": P["crate"]("orange", 2),
    "BarracaFrutas": P["stall"]("red"), "BarracaVaras": P["stall"]("blue", seed=55, rods=True), "CasaA": P["house"]("roof"),
    "CasaB": P["house"]("teal", 44, 15, 12), "Poste": P["lamp"](), "Fonte": P["fountain"](), "Bandeirinhas": P["bunting"](22, 5),
    "Banco": P["bench"](), "BarcoA": P["boat"](), "BarcoB": P["boat"]("coral", 9), "VaralRede": P["net_rack"](), "Boias": P["buoys"](),
    "Placa": P["signpost"](), "Doca": P["dock"](), "Placar": P["scoreboard"](),
    **{"Santuario" + k: P["sanctuary"](k, 30 + i) for i, k in enumerate("TPVG")},
}
# no modo desempenho somem por inteiro
DECOR = {"Capim", "FlorVermelha", "FlorBranca", "FlorRoxa", "FlorRosa", "FlorAmarela", "ArbustoRosa", "ArbustoBranco", "Bandeirinhas",
         "Petalas", "BarrilPeixe", "CaixoteMaca", "CaixoteLaranja", "Boias"}
meshes = {k: v.mesh(name=k) for k, v in pieces.items()} if not EXPORT else {}
places = []  # (nome, X, Z, altura, giro, escala)
extra = {}   # malhas únicas (chão): nome -> malha


def put(name, X, Z, y=0.0, yaw=0.0, s=1.0):
    places.append((name, X, Z, y, yaw, s))
    if EXPORT:
        return
    me = meshes.get(name) or extra[name]
    ob = bpy.data.objects.new(name, me)
    ob.matrix_world = Matrix.Translation((-X, Z, y)) @ Matrix.Rotation(math.radians(yaw), 4, "Z") @ Matrix.Scale(s, 4)
    sc.collection.objects.link(ob)


# ------------------------------------------------------------------ chão
CELL = 3
TOP = {"path": .5, "grass": .42, "sand": .3, "sandW": .12}


def noise(x, z):
    return (math.sin(x * .21 + 1.3 * math.sin(z * .13)) + math.sin(z * .27 + 1.7 * math.sin(x * .09 + 2)) + .6 * math.sin(x * .61 + z * .47)) / 2.6


def kind(x, z):
    n = noise(x, z)
    if z < -41 + 2.5 * n:
        return "sand"
    if math.hypot(x / 60, (z - 14) / 38) < .93 + .06 * n:
        return "path"
    if abs(x) < 9.5 + 2.2 * n and z < 162:
        return "path"
    if abs(z - 57) < 5 + 1.6 * n and abs(x) < 184:  # rua dos santuários da frente
        return "path"
    if 109 < z < 123 and abs(x) < 190:  # rua da segunda fileira
        return "path"
    if 56 < z < 76 and any(abs(x - a) < 6 for a in (-165, -99, -33, 33, 99, 165)):  # até o portal, ao lado do lago
        return "path"
    return "grass"


def in_shrine(x, z):
    return any(abs(x - a) < 27 and abs(z - b) < 30 for a in (-165, -99, -33, 33, 99, 165) for b in (86, 134))


def ground():
    """Chão em malha: só o que se vê (topos e degraus entre um tipo e outro), em três pedaços."""
    rows = range(-19, 56)
    chunks = {}

    def quad(z, pts, uv):
        c = chunks.setdefault(0 if z < 20 else 1 if z < 80 else 2, ([], [], []))
        k = len(c[0])
        c[0].extend(Vector((-x, zz, y)) for x, zz, y in pts)
        c[1].append((k, k + 1, k + 2, k + 3))
        c[2].extend(uv)
    for iz in rows:
        z = iz * CELL
        ix = -66
        while ix < 66:
            k = kind((ix + .5) * CELL, z + 1.5)
            n = 1
            while n < 5 and ix + n < 66 and kind((ix + n + .5) * CELL, z + 1.5) == k and rng.random() < .62:
                n += 1
            x0, x1, t = ix * CELL, (ix + n) * CELL, TOP[k]
            tone = rng.randrange(len(P["PALETTE"][k]))
            quad(z, ((x1, z, t), (x0, z, t), (x0, z + CELL, t), (x1, z + CELL, t)), P["tile_uv"](k, tone, True))
            side = P["tile_uv"](k, tone, False)
            for i in range(ix, ix + n):  # degraus para os vizinhos mais baixos
                a, b = i * CELL, (i + 1) * CELL
                for dz, za in ((-1, z), (1, z + CELL)):
                    if TOP[kind((i + .5) * CELL, z + 1.5 + dz * CELL)] < t:
                        q = ((b, za, 0), (a, za, 0), (a, za, t), (b, za, t))
                        quad(z, q if dz < 0 else (q[1], q[0], q[3], q[2]), side)
            for dx, xa in ((-1, x0), (1, x1)):
                if TOP[kind(xa + dx * 1.5, z + 1.5)] < t:
                    q = ((xa, z, 0), (xa, z + CELL, 0), (xa, z + CELL, t), (xa, z, t))
                    quad(z, q if dx < 0 else (q[1], q[0], q[3], q[2]), side)
            ix += n
    for i, (vs, fs, uv) in sorted(chunks.items()):
        extra[f"Chao{i + 1}"] = P["make_mesh"](f"Chao{i + 1}", vs, fs, uv)
        put(f"Chao{i + 1}", 0, 0)


ground()
patches, slabs, petals = Piece("GramaAlta", 3), Piece("Lajes", 4), Piece("Petalas", 5)
for _ in range(480):  # placas de grama mais alta
    x, z = rng.uniform(-100, 100), rng.uniform(-40, 52)
    if all(kind(x + d, z) == "grass" and kind(x, z + d) == "grass" for d in (-4, 0, 4)):
        patches.b(-x, z, .3, rng.uniform(3, 8), rng.uniform(2.5, 6), rng.uniform(.25, .42), rng.choice(("grassL", "grassL", "grassD")))
for _ in range(230):  # lajes soltas no caminho
    x, z = rng.uniform(-62, 62), rng.uniform(-40, 160)
    if kind(x, z) == "path" and not in_shrine(x, z) and math.hypot(x, z - 10) > 9:
        slabs.b(-x, z, .3, rng.uniform(1.8, 4), rng.uniform(1.4, 2.8), .28, "cobble", rng.choice((0, 0, 90)) + rng.uniform(-6, 6))
for rad, n, col in ((7.4, 24, "stoneL"), (5.6, 18, "cobble"), (3.8, 12, "stoneL")):  # rosa dos ventos onde o jogador nasce
    for i in range(n):
        a = i / n * math.tau
        slabs.b(math.cos(a) * rad, 10 + math.sin(a) * rad, .3, 1.5, rad * math.tau / n * .9, .3, col, math.degrees(a))
for t in range(8):
    a = t / 8 * math.tau
    slabs.beam((math.cos(a) * .6, 10 + math.sin(a) * .6, .5), (math.cos(a) * (6.6 if t % 2 == 0 else 4.4), 10 + math.sin(a) * (6.6 if t % 2 == 0 else 4.4), .5),
               .9, "gold" if t % 2 == 0 else "teal", .24)
slabs.b(0, 10, .3, 2.6, 2.6, .36, "gold", 45)
for _ in range(240):
    x, z = rng.uniform(-90, 90), rng.uniform(-42, 60)
    petals.b(-x, z, .66, .6, .5, .08, rng.choice(("saku", "sakuL")), rng.uniform(0, 90))
clouds = Piece("Nuvens", 9)
for _ in range(14):
    x, z, y = rng.uniform(-300, 300), rng.uniform(260, 420), rng.uniform(110, 180)
    for _ in range(6):
        k = rng.uniform(10, 26)
        clouds.b(x + rng.uniform(-22, 22), z + rng.uniform(-8, 8), y + rng.uniform(-3, 5), k, k * .7, k * .35, "white")
lake = Piece("LagoCascata", 6)
for i in range(16):
    a = i / 16 * math.tau
    lake.b(math.cos(a) * 11.5, 158.5 + math.sin(a) * 6, 0, 3.8, 3.2, rng.uniform(1.0, 1.9), "stone", math.degrees(a))
for t in (0, 30, -30):
    lake.b(0, 158.5, .1, 20, 8.5, .75 + abs(t) * .001, "water", t * .4)
lake.wall(0, 159, 0, 26, 14, 2.2)
lake.b(0, 180, 0, 44, 16, 62, "cliffD")
for piece in (patches, slabs, petals, clouds, lake):
    pieces[piece.name] = piece
    if not EXPORT:
        meshes[piece.name] = piece.mesh()
    put(piece.name, 0, 0)

# ------------------------------------------------------------------ peças nos lugares do jogo
put("Fonte", 0, 34, .45)
put("BarracaFrutas", 48, 8, .45, 90)
put("BarracaVaras", -48, 8, .45, -90)
put("Placar", -33, -26, .35, 160)
put("Doca", 0, -72, .9)
for X, Z in ((-13, -38), (-13, -14), (-9.3, 62), (-8.4, 106), (-8.4, 152)):
    put("Poste", X, Z, .4, 180)
    put("Poste", -X, Z, .4, 0)
for x in (-34, 34):
    for z in (-56, -80):
        put("Poste", x, z, 2.4, 180 if x < 0 else 0)
for X, Z, yaw in ((-24, 34, -90), (24, 34, 90), (-24, -8, 180), (24, -8, 180)):
    put("Banco", X, Z, .45, yaw)
put("CasaA", 71, 38, .4, 62)
put("CasaB", 74, -20, .4, 104)
put("CasaB", -71, 38, .4, -62)
put("CasaA", -74, -20, .4, -104)
put("Bandeirinhas", 55, 28, .45, -50)
put("Bandeirinhas", -55, 28, .45, 50)
for s in (-1, 1):
    # primeiro degrau em volta da praça e o paredão alto atrás dele
    for z, k in ((-45, "MuroA"), (-16, "MuroB"), (13, "MuroA"), (40, "MuroB")):
        put(k, s * 99, z, 0, s * 90)
    put("MuroB", s * 87, -53.5, 0, 180)       # fecha o lado da praia
    put("MuroA", s * 119, 50, 0, 180, 1.05)   # fecha o lado dos santuários
    for z, k in ((-40, "ParedaoB"), (-3, "ParedaoA"), (32, "ParedaoC")):
        put(k, s * 134, z, 0, s * 90)
    for x, k in ((153, "ParedaoC"), (188, "ParedaoA")):
        put(k, s * x, 45, 0, 180)
    for x, k in ((121, "ParedaoA"), (157, "ParedaoB"), (193, "ParedaoC")):  # de frente para o mar
        put(k, s * x, -58, 0, 0)
    for z, k in ((68, "ParedaoA"), (105, "ParedaoC"), (142, "ParedaoB")):
        put(k, s * 200, z, 0, s * 90)
    for X, Z, k, sc_ in ((109, -38, "CerejeiraA", 1.15), (116, -14, "CarvalhoA", 1.1), (109, 10, "CerejeiraB", 1.3), (117, 29, "PinheiroA", 1.15)):
        put(k, s * X, Z, 9.5 if Z != -14 else 12.4, rng.uniform(0, 360), sc_)
    for X, Z, k, sc_ in ((88, -74, "CerejeiraA", 1.2), (112, -82, "CarvalhoA", 1.2), (138, -76, "CerejeiraB", 1.5), (160, -80, "PinheiroA", 1.2)):
        put(k, s * X, Z, 5.9, rng.uniform(0, 360), sc_)  # patamar até a margem do canal
for X, k in ((-176, "ParedaoB"), (-138, "ParedaoC"), (-100, "ParedaoB"), (-64, "ParedaoC"), (-31, "ParedaoA"), (31, "ParedaoC"), (64, "ParedaoB"),
             (100, "ParedaoA"), (138, "ParedaoC"), (176, "ParedaoB")):
    put(k, X, 171, 0, 0, 1.12)
put("Cascata", 0, 168, 0, 0, 1.06)
for X in (-150, -112, -76, -40, 40, 76, 112, 150):
    put(rng.choice(("PinheiroA", "CarvalhoA", "CerejeiraA", "PinheiroB")), X, 181, 52 + rng.uniform(-2, 6), rng.uniform(0, 360), rng.uniform(1.1, 1.5))
for iz, Z in enumerate((92, 140)):
    for ix, X in enumerate((-165, -99, -33, 33, 99, 165)):
        put("Santuario" + "TPVG"[(ix + iz * 2) % 4], X, Z, .2)

# praia, entre a grama e a doca
for X, Z, yaw, k in ((-46, -46, 25, 1.1), (46, -46, 150, 1.1), (-66, -47, 200, 1.0), (66, -47, -20, 1.0)):
    put("Coqueiro", X, Z, .3, yaw, k)
put("BarcoA", -28, -46.5, .25, 78)
put("BarcoB", 30, -46.5, .25, -74)
put("VaralRede", 57, -46.5, .3, 180)
put("Boias", 20, -47, .3, 20)
put("Boias", -18, -46.5, .3, 100)
put("Placa", 16, -30, .5, 0)
for X, Z, k, y in ((40, 1, "Barril", 0), (38.6, 3.6, "BarrilPeixe", 40), (57, 17, "Barril", 10), (-40, 0, "BarrilPeixe", 0), (-38.8, 15, "Barril", 30),
                   (41, 16.5, "CaixoteMaca", 60), (39, 14, "CaixoteLaranja", 20), (-41, 17, "CaixoteLaranja", 80), (62, 27, "Barril", 0),
                   (-62, 27, "BarrilPeixe", 0)):
    put(k, X, Z, .45, y)

# natureza espalhada, sem tapar caminhos nem peças
solid = [(0, 34, 16), (48, 8, 12), (-48, 8, 12), (71, 38, 14), (-71, 38, 14), (74, -20, 13), (-74, -20, 13), (-33, -26, 14)]


def free(x, z, rad):
    if any(math.hypot(x - a, z - b) < c + rad for a, b, c in solid) or abs(x) > 93:
        return False
    return all(kind(x + dx, z + dz) == "grass" for dx in (-rad, 0, rad) for dz in (-rad, 0, rad))


for X, Z, k, s in ((85, 10, "CerejeiraA", 1.0), (-85, 10, "CarvalhoA", 1.0), (56, -33, "CerejeiraA", .95), (-60, -35, "CerejeiraB", 1.1),
                   (33, -30, "CerejeiraB", .95), (88, 45, "PinheiroB", 1.1), (-88, 45, "PinheiroB", 1.15), (87, -40, "CarvalhoB", 1.0),
                   (-87, -40, "CerejeiraA", .95)):
    put(k, X, Z, .4, rng.uniform(0, 360), s)
    solid.append((X, Z, 4))
for k, rad, n in (("PedraA", 2.8, 11), ("PedraB", 3.2, 6), ("PedraC", 2.2, 7), ("Arbusto", 2.8, 14), ("ArbustoRosa", 2.8, 10), ("ArbustoBranco", 2.8, 6),
                  ("FlorVermelha", 1.7, 18), ("FlorBranca", 1.7, 18), ("FlorRoxa", 1.7, 18), ("FlorRosa", 1.7, 16), ("FlorAmarela", 1.7, 14), ("Capim", .9, 170)):
    done = 0
    for _ in range(n * 14):
        if done >= n:
            break
        x, z = rng.uniform(-92, 92), rng.uniform(-39, 51)
        if free(x, z, rad):
            put(k, x, z, .42, rng.uniform(0, 360), rng.uniform(.8, 1.25))
            solid.append((x, z, rad * .8))
            done += 1


# ------------------------------------------------------------------ exportação
def export():
    out = bpy.data.scenes.new("Export")
    bpy.context.window.scene = out
    used = {k for k, *_ in places}
    info, total = {}, 0
    objs = []

    def link(name, me):
        ob = bpy.data.objects.new(name, me)
        out.collection.objects.link(ob)
        objs.append(ob)
        n = len(me.polygons) * 2
        assert n <= 20000, (name, n)
        return n
    for k in sorted(used):
        if k in extra:
            info[k] = {"parts": [k], "tris": link(k, extra[k]), "solid": []}
            continue
        parts, tris = [], 0
        for g, boxes in sorted(pieces[k].groups().items()):
            name = k + ("__" + g if g else "")
            me = pieces[k].mesh(boxes, name)
            tris += link(name, me)
            parts.append(name)
        info[k] = {"parts": parts, "tris": tris, "solid": pieces[k].solid}
    for name, at in (("Marco0", (0, 0, 0)), ("MarcoX", (50, 0, 0)), ("MarcoY", (0, 50, 0))):  # para achar origem e eixos no Studio
        cube = Piece(name)
        cube.b(*at, 1, 1, 1, "white")
        link(name, cube.mesh())
    for ob in objs:
        ob.select_set(True)
    folder = os.path.join(ROOT, "assets", "map")
    bpy.ops.export_scene.gltf(filepath=os.path.join(folder, "vila.glb"), export_format="GLB", use_selection=True, use_active_scene=True,
                              export_yup=True, export_animations=False)
    for k, *_ in places:
        total += info[k]["tris"]
    json.dump({"info": info, "places": places, "decor": sorted(DECOR), "glow": {k: P["PALETTE"][k][0] for k in P["GLOW"]}},
              open(os.path.join(folder, "vila.json"), "w"))
    print("EXPORTADO malhas", len(objs), "lugares", len(places), "tris na cena", total, "MB", round(os.path.getsize(os.path.join(folder, "vila.glb")) / 1e6, 1))
    light = sum(sum(1 for b in pieces[k].boxes if not b[5]) * 11 for k, *_ in places if k in pieces and k not in DECOR)
    print("no modo desempenho, cerca de", light, "tris")


if EXPORT:
    export()
    sys.exit()

# ------------------------------------------------------------------ prévia
OUT, SCALE = args[1], int(args[2]) if len(args) > 2 else 100
ONLY = args[3].split(",") if len(args) > 3 else None
base = Piece("BasePrevia", 1)  # no jogo quem faz isto é o MapService (chão embaixo, mar e margens)
base.b(0, -260, -3, 124, 400, 3.6, "water")
for s in (-1, 1):
    base.b(s * 67, -160, -3, 14, 230, 4.5, "sand")
    base.b(s * 123, -160, -3, 98, 230, 8.9, "grass")
base.b(0, -86, 2.4, 118, 1.8, .12, "yellow")
base_ob = bpy.data.objects.new("Base", base.mesh())
sc.collection.objects.link(base_ob)
sun = bpy.data.objects.new("Sol", bpy.data.lights.new("Sol", "SUN"))
sun.data.energy, sun.data.color, sun.data.angle = 3.4, (1, .85, .64), .025
sun.rotation_euler = Vector((.62, .52, -.72)).to_track_quat("-Z", "Y").to_euler()
sc.collection.objects.link(sun)
w = bpy.data.worlds.new("Ceu")
w.use_nodes = True
bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs[0].default_value, bg.inputs[1].default_value = (.3, .58, .98, 1), .72
sc.world = w
sc.view_settings.view_transform = "Standard"
sc.view_settings.exposure = .1
sc.eevee.use_raytracing = True
sc.eevee.taa_render_samples = 48
sc.eevee.shadow_pool_size = "1024"
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
cam.data.clip_end = 1500
sc.collection.objects.link(cam)
sc.camera = cam
VIEWS = {  # X, Z, altura → alvo, lente
    "geral": (0, -100, 60, 0, 40, 6, 26), "jogador": (7, -13, 8.5, -4, 60, 9, 24), "doca": (52, -66, 15, -30, -30, 6, 22),
    "aereo": (-120, -150, 150, 0, 30, 0, 26), "canto": (60, 58, 14, 130, 45, 14, 20), "praia": (10, -34, 12, -40, -52, 4, 22),
}
sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = 1600, 1000, SCALE
os.makedirs(OUT, exist_ok=True)
for k, (x, z, y, tx, tz, ty, lens) in VIEWS.items():
    if ONLY and k not in ONLY:
        continue
    a, b = Vector((-x, z, y)), Vector((-tx, tz, ty))
    cam.location, cam.data.lens = a, lens
    cam.rotation_euler = (b - a).to_track_quat("-Z", "Y").to_euler()
    sc.render.filepath = os.path.join(OUT, k + ".png")
    bpy.ops.render.render(write_still=True)
