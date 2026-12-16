# Biblioteca de animais voxel ("pixel art 3D") para Throw Fruits to Hatch Anime.
# Grade de voxels inteira: x = direita, y = trás (frente do animal é -Y), z = cima. VOXEL = tamanho em metros.
# Cada cor vira um objeto separado (<Nome>_<Cor>) com só as faces expostas, para o Roblox colorir por peça.
import bpy, bmesh, math

VOXEL = 0.1


def srgb_to_linear(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def hex_rgb(h):
    h = h.lstrip('#')
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


class Voxel:
    def __init__(self, name):
        self.name = name
        self.v = {}  # (x, y, z) -> cor
        self.colors = {}

    def color(self, key, hexc, neon=False):
        self.colors[key] = (hexc, neon)

    # ---------- preenchimento ----------
    def set(self, c, x, y, z):
        self.v[(x, y, z)] = c

    def fill(self, c, x0, x1, y0, y1, z0, z1, sym=False):
        for x in range(min(x0, x1), max(x0, x1) + 1):
            for y in range(min(y0, y1), max(y0, y1) + 1):
                for z in range(min(z0, z1), max(z0, z1) + 1):
                    self.v[(x, y, z)] = c
                    if sym:
                        self.v[(-x, y, z)] = c

    def ball(self, c, cx, cy, cz, rx, ry, rz, only_existing=False):
        for x in range(math.floor(cx - rx), math.ceil(cx + rx) + 1):
            for y in range(math.floor(cy - ry), math.ceil(cy + ry) + 1):
                for z in range(math.floor(cz - rz), math.ceil(cz + rz) + 1):
                    if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 + ((z - cz) / rz) ** 2 <= 1.0:
                        if not only_existing or (x, y, z) in self.v:
                            self.v[(x, y, z)] = c

    def remove(self, x0, x1, y0, y1, z0, z1, sym=False):
        for x in range(min(x0, x1), max(x0, x1) + 1):
            for y in range(min(y0, y1), max(y0, y1) + 1):
                for z in range(min(z0, z1), max(z0, z1) + 1):
                    self.v.pop((x, y, z), None)
                    if sym:
                        self.v.pop((-x, y, z), None)

    # ---------- pintura de superfície ----------
    def front(self, c, x, z, sym=False, depth=1):
        """Pinta o voxel mais à frente (menor y) da coluna (x, z)."""
        for xx in ([x, -x] if sym else [x]):
            ys = [y for (vx, y, vz) in self.v if vx == xx and vz == z]
            if ys:
                y0 = min(ys)
                for d in range(depth):
                    if (xx, y0 + d, z) in self.v:
                        self.v[(xx, y0 + d, z)] = c

    def front_rect(self, c, x0, x1, z0, z1, sym=False):
        for x in range(x0, x1 + 1):
            for z in range(z0, z1 + 1):
                self.front(c, x, z, sym)

    def bump(self, c, x, z, sym=False, out=1):
        """Acrescenta voxels saindo da frente da coluna (focinho, nariz)."""
        for xx in ([x, -x] if sym else [x]):
            ys = [y for (vx, y, vz) in self.v if vx == xx and vz == z]
            if ys:
                y0 = min(ys)
                for d in range(1, out + 1):
                    self.v[(xx, y0 - d, z)] = c

    def side(self, c, y, z, sym=True):
        """Pinta o voxel mais externo (maior |x|) na linha (y, z), dos dois lados."""
        xs = [x for (x, vy, vz) in self.v if vy == y and vz == z]
        if xs:
            self.v[(max(xs), y, z)] = c
            if sym:
                self.v[(min(xs), y, z)] = c

    def recolor_layer(self, c, z0, z1, frm=None):
        for k, col in list(self.v.items()):
            if z0 <= k[2] <= z1 and (frm is None or col == frm):
                self.v[k] = c

    def chain(self, c, points, radius, tip=None, tip_len=0):
        """Sequência de bolas ligando pontos (rabos, pescoços)."""
        steps = []
        for i in range(len(points) - 1):
            a, b = points[i], points[i + 1]
            n = max(1, int(max(abs(b[j] - a[j]) for j in range(3)) * 2))
            for s in range(n + 1):
                t = s / n
                steps.append(tuple(a[j] + (b[j] - a[j]) * t for j in range(3)))
        total = len(steps)
        for i, p in enumerate(steps):
            col = tip if tip and i >= total - tip_len else c
            r = radius if isinstance(radius, (int, float)) else radius[min(len(radius) - 1, i * len(radius) // total)]
            self.ball(col, p[0], p[1], p[2], r, r, r)

    # ---------- malha ----------
    def finish(self, location=(0, 0, 0)):
        coll = bpy.data.collections.get(self.name)
        if coll:
            for ob in list(coll.objects):
                bpy.data.objects.remove(ob, do_unlink=True)
        else:
            coll = bpy.data.collections.new(self.name)
            bpy.context.scene.collection.children.link(coll)
        dirs = [((1, 0, 0), [(1, 0, 0), (1, 1, 0), (1, 1, 1), (1, 0, 1)]),
                ((-1, 0, 0), [(0, 0, 0), (0, 0, 1), (0, 1, 1), (0, 1, 0)]),
                ((0, 1, 0), [(0, 1, 0), (0, 1, 1), (1, 1, 1), (1, 1, 0)]),
                ((0, -1, 0), [(0, 0, 0), (1, 0, 0), (1, 0, 1), (0, 0, 1)]),
                ((0, 0, 1), [(0, 0, 1), (1, 0, 1), (1, 1, 1), (0, 1, 1)]),
                ((0, 0, -1), [(0, 0, 0), (0, 1, 0), (1, 1, 0), (1, 0, 0)])]
        minz = min(k[2] for k in self.v)
        by_color = {}
        for (x, y, z), c in self.v.items():
            for n, quad in dirs:
                if (x + n[0], y + n[1], z + n[2]) not in self.v:
                    by_color.setdefault(c, []).append([((x - 0.5 + q[0]) * VOXEL, (y - 0.5 + q[1]) * VOXEL,
                                                         (z - minz + q[2]) * VOXEL) for q in quad])
        objs = []
        for c, faces in by_color.items():
            hexc, neon = self.colors.get(c, ('#FF00FF', False))
            bm = bmesh.new()
            for quad in faces:
                bm.faces.new([bm.verts.new(p) for p in quad])
            bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=VOXEL * 0.01)
            name = f'{self.name}_{c}'
            me = bpy.data.meshes.new(name)
            bm.to_mesh(me)
            bm.free()
            mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
            mat.use_nodes = True
            r, g, b = hex_rgb(hexc)
            lin = (srgb_to_linear(r), srgb_to_linear(g), srgb_to_linear(b), 1)
            bsdf = next(nd for nd in mat.node_tree.nodes if nd.type == 'BSDF_PRINCIPLED')
            bsdf.inputs['Base Color'].default_value = lin
            bsdf.inputs['Roughness'].default_value = 0.8
            if neon and 'Emission Strength' in bsdf.inputs:
                for key in ('Emission Color', 'Emission'):
                    if key in bsdf.inputs:
                        bsdf.inputs[key].default_value = lin
                        break
                bsdf.inputs['Emission Strength'].default_value = 2.0
            mat.diffuse_color = (r, g, b, 1)
            me.materials.append(mat)
            ob = bpy.data.objects.new(name, me)
            ob.location = location
            ob['hex'] = hexc
            ob['neon'] = neon
            coll.objects.link(ob)
            objs.append(ob)
        return objs
