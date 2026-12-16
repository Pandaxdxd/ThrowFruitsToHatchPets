# Biblioteca de modelagem chibi/anime para os personagens originais de "Throw Fruits to Hatch Anime".
# Cada personagem vira uma coleção com um objeto por material (<Nome>_<Material>), para que no Roblox
# cada MeshPart possa receber a cor certa. Blender: Z para cima, personagem olhando para -Y.
import bpy, bmesh, math
from mathutils import Vector, Matrix, Euler

def srgb_to_linear(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

def hex_color(h):
    h = h.lstrip('#')
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))

def get_material(name, hexc, emission=0.0, rough=0.55):
    mat = bpy.data.materials.get(name)
    if mat is None:
        mat = bpy.data.materials.new(name)
        mat.use_nodes = True
    r, g, b = hex_color(hexc)
    lin = (srgb_to_linear(r), srgb_to_linear(g), srgb_to_linear(b), 1)
    bsdf = next(n for n in mat.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    bsdf.inputs['Base Color'].default_value = lin
    bsdf.inputs['Roughness'].default_value = rough
    if emission > 0:
        for key in ('Emission Color', 'Emission'):
            if key in bsdf.inputs:
                bsdf.inputs[key].default_value = lin
                break
        if 'Emission Strength' in bsdf.inputs:
            bsdf.inputs['Emission Strength'].default_value = emission
    mat.diffuse_color = (r, g, b, 1)
    mat['hex'] = hexc
    return mat


def rot_to(direction):
    """Matriz que leva +Z para a direção dada."""
    d = Vector(direction).normalized()
    return Vector((0, 0, 1)).rotation_difference(d).to_matrix().to_4x4()


class Chibi:
    def __init__(self, name):
        self.name = name
        self.parts = {}  # material key -> list of meshes
        self.colors = {}
        coll = bpy.data.collections.get(name)
        if coll:
            for ob in list(coll.objects):
                bpy.data.objects.remove(ob, do_unlink=True)
        else:
            coll = bpy.data.collections.new(name)
            bpy.context.scene.collection.children.link(coll)
        self.coll = coll
        self.bms = {}

    def color(self, key, hexc, emission=0.0):
        self.colors[key] = (hexc, emission)

    def _bm(self, key):
        if key not in self.bms:
            self.bms[key] = bmesh.new()
        return self.bms[key]

    def _merge(self, key, temp, matrix, smooth=True, cut=None):
        bmesh.ops.transform(temp, matrix=matrix, verts=temp.verts)
        if cut:
            doomed = [v for v in temp.verts if cut(v.co)]
            bmesh.ops.delete(temp, geom=doomed, context='VERTS')
        for f in temp.faces:
            f.smooth = smooth
        me = bpy.data.meshes.new('tmp')
        temp.to_mesh(me)
        temp.free()
        self._bm(key).from_mesh(me)
        bpy.data.meshes.remove(me)

    # ---------- primitivas ----------
    def sphere(self, key, center, scale=(1, 1, 1), radius=1.0, rot=(0, 0, 0), segs=24, rings=16, cut=None):
        t = bmesh.new()
        bmesh.ops.create_uvsphere(t, u_segments=segs, v_segments=rings, radius=radius)
        m = Matrix.Translation(Vector(center)) @ Euler(rot).to_matrix().to_4x4() @ Matrix.Diagonal((*scale, 1))
        self._merge(key, t, m, True, cut)

    def cone(self, key, p0, p1, r0, r1, segs=16, smooth=True, caps=True):
        p0, p1 = Vector(p0), Vector(p1)
        d = p1 - p0
        t = bmesh.new()
        bmesh.ops.create_cone(t, cap_ends=caps, segments=segs, radius1=r0, radius2=max(r1, 0.0001), depth=d.length)
        m = Matrix.Translation((p0 + p1) / 2) @ rot_to(d)
        self._merge(key, t, m, smooth)

    def lock(self, key, base, tip, width, outward, flat=0.4, segs=10):
        """Mecha de cabelo achatada (cone em forma de lâmina) com o lado plano virado para fora."""
        base, tip = Vector(base), Vector(tip)
        z = (tip - base)
        length = z.length
        z.normalize()
        y = Vector(outward)
        y = (y - z * y.dot(z)).normalized()
        x = y.cross(z)
        t = bmesh.new()
        bmesh.ops.create_cone(t, cap_ends=True, segments=segs, radius1=width, radius2=0.0005, depth=length)
        frame = Matrix((x, y, z)).transposed().to_4x4()
        m = Matrix.Translation((base + tip) / 2) @ frame @ Matrix.Diagonal((1, flat, 1, 1))
        self._merge(key, t, m, True)

    def capsule(self, key, p0, p1, r0, r1=None, segs=16):
        r1 = r0 if r1 is None else r1
        self.cone(key, p0, p1, r0, r1, segs)
        self.sphere(key, p0, radius=r0, segs=segs, rings=10)
        self.sphere(key, p1, radius=r1, segs=segs, rings=10)

    def box(self, key, center, size, rot=(0, 0, 0), bevel=0.0):
        t = bmesh.new()
        bmesh.ops.create_cube(t, size=1.0)
        if bevel > 0:
            bmesh.ops.bevel(t, geom=t.edges[:] + t.verts[:], offset=bevel / max(min(size), 1e-4), segments=2, affect='EDGES')
        m = Matrix.Translation(Vector(center)) @ Euler(rot).to_matrix().to_4x4() @ Matrix.Diagonal((*size, 1))
        self._merge(key, t, m, bevel > 0)

    def tube(self, key, points, radii, segs=12):
        """Cadeia suave de cones + esferas (rabos, rabos-de-cavalo, cachecóis)."""
        for i in range(len(points) - 1):
            self.cone(key, points[i], points[i + 1], radii[i], radii[i + 1], segs)
            if 0 < i:
                self.sphere(key, points[i], radius=radii[i], segs=segs, rings=8)
        self.sphere(key, points[0], radius=radii[0], segs=segs, rings=8)
        if radii[-1] > 0.01:
            self.sphere(key, points[-1], radius=radii[-1], segs=segs, rings=8)

    def disc(self, key, center, normal, rx, ry, thick=0.006, spin=0.0, segs=20):
        """Elipse fina encostada numa superfície (olhos, blush, boca)."""
        t = bmesh.new()
        bmesh.ops.create_circle(t, cap_ends=True, segments=segs, radius=1.0)
        # dá espessura
        ret = bmesh.ops.extrude_face_region(t, geom=t.faces[:])
        vs = [e for e in ret['geom'] if isinstance(e, bmesh.types.BMVert)]
        bmesh.ops.translate(t, verts=vs, vec=(0, 0, thick / max(rx, ry)))
        bmesh.ops.recalc_face_normals(t, faces=t.faces[:])
        m = (Matrix.Translation(Vector(center)) @ rot_to(normal) @ Matrix.Rotation(spin, 4, 'Z')
             @ Matrix.Diagonal((rx, ry, 1, 1)) @ Matrix.Diagonal((1, 1, max(rx, ry), 1)))
        self._merge(key, t, m, False)

    # ---------- partes anime ----------
    def head_surface(self, hc, hr, sx, sy, sz, x, z, lift=0.004):
        """Ponto (e normal) na frente da cabeça elipsoidal em (x, z)."""
        lx, lz = x / (hr * sx), (z - hc[2]) / (hr * sz)
        ly = -math.sqrt(max(0.0, 1 - lx * lx - lz * lz))
        n = Vector((lx / sx, ly / sy, lz / sz)).normalized()
        p = Vector((hc[0] + lx * hr * sx, hc[1] + ly * hr * sy, hc[2] + lz * hr * sz))
        return p + n * lift, n

    def anime_eyes(self, hc, hr, hs, iris_hex, spread=0.13, height=-0.02, size=1.0, closed=False, lash='#1B1B2F'):
        self.color('EyeIris', iris_hex)
        self.color('EyeDark', lash)
        self.color('EyeWhite', '#FFFFFF', 0.4)
        sx, sy, sz = hs
        for side in (-1, 1):
            x = side * spread
            z = hc[2] + height
            if closed:
                p, n = self.head_surface(hc, hr, sx, sy, sz, x, z, 0.006)
                self.disc('EyeDark', p, n, 0.055 * size, 0.012 * size, spin=0.0)
                continue
            p, n = self.head_surface(hc, hr, sx, sy, sz, x, z, 0.004)
            self.disc('EyeWhite', p, n, 0.058 * size, 0.078 * size)
            p, n = self.head_surface(hc, hr, sx, sy, sz, x, z - 0.006, 0.008)
            self.disc('EyeIris', p, n, 0.047 * size, 0.068 * size)
            p, n = self.head_surface(hc, hr, sx, sy, sz, x, z - 0.012, 0.012)
            self.disc('EyeDark', p, n, 0.024 * size, 0.036 * size)
            # brilhos
            p, n = self.head_surface(hc, hr, sx, sy, sz, x - side * 0.018, z + 0.022, 0.016)
            self.disc('EyeWhite', p, n, 0.017 * size, 0.022 * size)
            p, n = self.head_surface(hc, hr, sx, sy, sz, x + side * 0.016, z - 0.03, 0.016)
            self.disc('EyeWhite', p, n, 0.008 * size, 0.008 * size)
            # cílio superior (arco grosso) e sobrancelha
            p, n = self.head_surface(hc, hr, sx, sy, sz, x, z + 0.07 * size, 0.01)
            self.disc('EyeDark', p, n, 0.066 * size, 0.014 * size, spin=side * 0.1)
            p, n = self.head_surface(hc, hr, sx, sy, sz, x + side * 0.004, z + 0.125 * size, 0.008)
            self.disc('Hair', p, n, 0.04 * size, 0.008 * size, spin=side * 0.08)

    def face_details(self, hc, hr, hs, mouth='smile', blush=True):
        sx, sy, sz = hs
        self.color('Mouth', '#7A2E2E')
        self.color('Blush', '#FF8FA3')
        if blush:
            for side in (-1, 1):
                p, n = self.head_surface(hc, hr, sx, sy, sz, side * 0.2, hc[2] - 0.1, 0.004)
                self.disc('Blush', p, n, 0.045, 0.022)
        if mouth == 'smile':
            p, n = self.head_surface(hc, hr, sx, sy, sz, 0, hc[2] - 0.15, 0.005)
            self.disc('Mouth', p, n, 0.03, 0.016)
        elif mouth == 'grin':
            p, n = self.head_surface(hc, hr, sx, sy, sz, 0, hc[2] - 0.15, 0.005)
            self.disc('Mouth', p, n, 0.045, 0.024)
            p, n = self.head_surface(hc, hr, sx, sy, sz, 0, hc[2] - 0.142, 0.009)
            self.disc('EyeWhite', p, n, 0.034, 0.009)
        elif mouth == 'calm':
            p, n = self.head_surface(hc, hr, sx, sy, sz, 0, hc[2] - 0.15, 0.005)
            self.disc('Mouth', p, n, 0.022, 0.006)

    def bangs(self, hc, hr, count=7, length=0.16, width=0.075, spread=1.0, tilt=0.0, key='Hair'):
        """Mechas da franja: cones achatados descendo pela testa."""
        for i in range(count):
            t = (i / (count - 1)) - 0.5 if count > 1 else 0
            ang = t * 2.3 * spread
            base = Vector((math.sin(ang) * hr * 0.98, -math.cos(ang) * hr * 0.98, hc[2] + hr * 0.5))
            outward = Vector((math.sin(ang), -math.cos(ang), 0))
            tip = base + Vector((t * 0.05 + tilt, 0, -length * (1 - abs(t) * 0.5))) + outward * 0.045
            self.lock(key, base, tip, width * 1.25, outward, flat=0.45)

    def spikes(self, hc, hr, dirs, length=0.25, radius=0.09, key='Hair'):
        for d in dirs:
            d = Vector(d).normalized()
            base = Vector(hc) + d * hr * 0.85
            side = Vector((0, 0, 1)).cross(d)
            if side.length < 0.1:
                side = Vector((1, 0, 0))
            self.lock(key, base, base + d * length, radius * 1.2, side, flat=0.55)

    # ---------- corpo base ----------
    def body(self, skin, outfit, pants, shoes, girl=False, hs=(1.06, 1.0, 0.96), hr=0.36, hc=(0, 0, 0.9)):
        self.color('Skin', skin)
        self.color('Outfit', outfit)
        self.color('Pants', pants)
        self.color('Shoes', shoes)
        # pernas e sapatos
        for side in (-1, 1):
            self.capsule('Pants', (side * 0.075, 0, 0.1), (side * 0.07, 0, 0.26), 0.05)
            self.sphere('Shoes', (side * 0.078, -0.02, 0.055), scale=(0.065, 0.095, 0.055))
        # tronco (gota)
        self.sphere('Outfit', (0, 0, 0.38), scale=(0.17, 0.13, 0.2))
        self.cone('Outfit', (0, 0, 0.26), (0, 0, 0.53), 0.17, 0.11)
        # braços
        for side in (-1, 1):
            sh = (side * 0.15, 0, 0.5)
            el = (side * 0.22, -0.01, 0.37)
            self.capsule('Outfit', sh, el, 0.05, 0.045)
            self.capsule('Skin', el, (side * 0.245, -0.03, 0.29), 0.038, 0.036)
            self.sphere('Skin', (side * 0.25, -0.035, 0.265), radius=0.045)
        # pescoço e cabeça
        self.cone('Skin', (0, 0, 0.5), (0, 0, 0.6), 0.05, 0.05)
        self.sphere('Skin', hc, scale=tuple(hr * s for s in hs), segs=32, rings=20)
        # orelhas
        for side in (-1, 1):
            self.sphere('Skin', (side * hr * hs[0] * 0.98, 0.02, hc[2] - 0.03), scale=(0.03, 0.05, 0.07))
        self.hc, self.hr, self.hs = Vector(hc), hr, hs
        return Vector(hc), hr, hs

    def hair_cap(self, extra=1.07, back=0.03, face_cut=0.08, key='Hair'):
        """Calota de cabelo: esfera maior com a frente de baixo removida (rosto aparece)."""
        hc, hr, hs = self.hc, self.hr, self.hs
        center = hc + Vector((0, back, 0.03))
        def cut(co):
            rel = co - center
            return rel.y < -0.02 * hr and rel.z < hr * face_cut + 0.25 * hr * (rel.x / hr) ** 2
        self.sphere(key, center, scale=tuple(hr * extra * s for s in hs), segs=32, rings=20, cut=cut)
        # parte de trás/nuca mais cheia
        self.sphere(key, hc + Vector((0, 0.09, -0.08)), scale=(hr * 0.98, hr * 0.85, hr * 0.85), segs=24, rings=14)

    # ---------- saída ----------
    def finish(self, location=(0, 0, 0)):
        objs = []
        for key, bm in self.bms.items():
            hexc, emission = self.colors.get(key, ('#FF00FF', 0.0))
            me = bpy.data.meshes.new(f'{self.name}_{key}')
            bm.to_mesh(me)
            bm.free()
            me.materials.append(get_material(f'{self.name}_{key}', hexc, emission))
            ob = bpy.data.objects.new(f'{self.name}_{key}', me)
            ob.location = location
            ob['hex'] = hexc
            self.coll.objects.link(ob)
            objs.append(ob)
        self.bms = {}
        return objs
