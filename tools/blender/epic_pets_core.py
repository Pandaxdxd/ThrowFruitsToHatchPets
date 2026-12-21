"""
Epic LEGO-Voxel Pet Sculptor Core (v3 Articulated) — ALL 88 Pets (14 Islands + Celestial Event)
Pure Python (zero bpy dependency) so it can be validated standalone and imported by Blender 5.3.

Preserves 100% of the approved Epic LEGO-Voxel geometry while cleanly separating every pet into
articulated limbs (Body, Head, LegFL/FR/BL/BR, LegL/R, LegL1..3/R1..3, WingL/R, FinL/R, ClawL/R,
ArmL/R/T, Tail, CoilMid, Shell, Tent0..7) with exact 3D joint pivots and species gait profiles.

Coordinate system inside VoxelBuilder:
  +X = right
  +Y = up (feet normalized to y = 0)
  -Z = front (animal faces -Z)

When converting to Blender Z-up before glTF export (export_yup=True):
  (bx, by, bz) = (vx, vz, vy)
  -> front (-Z) becomes -Y in Blender -> +Z in glTF -> -Z in Roblox Studio.
"""

import math

# =============================================================================
# 1. HIGH-DENSITY ARTICULATED EPIC LEGO-VOXEL BUILDER
# =============================================================================


class VoxelBuilder:
    def __init__(self, pet_id):
        self.id = pet_id
        self.v = {}           # unified (ix, iy, iz) -> color_key (for exact bounds & audits)
        self.parts = {}       # part_name -> {(ix, iy, iz): color_key}
        self.pivots = {}      # part_name -> (px, py, pz, ang_or_None)
        self.gait = "quadruped_proud"
        self._cur_part = "Body"
        self._sym_pair = None  # None or (pos_x_name, neg_x_name)
        self.palette = {}     # color_key -> (hex_str, emissive_float)
        self.bounds = {}

    def use_part(self, name, pivot=None):
        self._cur_part = name
        self._sym_pair = None
        if pivot is not None and name not in self.pivots:
            if len(pivot) == 4:
                self.pivots[name] = (float(pivot[0]), float(pivot[1]), float(pivot[2]), float(pivot[3]))
            else:
                self.pivots[name] = (float(pivot[0]), float(pivot[1]), float(pivot[2]), None)

    def use_pair(self, pos_name, neg_name, pos_pivot):
        self._sym_pair = (pos_name, neg_name)
        self._cur_part = pos_name
        if pos_pivot is not None:
            ax = abs(float(pos_pivot[0]))
            py = float(pos_pivot[1])
            pz = float(pos_pivot[2])
            if pos_name not in self.pivots:
                self.pivots[pos_name] = (ax, py, pz, None)
            if neg_name not in self.pivots:
                self.pivots[neg_name] = (-ax, py, pz, None)

    def color(self, key, hex_str, emissive=0.0):
        self.palette[key] = (hex_str, float(emissive))

    def _part_for_x(self, ix):
        if self._sym_pair is not None:
            return self._sym_pair[0] if ix >= 0 else self._sym_pair[1]
        return self._cur_part

    def _put(self, c, ix, iy, iz):
        self.v[(ix, iy, iz)] = c
        part = self._part_for_x(ix)
        pm = self.parts.get(part)
        if pm is None:
            pm = {}
            self.parts[part] = pm
        pm[(ix, iy, iz)] = c

    def _has_in_active(self, ix, iy, iz):
        pm = self.parts.get(self._part_for_x(ix))
        return pm is not None and (ix, iy, iz) in pm

    def set(self, c, x, y, z, sym=False):
        ix, iy, iz = int(round(x)), int(round(y)), int(round(z))
        self._put(c, ix, iy, iz)
        if sym and ix != 0:
            self._put(c, -ix, iy, iz)

    def delete(self, x, y, z, sym=False):
        ix, iy, iz = int(round(x)), int(round(y)), int(round(z))
        self.v.pop((ix, iy, iz), None)
        for pm in self.parts.values():
            pm.pop((ix, iy, iz), None)
        if sym and ix != 0:
            self.v.pop((-ix, iy, iz), None)
            for pm in self.parts.values():
                pm.pop((-ix, iy, iz), None)

    def has(self, x, y, z):
        return self._has_in_active(int(round(x)), int(round(y)), int(round(z)))

    def fill(self, c, x0, x1, y0, y1, z0, z1, sym=False):
        xa, xb = int(round(min(x0, x1))), int(round(max(x0, x1)))
        ya, yb = int(round(min(y0, y1))), int(round(max(y0, y1)))
        za, zb = int(round(min(z0, z1))), int(round(max(z0, z1)))
        for x in range(xa, xb + 1):
            for y in range(ya, yb + 1):
                for z in range(za, zb + 1):
                    self._put(c, x, y, z)
                    if sym and x != 0:
                        self._put(c, -x, y, z)

    def ball(self, c, cx, cy, cz, rx, ry, rz, only_existing=False, sym=False):
        x0, x1 = math.floor(cx - rx), math.ceil(cx + rx)
        y0, y1 = math.floor(cy - ry), math.ceil(cy + ry)
        z0, z1 = math.floor(cz - rz), math.ceil(cz + rz)
        irx = 1.0 / max(rx, 0.01)
        iry = 1.0 / max(ry, 0.01)
        irz = 1.0 / max(rz, 0.01)
        for x in range(x0, x1 + 1):
            dx = (x - cx) * irx
            dx2 = dx * dx
            if dx2 > 1.0:
                continue
            for y in range(y0, y1 + 1):
                dy = (y - cy) * iry
                dxy = dx2 + dy * dy
                if dxy > 1.0:
                    continue
                for z in range(z0, z1 + 1):
                    dz = (z - cz) * irz
                    if dxy + dz * dz <= 1.0:
                        if not only_existing or self._has_in_active(x, y, z):
                            self._put(c, x, y, z)
                        if sym and x != 0:
                            if not only_existing or self._has_in_active(-x, y, z):
                                self._put(c, -x, y, z)

    def fur_spike(self, c, c_tip, x, y, z, dx, dy, dz, length, r0=1.4, sym=False):
        steps = max(2, math.ceil(length * 2))
        for s in range(steps + 1):
            u = s / steps
            r = max(0.55, r0 * (1.0 - u * 0.72))
            self.ball(c_tip if u > 0.62 else c, x + dx * u, y + dy * u, z + dz * u, r, r, r, sym=sym)

    def tube(self, c, pts, radii, sym=False, color_fn=None, u0=0.0, u1=1.0):
        samples = []
        is_list = isinstance(radii, (list, tuple))
        for i in range(len(pts) - 1):
            a, b = pts[i], pts[i + 1]
            dist = math.sqrt((b[0] - a[0]) ** 2 + (b[1] - a[1]) ** 2 + (b[2] - a[2]) ** 2)
            steps = max(2, math.ceil(dist * 2.5))
            r_a = radii[min(i, len(radii) - 1)] if is_list else radii
            r_b = radii[min(i + 1, len(radii) - 1)] if is_list else radii
            for s in range(steps + 1):
                t = s / steps
                samples.append((
                    a[0] + (b[0] - a[0]) * t,
                    a[1] + (b[1] - a[1]) * t,
                    a[2] + (b[2] - a[2]) * t,
                    r_a + (r_b - r_a) * t,
                ))
        n = len(samples)
        for idx, (px, py, pz, pr) in enumerate(samples):
            local_u = idx / (n - 1) if n > 1 else 0.0
            u = u0 + (u1 - u0) * local_u
            col = color_fn(u, idx, (px, py, pz)) if color_fn else c
            r = max(0.58, pr)
            self.ball(col, px, py, pz, r, r, r, sym=sym)

    def sculpt_paw_leg(
        self,
        x,
        z_top,
        z_foot,
        h,
        body_c,
        dark_c,
        claw_c,
        armor=False,
        gold_c="G",
        gem_c="C",
        rear=False,
        hoof=False,
    ):
        self.use_pair("LegBR" if rear else "LegFR", "LegBL" if rear else "LegFL", (x + 0.5, h - 0.2, z_top))
        if hoof:
            self.fill(claw_c, x - 1, x + 1, 0, 2, z_foot - 1, z_foot + 1, sym=True)
            self.fill(dark_c, x - 1, x + 1, 2, 3, z_foot - 1, z_foot + 1, sym=True)
        else:
            self.fill(dark_c, x - 1, x + 2, 0, 2, z_foot - 1, z_foot + 2, sym=True)
            self.fill(body_c, x - 1, x + 2, 2, 3, z_foot, z_foot + 2, sym=True)
            for cx in (x - 1, x + 1, x + 2):
                self.fill(claw_c, cx, cx, 0, 1, z_foot - 3, z_foot - 2, sym=True)
                self.set(claw_c, cx, 0, z_foot - 3, sym=True)

        mid_z = z_foot + 2 if rear else z_foot
        self.tube(
            body_c,
            [(x + 0.5, 2.5, z_foot + 0.5), (x + 0.5, h * 0.55, mid_z), (x + 0.5, h + 1.2, z_top)],
            [1.6 if hoof else 1.8, 1.7 if hoof else 1.9, 2.5 if rear else 2.2],
            sym=True,
        )
        if rear:
            self.ball(dark_c, x + 0.5, h - 1.5, z_top + 1.0, 2.3, 3.4, 3.2, sym=True)
        if armor:
            ay = round(h * 0.45)
            self.fill(gold_c, x - 2, x + 3, ay - 2, ay + 2, z_foot - 1, z_foot + 2, sym=True)
            self.fill(gold_c, x, x + 1, ay - 3, ay + 3, z_foot - 2, z_foot - 1, sym=True)
            self.set(gem_c, x, ay, z_foot - 2, sym=True)
            self.set(gem_c, x + 1, ay, z_foot - 2, sym=True)
            self.set(gem_c, x, ay + 1, z_foot - 2, sym=True)
            self.set(gem_c, x + 1, ay - 1, z_foot - 2, sym=True)
        self.use_part("Body")

    def sculpt_pauldron(self, x, y, z, gold_c="G", dark_c="BD", gem_c="C"):
        self.fill(gold_c, x - 1, x + 4, y, y + 1, z - 3, z + 3, sym=True)
        self.fill(gold_c, x, x + 3, y + 2, y + 2, z - 2, z + 2, sym=True)
        self.fill(dark_c, x + 1, x + 3, y + 1, y + 2, z - 1, z + 1, sym=True)
        self.set(gem_c, x + 4, y + 1, z, sym=True)
        self.set(gem_c, x + 3, y + 2, z, sym=True)
        self.fill(gem_c, x + 1, x + 3, y - 1, y - 1, z - 2, z + 2, sym=True)

    def sculpt_tiara(self, y, z, w=4, gold_c="G", gem_c="C", hi_c="CW"):
        self.fill(gold_c, -w, w, y, y, z - 2, z + 1)
        self.fill(gold_c, -1, 1, y - 1, y + 2, z - 3, z - 2)
        self.set(gem_c, 0, y, z - 3)
        self.set(hi_c, 0, y + 1, z - 3)

    def sculpt_wing_pair(self, base_x, base_y, base_z, span, lift, back, colors, bat=False, pair_names=("WingR", "WingL")):
        """Layered stepped Epic LEGO-voxel wings with multi-tone gradient."""
        self.use_pair(pair_names[0], pair_names[1], (base_x, base_y, base_z))
        c0, c1, c2 = colors[0], colors[min(1, len(colors) - 1)], colors[-1]
        pts_top = [
            (base_x, base_y, base_z),
            (base_x + span * 0.48, base_y + lift * 0.65, base_z + back * 0.35),
            (base_x + span, base_y + lift, base_z + back * 0.72),
        ]
        self.tube(c0, pts_top, [2.0, 1.8, 1.1], sym=True)
        if bat:
            self.set(c2, base_x + span * 0.48, base_y + lift * 0.65 + 2, base_z + back * 0.35 - 1, sym=True)
            for rib in range(3):
                f = (rib + 1) / 3.0
                rx = base_x + span * (0.35 + f * 0.58)
                ry = base_y + lift * (0.38 + f * 0.52)
                rz = base_z + back * (0.28 + f * 0.48)
                self.tube(
                    c1,
                    [(rx, ry, rz), (rx * 0.86, ry - 4.8, rz + 3.2), (rx * 0.74, ry - 7.5, rz + 5.8)],
                    [1.2, 1.3, 0.9],
                    sym=True,
                    color_fn=lambda u, i, p: c0 if u < 0.25 else (c1 if u < 0.72 else c2),
                )
        else:
            pts_mid = [
                (base_x + 1.0, base_y - 1.8, base_z + 1.8),
                (base_x + span * 0.56, base_y + lift * 0.36, base_z + back * 0.60),
                (base_x + span * 0.92, base_y + lift * 0.52, base_z + back * 1.02),
            ]
            pts_low = [
                (base_x + 1.0, base_y - 3.8, base_z + 3.8),
                (base_x + span * 0.48, base_y + lift * 0.05, base_z + back * 0.85),
                (base_x + span * 0.80, base_y + lift * 0.14, base_z + back * 1.26),
            ]
            self.tube(c1, pts_mid, [2.1, 2.0, 1.3], sym=True)
            self.tube(c2, pts_low, [1.8, 1.7, 1.1], sym=True)
        self.use_part("Body")

    def normalize(self):
        if not self.v:
            self.bounds = {"w": 1, "h": 1, "d": 1, "shiftZ": 0}
            return self
        xs = [k[0] for k in self.v]
        ys = [k[1] for k in self.v]
        zs = [k[2] for k in self.v]
        min_x, max_x = min(xs), max(xs)
        min_y, max_y = min(ys), max(ys)
        min_z, max_z = min(zs), max(zs)
        shift_z = round((min_z + max_z) * 0.5)
        self.v = {(x, y - min_y, z - shift_z): c for (x, y, z), c in self.v.items()}

        new_parts = {}
        for pname, pm in self.parts.items():
            if not pm:
                continue
            new_parts[pname] = {(x, y - min_y, z - shift_z): c for (x, y, z), c in pm.items()}
        self.parts = new_parts

        new_pivots = {}
        for pname, (px, py, pz, ang) in self.pivots.items():
            if pname in self.parts:
                # Voxel (x, y, z) spans [y, y+1] in Y and [x-0.5, x+0.5] in X, [z-0.5, z+0.5] in Z.
                new_pivots[pname] = (px, py - min_y + 0.5, pz - shift_z, ang)
        self.pivots = new_pivots

        self.bounds = {
            "w": max_x - min_x + 1,
            "h": max_y - min_y + 1,
            "d": max_z - min_z + 1,
            "shiftZ": shift_z,
        }
        return self


def grad_fn(keys):
    n = len(keys)
    def _fn(u, idx, p):
        clamped = max(0.0, min(0.9999, u))
        return keys[min(n - 1, int(clamped * n))]
    return _fn


# =============================================================================
# 2. ILHA 1 — BOSQUE DAS CEREJEIRAS (EXACT APPROVED SCULPTURES + ARTICULATION!)
# =============================================================================


def build_sakura_hoshi():
    v = VoxelBuilder("sakura_hoshi")
    v.gait = "quadruped_proud"
    v.color("B", "#33237A")
    v.color("BD", "#1F1552")
    v.color("BL", "#4E38A8")
    v.color("W", "#F7F6FF")
    v.color("WS", "#D7D3EC")
    v.color("WD", "#B8B2D6")
    v.color("G", "#F7C23E", 0.15)
    v.color("GD", "#C98A1A")
    v.color("C", "#38F5FF", 0.72)
    v.color("CW", "#D8FFFF", 0.85)
    v.color("T1", "#6E2CE8")
    v.color("T2", "#A83BF2", 0.12)
    v.color("T3", "#FF4DB8", 0.28)
    v.color("T4", "#3BE4FF", 0.55)
    v.color("T5", "#C2FFFF", 0.80)
    v.color("P", "#FF9ED2")
    v.color("K", "#12111C")

    v.sculpt_paw_leg(5, -6, -8, 12, "B", "BD", "W", armor=True, gold_c="G", gem_c="C", rear=False)
    v.sculpt_paw_leg(5, 8, 10, 12, "B", "BD", "W", armor=True, gold_c="G", gem_c="C", rear=True)
    v.use_part("Body")
    v.ball("B", 0, 14.5, 1.0, 5.6, 4.6, 11.2)
    v.ball("BL", 0, 17.5, 0.5, 4.4, 2.2, 8.5, only_existing=True)
    v.ball("BD", 0, 11.2, 1.5, 4.2, 2.2, 8.2, only_existing=True)

    v.ball("W", 0, 16.5, -7.8, 6.2, 6.2, 5.2)
    v.ball("WS", 0, 13.5, -8.5, 5.2, 4.8, 4.0)
    for x, y, z, dx, dy, dz, r in [
        (0, 10, -11.5, 0, -4.5, -1.5, 2.2),
        (2.8, 12, -10.8, 1.5, -4.0, -1.2, 1.9),
        (4.8, 15, -9.2, 3.2, -3.5, 1.5, 2.0),
        (5.5, 18.5, -7.5, 3.8, -1.5, 4.2, 2.1),
        (4.5, 21.5, -6.5, 3.2, 0.5, 5.5, 2.0),
        (2.2, 23.0, -6.0, 1.5, 1.8, 5.8, 1.9),
        (0, 23.5, -5.8, 0, 2.2, 6.2, 2.0),
    ]:
        v.fur_spike("W", "WS", x, y, z, dx, dy, dz, 4.5, r, sym=(x != 0))
    v.sculpt_pauldron(5, 16, -5, "G", "BD", "C")

    v.use_part("Head", (0, 20.0, -9.5))
    v.ball("B", 0, 22.8, -11.8, 4.6, 3.8, 4.6)
    v.fill("W", -4, 4, 19, 21, -13, -10)
    v.fill("B", -3, 3, 20, 22, -18, -14)
    v.fill("BL", -2, 2, 22, 23, -19, -15)
    v.fill("BD", -2, 2, 19, 20, -18, -15)
    v.fill("K", -1, 1, 22, 23, -20, -19)
    v.fill("W", 2, 2, 18, 20, -18, -18, sym=True)
    v.set("W", 2, 17, -18, sym=True)
    v.fill("B", 2, 4, 24, 24, -16, -13, sym=True)
    v.fill("C", 2, 4, 23, 23, -16, -14, sym=True)
    v.set("CW", 3, 23, -16, sym=True)
    v.sculpt_tiara(25, -14, 5, "G", "C", "CW")
    for i in range(8):
        y = 26 + i
        x0 = 2 + int(i * 0.25)
        x1 = 5 - int(i * 0.35)
        v.fill("B", x0, max(x0, x1), y, y, -12, -10, sym=True)
        if i <= 5 and x1 > x0:
            v.fill("W", x0, x1 - 1, y, y, -12, -12, sym=True)
        if i >= 5:
            v.set("C", x0, y, -11, sym=True)

    v.use_part("Tail", (0, 15.5, 11.0))
    g_tail = grad_fn(["T1", "T2", "T3", "T4", "T5"])
    for pts in [
        [(0, 15, 11), (-6, 17, 17), (-12, 23, 22), (-15, 31, 20), (-12, 36, 15)],
        [(0, 16, 12), (0, 20, 19), (0, 28, 25), (0, 36, 23), (0, 41, 17)],
        [(0, 15, 11), (6, 17, 17), (12, 23, 22), (15, 31, 20), (12, 36, 15)],
    ]:
        v.tube("T1", pts, [2.4, 3.6, 4.2, 3.2, 1.4], color_fn=g_tail)
    return v.normalize()


def build_sakura_hachi():
    v = VoxelBuilder("sakura_hachi")
    v.gait = "quadruped_proud"
    v.color("B", "#D8792E")
    v.color("BL", "#F29F4B")
    v.color("BD", "#9E4D18")
    v.color("W", "#FFF4E2")
    v.color("WS", "#E6CFAF")
    v.color("G", "#F7C23E", 0.18)
    v.color("GD", "#C98A1A")
    v.color("R", "#E5293E", 0.25)
    v.color("RD", "#9E1426")
    v.color("C", "#FFE866", 0.72)
    v.color("CW", "#FFFDF0", 0.85)
    v.color("K", "#18141A")

    v.sculpt_paw_leg(4, -5, -7, 10, "B", "BD", "W", armor=True, gold_c="G", gem_c="R", rear=False)
    v.sculpt_paw_leg(4, 7, 9, 10, "B", "BD", "W", armor=True, gold_c="G", gem_c="R", rear=True)
    v.use_part("Body")
    v.ball("B", 0, 12.8, 1.0, 5.2, 4.2, 9.8)
    v.ball("BL", 0, 15.6, 0.2, 4.0, 2.0, 7.2, only_existing=True)
    v.ball("R", 0, 14.5, -2.5, 5.4, 2.8, 4.2, only_existing=True)

    v.ball("W", 0, 14.2, -6.8, 5.6, 5.4, 4.6)
    for x, y, z, dx, dy, dz, r in [
        (0, 9, -10, 0, -3.5, -1.2, 2.0),
        (3.2, 11.5, -9.2, 2.0, -3.2, 0.5, 1.8),
        (4.8, 15.5, -7.2, 3.2, -1.5, 3.2, 1.8),
        (2.6, 18.5, -6.2, 2.0, 0.5, 4.2, 1.7),
    ]:
        v.fur_spike("W", "WS", x, y, z, dx, dy, dz, 3.8, r, sym=(x != 0))

    v.ball("R", 0, 15.2, -7.6, 5.8, 1.6, 4.2)
    v.fill("G", -2, 2, 11, 14, -12, -11)
    v.set("C", 0, 12, -12)
    v.set("CW", 0, 13, -12)
    v.tube("R", [(5.0, 14.8, -6.0), (7.8, 13.8, -1.0), (9.0, 12.2, 4.0)], [1.5, 1.4, 1.0])
    v.sculpt_pauldron(4, 14, -4, "G", "RD", "C")

    v.use_part("Head", (0, 17.5, -8.5))
    v.ball("B", 0, 19.8, -10.5, 4.5, 3.8, 4.4)
    v.ball("W", 0, 17.6, -11.2, 4.8, 2.1, 3.0, only_existing=True)
    v.fill("W", -3, 3, 17, 19, -16, -13)
    v.fill("B", -2, 2, 19, 20, -16, -13)
    v.fill("K", -1, 1, 19, 20, -17, -16)
    v.fill("W", 2, 2, 16, 17, -15, -15, sym=True)
    v.fill("C", 2, 3, 20, 20, -15, -14, sym=True)
    v.set("K", 2, 20, -15, sym=True)
    v.set("W", 2, 22, -14, sym=True)
    v.fill("G", -4, 4, 22, 22, -15, -12)
    v.fill("G", -1, 1, 21, 24, -15, -14)
    v.set("R", 0, 22, -15)
    for i in range(6):
        y = 23 + i
        x0 = 2 + int(i * 0.25)
        x1 = 5 - int(i * 0.4)
        v.fill("B", x0, max(x0, x1), y, y, -11, -9, sym=True)
        if i <= 3 and x1 > x0:
            v.set("W", x0, y, -11, sym=True)

    v.use_part("Tail", (0, 13.5, 10.0))
    v.tube(
        "B",
        [(0, 13.5, 10.0), (0, 18.0, 13.5), (0, 23.8, 12.2), (0, 25.2, 7.8), (0, 22.8, 5.2)],
        [2.4, 3.2, 3.3, 2.6, 1.8],
        color_fn=lambda u, i, p: "BD" if u < 0.3 else ("B" if u < 0.58 else ("G" if u < 0.80 else "W")),
    )
    return v.normalize()


def build_sakura_tsuru():
    v = VoxelBuilder("sakura_tsuru")
    v.gait = "bird_tall"
    v.color("W", "#FFFFFF")
    v.color("WS", "#E3E1F2")
    v.color("K", "#1B1D28")
    v.color("KD", "#34384A")
    v.color("R", "#E82A3E", 0.25)
    v.color("RL", "#FF6B85", 0.45)
    v.color("G", "#F7C23E", 0.20)
    v.color("BK", "#D4BD88")
    v.color("BD", "#A68E5E")
    v.color("LG", "#4E4A5A")
    v.color("C", "#FF84C6", 0.45)

    for sx in (-3, 3):
        v.use_part("LegR" if sx > 0 else "LegL", (sx, 13.2, 1.5))
        v.fill("LG", sx, sx + (1 if sx > 0 else -1), 1, 13, 1, 2)
        v.fill("G", sx - 1, sx + 1, 5, 6, 0, 2)
        v.fill("W", sx - 1, sx + 1, 11, 14, 0, 3)
        v.fill("K", sx, sx, 0, 1, -3, 3)
        v.fill("K", sx + (2 if sx > 0 else -2), sx + (1 if sx > 0 else -1), 0, 0, -2, 0)
        v.fill("K", sx + (-1 if sx > 0 else 1), sx + (-1 if sx > 0 else 1), 0, 0, -2, 0)

    v.use_part("Body")
    v.ball("W", 0, 17.5, 1.0, 5.2, 4.6, 8.2)
    v.ball("WS", 0, 14.2, 1.0, 4.2, 2.4, 6.4, only_existing=True)

    v.use_part("Tail", (0, 16.5, 8.8))
    v.ball("K", 0, 16.5, 9.5, 4.0, 3.6, 4.2)
    v.tube("K", [(0, 16.0, 10.5), (0, 12.5, 14.5), (0, 9.5, 16.5)], [3.2, 2.6, 1.6])

    v.use_pair("WingR", "WingL", (4.5, 18.0, 0.5))
    v.tube("W", [(4.5, 19.0, -1.0), (10.5, 22.5, 2.0), (15.5, 25.5, 6.5)], [2.2, 2.0, 1.3], sym=True)
    v.tube("WS", [(5.5, 17.2, 1.0), (10.8, 19.5, 5.0), (14.5, 21.0, 9.2)], [2.2, 2.1, 1.4], sym=True)
    v.tube("K", [(5.5, 15.2, 3.5), (9.8, 16.8, 7.5), (13.0, 17.5, 11.2)], [1.8, 1.7, 1.2], sym=True)

    v.use_part("Head", (0, 19.2, -5.6))
    v.tube("W", [(0, 19.5, -5.8), (0, 23.5, -7.8), (0, 28.0, -8.2), (0, 32.0, -7.2), (0, 34.5, -8.2)], [2.8, 2.1, 1.8, 1.7, 1.9])
    for y in range(22, 34):
        for z in range(-10, -6):
            if v.has(0, y, z):
                v.set("K", 0, y, z)
            if v.has(1, y, z):
                v.set("K", 1, y, z, sym=True)
    v.ball("W", 0, 35.0, -9.2, 3.0, 2.6, 3.4)
    v.fill("K", -2, 2, 33, 35, -13, -11)
    v.fill("R", -2, 2, 37, 38, -10, -7)
    v.fill("RL", -1, 1, 39, 39, -9, -8)
    v.set("G", 0, 37, -12)
    v.set("C", 0, 38, -12)
    v.set("G", 3, 35, -10, sym=True)
    v.set("K", 3, 35, -11, sym=True)
    v.fill("BK", -1, 1, 33, 35, -16, -13)
    v.fill("BD", 0, 0, 34, 34, -20, -17)
    return v.normalize()


def build_sakura_pon(pet_id="sakura_pon", lantern=False):
    v = VoxelBuilder(pet_id)
    v.gait = "quadruped_fast"
    v.color("B", "#8F5B34" if not lantern else "#9A745A")
    v.color("BL", "#B57B4C" if not lantern else "#BC987E")
    v.color("BD", "#5C371D" if not lantern else "#5E402E")
    v.color("K", "#281B14")
    v.color("C", "#F4E4C8")
    v.color("CS", "#D8C09B")
    v.color("W", "#FFFFFF")
    v.color("I", "#FFB838", 0.45)
    v.color("G", "#3EC452" if not lantern else "#F7C23E", 0.25)
    v.color("GL", "#88FF8E" if not lantern else "#FF7A38", 0.72)
    v.color("GD", "#247A33" if not lantern else "#D62839", 0.20)

    v.sculpt_paw_leg(4, -5, -6, 8, "K", "K", "CS", armor=lantern, gold_c="G", gem_c="GL", rear=False)
    v.sculpt_paw_leg(4, 6, 7, 8, "K", "BD", "CS", armor=lantern, gold_c="G", gem_c="GL", rear=True)
    v.use_part("Body")
    v.ball("B", 0, 10.6, 0.5, 5.8, 4.8, 9.2)
    v.ball("BD", 0, 13.8, 1.2, 4.6, 2.2, 7.2, only_existing=True)
    v.ball("BL", 0, 11.2, -3.2, 5.0, 3.8, 4.6, only_existing=True)
    v.ball("C", 0, 8.8, -5.8, 4.4, 3.6, 3.4)
    v.fur_spike("C", "CS", 0, 6.8, -8.5, 0, -2.5, -1.0, 3.0, 1.6, sym=False)
    v.fur_spike("C", "CS", 3.0, 8.5, -7.8, 1.8, -2.2, 0.5, 3.0, 1.5, sym=True)
    if lantern:
        v.ball("GD", 0, 12.2, -7.2, 5.5, 1.5, 4.0)
        v.fill("K", 8, 9, 2, 19, -8, -7)
        v.fill("K", 8, 12, 19, 19, -8, -7)
        v.fill("G", 10, 14, 15, 16, -10, -6)
        v.ball("GL", 12, 12.5, -8, 2.6, 3.0, 2.6)
        v.fill("G", 10, 14, 9, 10, -10, -6)
        v.fill("GD", 11, 13, 6, 8, -9, -7)

    v.use_part("Head", (0, 13.5, -7.2))
    v.ball("B", 0, 15.2, -9.8, 5.4, 4.2, 4.8)
    v.ball("C", 0, 13.0, -10.8, 5.8, 2.2, 3.0, only_existing=True)
    v.fill("C", -2, 2, 13, 15, -16, -13)
    v.fill("K", -1, 1, 15, 15, -17, -16)
    v.fill("K", 2, 5, 14, 17, -14, -12, sym=True)
    v.fill("C", 0, 0, 17, 19, -14, -13)
    v.set("I", 3, 16, -15, sym=True)
    v.set("K", 2, 16, -15, sym=True)
    v.set("W", 4, 16, -14, sym=True)
    v.ball("K", 4.6, 19.6, -9.4, 2.0, 2.0, 1.4, sym=True)
    v.ball("C", 4.4, 19.4, -10.2, 1.1, 1.1, 0.7, sym=True)
    if not lantern:
        v.fill("GD", 0, 0, 19, 20, -10, -10)
        v.ball("G", 1.2, 21.2, -10.0, 3.2, 0.9, 2.2)
        v.fill("GL", -1, 3, 22, 22, -10, -10)
        v.set("GL", 4, 21, -10)

    v.use_part("Tail", (0, 11.2, 9.2))
    v.tube(
        "B",
        [(0, 11.2, 9.2), (0, 11.8, 14.5), (0, 14.8, 19.5), (0, 19.2, 21.5), (0, 21.5, 18.8)],
        [2.8, 3.5, 3.6, 3.0, 2.0],
        color_fn=lambda u, i, p: "K" if int(u * 6.0) % 2 == 1 else ("C" if u > 0.8 else "B"),
    )
    return v.normalize()


def build_sakura_kero(pet_id="sakura_kero", swamp_mode=False):
    v = VoxelBuilder(pet_id)
    v.gait = "frog_hop"
    if swamp_mode:
        v.color("G", "#5A8E32")
        v.color("GL", "#7EB648")
        v.color("GD", "#36541D")
        v.color("C", "#C9E89C")
        v.color("CS", "#9BC46A")
        v.color("O", "#6B4E35")
        v.color("OD", "#453020")
        v.color("Y", "#C4FF4D", 0.55)
        v.color("YW", "#F4FFD0", 0.72)
        v.color("E", "#12161E")
        v.color("P", "#8BC34A")
        v.color("F", "#558B2F")
    else:
        v.color("G", "#4BA83E")
        v.color("GL", "#72CF58")
        v.color("GD", "#2E7326")
        v.color("C", "#E2F6B6")
        v.color("CS", "#BCE082")
        v.color("O", "#FF9436")
        v.color("OD", "#CC6418")
        v.color("Y", "#FFD54F", 0.45)
        v.color("YW", "#FFFAD2", 0.65)
        v.color("E", "#12161E")
        v.color("P", "#FF9CC4")
        v.color("F", "#FF5E9E", 0.25)

    v.use_part("Body")
    v.ball("G", 0, 6.2, -1.5, 6.2, 4.4, 6.0)
    v.ball("G", 0, 4.8, 3.8, 6.0, 3.6, 4.8)
    v.ball("GL", 0, 8.8, -0.5, 4.4, 2.0, 4.6, only_existing=True)
    for x, y, z, r in [(3, 8, 2, 1.5), (2, 6.5, 6, 1.4), (0, 9.5, 3, 1.3), (4.5, 6, -1, 1.3)]:
        v.ball("GD", x, y, z, r, r, r, sym=(x != 0), only_existing=True)
    v.ball("C", 0, 3.2, -2.5, 5.0, 2.4, 5.2, only_existing=True)
    v.ball("C" if not swamp_mode else "Y", 0, 4.2, -6.5, 4.6 if swamp_mode else 4.2, 2.6 if swamp_mode else 2.2, 3.0 if swamp_mode else 2.6)
    v.ball("G", 0, 8.2, -6.4, 6.2, 3.4, 4.6)
    v.ball("GL", 0, 10.0, -6.0, 4.6, 1.6, 3.0, only_existing=True)
    v.fill("GD", -5, 5, 6, 6, -11, -10)
    v.set("GD", 6, 7, -9, sym=True)
    v.set("E", 2, 8, -11, sym=True)
    v.ball("G", 4.4, 11.8, -6.6, 2.5, 2.6, 2.5, sym=True)
    v.fill("Y", 3, 6, 11, 13, -9, -8, sym=True)
    v.fill("E", 4, 5, 11, 13, -9, -9, sym=True)
    v.set("YW", 5, 13, -9, sym=True)
    if swamp_mode:
        v.ball("F", 0, 12.2, -3.5, 4.8, 0.8, 4.4)
        v.delete(0, 12, -7)
        v.delete(0, 12, -8)
        v.ball("Y", 2.0, 13.5, -3.5, 1.1, 1.1, 1.1)
    else:
        for px, pz in [(0, -2), (2, 0), (-2, 0), (1, 2), (-1, 2)]:
            v.ball("F", px, 12.2, -3.5 + pz, 1.3, 0.8, 1.3)
            v.set("P", px, 13, -3.5 + pz)
        v.ball("Y", 0, 13.0, -3.5, 1.1, 1.0, 1.1)

    v.use_pair("LegBR", "LegBL", (5.8, 4.5, 4.2))
    v.ball("G", 6.8, 4.2, 4.2, 2.8, 2.8, 4.4, sym=True)
    v.ball("GD", 7.4, 5.4, 4.6, 2.0, 1.6, 3.0, sym=True, only_existing=True)
    v.tube("G", [(7.4, 3.0, 7.6), (8.8, 1.8, 3.5), (8.0, 1.0, 0.2)], [1.6, 1.4, 1.2], sym=True)
    v.fill("O", 7, 10, 0, 1, -2, 1, sym=True)
    v.fill("OD", 6, 6, 0, 0, -4, -2, sym=True)
    v.fill("OD", 8, 9, 0, 0, -4, -2, sym=True)
    v.fill("OD", 11, 11, 0, 0, -3, -1, sym=True)

    v.use_pair("LegFR", "LegFL", (5.4, 5.4, -4.2))
    v.tube("G", [(5.6, 5.6, -4.2), (7.2, 3.0, -6.4), (6.2, 1.2, -7.8)], [1.7, 1.4, 1.2], sym=True)
    v.fill("O", 5, 8, 0, 1, -10, -7, sym=True)
    v.set("OD", 4, 0, -11, sym=True)
    v.set("OD", 7, 0, -11, sym=True)
    v.set("OD", 9, 0, -10, sym=True)
    return v.normalize()


def build_sakura_mochi(pet_id="sakura_mochi", variant="sakura"):
    v = VoxelBuilder(pet_id)
    v.gait = "bunny_hop"
    if variant == "mushroom":
        v.color("W", "#FAF9FF")
        v.color("WS", "#E2DDF0")
        v.color("WD", "#C4BDD9")
        v.color("P", "#FF9EB5")
        v.color("F", "#E52B3C", 0.20)
        v.color("R", "#FF5252", 0.45)
        v.color("E", "#181624")
        v.color("Y", "#FFE680", 0.55)
        v.color("G", "#66BB6A")
    elif variant == "candy":
        v.color("W", "#FFD1E8")
        v.color("WS", "#F2A5CA")
        v.color("WD", "#D982B0")
        v.color("P", "#8AE4FF", 0.22)
        v.color("F", "#FF5CA8", 0.30)
        v.color("R", "#40D8FF", 0.55)
        v.color("E", "#241630")
        v.color("Y", "#FFF066", 0.45)
        v.color("G", "#90F0FF")
    elif variant == "cosmic":
        v.color("W", "#ECEFF8")
        v.color("WS", "#C4CBE0")
        v.color("WD", "#8B94B8")
        v.color("P", "#FFD54F", 0.40)
        v.color("F", "#7C4DFF", 0.45)
        v.color("R", "#FFD54F", 0.65)
        v.color("E", "#141226")
        v.color("Y", "#FFE680", 0.72)
        v.color("G", "#38F5FF", 0.60)
    else:
        v.color("W", "#FAF9FF")
        v.color("WS", "#E2DDF0")
        v.color("WD", "#C4BDD9")
        v.color("P", "#FFA6C8")
        v.color("F", "#FF5E9C", 0.25)
        v.color("R", "#FF4D88", 0.45)
        v.color("E", "#181624")
        v.color("Y", "#FFD54F", 0.40)
        v.color("G", "#52BD54")

    v.use_pair("LegBR", "LegBL", (4.2, 5.2, 2.8))
    v.fill("WS", 3, 5, 0, 2, -4, 5, sym=True)
    for cx in (3, 4, 5):
        v.set("WD", cx, 0, -5, sym=True)
    v.ball("W", 4.6, 4.8, 3.0, 3.0, 3.8, 4.4, sym=True)
    v.ball("WS", 4.8, 3.4, 4.0, 2.6, 2.6, 3.4, sym=True, only_existing=True)

    v.use_part("Body")
    v.ball("W", 0, 6.4, 1.8, 5.0, 4.8, 6.4)
    v.ball("W", 0, 7.6, -2.5, 4.4, 4.2, 4.2)
    v.fur_spike("W", "WS" if variant != "candy" else "P", 0, 6.0, -6.5, 0, -2.8, -1.5, 3.4, 1.8, sym=False)
    v.fur_spike("W", "WS" if variant != "candy" else "P", 2.8, 7.2, -5.8, 1.8, -2.2, -0.5, 3.0, 1.5, sym=True)
    if variant == "cosmic":
        v.ball("F", 0, 11.5, 1.8, 5.4, 2.0, 6.8, only_existing=True)

    v.use_pair("LegFR", "LegFL", (2.5, 6.8, -5.0))
    v.fill("W", 2, 3, 1, 7, -6, -4, sym=True)
    v.fill("WS", 2, 3, 0, 1, -7, -5, sym=True)
    v.set("WD", 2, 0, -8, sym=True)
    v.set("WD", 3, 0, -8, sym=True)

    v.use_part("Tail", (0, 5.0, 8.2))
    v.ball("W" if variant != "candy" else "P", 0, 5.0, 9.2, 3.0, 3.0, 2.8)
    v.ball("WS", 0, 3.6, 9.8, 2.5, 1.8, 2.2, only_existing=True)

    v.use_part("Head", (0, 10.5, -4.5))
    v.ball("W", 0, 12.8, -4.8, 4.6, 4.0, 4.8)
    v.ball("W", 0, 12.0, -8.5, 3.2, 2.8, 2.8)
    v.fill("W", -2, 2, 11, 13, -11, -10)
    v.fill("F", -1, 1, 12, 13, -12, -12)
    v.fill("W", -1, 1, 10, 10, -11, -11)
    v.fill("W", 3, 4, 15, 15, -9, -7, sym=True)
    v.fill("R", 4, 4, 13, 14, -9, -7, sym=True)
    v.set("E", 4, 13, -9, sym=True)
    v.set("W", 4, 14, -9, sym=True)
    v.set("P", 4, 11, -9, sym=True)
    for i in range(11):
        y = 16 + i
        xb = 2 + int(i * 0.28)
        zb = -4 + int(i * 0.55)
        w = 2 if i < 8 else 1
        v.fill("W", xb, xb + w, y, y, zb, zb + 1, sym=True)
        if 1 <= i <= 8:
            v.fill("P", xb, xb + max(0, w - 1), y, y, zb, zb, sym=True)

    if variant == "mushroom":
        v.ball("F", 0, 19.0, -4.8, 7.6, 3.6, 7.2)
        v.ball("WS", 0, 16.5, -4.8, 6.2, 1.2, 5.8)
        for sx, sy, sz in [(0, 22, -5), (4, 20, -8), (-4, 20, -2), (5, 19, -2), (-5, 19, -8), (0, 20, -11)]:
            v.ball("W", sx, sy, sz, 1.3, 1.1, 1.3, only_existing=True)
    elif variant == "candy":
        v.ball("P", 0, 16.8, -5.0, 2.2, 1.6, 1.8)
        v.fill("F", 2, 4, 16, 18, -6, -4, sym=True)
        v.set("Y", 0, 17, -7)
    elif variant == "cosmic":
        v.fill("Y", -2, 2, 15, 15, -10, -10)
        v.set("Y", -2, 16, -10)
        v.set("Y", 2, 16, -10)
        v.set("G", 0, 17, -10)
    else:
        for px, py in [(0, 1.5), (1.5, 0), (-1.5, 0), (1, -1.3), (-1, -1.3)]:
            v.ball("F", 6.5 + px, 16.5 + py, -5.0, 1.1, 1.1, 0.9)
        v.ball("Y", 6.5, 16.5, -5.6, 0.9, 0.9, 0.9)
        v.fill("G", 5, 7, 14, 15, -3, -2)
    return v.normalize()


# =============================================================================
# 3. HIGH-DENSITY ARTICULATED ARCHETYPE SCULPTORS (ALL OTHER 82 PETS!)
# =============================================================================


def build_hero_quadruped(pet_id, cfg):
    v = VoxelBuilder(pet_id)
    for k, val in cfg["pal"].items():
        if isinstance(val, tuple):
            v.color(k, val[0], val[1])
        else:
            v.color(k, val, 0.0)

    armor = cfg.get("armor", False)
    mythic = cfg.get("mythic", False)
    scale_h = cfg.get("leg_h", 11 if armor else 9)
    bulk = cfg.get("bulk", 1.0)
    hoof = cfg.get("hoof", False)

    if cfg.get("wings"):
        v.gait = "quadruped_winged"
    elif bulk >= 1.15 or cfg.get("pattern") == "humps":
        v.gait = "quadruped_heavy"
    elif bulk <= 0.91:
        v.gait = "quadruped_fast"
    else:
        v.gait = "quadruped_proud"

    lx = round(4.5 * bulk)
    z_front = round(-6 * bulk)
    z_back = round(7.5 * bulk)

    v.sculpt_paw_leg(lx, z_front + 1, z_front - 1, scale_h, "B", "BD", "CL", armor=armor, gold_c="G", gem_c="C", rear=False, hoof=hoof)
    v.sculpt_paw_leg(lx, z_back - 1, z_back + 1, scale_h, "B", "BD", "CL", armor=armor, gold_c="G", gem_c="C", rear=True, hoof=hoof)

    v.use_part("Body")
    body_y = scale_h + 2.2
    bw = 5.4 * bulk
    bh = 4.4 * bulk
    bl = 10.2 * bulk
    v.ball("B", 0, body_y, 0.8, bw, bh, bl)
    v.ball("BL", 0, body_y + bh * 0.62, 0.2, bw * 0.78, bh * 0.45, bl * 0.75, only_existing=True)
    v.ball("BD", 0, body_y - bh * 0.65, 1.2, bw * 0.75, bh * 0.48, bl * 0.72, only_existing=True)

    pattern = cfg.get("pattern")
    if pattern == "stripes":
        bm = v.parts.get("Body", {})
        for x, y, z in list(bm.keys()):
            if z in (-4, -3, 0, 1, 4, 5, 8) and y > body_y - 2.5 and abs(x) >= bw * 0.42:
                bm[(x, y, z)] = "S"
                v.v[(x, y, z)] = "S"
    elif pattern == "cracks":
        for cx, cy, cz in [(3, body_y + 2, -2), (-3, body_y + 2, 2), (0, body_y + 3, 4), (4, body_y, 3)]:
            v.ball("C", cx, cy, cz, 1.5, 1.2, 1.5, only_existing=True)
    elif pattern == "rug":
        v.ball("S", 0, body_y + bh * 0.9, 1.0, bw * 0.85, 3.6, 5.4)
        v.ball("G", 0, body_y + bh * 0.6, 1.0, bw * 0.98, 2.2, 6.2, only_existing=True)
    elif pattern == "humps":
        v.ball("B", 0, body_y + bh * 0.85, -2.5, 3.6, 3.8, 3.4)
        v.ball("B", 0, body_y + bh * 0.85, 4.5, 3.6, 3.8, 3.4)
        v.fill("S", -4, 4, round(body_y + 1), round(body_y + 5), -5, 6)
        v.fill("G", -5, 5, round(body_y + 1), round(body_y + 2), -5, 6)
    elif pattern == "moss":
        v.ball("S", 0, body_y + bh * 0.72, 0.5, bw * 0.82, 2.4, bl * 0.72, only_existing=True)
        for mx, mz in [(-3, -1), (2, 3), (-1, 5)]:
            v.fill("CL", mx, mx, round(body_y + bh), round(body_y + bh + 2), mz, mz)
            v.ball("C", mx, body_y + bh + 2.5, mz, 1.8, 1.0, 1.8)
    elif pattern == "sprinkles":
        for sx, sy, sz, sc in [
            (4, body_y + 2, -1, "C"), (-4, body_y + 2, 2, "G"),
            (3, body_y + 3, 4, "S"), (-3, body_y + 1, -3, "C"), (0, body_y + 4, 1, "G"),
        ]:
            v.set(sc, sx, sy, sz)
    elif pattern == "stars":
        for sx, sy, sz in [(4, body_y + 2, -2), (-4, body_y + 1, 1), (3, body_y + 3, 4), (-3, body_y + 2, 6), (0, body_y + 4, 2)]:
            v.set("C", sx, sy, sz)
            v.set("CW", sx, sy + 1, sz)

    mane_style = cfg.get("mane", "ruff")
    mane_z = -7.2 * bulk
    if mane_style in ("epic", "solar"):
        r_m = 6.6 * bulk if mane_style == "solar" else 5.8 * bulk
        v.ball("M", 0, body_y + 2.2, mane_z, r_m, r_m, 5.0 * bulk)
        v.ball("MS", 0, body_y - 0.8, mane_z - 0.8, r_m * 0.84, r_m * 0.78, 3.8 * bulk)
        sp_list = [
            (0, body_y - 4.0, mane_z - 3.6, 0, -4.4, -1.5, 2.2),
            (3.0, body_y - 2.0, mane_z - 2.8, 1.8, -3.8, -1.0, 1.9),
            (5.0, body_y + 1.0, mane_z - 1.2, 3.6, -3.0, 1.6, 2.0),
            (5.8, body_y + 4.4, mane_z + 0.5, 4.2, -1.0, 4.0, 2.1),
            (4.5, body_y + 7.2, mane_z + 1.2, 3.5, 1.0, 5.2, 2.0),
            (2.2, body_y + 8.6, mane_z + 1.5, 1.8, 2.2, 5.5, 1.9),
            (0, body_y + 9.2, mane_z + 1.8, 0, 2.6, 5.8, 2.0),
        ]
        if mane_style == "solar":
            for ang_i in range(10):
                ang = (ang_i / 10.0) * math.tau
                dx = math.sin(ang) * 5.2
                dy = math.cos(ang) * 5.2
                v.fur_spike("M", "C", dx * 0.65, body_y + 5.0 + dy * 0.65, mane_z - 1.0, dx, dy, 2.5, 5.2, 2.0, sym=False)
        for sx, sy, sz, dx, dy, dz, r in sp_list:
            v.fur_spike("M", "MS", sx, sy, sz, dx, dy, dz, 4.4, r, sym=(sx != 0))
    elif mane_style == "ruff":
        v.ball("M", 0, body_y + 0.5, mane_z, 5.0 * bulk, 4.5 * bulk, 3.8)
        v.fur_spike("M", "MS", 0, body_y - 2.5, mane_z - 2.5, 0, -3.2, -1.0, 3.2, 1.8, sym=False)
        v.fur_spike("M", "MS", 3.0, body_y - 1.0, mane_z - 2.0, 2.0, -2.5, 0.5, 3.0, 1.6, sym=True)
    elif mane_style == "scarf":
        v.ball("M", 0, body_y + 1.2, mane_z, 5.6 * bulk, 2.0, 4.2)
        v.tube("M", [(4.8, body_y + 1.0, mane_z + 1.0), (8.0, body_y, mane_z + 5.5), (9.0, body_y - 1.5, mane_z + 10.0)], [1.6, 1.4, 1.0])

    if armor:
        v.sculpt_pauldron(lx, round(body_y + 1.5), round(z_front + 1), "G", "BD", "C")
    if cfg.get("lollipop"):
        v.fill("CL", 8, 9, 2, 16, -5, -4)
        v.ball("C", 8.5, 19.0, -4.5, 4.2, 4.2, 1.4)
        v.ball("M", 8.5, 19.0, -5.0, 2.4, 2.4, 1.2)
        v.set("CL", 8, 19, -6)

    wing_type = cfg.get("wings")
    if wing_type:
        w_cols = cfg.get("wing_cols", ["M", "MS", "G"])
        v.sculpt_wing_pair(bw * 0.8, body_y + 3.2, -1.5, 11.5 if mythic else 9.5, 8.5 if mythic else 6.8, 7.5, w_cols, bat=(wing_type == "bat"))

    neck_h = cfg.get("neck_h", 5.5)
    head_y = body_y + neck_h + (2.5 if mane_style in ("epic", "solar") else 0.5)
    head_z = mane_z - (3.8 if not cfg.get("long_neck") else 5.5)
    v.use_part("Head", (0, body_y + 3.0 if cfg.get("long_neck") else head_y - 2.6, mane_z + 0.5 if cfg.get("long_neck") else head_z + 2.2))
    if cfg.get("long_neck"):
        v.tube("B", [(0, body_y + 2.5, mane_z + 1.0), (0, body_y + 6.5, mane_z - 2.2), (0, head_y - 1.0, head_z + 1.5)], [3.2, 2.6, 2.5])
        if cfg.get("equine_mane"):
            v.tube("M", [(0, body_y + 5.0, mane_z + 3.0), (0, body_y + 9.0, mane_z + 0.5), (0, head_y + 2.5, head_z + 3.5)], [1.8, 2.1, 1.6], color_fn=grad_fn(["M", "MS", "C"]))

    hr = cfg.get("head_r", 4.5)
    v.ball("B", 0, head_y, head_z, hr, hr * 0.85, hr)
    v.fill("M", -round(hr - 0.5), round(hr - 0.5), round(head_y - 3.2), round(head_y - 1.2), round(head_z - 1.5), round(head_z + 1.5))

    snout_type = cfg.get("snout", "canine")
    if snout_type == "canine":
        v.fill("B", -3, 3, round(head_y - 2.4), round(head_y - 0.4), round(head_z - 6.2), round(head_z - 2.2))
        v.fill("BL", -2, 2, round(head_y - 0.6), round(head_y + 0.4), round(head_z - 7.0), round(head_z - 3.0))
        v.fill("BD", -2, 2, round(head_y - 3.4), round(head_y - 2.4), round(head_z - 6.0), round(head_z - 3.0))
        v.fill("K", -1, 1, round(head_y - 0.6), round(head_y + 0.4), round(head_z - 8.0), round(head_z - 7.0))
        if cfg.get("fangs", armor or mythic):
            v.fill("CL", 2, 2, round(head_y - 4.4), round(head_y - 2.4), round(head_z - 6.0), round(head_z - 6.0), sym=True)
    elif snout_type == "short":
        v.fill("M", -3, 3, round(head_y - 2.4), round(head_y - 0.2), round(head_z - 5.2), round(head_z - 2.5))
        v.fill("K", -1, 1, round(head_y - 0.8), round(head_y + 0.2), round(head_z - 6.0), round(head_z - 5.2))
        if cfg.get("fangs"):
            v.fill("CL", 2, 2, round(head_y - 3.8), round(head_y - 2.2), round(head_z - 5.0), round(head_z - 5.0), sym=True)
    elif snout_type == "beak":
        v.fill("G", -2, 2, round(head_y - 2.0), round(head_y + 0.5), round(head_z - 6.5), round(head_z - 3.0))
        v.fill("G", -1, 1, round(head_y - 3.2), round(head_y - 1.5), round(head_z - 7.5), round(head_z - 5.5))
    elif snout_type == "boar":
        v.fill("MS", -3, 3, round(head_y - 2.5), round(head_y + 0.5), round(head_z - 6.5), round(head_z - 3.0))
        v.set("K", 1, round(head_y - 0.5), round(head_z - 7.0), sym=True)
        v.tube("CL", [(2.8, head_y - 2.0, head_z - 5.2), (4.2, head_y - 0.5, head_z - 7.8), (3.8, head_y + 3.0, head_z - 8.2)], [1.2, 1.0, 0.7], sym=True)
    elif snout_type == "rhino":
        v.fill("B", -3, 3, round(head_y - 2.5), round(head_y + 1.0), round(head_z - 7.5), round(head_z - 2.5))
        v.tube("G", [(0, head_y + 0.5, head_z - 6.8), (0, head_y + 4.5, head_z - 8.5), (0, head_y + 8.5, head_z - 7.2)], [1.8, 1.3, 0.7], color_fn=grad_fn(["G", "C", "CW"]))
        v.tube("G", [(0, head_y + 1.5, head_z - 3.8), (0, head_y + 4.2, head_z - 4.2)], [1.3, 0.7])

    if cfg.get("visor"):
        v.fill("C", -4, 4, round(head_y), round(head_y + 1), round(head_z - 4.8), round(head_z - 3.2))
        v.fill("CW", -2, 2, round(head_y + 1), round(head_y + 1), round(head_z - 4.8), round(head_z - 4.2))
    else:
        v.fill("B", 2, 4, round(head_y + 1.4), round(head_y + 1.4), round(head_z - 4.5), round(head_z - 1.5), sym=True)
        v.fill("C", 2, 4, round(head_y + 0.4), round(head_y + 0.4), round(head_z - 4.5), round(head_z - 2.5), sym=True)
        v.set("CW", 3, round(head_y + 0.4), round(head_z - 4.5), sym=True)

    if armor or mythic:
        v.sculpt_tiara(round(head_y + 2.6), round(head_z - 2.5), round(hr), "G", "C", "CW")
    if cfg.get("headdress"):
        for y_off in range(-4, 4):
            col = "S" if y_off % 2 == 0 else "G"
            v.fill(col, 5, 7, round(head_y + y_off), round(head_y + y_off), round(head_z - 2), round(head_z + 2), sym=True)
        v.fill("G", -6, 6, round(head_y + 3.5), round(head_y + 4.5), round(head_z - 3), round(head_z + 2))
        v.fill("S", -4, 4, round(head_y + 4.5), round(head_y + 5.2), round(head_z - 2), round(head_z + 1))
        v.set("C", 0, round(head_y + 4.5), round(head_z - 3.5))
    if cfg.get("halo"):
        for hi in range(16):
            ang = (hi / 16.0) * math.tau
            v.set("G", round(math.cos(ang) * 4.5), round(head_y + 8.5), round(head_z + math.sin(ang) * 3.5))

    ear_type = cfg.get("ears", "pointy")
    if ear_type == "pointy":
        eh = 8 if cfg.get("tall_ears") else 6
        for i in range(eh):
            ey = round(head_y + 3.2 + i)
            x0 = 2 + int(i * 0.25)
            x1 = 5 - int(i * 0.35)
            v.fill("B", x0, max(x0, x1), ey, ey, round(head_z - 0.5), round(head_z + 1.5), sym=True)
            if i <= eh - 3 and x1 > x0:
                v.fill("M", x0, x1 - 1, ey, ey, round(head_z - 0.5), round(head_z - 0.5), sym=True)
    elif ear_type == "round":
        v.ball("B", 4.2, head_y + 3.8, head_z + 0.5, 2.0, 2.0, 1.4, sym=True)
        v.ball("M", 4.0, head_y + 3.6, head_z - 0.3, 1.1, 1.1, 0.7, sym=True)
    elif ear_type == "floppy":
        v.tube("B", [(4.2, head_y + 2.0, head_z), (5.8, head_y - 1.5, head_z - 0.5), (5.2, head_y - 4.5, head_z + 0.5)], [1.6, 1.8, 1.3], sym=True)
    elif ear_type == "antlers":
        g_ant = grad_fn(["G", "T3", "T4", "T5"])
        v.tube("G", [(2.5, head_y + 3.5, head_z), (6.5, head_y + 8.5, head_z + 1.5), (10.5, head_y + 14.5, head_z + 0.5), (12.0, head_y + 18.5, head_z - 2.0)], [1.4, 1.3, 1.1, 0.7], sym=True, color_fn=g_ant)
        v.tube("T4", [(6.5, head_y + 8.5, head_z + 1.5), (4.5, head_y + 13.0, head_z - 3.0)], [1.0, 0.7], sym=True)
        v.tube("T5", [(9.5, head_y + 13.0, head_z + 1.0), (14.5, head_y + 15.0, head_z + 2.5)], [0.9, 0.6], sym=True)
        v.ball("B", 4.5, head_y + 2.5, head_z + 1.5, 2.0, 1.2, 1.2, sym=True)

    tail_type = cfg.get("tail", "plume")
    t_cols = cfg.get("tail_cols", ["B", "BL", "M", "C", "CW"])
    g_tail = grad_fn(t_cols)
    tz0 = round(bl + 0.8)
    v.use_part("Tail", (0, body_y + 0.5, tz0))
    if tail_type == "triple":
        for sx, h_top, z_out in [(-1, 35, 21), (0, 40, 24), (1, 35, 21)]:
            pts = [
                (0, body_y + 0.5, tz0),
                (sx * 6, body_y + 3.0, tz0 + 6),
                (sx * 12, body_y + 9.0, tz0 + 11),
                (sx * 14, h_top - 4, tz0 + 9),
                (sx * 11, h_top, tz0 + 4),
            ]
            v.tube("B", pts, [2.2, 3.4, 4.0, 3.0, 1.3], color_fn=g_tail)
    elif tail_type == "twin":
        for sx in (-1, 1):
            pts = [(0, body_y + 0.5, tz0), (sx * 5, body_y + 4.0, tz0 + 7), (sx * 9, body_y + 11.0, tz0 + 11), (sx * 7, body_y + 16.0, tz0 + 7)]
            v.tube("B", pts, [2.0, 3.0, 3.4, 1.6], color_fn=g_tail)
    elif tail_type == "plume":
        v.tube("B", [(0, body_y + 0.5, tz0), (0, body_y + 3.5, tz0 + 6), (0, body_y + 9.5, tz0 + 9), (0, body_y + 13.5, tz0 + 5)], [2.2, 3.2, 3.5, 1.8], color_fn=g_tail)
    elif tail_type == "ringed":
        v.tube("B", [(0, body_y, tz0), (0, body_y + 1.5, tz0 + 6), (0, body_y + 5.0, tz0 + 12), (0, body_y + 9.0, tz0 + 14)], [2.6, 3.4, 3.4, 2.2], color_fn=lambda u, i, p: "BD" if int(u * 7) % 2 == 1 else ("M" if u > 0.82 else "B"))
    elif tail_type == "bolt":
        v.tube("C", [(0, body_y + 1, tz0), (3, body_y + 5, tz0 + 5), (-3, body_y + 9, tz0 + 9), (4, body_y + 14, tz0 + 13), (0, body_y + 19, tz0 + 16)], [1.6, 2.0, 1.9, 1.6, 1.0], color_fn=grad_fn(["B", "G", "C", "CW"]))
    elif tail_type == "whip":
        v.tube("B", [(0, body_y, tz0), (0, body_y - 1, tz0 + 5), (2, body_y + 2, tz0 + 10), (0, body_y + 6, tz0 + 12)], [1.4, 1.3, 1.2, 2.2], color_fn=lambda u, i, p: "C" if u > 0.72 else "B")
    elif tail_type == "curl":
        v.tube("B", [(0, body_y + 1, tz0), (0, body_y + 5, tz0 + 4), (0, body_y + 9, tz0 + 2), (0, body_y + 7, tz0 - 1)], [1.8, 2.2, 2.0, 1.4], color_fn=g_tail)
    elif tail_type == "puff":
        v.ball("M", 0, body_y + 1, tz0 + 1.5, 2.8, 2.8, 2.5)

    return v.normalize()


def build_epic_dragon(pet_id, cfg):
    v = VoxelBuilder(pet_id)
    v.gait = "dragon_stride"
    for k, val in cfg["pal"].items():
        v.color(k, val[0], val[1]) if isinstance(val, tuple) else v.color(k, val, 0.0)

    serpentine = cfg.get("serpentine", False)
    lunar_crown = cfg.get("lunar_crown", False)
    crystal_back = cfg.get("crystal_back", False)

    v.sculpt_paw_leg(5, -6, -8, 11, "B", "BD", "CL", armor=True, gold_c="G", gem_c="C", rear=False)
    v.sculpt_paw_leg(5, 8, 10, 11, "B", "BD", "CL", armor=True, gold_c="G", gem_c="C", rear=True)

    v.use_part("Body")
    v.ball("B", 0, 14.0, 1.0, 5.8, 4.8, 11.5)
    v.ball("BL", 0, 17.2, 0.5, 4.4, 2.2, 8.8, only_existing=True)
    v.ball("M", 0, 10.6, -1.0, 4.5, 2.4, 9.2, only_existing=True)
    v.sculpt_pauldron(5, 15, -5, "G", "BD", "C")
    v.fill("G", -2, 2, 11, 15, -11, -9)
    v.set("C", 0, 13, -11)
    v.set("CW", 0, 14, -11)

    v.ball("M", 0, 17.5, -7.5, 5.4, 5.2, 4.6)
    for sx, sy, sz, dx, dy, dz, r in [
        (0, 13, -11, 0, -3.5, -1.2, 2.0),
        (3.8, 16, -9, 2.8, -2.5, 1.5, 1.9),
        (4.5, 20, -7, 3.2, 0.5, 4.2, 1.9),
        (0, 22, -6, 0, 2.0, 5.0, 2.0),
    ]:
        v.fur_spike("M", "MS", sx, sy, sz, dx, dy, dz, 4.2, r, sym=(sx != 0))
    for i, (sy, sz) in enumerate([(19, -4), (20, 0), (19, 4), (18, 8)]):
        h_sp = 4 if crystal_back else 2
        v.fill("C" if (crystal_back or i % 2 == 0) else "G", -1 if crystal_back else 0, 1 if crystal_back else 0, sy, sy + h_sp, sz, sz + 1)

    w_cols = cfg.get("wing_cols", ["T1", "T3", "T5"])
    if not serpentine:
        v.sculpt_wing_pair(5.2, 17.5, -2.5, 14.5, 11.5, 9.5, w_cols, bat=True)
    else:
        v.sculpt_wing_pair(5.0, 17.5, -2.5, 10.0, 6.5, 8.0, w_cols, bat=False)

    v.use_part("Head", (0, 16.5, -8.2))
    v.tube("B", [(0, 15.5, -7.5), (0, 20.5, -11.0), (0, 25.5, -12.5)], [4.2, 3.4, 3.2])
    v.tube("M", [(0, 14.0, -9.5), (0, 19.5, -13.0), (0, 23.5, -14.0)], [2.4, 2.1, 1.8])
    for i, (sy, sz) in enumerate([(23, -8), (27, -10)]):
        h_sp = 4 if crystal_back else 2
        v.fill("C" if (crystal_back or i % 2 == 0) else "G", -1 if crystal_back else 0, 1 if crystal_back else 0, sy, sy + h_sp, sz, sz + 1)

    hy, hz = 26.5, -14.5
    v.ball("B", 0, hy, hz, 4.6, 3.8, 5.0)
    v.fill("B", -3, 3, round(hy - 2.5), round(hy + 0.5), round(hz - 7.5), round(hz - 3.0))
    v.fill("BL", -2, 2, round(hy + 0.2), round(hy + 1.2), round(hz - 8.2), round(hz - 4.0))
    v.fill("BD", -2, 2, round(hy - 3.5), round(hy - 2.5), round(hz - 7.0), round(hz - 3.5))
    v.set("C", 2, round(hy + 0.5), round(hz - 8.2), sym=True)
    v.fill("CL", 2, 2, round(hy - 4.8), round(hy - 2.5), round(hz - 6.8), round(hz - 6.8), sym=True)
    v.fill("B", 2, 4, round(hy + 1.8), round(hy + 1.8), round(hz - 5.2), round(hz - 2.0), sym=True)
    v.fill("C", 2, 4, round(hy + 0.8), round(hy + 0.8), round(hz - 5.2), round(hz - 3.0), sym=True)
    v.set("CW", 3, round(hy + 0.8), round(hz - 5.2), sym=True)
    v.sculpt_tiara(round(hy + 3.0), round(hz - 2.5), 4, "G", "C", "CW")
    v.tube("G", [(3.2, hy + 2.8, hz + 0.5), (6.5, hy + 7.0, hz + 5.0), (8.2, hy + 11.5, hz + 9.5)], [1.5, 1.2, 0.7], sym=True, color_fn=grad_fn(["G", "C", "CW"]))
    if serpentine:
        v.tube("G", [(3.0, hy - 1.5, hz - 6.5), (7.5, hy - 2.5, hz - 7.5), (10.5, hy - 0.5, hz - 4.0)], [0.8, 0.7, 0.6], sym=True)
    if lunar_crown:
        cy_c, cz_c = hy + 5.5, hz + 3.5
        for ai in range(18):
            ang = (ai / 18.0) * math.tau
            rad = 9.5 if ai % 2 == 0 else 7.0
            v.ball("G", math.sin(ang) * rad, cy_c + math.cos(ang) * rad * 0.85, cz_c, 1.3, 1.3, 1.0)
            v.ball("BD", math.sin(ang) * (rad - 2.0), cy_c + math.cos(ang) * (rad - 2.0) * 0.85, cz_c + 0.5, 1.2, 1.2, 0.9)
        for mi in range(-4, 5):
            v.set("CW", -2 + abs(mi) // 2, round(cy_c + mi), round(cz_c - 1))
            v.set("G", -1 + abs(mi) // 2, round(cy_c + mi), round(cz_c - 1))

    v.use_part("Tail", (0, 14.0, 11.5))
    g_tail = grad_fn(["T1", "T2", "T3", "T4", "T5"])
    v.tube("T1", [(0, 14.0, 11.5), (3.5, 15.5, 18.0), (0, 21.0, 23.5), (-3.5, 28.0, 22.0), (0, 33.5, 17.5)], [3.4, 2.8, 2.4, 2.0, 2.8], color_fn=g_tail)
    return v.normalize()


def build_epic_bird(pet_id, cfg):
    v = VoxelBuilder(pet_id)
    for k, val in cfg["pal"].items():
        v.color(k, val[0], val[1]) if isinstance(val, tuple) else v.color(k, val, 0.0)

    style = cfg.get("style", "phoenix")
    armor = cfg.get("armor", False)
    mythic = cfg.get("mythic", False)
    v.gait = "penguin_waddle" if style == "penguin" else ("bird_tall" if style in ("heron", "peacock") else "bird_fly_walk")

    if style == "heron":
        for sx in (-3, 3):
            v.use_part("LegR" if sx > 0 else "LegL", (sx, 13.2, 1.5))
            v.fill("LG", sx, sx + (1 if sx > 0 else -1), 1, 13, 1, 2)
            v.fill("G", sx - 1, sx + 1, 5, 6, 0, 2)
            v.fill("B", sx - 1, sx + 1, 11, 14, 0, 3)
            v.fill("LG", sx, sx, 0, 1, -3, 3)
        by = 17.5
    elif style == "penguin":
        for sx in (-3, 3):
            v.use_part("LegR" if sx > 0 else "LegL", (sx, 2.2, -0.5))
            v.fill("LG", sx - 1, sx + 1, 0, 1, -4, 2)
        by = 9.0
    else:
        leg_h = 8 if (armor or mythic or style == "peacock") else 5
        for sx in (-3, 3):
            v.use_part("LegR" if sx > 0 else "LegL", (sx, leg_h + 0.5, 0.5))
            v.fill("LG", sx, sx + (1 if sx > 0 else -1), 1, leg_h + 1, 0, 1)
            if armor or mythic:
                v.fill("G", sx - 1, sx + 1, round(leg_h * 0.45), round(leg_h * 0.65), -1, 2)
                v.set("C", sx, round(leg_h * 0.55), -1)
            v.fill("LG", sx, sx, 0, 1, -3, 2)
            v.set("LG", sx + (2 if sx > 0 else -2), 0, -2)
            v.set("LG", sx + (-1 if sx > 0 else 1), 0, -2)
        by = leg_h + 4.5

    v.use_part("Body")
    if style == "penguin":
        v.ball("B", 0, by + 2.0, 0.5, 6.2, 8.6, 5.6)
        v.ball("M", 0, by + 1.5, -2.2, 4.8, 7.0, 3.8)
        v.ball("S", 0, by + 8.0, -0.5, 5.6, 1.6, 5.2)
        v.tube("S", [(4.8, by + 7.8, -1.5), (7.5, by + 5.5, -3.5), (8.2, by + 2.5, -4.5)], [1.4, 1.3, 1.0])
    elif style == "owl":
        v.ball("B", 0, by + 2.5, 0.5, 6.2, 6.8, 5.8)
        v.ball("M", 0, by + 2.0, -2.5, 4.8, 5.4, 3.6)
        v.fur_spike("M", "MS", 0, by - 1.5, -5.8, 0, -2.5, -0.5, 2.8, 1.5, sym=False)
    else:
        v.ball("B", 0, by, 0.8, 5.4, 4.8, 8.2)
        v.ball("M", 0, by - 1.5, -2.8, 4.6, 3.8, 5.2, only_existing=True)
        v.fur_spike("M", "C", 0, by - 2.5, -7.2, 0, -3.0, -1.0, 3.5, 1.8, sym=False)
        if armor:
            v.sculpt_pauldron(5, round(by + 1), -2, "G", "BD", "C")

    w_cols = cfg.get("wing_cols", ["T1", "T3", "T5"])
    if style == "penguin":
        v.use_pair("WingR", "WingL", (5.5, by + 5.5, 0.0))
        v.tube("B", [(5.5, by + 5.5, 0.0), (8.2, by + 2.5, 0.5), (9.0, by - 1.5, 1.5)], [1.8, 1.6, 1.1], sym=True)
        v.use_part("Body")
    else:
        span = 15.5 if mythic else (12.5 if armor else 10.0)
        lift = 11.5 if mythic else (8.5 if armor else 5.5)
        v.sculpt_wing_pair(5.0, by + 2.2, -1.0, span, lift, 8.5, w_cols, bat=False)

    if style == "heron":
        v.use_part("Head", (0, by + 2.2, -5.5))
        v.tube("B", [(0, by + 2.0, -5.5), (0, by + 6.5, -7.8), (0, by + 11.5, -8.0), (0, by + 16.5, -7.5)], [2.6, 2.0, 1.7, 1.9])
        hy, hz = by + 17.5, -9.0
    elif style == "penguin":
        v.use_part("Head", (0, by + 9.2, -0.5))
        hy, hz = by + 12.2, -0.5
    elif style == "owl":
        v.use_part("Head", (0, by + 7.8, -1.5))
        hy, hz = by + 10.5, -1.5
    else:
        v.use_part("Head", (0, by + 2.8, -5.0))
        v.tube("B", [(0, by + 2.5, -5.0), (0, by + 6.5, -7.5), (0, by + 9.5, -8.5)], [3.2, 2.6, 2.4])
        hy, hz = by + 10.8, -9.5

    hr = 4.6 if style in ("owl", "penguin") else 3.6
    v.ball("B", 0, hy, hz, hr, hr * 0.88, hr)
    if style == "owl":
        v.ball("M", 0, hy - 0.2, hz - 2.6, 4.2, 3.2, 1.8)
        v.fill("C", 2, 3, round(hy), round(hy + 1), round(hz - 4.6), round(hz - 4.0), sym=True)
        v.set("K", 2, round(hy), round(hz - 5.0), sym=True)
        v.tube("B", [(3.2, hy + 2.5, hz - 1.0), (5.5, hy + 5.8, hz), (6.5, hy + 7.2, hz + 1.0)], [1.4, 1.1, 0.7], sym=True)
        v.fill("BK", -1, 1, round(hy - 2.0), round(hy - 0.5), round(hz - 5.8), round(hz - 4.2))
    else:
        v.fill("C", round(hr - 1), round(hr), round(hy + 0.5), round(hy + 1.2), round(hz - 2.8), round(hz - 1.2), sym=True)
        v.set("K", round(hr), round(hy + 0.5), round(hz - 2.6), sym=True)
        beak_len = 7 if style == "heron" else 4
        v.fill("BK", -1, 1, round(hy - 1.5), round(hy + 0.5), round(hz - 3.0 - beak_len), round(hz - 2.5))
        if style in ("phoenix", "falcon"):
            v.set("BK", 0, round(hy - 2.2), round(hz - 3.0 - beak_len))

    if mythic or style in ("phoenix", "heron", "peacock"):
        for cx_off in (-2, 0, 2):
            v.tube("G", [(cx_off * 0.7, hy + 3.0, hz), (cx_off * 1.4, hy + 6.5, hz + 3.0), (cx_off * 2.0, hy + 9.2, hz + 6.5)], [1.1, 1.0, 0.8], color_fn=grad_fn(["G", "C", "CW"]))
        v.set("C", 0, round(hy + 3.5), round(hz - 3.5))
    elif cfg.get("crest"):
        v.tube("M", [(0, hy + 3.0, hz - 1.0), (0, hy + 5.5, hz + 1.5), (0, hy + 6.5, hz + 3.8)], [1.4, 1.1, 0.8])

    v.use_part("Tail", (0, by, 7.5 if style == "peacock" else (8.5 if (mythic or style == "phoenix") else 6.5)))
    if style == "peacock":
        for fi in range(7):
            ang = (fi - 3) * 0.36
            tx = math.sin(ang) * 16.5
            ty = by + 4.5 + math.cos(ang) * 15.5
            tz = 10.0 + abs(fi - 3) * 0.8
            v.tube("T1", [(0, by + 1.5, 7.5), (tx * 0.55, by + 3.0 + (ty - by - 3.0) * 0.55, tz - 1.0), (tx, ty, tz)], [1.8, 1.6, 2.2], color_fn=grad_fn(["T1", "T2", "T3", "T4"]))
            v.ball("C", tx, ty, tz - 0.8, 2.0, 2.0, 1.2)
            v.set("CW", round(tx), round(ty), round(tz - 2.0))
    elif mythic or style == "phoenix":
        g_tail = grad_fn(["T1", "T2", "T3", "T4", "T5"])
        for sx in (-1, 0, 1):
            v.tube("T1", [(0, by - 0.5, 8.5), (sx * 5, by + 2.5, 15.5), (sx * 9, by + 9.5, 21.0), (sx * 7, by + 16.5, 18.5)], [2.2, 2.6, 2.4, 1.2], color_fn=g_tail)
    else:
        v.tube("BD", [(0, by - 0.5, 6.5), (0, by - 2.0, 12.0), (0, by - 3.5, 15.0)], [2.6, 2.2, 1.4], color_fn=grad_fn(["BD", "B", "C"]))

    return v.normalize()


def build_epic_panda_bear(pet_id, cfg):
    v = VoxelBuilder(pet_id)
    for k, val in cfg["pal"].items():
        v.color(k, val[0], val[1]) if isinstance(val, tuple) else v.color(k, val, 0.0)

    kind = cfg.get("kind", "panda")

    if kind == "polar":
        v.gait = "quadruped_heavy"
        v.sculpt_paw_leg(5, -6, -8, 10, "B", "BD", "CL", armor=True, gold_c="G", gem_c="C", rear=False)
        v.sculpt_paw_leg(5, 7, 9, 10, "B", "BD", "CL", armor=True, gold_c="G", gem_c="C", rear=True)
        v.use_part("Body")
        v.ball("B", 0, 13.8, 1.0, 7.2, 5.8, 11.2)
        v.ball("BL", 0, 17.5, 0.0, 5.8, 2.6, 8.5, only_existing=True)
        v.ball("C", 0, 14.5, -7.2, 6.6, 2.2, 4.6)
        v.sculpt_pauldron(6, 15, -4, "G", "BD", "C")
        v.fur_spike("B", "C", 0, 10.5, -10.5, 0, -3.5, -1.2, 3.8, 2.0, sym=False)
        v.fur_spike("B", "C", 4.5, 13.5, -9.2, 2.5, -2.5, 1.0, 3.5, 1.8, sym=True)
        v.tube("C", [(6.5, 18.0, -3.0), (8.5, 23.0, -2.0), (9.5, 26.0, -1.0)], [1.6, 1.2, 0.7], sym=True, color_fn=grad_fn(["C", "CW"]))
        v.use_part("Head", (0, 17.5, -8.5))
        v.ball("B", 0, 19.5, -11.5, 5.2, 4.4, 5.0)
        v.fill("B", -3, 3, 17, 19, -18, -14)
        v.fill("K", -1, 1, 18, 19, -19, -18)
        v.fill("C", 2, 3, 20, 21, -16, -15, sym=True)
        v.set("CW", 3, 21, -16, sym=True)
        v.sculpt_tiara(23, -14, 4, "G", "C", "CW")
        v.ball("B", 4.4, 24.0, -11.0, 2.0, 2.0, 1.4, sym=True)
        v.ball("C", 4.2, 23.8, -11.8, 1.0, 1.0, 0.7, sym=True)
        v.use_part("Tail", (0, 13.5, 11.5))
        v.ball("B", 0, 13.5, 12.5, 2.6, 2.6, 2.4)
        return v.normalize()

    if kind == "sheep":
        v.gait = "quadruped_fast"
        v.use_pair("LegFR", "LegFL", (4, 6.2, -4))
        v.fill("BD", 3, 5, 0, 7, -5, -3, sym=True)
        v.fill("K", 3, 5, 0, 1, -6, -3, sym=True)
        v.use_pair("LegBR", "LegBL", (4, 6.2, 5))
        v.fill("BD", 3, 5, 0, 7, 4, 6, sym=True)
        v.fill("K", 3, 5, 0, 1, 3, 6, sym=True)
        v.use_part("Body")
        for cx, cy, cz, r in [
            (0, 10, 0, 6.2), (4, 11, -2, 4.2), (-4, 11, -2, 4.2),
            (4, 10, 4, 4.2), (-4, 10, 4, 4.2), (0, 14, 1, 5.2), (0, 10, 6, 4.5), (0, 11, -5, 4.4),
        ]:
            v.ball("B", cx, cy, cz, r, r * 0.85, r)
        v.ball("BL", 0, 7.2, 0.5, 6.2, 2.2, 7.2, only_existing=True)
        v.use_part("Head", (0, 11.5, -6.5))
        v.ball("M", 0, 12.2, -9.0, 3.8, 3.5, 3.8)
        v.ball("B", 0, 16.0, -8.5, 3.6, 2.2, 3.4)
        v.fill("K", 2, 3, 12, 13, -13, -12, sym=True)
        v.set("CW", 3, 13, -13, sym=True)
        v.fill("M", 4, 6, 11, 13, -9, -7, sym=True)
        v.fill("G", -1, 1, 7, 9, -9, -8)
        return v.normalize()

    if kind == "hedgehog":
        v.gait = "quadruped_fast"
        v.use_pair("LegFR", "LegFL", (4, 3.2, -4))
        v.fill("M", 3, 5, 0, 4, -5, -3, sym=True)
        v.use_pair("LegBR", "LegBL", (4, 3.2, 4))
        v.fill("M", 3, 5, 0, 4, 3, 5, sym=True)
        v.use_part("Body")
        v.ball("M", 0, 6.2, -1.5, 5.4, 4.4, 7.2)
        v.ball("B", 0, 8.2, 2.0, 6.8, 5.6, 7.6)
        for qx, qy, qz, dx, dy, dz in [
            (0, 13, 1, 0, 4.5, 3.5), (0, 12, 6, 0, 3.0, 5.0), (0, 8, 9, 0, 0.5, 5.5),
            (4, 12, 0, 3.5, 4.0, 2.5), (5, 11, 5, 4.5, 2.8, 4.5), (6, 7, 2, 5.0, 1.0, 3.0),
            (5, 7, 7, 4.0, 0.5, 5.0), (3, 13, -2, 2.2, 4.2, 1.0),
        ]:
            v.fur_spike("BD", "CL", qx, qy, qz, dx, dy, dz, 4.5, 1.7, sym=(qx != 0))
        v.use_part("Head", (0, 6.8, -6.5))
        v.ball("M", 0, 6.8, -8.5, 4.0, 3.2, 3.6)
        v.fill("M", -2, 2, 5, 7, -13, -11)
        v.fill("K", -1, 1, 6, 7, -14, -13)
        v.set("K", 3, 8, -11, sym=True)
        v.set("CW", 3, 8, -12, sym=True)
        v.ball("B", 3.8, 10.2, -7.5, 1.6, 1.6, 1.0, sym=True)
        return v.normalize()

    if kind == "mole":
        v.gait = "waddle_dig"
        v.use_part("Body")
        v.ball("B", 0, 7.2, 0.5, 6.2, 5.6, 7.2)
        v.ball("M", 0, 5.8, -2.5, 4.6, 4.2, 4.2, only_existing=True)
        v.tube("C", [(5.0, 10.0, 3.0), (8.0, 14.5, 4.5)], [1.6, 0.8], sym=True)
        v.use_pair("LegFR", "LegFL", (5.2, 2.8, -4.5))
        v.fill("M", 5, 8, 0, 3, -7, -3, sym=True)
        for cx in (5, 7, 9):
            v.fill("CL", cx, cx, 0, 1, -10, -7, sym=True)
        v.use_pair("LegBR", "LegBL", (5.0, 2.4, 4.5))
        v.fill("BD", 4, 6, 0, 2, 3, 6, sym=True)
        v.use_part("Head", (0, 11.0, -2.5))
        v.ball("B", 0, 12.5, -3.5, 4.8, 4.2, 4.6)
        v.fill("M", -2, 2, 10, 12, -10, -7)
        v.fill("C", -1, 1, 11, 12, -11, -10)
        v.set("K", 3, 13, -8, sym=True)
        v.set("CW", 3, 13, -7, sym=True)
        v.tube("C", [(0, 16.0, -3.0), (0, 20.5, -3.5), (0, 24.0, -3.5)], [2.2, 1.6, 0.8], color_fn=grad_fn(["B", "C", "CW"]))
        v.tube("C", [(3.0, 15.5, -2.0), (5.5, 19.5, -1.5)], [1.5, 0.8], sym=True)
        return v.normalize()

    v.gait = "quadruped_heavy" if kind in ("panda", "gummy") else "quadruped_fast"
    v.sculpt_paw_leg(4, -4, -6, 7, "BD", "BD", "CL", armor=False, rear=False)
    v.sculpt_paw_leg(5, 5, 6, 7, "BD", "BD", "CL", armor=False, rear=True)
    v.use_part("Body")
    v.ball("B", 0, 10.5, 0.5, 5.8, 5.6, 6.2)
    v.ball("M", 0, 10.0, -2.8, 4.4, 4.2, 3.4, only_existing=True)
    if kind == "panda":
        v.fill("BD", -6, 6, 11, 15, -4, 3)
        v.ball("B", 0, 10.2, 1.5, 5.8, 4.2, 5.0)
        v.fill("C", 7, 8, 2, 18, -7, -6)
        v.fill("S", 7, 8, 6, 6, -7, -6)
        v.fill("S", 7, 8, 12, 12, -7, -6)
        v.fill("C", 9, 11, 15, 16, -7, -6)
        v.fill("C", 5, 6, 17, 18, -7, -6)
    elif kind == "gummy":
        v.ball("BL", 0, 14.0, -1.5, 4.2, 2.2, 4.0, only_existing=True)
        v.ball("M", 0, 9.5, -4.5, 3.8, 3.6, 2.0)
    elif kind == "monkey":
        v.ball("C", 7.2, 10.0, -7.0, 2.2, 2.4, 2.2)
        v.fill("S", 7, 8, 12, 13, -7, -6)
    elif kind == "squirrel":
        v.ball("S", 0, 9.0, -8.5, 2.4, 2.4, 2.2)
        v.ball("BD", 0, 11.2, -8.5, 2.8, 1.4, 2.6)
        v.set("BD", 0, 13, -8.5)

    hy, hz = 18.2, -3.0
    v.use_part("Head", (0, 15.0, -2.5))
    v.ball("B", 0, hy, hz, 5.2, 4.5, 4.8)
    v.fill("M", -3, 3, round(hy - 2.5), round(hy), round(hz - 6.2), round(hz - 3.5))
    v.fill("K", -1, 1, round(hy - 0.8), round(hy + 0.2), round(hz - 7.0), round(hz - 6.0))
    if kind == "panda":
        v.fill("BD", 2, 4, round(hy - 0.5), round(hy + 2.0), round(hz - 5.2), round(hz - 3.5), sym=True)
        v.set("CW", 3, round(hy + 1.0), round(hz - 5.2), sym=True)
        v.set("K", 2, round(hy + 0.5), round(hz - 5.2), sym=True)
    else:
        v.fill("K", 2, 3, round(hy + 0.5), round(hy + 1.5), round(hz - 5.2), round(hz - 4.2), sym=True)
        v.set("CW", 3, round(hy + 1.5), round(hz - 5.2), sym=True)

    if kind == "monkey":
        v.ball("B", 5.6, hy + 0.5, hz, 2.0, 2.2, 1.2, sym=True)
        v.ball("M", 5.6, hy + 0.5, hz - 0.8, 1.2, 1.4, 0.8, sym=True)
        v.fill("G", -5, 5, round(hy + 3.2), round(hy + 4.0), round(hz - 4.5), round(hz + 2.5))
        v.set("C", 0, round(hy + 3.6), round(hz - 5.0))
    elif kind == "squirrel":
        v.ball("B", 3.6, hy + 4.2, hz, 1.6, 2.4, 1.2, sym=True)
        v.set("C", 3.6, hy + 6.5, hz, sym=True)
    else:
        v.ball("BD" if kind == "panda" else "B", 4.2, hy + 4.0, hz, 2.2, 2.2, 1.4, sym=True)
        if kind != "panda":
            v.ball("M", 4.0, hy + 3.8, hz - 0.8, 1.1, 1.1, 0.7, sym=True)

    v.use_part("Tail", (0, 8.0, 6.5))
    if kind == "monkey":
        v.tube("B", [(0, 8.0, 6.5), (0, 10.0, 12.0), (4.0, 15.0, 14.0), (2.0, 19.0, 11.5)], [1.5, 1.3, 1.2, 1.0])
    elif kind == "squirrel":
        v.tube("B", [(0, 7.5, 6.5), (0, 12.0, 12.0), (0, 20.0, 13.5), (0, 25.5, 8.5), (0, 23.0, 4.5)], [3.0, 4.2, 4.5, 3.8, 2.2], color_fn=grad_fn(["BD", "B", "BL", "M"]))
    else:
        v.ball("BD" if kind == "panda" else "M", 0, 8.5, 7.2, 2.2, 2.2, 2.0)

    return v.normalize()


def build_epic_reptile(pet_id, cfg):
    v = VoxelBuilder(pet_id)
    for k, val in cfg["pal"].items():
        v.color(k, val[0], val[1]) if isinstance(val, tuple) else v.color(k, val, 0.0)

    kind = cfg.get("kind", "lizard")

    if kind in ("turtle", "geode"):
        v.gait = "turtle_swim" if cfg.get("flippers") else "quadruped_heavy"
        v.use_part("Body")
        v.ball("S", 0, 7.8, 0.5, 8.8, 5.8, 10.5)
        v.fill("M", -9, 9, 4, 5, -10, 11)
        v.ball("BD", 0, 3.5, 0.5, 7.2, 2.2, 8.6)
        if kind == "geode":
            for sx, sy, sz, dx, dy, dz in [
                (0, 12, 0, 0, 5.5, 0), (3, 11, -3, 2.8, 4.5, -2.0), (-3, 11, 3, -2.8, 4.5, 2.0),
                (4, 10, 4, 3.5, 3.5, 2.5), (-4, 10, -4, -3.5, 3.5, -2.5), (0, 11, 5, 0, 4.0, 3.0),
            ]:
                v.fur_spike("C", "CW", sx, sy, sz, dx, dy, dz, 4.2, 1.8, sym=False)
        else:
            for cx, cy, cz in [(0, 13, 0), (4, 11, -4), (-4, 11, -4), (4, 11, 5), (-4, 11, 5)]:
                v.ball("P", cx, cy, cz, 2.2, 1.5, 2.2, only_existing=True)
            if cfg.get("moss_hat"):
                v.ball("C", 0, 13.8, 1.0, 5.2, 1.8, 5.8)
                v.fill("CL", 2, 2, 15, 17, 0, 0)
                v.ball("M", 2, 18.0, 0, 2.2, 1.2, 2.2)

        if cfg.get("flippers"):
            v.use_pair("FinR", "FinL", (7.5, 4.2, -5.0))
            v.tube("B", [(7.5, 4.2, -5.0), (13.0, 3.2, -2.0), (16.5, 2.2, 3.5)], [2.4, 2.1, 1.2], sym=True)
            v.use_pair("LegBR", "LegBL", (6.5, 3.5, 7.5))
            v.tube("B", [(6.5, 3.5, 7.5), (10.5, 2.5, 11.5)], [2.0, 1.2], sym=True)
        else:
            v.sculpt_paw_leg(6, -6, -7, 6, "B", "BD", "CL", armor=False, rear=False)
            v.sculpt_paw_leg(6, 6, 7, 6, "B", "BD", "CL", armor=False, rear=True)

        v.use_part("Head", (0, 6.0, -9.5))
        v.tube("B", [(0, 5.5, -9.5), (0, 7.5, -13.5)], [3.0, 2.8])
        v.ball("B", 0, 8.5, -15.5, 3.8, 3.2, 4.2)
        v.fill("C", 3, 4, 9, 10, -18, -16, sym=True)
        v.set("K", 4, 9, -18, sym=True)
        v.use_part("Tail", (0, 4.5, 10.5))
        v.ball("B", 0, 4.5, 11.5, 1.8, 1.5, 2.5)
        return v.normalize()

    v.gait = "reptile_scurry"
    v.sculpt_paw_leg(6, -6, -7, 6, "B", "BD", "CL", armor=False, rear=False)
    v.sculpt_paw_leg(6, 6, 7, 6, "B", "BD", "CL", armor=False, rear=True)
    v.use_part("Body")
    v.ball("B", 0, 6.2, 0.5, 5.4, 3.6, 10.5)
    v.ball("M", 0, 3.6, 0.5, 4.4, 2.0, 9.2, only_existing=True)
    for sz in range(-6, 10, 3):
        v.fur_spike("C", "CW", 0, 9.2, sz, 0, 3.5 if cfg.get("big_spikes") else 2.4, 1.2, 3.0, 1.4, sym=False)

    v.use_part("Head", (0, 7.8, -9.5))
    v.ball("B", 0, 8.8, -11.5, 4.6, 3.4, 4.8)
    snout_len = 9 if kind == "gator" else 5
    v.fill("B", -3, 3, 7, 9, -14 - snout_len, -13)
    v.fill("M", -2, 2, 6, 7, -13 - snout_len, -13)
    if kind == "gator":
        for tz in (-16, -18, -20, -22):
            v.set("CL", 3, 6, tz, sym=True)
    if cfg.get("frill"):
        for ai in range(-4, 5):
            ang = ai * 0.32
            v.fur_spike("C", "G", math.sin(ang) * 4.2, 8.5 + math.cos(ang) * 3.0, -9.2, math.sin(ang) * 4.0, math.cos(ang) * 3.5, 1.0, 3.8, 1.4, sym=False)
    v.fill("C", 3, 4, 10, 11, -15, -13, sym=True)
    v.set("K", 4, 10, -15, sym=True)

    v.use_part("Tail", (0, 5.8, 10.5))
    g_tail = grad_fn(cfg.get("tail_cols", ["B", "BL", "C", "CW"]))
    v.tube("B", [(0, 5.8, 10.5), (3.5, 5.2, 16.5), (0, 6.8, 22.0), (-3.5, 9.5, 25.5)], [3.4, 2.6, 2.0, 2.2 if cfg.get("flame_tip") else 1.1], color_fn=g_tail)
    return v.normalize()


def build_epic_ocean(pet_id, cfg):
    v = VoxelBuilder(pet_id)
    for k, val in cfg["pal"].items():
        v.color(k, val[0], val[1]) if isinstance(val, tuple) else v.color(k, val, 0.0)

    kind = cfg.get("kind", "fish")

    if kind == "crab" or kind == "scorpion":
        v.gait = "crab_scuttle" if kind == "crab" else "scorpion_scuttle"
        v.use_part("Body")
        v.ball("B", 0, 6.2, 0.5, 7.6 if kind == "crab" else 5.4, 4.0, 5.8 if kind == "crab" else 8.2)
        v.ball("BL", 0, 9.0, 0.0, 5.8 if kind == "crab" else 4.0, 1.8, 4.4 if kind == "crab" else 6.5, only_existing=True)
        if kind == "crab":
            v.fill("B", 3, 3, 9, 13, -4, -3, sym=True)
            v.ball("CW", 3, 13.5, -4, 1.6, 1.6, 1.6, sym=True)
            v.set("K", 3, 13.5, -6, sym=True)
        else:
            v.fill("C", 2, 3, 8, 9, -8, -7, sym=True)
        for li, lz in enumerate((-2.5, 1.0, 4.5)):
            v.use_pair(f"LegR{li + 1}", f"LegL{li + 1}", (5.5, 5.0, lz))
            v.tube("BD", [(5.5, 5.0, lz), (10.0, 5.5, lz + 0.5), (12.0, 0.8, lz + 1.0)], [1.4, 1.2, 0.9], sym=True)
        v.use_pair("ClawR", "ClawL", (5.0, 6.5, -4.5))
        v.tube("B", [(5.0, 6.5, -4.5), (9.5, 8.5, -9.5), (8.0, 11.5, -13.5)], [2.0, 2.4, 2.8], sym=True)
        v.fill("M", 6, 9, 10, 14, -17, -14, sym=True)
        v.fill("M", 10, 11, 11, 13, -17, -14, sym=True)
        if kind == "scorpion":
            v.use_part("Tail", (0, 6.5, 8.0))
            v.tube("B", [(0, 6.5, 8.0), (0, 10.5, 13.5), (0, 17.5, 13.5), (0, 22.5, 8.0), (0, 21.5, 2.0)], [2.8, 2.4, 2.0, 1.8, 2.2], color_fn=grad_fn(["BD", "B", "B", "C", "CW"]))
            v.fill("CW", 0, 0, 19, 21, -1, 1)
        return v.normalize()

    if kind == "star":
        v.gait = "starfish_walk"
        v.use_part("Body")
        v.ball("B", 0, 11.0, 0.0, 5.2, 5.2, 3.2)
        v.fill("K", 2, 3, 11, 13, -4, -3, sym=True)
        v.set("CW", 3, 13, -4, sym=True)
        star_names = ["ArmT", "ArmR", "LegR", "LegL", "ArmL"]
        for ai in range(5):
            ang = (ai / 5.0) * math.tau
            ax, ay = math.sin(ang) * 12.5, 11.0 + math.cos(ang) * 12.5
            v.use_part(star_names[ai], (math.sin(ang) * 3.5, 11.0 + math.cos(ang) * 3.5, 0.0))
            v.tube("B", [(math.sin(ang) * 2.0, 11.0 + math.cos(ang) * 2.0, 0), (ax * 0.55, 11.0 + (ay - 11.0) * 0.55, 0), (ax, ay, 0)], [3.4, 2.5, 1.2], color_fn=grad_fn(["B", "BL", "M"]))
            v.set("M", round(ax * 0.6), round(11.0 + (ay - 11.0) * 0.6), -2)
            if ai == 0:
                v.fill("G", -2, 2, 22, 24, -1, 1)
        return v.normalize()

    if kind == "jelly":
        v.gait = "jelly_pulse"
        v.use_part("Body")
        v.ball("B", 0, 19.5, 0.0, 8.2, 6.4, 8.2)
        v.fill("BD", -9, 9, 13, 16, -9, 9)
        for x in range(-9, 10):
            for z in range(-9, 10):
                if x * x + z * z > 66:
                    for y in range(13, 17):
                        v.delete(x, y, z)
        v.ball("C", 0, 20.0, 0.0, 4.5, 3.8, 4.5)
        v.fill("K", 3, 4, 17, 19, -8, -7, sym=True)
        v.set("CW", 4, 19, -8, sym=True)
        for ti in range(6):
            ang = (ti / 6.0) * math.tau + 0.3
            rx, rz = math.cos(ang) * 5.2, math.sin(ang) * 5.2
            v.use_part(f"Tent{ti}", (rx, 14.5, rz, ang))
            v.tube("C", [(rx, 14.5, rz), (rx * 1.15, 9.5, rz * 1.15), (rx * 0.85, 5.0, rz * 0.85), (rx * 1.1, 1.0, rz * 1.1)], [1.4, 1.2, 1.0, 0.7], color_fn=grad_fn(["B", "C", "CW"]))
        return v.normalize()

    if kind in ("octopus", "squid"):
        v.gait = "octopus_walk"
        armor = cfg.get("armor", False)
        mythic = cfg.get("mythic", False)
        v.use_part("Body")
        v.ball("B", 0, 15.5 if kind == "octopus" else 18.5, 0.5, 7.2 if kind == "octopus" else 5.2, 7.6 if kind == "octopus" else 9.5, 7.4 if kind == "octopus" else 5.2)
        v.ball("BL", 0, 19.5 if kind == "octopus" else 24.0, -0.5, 5.2 if kind == "octopus" else 3.5, 3.2, 5.2 if kind == "octopus" else 3.5, only_existing=True)
        if kind == "squid":
            v.tube("M", [(3.5, 22.0, 0), (9.0, 25.0, 1.0), (3.0, 29.0, 0)], [1.8, 1.6, 1.0], sym=True)
        v.fill("C", 3, 5, 12, 14, -7, -5, sym=True)
        v.set("CW", 4, 14, -7, sym=True)
        v.set("K", 4, 13, -7, sym=True)
        if armor or mythic:
            v.sculpt_tiara(22, -5, 5, "G", "C", "CW")
            for ai in range(6):
                ang = (ai / 6.0) * math.tau
                v.tube("G", [(math.cos(ang) * 5.5, 21.0, math.sin(ang) * 5.5), (math.cos(ang) * 7.2, 26.5, math.sin(ang) * 7.2)], [1.4, 0.8], color_fn=grad_fn(["G", "C"]))
        if cfg.get("ring_halo"):
            for ri in range(28):
                ang = (ri / 28.0) * math.tau
                v.ball("C" if ri % 2 == 0 else "G", math.cos(ang) * 11.5, 16.5 + math.sin(ang) * 3.5, math.sin(ang) * 11.5, 1.0, 0.7, 1.0)
        g_tent = grad_fn(["B", "BD", "M", "C"])
        for ti in range(8):
            ang = (ti / 8.0) * math.tau + 0.39
            dx, dz = math.cos(ang), math.sin(ang)
            reach = 15.5 if mythic else 12.0
            v.use_part(f"Tent{ti}", (dx * 4.5, 9.5, dz * 4.5, ang))
            v.tube(
                "B",
                [(dx * 4.5, 9.5, dz * 4.5), (dx * reach * 0.62, 3.5, dz * reach * 0.62), (dx * reach, 2.0, dz * reach), (dx * (reach + 1.5), 6.5 if (mythic or ti % 2 == 0) else 2.5, dz * (reach + 1.5))],
                [2.2, 1.8, 1.4, 1.0],
                color_fn=g_tent,
            )
        return v.normalize()

    if kind == "serpent":
        v.gait = "serpent_slither"
        pts = [
            (0, 22.0, -9.0), (0, 17.5, -10.5), (4.5, 12.5, -6.5), (7.0, 7.5, -0.5),
            (3.5, 4.0, 6.0), (-4.0, 4.5, 8.5), (-8.5, 8.5, 5.0), (-6.5, 14.5, 11.0),
            (0, 19.5, 17.0), (4.5, 25.0, 15.5),
        ]
        rads = [3.6, 3.8, 4.0, 4.2, 4.0, 3.6, 3.2, 2.8, 2.2, 1.4]
        g_serp = grad_fn(["B", "BL", "T3", "T4", "T5"])

        v.use_part("Head", (0, 17.5, -10.5))
        v.tube("B", pts[0:2], rads[0:2], color_fn=g_serp, u0=0.0, u1=0.14)
        v.fur_spike("C", "CW", pts[1][0], pts[1][1] + 3.2, pts[1][2], 0, 4.0, 1.2, 3.8, 1.5, sym=False)
        v.ball("B", 0, 23.0, -10.5, 4.6, 3.8, 5.0)
        v.fill("B", -3, 3, 21, 23, -17, -13)
        v.fill("CL", 2, 2, 19, 21, -16, -16, sym=True)
        v.fill("C", 3, 4, 24, 25, -15, -13, sym=True)
        v.set("CW", 3, 25, -15, sym=True)
        v.sculpt_tiara(26, -13, 4, "G", "C", "CW")
        for fi in range(-3, 4):
            ang = fi * 0.42
            v.fur_spike("C", "G", math.sin(ang) * 4.5, 23.5 + math.cos(ang) * 3.5, -8.5, math.sin(ang) * 6.5, math.cos(ang) * 5.5, 2.5, 5.5, 1.7, sym=False)

        v.use_part("Body")
        v.tube("B", pts[1:5], rads[1:5], color_fn=g_serp, u0=0.14, u1=0.48)
        for i in range(2, 5):
            px, py, pz = pts[i]
            v.fur_spike("C", "CW", px, py + 3.2, pz, 0, 4.0, 1.2, 3.8, 1.5, sym=False)

        v.use_part("CoilMid", (3.5, 4.0, 6.0))
        v.tube("B", pts[4:8], rads[4:8], color_fn=g_serp, u0=0.48, u1=0.78)
        for i in range(5, 8):
            px, py, pz = pts[i]
            v.fur_spike("C", "CW", px, py + 3.2, pz, 0, 4.0, 1.2, 3.8, 1.5, sym=False)

        v.use_part("Tail", (-6.5, 14.5, 11.0))
        v.tube("B", pts[7:10], rads[7:10], color_fn=g_serp, u0=0.78, u1=1.0)
        v.fur_spike("C", "CW", pts[8][0], pts[8][1] + 3.2, pts[8][2], 0, 4.0, 1.2, 3.8, 1.5, sym=False)
        return v.normalize()

    if kind == "whale":
        v.gait = "whale_swim"
        v.use_part("Body")
        v.ball("B", 0, 14.5, -2.5, 8.8, 7.6, 13.5)
        v.ball("BL", 0, 19.5, -3.5, 6.8, 3.0, 10.5, only_existing=True)
        v.ball("BD", 0, 9.2, -3.0, 7.4, 3.4, 11.2, only_existing=True)
        for rz in (-6, 1, 8):
            for ai in range(20):
                ang = (ai / 20.0) * math.tau
                v.set("G", round(math.cos(ang) * 9.0), round(14.5 + math.sin(ang) * 7.8), rz)
        for sx, sy, sz in [(4, 21, -6), (-5, 20, -2), (3, 22, 2), (-3, 20, 6), (6, 17, -8), (-6, 16, 4)]:
            v.set("CW", sx, sy, sz)
            v.set("C", sx, sy + 1, sz)
        v.fill("G", -7, 7, 10, 11, -16, -12)
        v.fill("C", 6, 7, 14, 16, -14, -12, sym=True)
        v.set("CW", 7, 15, -14, sym=True)
        v.tube("G", [(0, 22.0, -6.5), (0, 27.0, -6.5), (5.5, 31.0, -5.0), (9.0, 28.5, -3.5)], [1.6, 1.4, 1.3, 0.9], sym=True, color_fn=grad_fn(["C", "G", "CW"]))
        v.sculpt_wing_pair(7.5, 11.5, -3.5, 13.5, -2.5, 9.5, ["B", "T3", "C"], bat=False, pair_names=("FinR", "FinL"))
        v.use_part("Tail", (0, 14.0, 10.5))
        g_wh = grad_fn(["B", "T2", "T3", "G", "CW"])
        v.tube("B", [(0, 14.0, 10.5), (0, 15.0, 18.0), (0, 17.5, 24.5)], [5.4, 3.6, 2.2], color_fn=g_wh)
        v.tube("G", [(0, 17.5, 24.5), (7.5, 19.5, 28.5), (12.5, 21.5, 26.5)], [2.2, 2.0, 1.2], sym=True, color_fn=grad_fn(["T3", "G", "CW"]))
        return v.normalize()

    v.gait = "fish_swim"
    by = 11.5
    v.use_part("Body")
    if kind == "puffer":
        v.ball("B", 0, by, 0, 7.6, 7.2, 7.8)
        v.ball("M", 0, by - 3.2, -1.0, 6.2, 3.6, 6.4, only_existing=True)
        for sx, sy, sz in [
            (8, 0, 0), (-8, 0, 0), (0, 8, 0), (6, 6, -3), (-6, 6, -3), (6, 6, 4), (-6, 6, 4),
            (7, -3, -3), (-7, -3, -3), (7, -3, 4), (-7, -3, 4), (0, 6, 6), (0, 6, -6),
        ]:
            v.fur_spike("CL", "CL", sx * 0.85, by + sy * 0.85, sz * 0.85, sx * 0.35, sy * 0.35, sz * 0.35, 2.6, 1.1, sym=False)
        v.fill("C", 4, 5, by + 2, by + 4, -8, -7, sym=True)
        v.set("K", 5, by + 3, -8, sym=True)
        v.fill("BD", -2, 2, by - 2, by - 1, -9, -8)
        v.use_pair("FinR", "FinL", (7.2, by, 0))
        v.tube("S", [(7.2, by, 0), (11.0, by + 1.5, 2.5)], [1.6, 1.4], sym=True)
        v.use_part("Tail", (0, by, 7.8))
        v.tube("S", [(0, by, 7.8), (0, by + 3.5, 13.0)], [2.0, 1.4])
        v.tube("S", [(0, by, 7.8), (0, by - 3.5, 13.0)], [2.0, 1.4])
    elif kind == "shark":
        v.ball("B", 0, by, 0.5, 5.2, 4.4, 12.5)
        v.ball("M", 0, by - 2.6, 0.0, 4.2, 2.2, 10.5, only_existing=True)
        v.fill("B", -11, 11, round(by - 1.5), round(by + 2.0), -14, -10)
        v.fill("BL", -10, 10, round(by + 2.0), round(by + 2.5), -13, -11)
        v.fill("C", 11, 12, round(by), round(by + 1), -13, -11, sym=True)
        v.set("K", 12, round(by), -13, sym=True)
        v.tube("B", [(0, by + 4.0, -1.0), (0, by + 10.5, 2.5), (0, by + 12.5, 5.5)], [2.2, 1.6, 1.0])
        v.use_pair("FinR", "FinL", (4.8, by - 1.5, -2.5))
        v.tube("B", [(4.8, by - 1.5, -2.5), (11.5, by - 4.0, 2.0)], [2.0, 1.2], sym=True)
        v.use_part("Tail", (0, by, 12.0))
        v.tube("B", [(0, by, 12.0), (0, by + 7.5, 20.5)], [2.4, 1.2])
        v.tube("B", [(0, by, 12.0), (0, by - 5.0, 18.5)], [2.2, 1.0])
    elif kind == "angler":
        v.ball("B", 0, by, 0.5, 7.2, 6.8, 8.2)
        v.ball("BL", 0, by + 3.5, 0.0, 5.5, 2.6, 6.2, only_existing=True)
        v.fill("BD", -6, 6, round(by - 5.5), round(by - 2.5), -11, -6)
        for tx in (-5, -3, -1, 1, 3, 5):
            v.fill("CL", tx, tx, round(by - 2.5), round(by - 1.0), -11, -10)
        v.fill("C", 4, 5, round(by + 2.0), round(by + 3.5), -8, -7, sym=True)
        v.set("K", 5, round(by + 2.5), -8, sym=True)
        v.use_part("Head", (0, by + 6.0, -3.5))
        v.tube("BD", [(0, by + 6.0, -3.5), (0, by + 12.5, -8.5), (0, by + 10.5, -14.5)], [1.1, 0.9, 0.8])
        v.ball("C", 0, by + 8.5, -14.8, 2.4, 2.4, 2.4)
        v.ball("CW", 0, by + 8.5, -14.8, 1.4, 1.4, 1.4)
        v.use_part("Tail", (0, by, 8.5))
        v.tube("BD", [(0, by, 8.5), (0, by + 4.5, 14.5)], [2.0, 1.2])
        v.tube("BD", [(0, by, 8.5), (0, by - 4.5, 14.5)], [2.0, 1.2])
    else:
        v.ball("B", 0, by, 0.0, 4.4, 5.2, 9.5)
        v.ball("M", 0, by - 2.5, -1.0, 3.4, 2.4, 7.8, only_existing=True)
        v.fill("C", 3, 4, round(by + 1.5), round(by + 3.0), -8, -6, sym=True)
        v.set("CW", 4, round(by + 2.5), -8, sym=True)
        g_fin = grad_fn(["B", "C", "S", "CW"])
        v.tube("C", [(0, by + 4.8, -3.0), (0, by + 11.5, 3.0), (0, by + 13.5, 10.5)], [1.6, 1.8, 1.1], color_fn=g_fin)
        v.use_pair("FinR", "FinL", (4.2, by - 1.0, -2.5))
        v.tube("S", [(4.2, by - 1.0, -2.5), (10.5, by - 3.5, 3.0), (13.0, by - 2.5, 8.5)], [1.6, 1.8, 1.0], sym=True, color_fn=g_fin)
        v.use_part("Tail", (0, by, 9.0))
        v.tube("S", [(0, by + 1.0, 9.0), (0, by + 8.5, 18.0), (0, by + 11.0, 22.0)], [2.2, 2.2, 1.1], color_fn=g_fin)
        v.tube("C", [(0, by - 1.0, 9.0), (0, by - 7.5, 17.5), (0, by - 9.5, 21.0)], [2.0, 2.0, 1.0], color_fn=g_fin)
    return v.normalize()


def build_epic_winged_critter(pet_id, cfg):
    v = VoxelBuilder(pet_id)
    for k, val in cfg["pal"].items():
        v.color(k, val[0], val[1]) if isinstance(val, tuple) else v.color(k, val, 0.0)

    kind = cfg.get("kind", "bat")

    if kind == "snail":
        v.gait = "snail_glide"
        v.use_part("Body")
        v.ball("B", 0, 3.2, -1.5, 4.2, 2.8, 11.0)
        v.use_part("Head", (0, 4.5, -7.5))
        v.ball("BL", 0, 4.5, -9.5, 3.4, 3.0, 3.6)
        v.tube("B", [(2.2, 6.5, -10.5), (3.4, 11.5, -13.0)], [1.0, 0.9], sym=True)
        v.ball("CW", 3.4, 12.2, -13.2, 1.6, 1.6, 1.6, sym=True)
        v.set("K", 3, 12, -15, sym=True)
        v.use_part("Shell", (0, 6.0, 3.0))
        v.ball("S", 0, 10.5, 3.0, 7.6, 7.6, 7.8)
        v.ball("BD", 0, 6.0, 3.0, 6.2, 2.2, 6.2)
        for sx, sy, sz in [(0, 18, 3), (6, 13, 0), (-6, 13, 6), (5, 12, 8), (-5, 12, -2), (0, 14, 10)]:
            v.ball("CW", sx, sy, sz, 1.8, 1.6, 1.8, only_existing=True)
        return v.normalize()

    if kind == "seal":
        v.gait = "seal_flop"
        v.use_part("Body")
        v.ball("B", 0, 6.0, -1.0, 5.8, 5.2, 9.5)
        v.ball("BL", 0, 9.2, -1.5, 4.6, 2.4, 7.2, only_existing=True)
        v.use_part("Tail", (0, 4.5, 7.5))
        v.tube("B", [(0, 4.5, 7.5), (0, 4.0, 13.0)], [3.8, 2.4])
        v.tube("M", [(0, 4.0, 13.0), (4.5, 4.5, 17.5)], [2.0, 1.2], sym=True)
        v.use_pair("FinR", "FinL", (5.5, 3.5, -3.5))
        v.tube("M", [(5.5, 3.5, -3.5), (10.5, 1.8, -1.0)], [2.2, 1.4], sym=True)
        v.use_part("Head", (0, 9.2, -7.2))
        v.ball("B", 0, 10.5, -9.0, 4.6, 4.2, 4.4)
        v.fill("CW", -2, 2, 8, 10, -14, -12)
        v.fill("K", -1, 1, 9, 10, -15, -14)
        v.fill("K", 2, 3, 11, 12, -13, -12, sym=True)
        v.set("CW", 3, 12, -13, sym=True)
        v.ball("C", 0, 15.0, -9.0, 1.6, 2.2, 1.6)
        return v.normalize()

    if kind == "wraith":
        v.gait = "wraith_float"
        v.use_part("Body")
        v.ball("B", 0, 16.5, 0.0, 6.8, 8.2, 6.5)
        v.ball("C", 0, 16.5, -4.5, 3.4, 3.8, 2.8)
        v.ball("CW", 0, 16.5, -5.8, 1.8, 2.2, 1.5)
        v.sculpt_pauldron(6, 21, 0, "G", "BD", "C")
        g_w = grad_fn(["BD", "B", "C", "CW"])
        for wi in range(6):
            ang = (wi / 6.0) * math.tau
            wx, wz = math.cos(ang) * 5.8, math.sin(ang) * 5.4
            v.use_part(f"Tent{wi}", (wx, 11.0, wz, ang))
            v.tube("B", [(wx, 11.0, wz), (wx * 1.15, 6.0, wz * 1.15), (wx * 1.3, 1.5, wz * 1.3)], [2.0, 1.6, 1.0], color_fn=g_w)
        v.use_pair("ArmR", "ArmL", (6.5, 19.0, -1.0))
        v.tube("BD", [(6.5, 19.0, -1.0), (11.5, 15.5, -5.0), (10.5, 13.5, -9.5)], [2.0, 1.6, 1.4], sym=True, color_fn=g_w)
        v.use_part("Head", (0, 23.5, -2.0))
        v.ball("BD", 0, 26.5, -2.5, 5.2, 4.8, 5.0)
        v.fill("C", 2, 4, 26, 27, -8, -7, sym=True)
        v.set("CW", 3, 27, -8, sym=True)
        v.sculpt_tiara(30, -5, 4, "G", "C", "CW")
        v.tube("G", [(3.5, 30.0, -2.0), (7.5, 35.5, 0.5), (9.5, 40.5, -1.0)], [1.6, 1.3, 0.8], sym=True, color_fn=grad_fn(["G", "C", "CW"]))
        v.use_part("Tail", (0, 18.0, 6.5))
        for sx in (-1, 0, 1):
            v.tube("C", [(sx * 3, 18.0, 6.5), (sx * 8, 25.0, 10.5), (sx * 6, 33.5, 8.5)], [2.0, 2.2, 1.1], color_fn=g_w)
        return v.normalize()

    if kind == "moth":
        v.gait = "moth_flutter"
        by = 12.5
        v.use_part("Body")
        v.ball("B", 0, by, 0.0, 4.2, 6.8, 4.5)
        v.ball("M", 0, by + 3.5, -2.0, 4.5, 3.8, 3.8)
        v.fur_spike("M", "CW", 0, by + 0.5, -4.5, 0, -2.8, -1.0, 3.0, 1.6, sym=False)
        v.use_part("Head", (0, by + 6.5, -2.0))
        v.ball("B", 0, by + 8.5, -2.5, 3.8, 3.4, 3.6)
        v.fill("C", 2, 3, round(by + 8.5), round(by + 9.5), -7, -5, sym=True)
        v.set("CW", 3, round(by + 9.5), -7, sym=True)
        v.sculpt_tiara(round(by + 11.5), -4, 3, "G", "C", "CW")
        v.tube("G", [(2.0, by + 11.0, -3.5), (5.5, by + 16.5, -6.5), (8.0, by + 19.0, -5.0)], [1.1, 1.0, 0.8], sym=True, color_fn=grad_fn(["G", "CW"]))
        v.use_pair("WingR", "WingL", (3.5, by + 2.5, 1.0))
        g_w = grad_fn(["T1", "T2", "T3", "T4", "T5"])
        v.tube("T1", [(3.5, by + 4.0, 1.0), (11.5, by + 11.5, 3.0), (19.5, by + 16.5, 4.5)], [2.6, 3.4, 2.4], sym=True, color_fn=g_w)
        v.tube("T2", [(4.5, by + 1.5, 1.5), (12.0, by + 7.0, 3.5), (18.0, by + 10.5, 5.0)], [2.8, 3.2, 2.2], sym=True, color_fn=g_w)
        v.ball("CW", 13.5, by + 11.5, 2.5, 2.4, 2.4, 1.4, sym=True)
        v.tube("T2", [(3.5, by - 1.5, 1.5), (10.5, by - 3.5, 3.5), (13.5, by - 10.5, 5.5)], [2.4, 2.6, 1.4], sym=True, color_fn=g_w)
        return v.normalize()

    if kind == "firefly":
        v.gait = "firefly_buzz"
        v.use_part("Body")
        v.ball("B", 0, 10.5, -2.5, 4.4, 4.0, 5.2)
        v.use_part("Tail", (0, 9.5, 1.5))
        v.ball("C", 0, 9.0, 4.8, 4.8, 4.4, 5.8)
        v.ball("CW", 0, 9.0, 5.5, 3.0, 2.8, 3.6)
        for li, (lx, lz) in enumerate([(4, -5), (5, -2), (5, 1)]):
            v.use_pair(f"LegR{li + 1}", f"LegL{li + 1}", (lx, 7.0, lz))
            v.tube("BD", [(lx, 7.0, lz), (lx + 3.0, 3.5, lz), (lx + 2.5, 0.5, lz)], [1.0, 0.9, 0.7], sym=True)
        v.use_part("Head", (0, 12.2, -6.5))
        v.ball("B", 0, 13.0, -8.0, 3.8, 3.4, 3.8)
        v.fill("C", 2, 3, 13, 14, -12, -11, sym=True)
        v.tube("BD", [(1.8, 16.0, -9.5), (3.8, 20.5, -13.0)], [0.8, 0.9], sym=True, color_fn=grad_fn(["BD", "C"]))
        v.sculpt_wing_pair(3.5, 13.5, -1.5, 10.5, 6.5, 6.0, ["M", "CW", "C"], bat=False)
        return v.normalize()

    v.gait = "bat_flap"
    by = 11.0
    v.use_part("Body")
    v.ball("B", 0, by, 0.0, 4.8, 5.6, 4.6)
    v.ball("M", 0, by - 0.5, -2.4, 3.6, 4.2, 2.8, only_existing=True)
    v.fur_spike("M", "C", 0, by - 3.5, -4.5, 0, -2.5, -0.5, 2.5, 1.4, sym=False)
    v.use_pair("LegR", "LegL", (2.5, 4.5, 0.0))
    v.fill("BD", 2, 3, 0, 5, -1, 1, sym=True)
    v.use_part("Head", (0, by + 4.5, -1.2))
    v.ball("B", 0, by + 6.5, -1.8, 4.2, 3.8, 4.0)
    v.fill("C", 2, 3, round(by + 6.8), round(by + 7.8), -6, -5, sym=True)
    v.set("CW", 3, round(by + 7.8), -6, sym=True)
    v.fill("CL", 2, 2, round(by + 4.2), round(by + 5.2), -6, -6, sym=True)
    for i in range(7):
        y = round(by + 9.5 + i)
        x0 = 2 + int(i * 0.25)
        x1 = 5 - int(i * 0.35)
        v.fill("B", x0, max(x0, x1), y, y, -2, 0, sym=True)
        if i <= 4 and x1 > x0:
            v.fill("C", x0, x1 - 1, y, y, -2, -2, sym=True)
    v.sculpt_wing_pair(4.5, by + 2.5, 0.5, 12.5, 8.5, 5.5, cfg.get("wing_cols", ["BD", "C", "CW"]), bat=True)
    return v.normalize()


# =============================================================================
# 4. COMPLETE 88-PET MASTER CATALOG (EXACT IDs FROM src/shared/Characters.luau)
# =============================================================================

ZONE_NAMES = {
    "sakura": "01 • Bosque das Cerejeiras",
    "bamboo": "02 • Floresta de Bambu",
    "volcano": "03 • Ilha do Vulcão",
    "neon": "04 • Cidade Neon",
    "coral": "05 • Recife de Coral",
    "ice": "06 • Geleira Ártica",
    "desert": "07 • Oásis do Deserto",
    "swamp": "08 • Pântano Assombrado",
    "mushroom": "09 • Floresta de Cogumelos",
    "candy": "10 • Ilha dos Doces",
    "sky": "11 • Reino das Nuvens",
    "abyss": "12 • Abismo Profundo",
    "crystal": "13 • Caverna de Cristal",
    "cosmic": "14 • Mar Galáctico",
    "event": "★ Evento • Ovo Celestial",
}

PET_SPECS = [
    # ---- 01 SAKURA (Exact approved bespoke sculptures!) ----
    ("sakura_mochi", "Mochi, o Coelho", "sakura", "Common", "hop", None, ("#FF9EC7", "#FFFFFF"), lambda: build_sakura_mochi("sakura_mochi", "sakura")),
    ("sakura_kero", "Kero, o Sapo", "sakura", "Uncommon", "hop", "petals", ("#FF84C6", "#FFD54F"), lambda: build_sakura_kero("sakura_kero", False)),
    ("sakura_pon", "Pon, o Tanuki", "sakura", "Rare", "stride", None, ("#52E06B", "#FFD54F"), lambda: build_sakura_pon("sakura_pon", False)),
    ("sakura_tsuru", "Tsuru, o Grou", "sakura", "Epic", "bird", "petals", ("#FF84C6", "#FFFFFF"), build_sakura_tsuru),
    ("sakura_hachi", "Hachi, o Guardião", "sakura", "Legendary", "stride", "guardian", ("#FFCF48", "#FF4258"), build_sakura_hachi),
    ("sakura_hoshi", "Hoshi, Raposa-Espírito", "sakura", "Mythic", "stride", "celestial", ("#38F5FF", "#FFCF48"), build_sakura_hoshi),

    # ---- 02 BAMBOO ----
    ("bamboo_bambu", "Bambu, o Panda", "bamboo", "Common", "waddle", None, ("#52E06B", "#FFFFFF"), lambda: build_epic_panda_bear("bamboo_bambu", {
        "kind": "panda",
        "pal": {"B": "#FAFAFF", "BL": "#FFFFFF", "BD": "#20222A", "M": "#ECEEF4", "CL": "#D8DCE6", "K": "#14141C", "CW": "#FFFFFF", "C": ("#45D95B", 0.25), "S": "#1B6B2E"},
    })),
    ("bamboo_lili", "Lili, a Panda-Vermelha", "bamboo", "Uncommon", "stride", None, ("#FF7043", "#FFE0B2"), lambda: build_hero_quadruped("bamboo_lili", {
        "leg_h": 8, "bulk": 0.92, "mane": "ruff", "snout": "short", "ears": "round", "tail": "ringed",
        "pal": {"B": "#C94A24", "BL": "#EB6E3D", "BD": "#2E1C18", "M": "#FFF3E0", "MS": "#E6CFAF", "CL": "#FFF3E0", "C": ("#FFBE3B", 0.45), "CW": "#FFFFFF", "K": "#1A1416"},
    })),
    ("bamboo_tico", "Tico, o Macaco", "bamboo", "Rare", "hop", None, ("#FFD54F", "#FF8A65"), lambda: build_epic_panda_bear("bamboo_tico", {
        "kind": "monkey",
        "pal": {"B": "#8D6348", "BL": "#B58565", "BD": "#5C3D2A", "M": "#FFD2B8", "CL": "#E6B89C", "K": "#18141A", "CW": "#FFFFFF", "G": ("#F7C23E", 0.25), "C": ("#FF758F", 0.45), "S": "#43B854"},
    })),
    ("bamboo_ryo", "Ryo, o Tigre", "bamboo", "Epic", "stride", "leaves", ("#45E06B", "#FFAA2B"), lambda: build_hero_quadruped("bamboo_ryo", {
        "leg_h": 10, "bulk": 1.05, "mane": "epic", "snout": "short", "fangs": True, "ears": "round", "pattern": "stripes", "tail": "whip",
        "pal": {"B": "#F29422", "BL": "#FFB84D", "BD": "#B55D10", "S": "#221A20", "M": "#FFF5E8", "MS": "#DFCEBC", "CL": "#FFFFFF", "G": ("#F7C23E", 0.2), "C": ("#38F59A", 0.65), "CW": "#E2FFF0", "K": "#161218"},
    })),
    ("bamboo_jade", "Jade, o Dragão", "bamboo", "Legendary", "hover", "guardian", ("#2EFF9A", "#FFD54F"), lambda: build_epic_dragon("bamboo_jade", {
        "serpentine": True, "wing_cols": ["T2", "T4", "T5"],
        "pal": {"B": "#159E65", "BL": "#2FD18A", "BD": "#0C5E3B", "M": "#FFE082", "MS": "#F0B62E", "G": ("#F7C23E", 0.22), "C": ("#59FFB2", 0.72), "CW": "#E8FFF5", "CL": "#FFF8E1", "T1": "#0D7348", "T2": "#1AB874", "T3": "#48E89A", "T4": "#FFE066", "T5": ("#D8FFF0", 0.75)},
    })),
    ("bamboo_shika", "Shika, Cervo-Espírito", "bamboo", "Mythic", "stride", "celestial", ("#6BFFB5", "#FFD54F"), lambda: build_hero_quadruped("bamboo_shika", {
        "leg_h": 13, "bulk": 1.0, "hoof": True, "armor": True, "mythic": True, "long_neck": True, "mane": "epic", "snout": "canine", "ears": "antlers", "tail": "plume",
        "tail_cols": ["T3", "T4", "T5", "CW"],
        "pal": {"B": "#D6F5E0", "BL": "#F2FFF6", "BD": "#8AC9A3", "M": "#FFFFFF", "MS": "#C2F0D4", "CL": "#F7C23E", "G": ("#F7C23E", 0.22), "C": ("#59FFB2", 0.75), "CW": ("#E8FFF5", 0.85), "K": "#182922", "T3": ("#35E08C", 0.35), "T4": ("#85FFD0", 0.60), "T5": ("#E2FFF5", 0.80)},
    })),

    # ---- 03 VOLCANO ----
    ("volcano_brasa", "Brasa, a Salamandra", "volcano", "Common", "stride", None, ("#FF6D00", "#FFD54F"), lambda: build_epic_reptile("volcano_brasa", {
        "kind": "lizard", "flame_tip": True, "tail_cols": ["B", "C", "CW"],
        "pal": {"B": "#E8562A", "BL": "#FF7F4D", "BD": "#8F2710", "M": "#FFD180", "CL": "#38221E", "C": ("#FFB300", 0.68), "CW": ("#FFF2A6", 0.85), "K": "#161014"},
    })),
    ("volcano_fagulha", "Fagulha, o Morcego", "volcano", "Uncommon", "hover", "embers", ("#FF6D00", "#FFD600"), lambda: build_epic_winged_critter("volcano_fagulha", {
        "kind": "bat", "wing_cols": ["BD", "C", "CW"],
        "pal": {"B": "#4A312C", "BL": "#6E4A42", "BD": "#261816", "M": "#8D6E63", "CL": "#FFF3E0", "C": ("#FF6D00", 0.65), "CW": ("#FFE066", 0.82), "K": "#141012"},
    })),
    ("volcano_carvao", "Carvão, o Texugo", "volcano", "Rare", "stride", None, ("#FF6D00", "#EEEEEE"), lambda: build_hero_quadruped("volcano_carvao", {
        "leg_h": 7, "bulk": 1.02, "mane": "ruff", "snout": "short", "fangs": True, "ears": "round", "pattern": "cracks", "tail": "plume", "tail_cols": ["BD", "B", "M", "C"],
        "pal": {"B": "#383842", "BL": "#555563", "BD": "#1D1D24", "M": "#F2F2F7", "MS": "#C9C9D6", "CL": "#E6E6EE", "C": ("#FF5E00", 0.72), "CW": ("#FFD666", 0.85), "K": "#101014"},
    })),
    ("volcano_rubi", "Rubi, o Rinoceronte", "volcano", "Epic", "stride", "embers", ("#FF3D00", "#FFD54F"), lambda: build_hero_quadruped("volcano_rubi", {
        "leg_h": 9, "bulk": 1.24, "hoof": True, "armor": True, "mane": "none", "snout": "rhino", "ears": "round", "pattern": "cracks", "tail": "whip",
        "pal": {"B": "#6B524C", "BL": "#8C6F68", "BD": "#3D2B27", "M": "#8C6F68", "MS": "#5C433E", "CL": "#2B1E1C", "G": ("#F7C23E", 0.20), "C": ("#FF3D1A", 0.75), "CW": ("#FFE066", 0.85), "K": "#181012"},
    })),
    ("volcano_ignis", "Ignis, o Dragão de Lava", "volcano", "Legendary", "hover", "guardian", ("#FF4D1A", "#FFD54F"), lambda: build_epic_dragon("volcano_ignis", {
        "wing_cols": ["T1", "T3", "T5"],
        "pal": {"B": "#9E1616", "BL": "#D62B2B", "BD": "#4A0A0E", "M": "#FF9E22", "MS": "#D45B12", "G": ("#F7C23E", 0.22), "C": ("#FF7A00", 0.78), "CW": ("#FFF5B8", 0.90), "CL": "#FFF0D6", "T1": "#7A0C12", "T2": "#D62418", "T3": ("#FF6D00", 0.45), "T4": ("#FFC400", 0.70), "T5": ("#FFF7C2", 0.88)},
    })),
    ("volcano_fenix", "Fênix Carmesim", "volcano", "Mythic", "hover", "celestial", ("#FF5E1A", "#FFE048"), lambda: build_epic_bird("volcano_fenix", {
        "style": "phoenix", "armor": True, "mythic": True, "wing_cols": ["T1", "T3", "T5"],
        "pal": {"B": "#C9141C", "BL": "#F23030", "BD": "#6E0B14", "M": "#FFB300", "MS": "#E66D12", "LG": "#F7C23E", "BK": "#FFE066", "G": ("#F7C23E", 0.25), "C": ("#FFD600", 0.80), "CW": ("#FFFDE0", 0.92), "K": "#180C0E", "T1": "#B80F18", "T2": "#F03818", "T3": ("#FF7A00", 0.48), "T4": ("#FFD026", 0.72), "T5": ("#FFF9CC", 0.90)},
    })),

    # ---- 04 NEON ----
    ("neon_pixel", "Pixel, o Gatinho", "neon", "Common", "stride", None, ("#00E5FF", "#7C4DFF"), lambda: build_hero_quadruped("neon_pixel", {
        "leg_h": 8, "bulk": 0.88, "mane": "ruff", "snout": "short", "ears": "pointy", "pattern": "cracks", "tail": "whip",
        "pal": {"B": "#222E38", "BL": "#374957", "BD": "#121920", "M": "#2C3B47", "MS": "#18222B", "CL": "#00E5FF", "C": ("#00E5FF", 0.78), "CW": ("#D6FFFF", 0.90), "K": "#0D1218"},
    })),
    ("neon_byte", "Byte, o Ratinho", "neon", "Uncommon", "hop", None, ("#FF4FD8", "#00E5FF"), lambda: build_hero_quadruped("neon_byte", {
        "leg_h": 7, "bulk": 0.85, "mane": "none", "snout": "short", "ears": "round", "visor": True, "tail": "whip",
        "pal": {"B": "#A8B8C4", "BL": "#D8E4ED", "BD": "#5E6E7A", "M": "#FF4FD8", "MS": "#B82A9C", "CL": "#ECEFF1", "C": ("#FF4FD8", 0.78), "CW": ("#FFD6F6", 0.90), "K": "#181C24"},
    })),
    ("neon_glitch", "Glitch, a Coruja", "neon", "Rare", "hover", "sparks", ("#00E5FF", "#FF4FD8"), lambda: build_epic_bird("neon_glitch", {
        "style": "owl", "wing_cols": ["B", "C", "CW"],
        "pal": {"B": "#3D2294", "BL": "#6338D6", "BD": "#201059", "M": "#7C4DFF", "MS": "#4527A0", "LG": "#FFE64D", "BK": "#FFE64D", "C": ("#00E5FF", 0.78), "CW": ("#E0FFFF", 0.90), "K": "#120D24"},
    })),
    ("neon_holo", "Holo, o Peixe", "neon", "Epic", "hover", "sparks", ("#00E5FF", "#FF4FD8"), lambda: build_epic_ocean("neon_holo", {
        "kind": "holo_fish",
        "pal": {"B": "#00A8C6", "BL": "#3CE6FF", "BD": "#005E78", "M": "#B2F2FF", "C": ("#00F0FF", 0.80), "S": ("#FF4FD8", 0.72), "CW": ("#FFFFFF", 0.90)},
    })),
    ("neon_mecha", "Mecha-Lobo", "neon", "Legendary", "stride", "guardian", ("#FF1744", "#00E5FF"), lambda: build_hero_quadruped("neon_mecha", {
        "leg_h": 11, "bulk": 1.04, "armor": True, "mane": "epic", "snout": "canine", "fangs": True, "visor": True, "ears": "pointy", "tail": "bolt",
        "pal": {"B": "#526978", "BL": "#7E98A8", "BD": "#24323B", "M": "#B8CBD6", "MS": "#7E95A3", "CL": "#E6F0F5", "G": ("#F7C23E", 0.22), "C": ("#FF1E4D", 0.82), "CW": ("#FFD6DE", 0.92), "K": "#12181E"},
    })),
    ("neon_dragao", "Dragão Holográfico", "neon", "Mythic", "hover", "celestial", ("#18FFFF", "#FF4FD8"), lambda: build_epic_dragon("neon_dragao", {
        "wing_cols": ["T1", "T3", "T5"],
        "pal": {"B": "#5528D6", "BL": "#7C4DFF", "BD": "#26106E", "M": "#18FFFF", "MS": "#00B8D4", "G": ("#F7C23E", 0.25), "C": ("#18FFFF", 0.82), "CW": ("#FFFFFF", 0.92), "CL": "#E0F7FA", "T1": "#5E2CE8", "T2": ("#B53BFF", 0.35), "T3": ("#FF4FD8", 0.55), "T4": ("#18FFFF", 0.78), "T5": ("#E8FFFF", 0.92)},
    })),

    # ---- 05 CORAL ----
    ("coral_bolota", "Bolota, o Baiacu", "coral", "Common", "hover", None, ("#FFD54F", "#4DD0E1"), lambda: build_epic_ocean("coral_bolota", {
        "kind": "puffer",
        "pal": {"B": "#FFCA3A", "BL": "#FFE27A", "BD": "#C97E18", "M": "#FFF8E1", "S": "#FF7A52", "CL": "#FFFFFF", "C": ("#4DD0E1", 0.35), "K": "#18141A"},
    })),
    ("coral_estrela", "Estrela, a Estrela-do-Mar", "coral", "Uncommon", "hop", None, ("#FF7043", "#FFE0B2"), lambda: build_epic_ocean("coral_estrela", {
        "kind": "star",
        "pal": {"B": "#FF6A42", "BL": "#FF9470", "M": "#FFD6C4", "G": ("#FFD54F", 0.25), "K": "#18141A", "CW": "#FFFFFF"},
    })),
    ("coral_pinca", "Pinça, o Caranguejo", "coral", "Rare", "waddle", None, ("#E53935", "#FFAB91"), lambda: build_epic_ocean("coral_pinca", {
        "kind": "crab",
        "pal": {"B": "#E0322E", "BL": "#FF6259", "BD": "#8F1818", "M": "#FFABA6", "CW": "#FFFFFF", "K": "#181014"},
    })),
    ("coral_tuga", "Tuga, a Tartaruga Marinha", "coral", "Epic", "hover", "bubbles", ("#4DD0E1", "#66BB6A"), lambda: build_epic_reptile("coral_tuga", {
        "kind": "turtle", "flippers": True,
        "pal": {"S": "#48AD52", "P": "#226E2D", "M": "#F2C96B", "B": "#7FD685", "BD": "#32753C", "C": ("#38F5FF", 0.55), "K": "#141A18"},
    })),
    ("coral_tintas", "Tintas, o Polvo", "coral", "Legendary", "hover", "guardian", ("#FF6F91", "#4DD0E1"), lambda: build_epic_ocean("coral_tintas", {
        "kind": "octopus", "armor": True,
        "pal": {"B": "#9E3AB5", "BL": "#C966DE", "BD": "#5C1B70", "M": "#FF9ECC", "G": ("#F7C23E", 0.22), "C": ("#4DF5FF", 0.72), "CW": ("#E8FFFF", 0.88), "K": "#181020"},
    })),
    ("coral_leviata", "Leviatã de Coral", "coral", "Mythic", "hover", "celestial", ("#4DF5FF", "#FF6F61"), lambda: build_epic_ocean("coral_leviata", {
        "kind": "serpent", "mythic": True,
        "pal": {"B": "#F25A4E", "BL": "#FF887A", "BD": "#9C2422", "G": ("#F7C23E", 0.25), "C": ("#38F5FF", 0.80), "CW": ("#E8FFFF", 0.90), "CL": "#FFF5EE", "T3": "#FF6F91", "T4": ("#38F5FF", 0.60), "T5": ("#D8FFFF", 0.82)},
    })),

    # ---- 06 ICE ----
    ("ice_pingo", "Pingo, o Pinguim", "ice", "Common", "waddle", None, ("#81D4FA", "#FFFFFF"), lambda: build_epic_bird("ice_pingo", {
        "style": "penguin",
        "pal": {"B": "#222E38", "BL": "#3A4B59", "BD": "#141B22", "M": "#FFFFFF", "S": "#E52B3C", "LG": "#FF9800", "BK": "#FF9800", "C": "#FFFFFF", "K": "#10141A"},
    })),
    ("ice_floco", "Floco, a Foca", "ice", "Uncommon", "waddle", None, ("#B3E5FC", "#FFFFFF"), lambda: build_epic_winged_critter("ice_floco", {
        "kind": "seal",
        "pal": {"B": "#EEF4F8", "BL": "#FFFFFF", "M": "#B0C4D4", "C": ("#66E6FF", 0.60), "CW": "#FFFFFF", "K": "#161B24"},
    })),
    ("ice_neve", "Neve, a Raposa-do-Ártico", "ice", "Rare", "stride", "frost", ("#80E5FF", "#FFFFFF"), lambda: build_hero_quadruped("ice_neve", {
        "leg_h": 9, "bulk": 0.94, "mane": "epic", "snout": "canine", "ears": "pointy", "tail": "plume", "tail_cols": ["B", "M", "C", "CW"],
        "pal": {"B": "#F5FAFF", "BL": "#FFFFFF", "BD": "#B8D4E8", "M": "#E0F4FF", "MS": "#A6D8F5", "CL": "#FFFFFF", "C": ("#59E0FF", 0.65), "CW": ("#E8FFFF", 0.85), "K": "#18202B"},
    })),
    ("ice_gelida", "Gélida, a Coruja-das-Neves", "ice", "Epic", "hover", "frost", ("#80E5FF", "#E0F7FA"), lambda: build_epic_bird("ice_gelida", {
        "style": "owl", "wing_cols": ["B", "M", "C"],
        "pal": {"B": "#FAFAFF", "BL": "#FFFFFF", "BD": "#9EB0BF", "M": "#DCE6F0", "MS": "#B4C4D4", "LG": "#37474F", "BK": "#37474F", "C": ("#59E0FF", 0.72), "CW": "#FFFFFF", "K": "#18202A"},
    })),
    ("ice_iceberg", "Iceberg, o Urso-Polar", "ice", "Legendary", "stride", "guardian", ("#59E0FF", "#FFD54F"), lambda: build_epic_panda_bear("ice_iceberg", {
        "kind": "polar", "armor": True,
        "pal": {"B": "#F2F7FC", "BL": "#FFFFFF", "BD": "#9BB8CC", "CL": "#D4E8F5", "G": ("#F7C23E", 0.22), "C": ("#4DD8FF", 0.72), "CW": ("#E8FFFF", 0.88), "K": "#161E29"},
    })),
    ("ice_aurora", "Aurora, o Lobo Boreal", "ice", "Mythic", "stride", "celestial", ("#52FFB8", "#59E0FF"), lambda: build_hero_quadruped("ice_aurora", {
        "leg_h": 12, "bulk": 1.05, "armor": True, "mythic": True, "mane": "epic", "snout": "canine", "fangs": True, "ears": "pointy", "tail": "triple",
        "tail_cols": ["T1", "T2", "T3", "T4", "T5"],
        "pal": {"B": "#225E7A", "BL": "#3A89A8", "BD": "#123447", "M": "#F0FAFF", "MS": "#B8E4F5", "CL": "#FFFFFF", "G": ("#F7C23E", 0.22), "C": ("#52FFB8", 0.78), "CW": ("#E8FFF8", 0.90), "K": "#0D1A24", "T1": "#19528A", "T2": ("#1FB5A3", 0.25), "T3": ("#52FFB8", 0.50), "T4": ("#4DE8FF", 0.70), "T5": ("#E8FFFF", 0.88)},
    })),

    # ---- 07 DESERT ----
    ("desert_areia", "Areia, o Feneco", "desert", "Common", "hop", None, ("#FFCC80", "#FFE0B2"), lambda: build_hero_quadruped("desert_areia", {
        "leg_h": 8, "bulk": 0.86, "mane": "ruff", "snout": "canine", "ears": "pointy", "tall_ears": True, "tail": "plume", "tail_cols": ["B", "BL", "M"],
        "pal": {"B": "#F2B66D", "BL": "#FFD296", "BD": "#B57838", "M": "#FFF3E0", "MS": "#E6CFAF", "CL": "#5C3D28", "C": ("#FFAB40", 0.40), "CW": "#FFFFFF", "K": "#1C1410"},
    })),
    ("desert_sol", "Sol, o Lagarto", "desert", "Uncommon", "stride", None, ("#FFB74D", "#FF5722"), lambda: build_epic_reptile("desert_sol", {
        "kind": "lizard", "frill": True, "tail_cols": ["B", "G", "C"],
        "pal": {"B": "#F5A63B", "BL": "#FFC96E", "BD": "#A65A14", "M": "#FFE8B8", "CL": "#4A2C14", "G": "#FF6D00", "C": ("#FF5722", 0.55), "CW": "#FFF3D6", "K": "#1C1410"},
    })),
    ("desert_duna", "Duna, o Camelo", "desert", "Rare", "stride", None, ("#FFD54F", "#E53935"), lambda: build_hero_quadruped("desert_duna", {
        "leg_h": 12, "bulk": 1.05, "hoof": True, "long_neck": True, "mane": "none", "snout": "short", "ears": "round", "pattern": "humps", "tail": "whip",
        "pal": {"B": "#D4A062", "BL": "#EBC08A", "BD": "#8C6236", "M": "#F2DEC0", "MS": "#D1B58C", "CL": "#4F3622", "S": "#D62828", "G": ("#F7C23E", 0.20), "C": "#2A1E18", "CW": "#FFFFFF", "K": "#1A1410"},
    })),
    ("desert_ferrao", "Ferrão, o Escorpião", "desert", "Epic", "stride", "embers", ("#FFC107", "#FF6D00"), lambda: build_epic_ocean("desert_ferrao", {
        "kind": "scorpion",
        "pal": {"B": "#785346", "BL": "#9E7363", "BD": "#452C24", "M": "#B88C7A", "C": ("#FFC400", 0.78), "CW": ("#FFF7B8", 0.90)},
    })),
    ("desert_falcao", "Falcão Dourado", "desert", "Legendary", "hover", "guardian", ("#FFD54F", "#1E88E5"), lambda: build_epic_bird("desert_falcao", {
        "style": "phoenix", "armor": True, "wing_cols": ["BD", "B", "G"],
        "pal": {"B": "#E8B638", "BL": "#FFD966", "BD": "#5E3F2E", "M": "#FFF3D1", "MS": "#DEC285", "LG": "#5E3F2E", "BK": "#3E2723", "G": ("#FFD54F", 0.25), "C": ("#38B6FF", 0.72), "CW": "#FFFFFF", "K": "#181414", "T1": "#5E3F2E", "T2": "#B87A24", "T3": "#F7C23E", "T4": "#FFE680", "T5": "#FFFBE0"},
    })),
    ("desert_esfinge", "Esfinge Felina", "desert", "Mythic", "stride", "celestial", ("#FFD54F", "#2979FF"), lambda: build_hero_quadruped("desert_esfinge", {
        "leg_h": 12, "bulk": 1.06, "armor": True, "mythic": True, "mane": "epic", "snout": "short", "fangs": True, "ears": "pointy", "headdress": True, "wings": "feather", "wing_cols": ["G", "B", "C"], "tail": "whip",
        "pal": {"B": "#F2C75C", "BL": "#FFE28A", "BD": "#A67B24", "M": "#FFF5D6", "MS": "#E0C482", "CL": "#FFF8E1", "S": "#1B68D6", "G": ("#FFD54F", 0.28), "C": ("#38D4FF", 0.78), "CW": ("#E8FFFF", 0.90), "K": "#18141C"},
    })),

    # ---- 08 SWAMP ----
    ("swamp_lodo", "Lodo, o Sapo-Boi", "swamp", "Common", "hop", None, ("#B2FF59", "#689F38"), lambda: build_sakura_kero("swamp_lodo", True)),
    ("swamp_pisca", "Pisca, o Vaga-lume", "swamp", "Uncommon", "hover", "spores", ("#EEFF41", "#76FF03"), lambda: build_epic_winged_critter("swamp_pisca", {
        "kind": "firefly",
        "pal": {"B": "#2F5E1E", "BD": "#193310", "M": "#DCEDC8", "C": ("#E8FF3B", 0.85), "CW": ("#FCFFCC", 0.95)},
    })),
    ("swamp_cocao", "Cocão, o Jacaré", "swamp", "Rare", "stride", None, ("#76FF03", "#558B2F"), lambda: build_epic_reptile("swamp_cocao", {
        "kind": "gator", "big_spikes": True, "tail_cols": ["B", "BD", "C"],
        "pal": {"B": "#487A28", "BL": "#6BA340", "BD": "#294A16", "M": "#D6EDB8", "CL": "#FFFDF0", "C": ("#A8F542", 0.52), "CW": "#EEFFCC", "K": "#141A12"},
    })),
    ("swamp_musgo", "Musgo, a Tartaruga", "swamp", "Epic", "waddle", "spores", ("#B2FF59", "#8BC34A"), lambda: build_epic_reptile("swamp_musgo", {
        "kind": "turtle", "moss_hat": True,
        "pal": {"S": "#6E6518", "P": "#335E1E", "M": "#D94B4B", "B": "#98C46A", "BD": "#4E6E2E", "CL": "#3D3520", "C": ("#9CF542", 0.48), "K": "#161A12"},
    })),
    ("swamp_garca", "Garça Fantasma", "swamp", "Legendary", "bird", "guardian", ("#B2FF59", "#4DD0E1"), lambda: build_epic_bird("swamp_garca", {
        "style": "heron", "armor": True, "wing_cols": ["B", "M", "C"],
        "pal": {"B": "#D6F5F0", "BL": "#F0FFFC", "BD": "#4E9E94", "M": "#80CBC4", "MS": "#4DB6AC", "LG": "#F7C23E", "BK": "#F7C23E", "G": ("#F7C23E", 0.22), "C": ("#B2FF59", 0.78), "CW": ("#F0FFD6", 0.90), "K": "#122422"},
    })),
    ("swamp_espectro", "Espectro do Brejo", "swamp", "Mythic", "hover", "celestial", ("#B2FF59", "#38D6C4"), lambda: build_epic_winged_critter("swamp_espectro", {
        "kind": "wraith",
        "pal": {"B": "#2B8A7E", "BD": "#123D3B", "G": ("#F7C23E", 0.25), "C": ("#B2FF59", 0.82), "CW": ("#F2FFE0", 0.92)},
    })),

    # ---- 09 MUSHROOM ----
    ("mushroom_cogu", "Cogu, o Caracol", "mushroom", "Common", "waddle", None, ("#EF5350", "#FFF59D"), lambda: build_epic_winged_critter("mushroom_cogu", {
        "kind": "snail",
        "pal": {"B": "#BCAAA4", "BL": "#D7CCC8", "BD": "#7D6A64", "S": "#E02E2E", "CW": "#FFFFFF", "K": "#1A1414"},
    })),
    ("mushroom_espinho", "Espinho, o Ouriço", "mushroom", "Uncommon", "waddle", None, ("#FFAB91", "#8D6E63"), lambda: build_epic_panda_bear("mushroom_espinho", {
        "kind": "hedgehog",
        "pal": {"B": "#7A584A", "BD": "#4A3128", "M": "#FFE0B2", "CL": "#FFF3E0", "CW": "#FFFFFF", "K": "#1A1412"},
    })),
    ("mushroom_avela", "Avelã, o Esquilo", "mushroom", "Rare", "hop", None, ("#FF7043", "#FFE0B2"), lambda: build_epic_panda_bear("mushroom_avela", {
        "kind": "squirrel",
        "pal": {"B": "#A86646", "BL": "#CC8764", "BD": "#663B26", "M": "#FFE0B2", "CL": "#FFF3E0", "S": "#8C5A34", "C": "#FF7043", "CW": "#FFFFFF", "K": "#1A1412"},
    })),
    ("mushroom_fungo", "Fungo, o Coelho", "mushroom", "Epic", "hop", "spores", ("#FF5252", "#FFE680"), lambda: build_sakura_mochi("mushroom_fungo", "mushroom")),
    ("mushroom_javali", "Javali Musgoso", "mushroom", "Legendary", "stride", "guardian", ("#9CCC65", "#FFD54F"), lambda: build_hero_quadruped("mushroom_javali", {
        "leg_h": 9, "bulk": 1.20, "hoof": True, "armor": True, "mane": "ruff", "snout": "boar", "ears": "round", "pattern": "moss", "tail": "curl", "tail_cols": ["BD", "B", "S"],
        "pal": {"B": "#5E3F34", "BL": "#855D4E", "BD": "#36221C", "M": "#7CB342", "MS": "#FFAB91", "CL": "#FFFFFF", "S": "#7CB342", "G": ("#F7C23E", 0.20), "C": ("#FF5252", 0.55), "CW": "#FFF5E0", "K": "#1A1210"},
    })),
    ("mushroom_mariposa", "Mariposa Encantada", "mushroom", "Mythic", "hover", "celestial", ("#FFF59D", "#CE93D8"), lambda: build_epic_winged_critter("mushroom_mariposa", {
        "kind": "moth",
        "pal": {"B": "#7B57B8", "M": "#EFE6FF", "G": ("#F7C23E", 0.25), "C": ("#FFF066", 0.78), "CW": ("#FFFFE0", 0.92), "T1": "#5E35B1", "T2": "#9575CD", "T3": ("#EA80FC", 0.45), "T4": ("#FFF078", 0.70), "T5": ("#FFFFE6", 0.88)},
    })),

    # ---- 10 CANDY ----
    ("candy_goma", "Goma, o Ursinho", "candy", "Common", "waddle", None, ("#FF5252", "#FFFFFF"), lambda: build_epic_panda_bear("candy_goma", {
        "kind": "gummy",
        "pal": {"B": "#FF424E", "BL": "#FF858D", "BD": "#C41E2C", "M": "#FFA6AD", "CL": "#FFD6DA", "CW": "#FFFFFF", "K": "#1F0D12"},
    })),
    ("candy_nuvem", "Nuvem, o Coelho de Algodão", "candy", "Uncommon", "hop", "petals", ("#F8BBD0", "#80D8FF"), lambda: build_sakura_mochi("candy_nuvem", "candy")),
    ("candy_pirulito", "Pirulito, o Gato", "candy", "Rare", "stride", None, ("#FF80AB", "#FFEB3B"), lambda: build_hero_quadruped("candy_pirulito", {
        "leg_h": 8, "bulk": 0.90, "mane": "ruff", "snout": "short", "ears": "pointy", "lollipop": True, "tail": "ringed",
        "pal": {"B": "#FF75A8", "BL": "#FFA6C8", "BD": "#CC3F75", "M": "#FFFFFF", "MS": "#FFD6E6", "CL": "#FFFFFF", "C": ("#FFEE40", 0.55), "CW": "#FFFFFF", "K": "#241220"},
    })),
    ("candy_confeito", "Confeito, o Pônei", "candy", "Epic", "stride", "petals", ("#FF4081", "#80D8FF"), lambda: build_hero_quadruped("candy_confeito", {
        "leg_h": 11, "bulk": 0.98, "hoof": True, "long_neck": True, "equine_mane": True, "mane": "ruff", "snout": "canine", "ears": "pointy", "pattern": "sprinkles", "tail": "plume", "tail_cols": ["M", "MS", "C", "G"],
        "pal": {"B": "#DFB8EB", "BL": "#F5DDFC", "BD": "#A67BB5", "M": "#FF4081", "MS": "#FF80AB", "CL": "#FFD6E8", "S": "#FF4081", "G": ("#FFEE58", 0.35), "C": ("#40D8FF", 0.65), "CW": "#FFFFFF", "K": "#24142E"},
    })),
    ("candy_caramelo", "Dragão de Caramelo", "candy", "Legendary", "hover", "guardian", ("#FFB74D", "#FF80AB"), lambda: build_epic_dragon("candy_caramelo", {
        "wing_cols": ["T2", "T3", "T5"],
        "pal": {"B": "#C97828", "BL": "#EB9E4B", "BD": "#7D4412", "M": "#FFF5DC", "MS": "#F2DCB0", "G": ("#FFD54F", 0.25), "C": ("#FF75A8", 0.65), "CW": ("#FFFDF0", 0.85), "CL": "#FFFFFF", "T1": "#9E5618", "T2": "#D98A32", "T3": "#FF80AB", "T4": "#FFE082", "T5": ("#FFFFFF", 0.72)},
    })),
    ("candy_chiclete", "Fênix de Chiclete", "candy", "Mythic", "hover", "celestial", ("#FF4081", "#80D8FF"), lambda: build_epic_bird("candy_chiclete", {
        "style": "phoenix", "armor": True, "mythic": True, "wing_cols": ["T1", "T3", "T5"],
        "pal": {"B": "#FF387D", "BL": "#FF78A8", "BD": "#A8144B", "M": "#80E2FF", "MS": "#45B8E6", "LG": "#FFEE58", "BK": "#FFEE58", "G": ("#FFD54F", 0.25), "C": ("#80EEFF", 0.78), "CW": ("#FFFFFF", 0.90), "K": "#241020", "T1": "#FF387D", "T2": "#FF78B8", "T3": ("#CE93FF", 0.45), "T4": ("#66E8FF", 0.70), "T5": ("#FFFFFF", 0.88)},
    })),

    # ---- 11 SKY ----
    ("sky_piu", "Piu, o Passarinho", "sky", "Common", "hop", None, ("#64B5F6", "#FFEB3B"), lambda: build_epic_bird("sky_piu", {
        "style": "songbird", "crest": True, "wing_cols": ["B", "BD", "M"],
        "pal": {"B": "#52A8F5", "BL": "#8CCBFF", "BD": "#2872B8", "M": "#FFFFFF", "MS": "#DCEEFF", "LG": "#FFD54F", "BK": "#FFCA28", "C": "#202A38", "K": "#141A24"},
    })),
    ("sky_la", "Lã, a Ovelha-Nuvem", "sky", "Uncommon", "hop", None, ("#90CAF9", "#FFFFFF"), lambda: build_epic_panda_bear("sky_la", {
        "kind": "sheep",
        "pal": {"B": "#FFFFFF", "BL": "#CBE4FA", "BD": "#88A0B8", "M": "#90A4AE", "G": ("#FFD54F", 0.30), "CW": "#FFFFFF", "K": "#18202B"},
    })),
    ("sky_brisa", "Brisa, o Gato Alado", "sky", "Rare", "hover", "feathers", ("#FFFFFF", "#FFD54F"), lambda: build_hero_quadruped("sky_brisa", {
        "leg_h": 8, "bulk": 0.90, "mane": "ruff", "snout": "short", "ears": "pointy", "wings": "feather", "wing_cols": ["M", "CW", "C"], "tail": "plume", "tail_cols": ["B", "M", "CW"],
        "pal": {"B": "#F5CA98", "BL": "#FFE2BD", "BD": "#B88450", "M": "#FFFFFF", "MS": "#DCEBFF", "CL": "#FFFFFF", "G": "#FFD54F", "C": ("#64C8FF", 0.55), "CW": "#FFFFFF", "K": "#221A18"},
    })),
    ("sky_grifinho", "Grifinho", "sky", "Epic", "hover", "feathers", ("#FFD54F", "#FFFFFF"), lambda: build_hero_quadruped("sky_grifinho", {
        "leg_h": 10, "bulk": 1.02, "mane": "epic", "snout": "beak", "ears": "pointy", "wings": "feather", "wing_cols": ["M", "MS", "G"], "tail": "whip",
        "pal": {"B": "#F5C242", "BL": "#FFE078", "BD": "#9C6E24", "M": "#FFFFFF", "MS": "#DCE6F2", "CL": "#6E4A36", "G": "#FFA000", "C": ("#38C6FF", 0.62), "CW": "#FFFFFF", "K": "#1C1410"},
    })),
    ("sky_pegaso", "Pégaso Dourado", "sky", "Legendary", "hover", "guardian", ("#FFD54F", "#80D8FF"), lambda: build_hero_quadruped("sky_pegaso", {
        "leg_h": 12, "bulk": 1.04, "hoof": True, "armor": True, "long_neck": True, "equine_mane": True, "mane": "epic", "snout": "canine", "ears": "pointy", "wings": "feather", "wing_cols": ["B", "G", "CW"], "tail": "plume", "tail_cols": ["G", "M", "CW"],
        "pal": {"B": "#FAFAFF", "BL": "#FFFFFF", "BD": "#B8CCE0", "M": ("#FFC400", 0.35), "MS": "#FFE066", "CL": "#F7C23E", "G": ("#F7C23E", 0.28), "C": ("#66E0FF", 0.72), "CW": ("#FFFFFF", 0.90), "K": "#182230"},
    })),
    ("sky_dragao_nuvem", "Dragão das Nuvens", "sky", "Mythic", "hover", "celestial", ("#64C8FF", "#FFE666"), lambda: build_epic_dragon("sky_dragao_nuvem", {
        "serpentine": True, "wing_cols": ["T2", "T4", "T5"],
        "pal": {"B": "#CFEAFF", "BL": "#F0F8FF", "BD": "#78ADE0", "M": "#FFFFFF", "MS": "#B8DFFF", "G": ("#F7C23E", 0.28), "C": ("#FFE64D", 0.78), "CW": ("#FFFFFF", 0.92), "CL": "#E3F2FD", "T1": "#4DA6F5", "T2": "#8CCBFF", "T3": "#E3F4FF", "T4": ("#FFE04D", 0.68), "T5": ("#FFFFFF", 0.90)},
    })),

    # ---- 12 ABYSS ----
    ("abyss_lampiao", "Lampião, o Peixe-Lanterna", "abyss", "Common", "hover", None, ("#FFEB3B", "#3D5AFE"), lambda: build_epic_ocean("abyss_lampiao", {
        "kind": "angler",
        "pal": {"B": "#1A246E", "BL": "#3040A8", "BD": "#0E1340", "CL": "#E8EAF6", "C": ("#FFEE38", 0.85), "CW": ("#FFFFCC", 0.95), "K": "#080A1A"},
    })),
    ("abyss_gelatina", "Gelatina, a Água-Viva", "abyss", "Uncommon", "hover", "bubbles", ("#E040FB", "#80DEEA"), lambda: build_epic_ocean("abyss_gelatina", {
        "kind": "jelly",
        "pal": {"B": "#66DCE8", "BD": "#2A9EB0", "C": ("#E040FB", 0.80), "CW": ("#F8D6FF", 0.92), "K": "#121024"},
    })),
    ("abyss_ventosa", "Ventosa, a Lula", "abyss", "Rare", "hover", None, ("#E53935", "#FF8A80"), lambda: build_epic_ocean("abyss_ventosa", {
        "kind": "squid",
        "pal": {"B": "#BA1E24", "BL": "#E84343", "BD": "#6E0E14", "M": "#FFB8C0", "C": ("#FFEE58", 0.65), "CW": "#FFFFFF", "K": "#180B10"},
    })),
    ("abyss_martelo", "Martelo, o Tubarão", "abyss", "Epic", "hover", "bubbles", ("#00E5FF", "#78909C"), lambda: build_epic_ocean("abyss_martelo", {
        "kind": "shark",
        "pal": {"B": "#4D6675", "BL": "#7490A0", "M": "#D6E2E8", "C": ("#38F5FF", 0.68), "K": "#10161C"},
    })),
    ("abyss_volt", "Volt, a Enguia Elétrica", "abyss", "Legendary", "hover", "guardian", ("#00E5FF", "#3D5AFE"), lambda: build_epic_ocean("abyss_volt", {
        "kind": "serpent",
        "pal": {"B": "#222E8A", "BL": "#3E4EC4", "BD": "#10164A", "G": ("#F7C23E", 0.25), "C": ("#00F0FF", 0.85), "CW": ("#E6FFFF", 0.95), "CL": "#E8F8FF", "T3": "#3D5AFE", "T4": ("#00E5FF", 0.72), "T5": ("#E8FFFF", 0.90)},
    })),
    ("abyss_kraken", "Kraken Abissal", "abyss", "Mythic", "hover", "celestial", ("#00F0FF", "#7C4DFF"), lambda: build_epic_ocean("abyss_kraken", {
        "kind": "octopus", "armor": True, "mythic": True,
        "pal": {"B": "#2C1682", "BL": "#512DC2", "BD": "#150A47", "M": "#00D8FF", "G": ("#F7C23E", 0.25), "C": ("#00F0FF", 0.85), "CW": ("#E8FFFF", 0.95), "K": "#0A061C"},
    })),

    # ---- 13 CRYSTAL ----
    ("crystal_quartzo", "Quartzo, o Morcego", "crystal", "Common", "hover", None, ("#EA80FC", "#9575CD"), lambda: build_epic_winged_critter("crystal_quartzo", {
        "kind": "bat", "wing_cols": ["BD", "C", "CW"],
        "pal": {"B": "#8762C4", "BL": "#B392E8", "BD": "#4E3285", "M": "#E6CEFA", "CL": "#FFFFFF", "C": ("#EA80FC", 0.75), "CW": ("#FBE8FF", 0.90), "K": "#1A102B"},
    })),
    ("crystal_geodo", "Geodo, o Tatu", "crystal", "Uncommon", "waddle", None, ("#CE93D8", "#8D6E63"), lambda: build_epic_reptile("crystal_geodo", {
        "kind": "geode",
        "pal": {"S": "#7D5E52", "M": "#594038", "B": "#BCAAA4", "BD": "#4A3630", "CL": "#E0D6D2", "C": ("#D56BFF", 0.72), "CW": ("#F7D6FF", 0.90), "K": "#1A1214"},
    })),
    ("crystal_ametista", "Ametista, a Toupeira", "crystal", "Rare", "waddle", "crystals", ("#EA80FC", "#B388FF"), lambda: build_epic_panda_bear("crystal_ametista", {
        "kind": "mole",
        "pal": {"B": "#6E46B8", "BD": "#3F2475", "M": "#DECFF5", "CL": "#F5EBFF", "C": ("#EA80FC", 0.78), "CW": ("#FFFFFF", 0.92), "K": "#181024"},
    })),
    ("crystal_prisma", "Prisma, o Lagarto", "crystal", "Epic", "stride", "crystals", ("#80DEEA", "#FF80AB"), lambda: build_epic_reptile("crystal_prisma", {
        "kind": "lizard", "big_spikes": True, "tail_cols": ["B", "C", "CW"],
        "pal": {"B": "#66D8E8", "BL": "#A6F2FA", "BD": "#268C9E", "M": "#FFFFFF", "CL": "#E0F7FA", "C": ("#FF75B5", 0.75), "CW": ("#E8FFFF", 0.90), "K": "#122229"},
    })),
    ("crystal_pavao", "Pavão de Cristal", "crystal", "Legendary", "bird", "guardian", ("#4DF5FF", "#EA80FC"), lambda: build_epic_bird("crystal_pavao", {
        "style": "peacock", "armor": True, "wing_cols": ["B", "T2", "C"],
        "pal": {"B": "#32C4DB", "BL": "#7CEBF5", "BD": "#14758A", "M": "#C2F5FA", "MS": "#80DEEA", "LG": "#F7C23E", "BK": "#F7C23E", "G": ("#F7C23E", 0.25), "C": ("#EA80FC", 0.80), "CW": ("#FFFFFF", 0.92), "K": "#101E24", "T1": "#0097A7", "T2": "#26C6DA", "T3": ("#80F0FF", 0.55), "T4": ("#EA80FC", 0.78)},
    })),
    ("crystal_diamante", "Dragão Diamante", "crystal", "Mythic", "hover", "celestial", ("#80F5FF", "#CE93FF"), lambda: build_epic_dragon("crystal_diamante", {
        "crystal_back": True, "wing_cols": ["T1", "T3", "T5"],
        "pal": {"B": "#CCF5FA", "BL": "#F0FDFF", "BD": "#6CBBD1", "M": "#FFFFFF", "MS": "#B8E6F5", "G": ("#F7C23E", 0.25), "C": ("#B388FF", 0.80), "CW": ("#FFFFFF", 0.94), "CL": "#FFFFFF", "T1": "#7CEBF5", "T2": ("#9EB8FF", 0.35), "T3": ("#C780FF", 0.55), "T4": ("#80F5FF", 0.75), "T5": ("#FFFFFF", 0.92)},
    })),

    # ---- 14 COSMIC ----
    ("cosmic_cometa", "Cometa, o Cãozinho Espacial", "cosmic", "Common", "hop", None, ("#7C4DFF", "#FFFFFF"), lambda: build_hero_quadruped("cosmic_cometa", {
        "leg_h": 8, "bulk": 0.90, "mane": "ruff", "snout": "short", "ears": "floppy", "visor": True, "pattern": "stars", "tail": "plume", "tail_cols": ["B", "M", "C", "CW"],
        "pal": {"B": "#F2F4FA", "BL": "#FFFFFF", "BD": "#9DA6C4", "M": "#D6D8F5", "MS": "#A8AEE0", "CL": "#FFFFFF", "G": ("#F7C23E", 0.25), "C": ("#7C4DFF", 0.78), "CW": ("#FFFFFF", 0.92), "K": "#141226"},
    })),
    ("cosmic_lua", "Lua, o Coelho Lunar", "cosmic", "Uncommon", "hop", "stardust", ("#FFD54F", "#7C4DFF"), lambda: build_sakura_mochi("cosmic_lua", "cosmic")),
    ("cosmic_orbita", "Órbita, o Polvo Astral", "cosmic", "Rare", "hover", "stardust", ("#00E5FF", "#7C4DFF"), lambda: build_epic_ocean("cosmic_orbita", {
        "kind": "octopus", "ring_halo": True,
        "pal": {"B": "#6E3CE8", "BL": "#9C75FF", "BD": "#32187A", "M": "#45E6FF", "G": ("#FFD54F", 0.35), "C": ("#00F0FF", 0.80), "CW": ("#FFFFFF", 0.92), "K": "#140D2B"},
    })),
    ("cosmic_nebulosa", "Nebulosa, a Raposa Estelar", "cosmic", "Epic", "stride", "stardust", ("#FF4FD8", "#38F5FF"), lambda: build_hero_quadruped("cosmic_nebulosa", {
        "leg_h": 10, "bulk": 0.98, "mane": "epic", "snout": "canine", "fangs": True, "ears": "pointy", "pattern": "stars", "tail": "twin",
        "tail_cols": ["B", "M", "C", "CW"],
        "pal": {"B": "#2B1478", "BL": "#4E26B8", "BD": "#140842", "M": "#FF4FD8", "MS": "#B52A9E", "CL": "#FFFFFF", "C": ("#38F5FF", 0.80), "CW": ("#FFFFFF", 0.92), "K": "#0D0724"},
    })),
    ("cosmic_leao_solar", "Leão Solar", "cosmic", "Legendary", "stride", "guardian", ("#FFB300", "#FF5E1A"), lambda: build_hero_quadruped("cosmic_leao_solar", {
        "leg_h": 11, "bulk": 1.12, "armor": True, "mane": "solar", "snout": "short", "fangs": True, "ears": "round", "tail": "whip",
        "pal": {"B": "#EB9E1A", "BL": "#FFC94D", "BD": "#9C4E0C", "M": ("#FF6D00", 0.45), "MS": "#D4380D", "CL": "#FFF5D6", "G": ("#FFD54F", 0.28), "C": ("#FFEE4D", 0.85), "CW": ("#FFFFFF", 0.95), "K": "#1F120A"},
    })),
    ("cosmic_galactica", "Baleia Galáctica", "cosmic", "Mythic", "hover", "celestial", ("#FFD54F", "#8C52FF"), lambda: build_epic_ocean("cosmic_galactica", {
        "kind": "whale",
        "pal": {"B": "#170A3B", "BL": "#2F1973", "BD": "#0A041F", "G": ("#FFD54F", 0.45), "C": ("#45E6FF", 0.82), "CW": ("#FFFFFF", 0.95), "T2": "#512DA8", "T3": ("#FF4FD8", 0.55)},
    })),

    # ---- EVENT: OVO CELESTIAL (4 Pets) ----
    ("event_tenshi", "Tenshi, a Raposa Celestial", "event", "Rare", "hover", "feathers", ("#FFD54F", "#FFFFFF"), lambda: build_hero_quadruped("event_tenshi", {
        "leg_h": 9, "bulk": 0.94, "mane": "epic", "snout": "canine", "ears": "pointy", "halo": True, "wings": "feather", "wing_cols": ["B", "M", "G"], "tail": "plume", "tail_cols": ["B", "M", "G", "CW"],
        "pal": {"B": "#FFF8E6", "BL": "#FFFFFF", "BD": "#D9C398", "M": "#FFE082", "MS": "#F2C04B", "CL": "#FFFFFF", "G": ("#FFD54F", 0.45), "C": ("#FFE64D", 0.78), "CW": ("#FFFFFF", 0.92), "K": "#241D14"},
    })),
    ("event_lantern", "Lumi, o Tanuki das Lanternas", "event", "Epic", "stride", "embers", ("#FF7043", "#FFD54F"), lambda: build_sakura_pon("event_lantern", True)),
    ("event_thunder", "Trovão, o Tigre Elétrico", "event", "Legendary", "stride", "guardian", ("#FFEB3B", "#38C6FF"), lambda: build_hero_quadruped("event_thunder", {
        "leg_h": 11, "bulk": 1.06, "armor": True, "mane": "epic", "snout": "short", "fangs": True, "ears": "pointy", "pattern": "stripes", "tail": "bolt",
        "pal": {"B": "#2B3C9E", "BL": "#4A5ED6", "BD": "#151F5C", "S": ("#FFEE38", 0.75), "M": "#D8E4FF", "MS": "#9BB2EB", "CL": "#FFFFFF", "G": ("#FFD54F", 0.25), "C": ("#FFEE38", 0.85), "CW": ("#FFFFFF", 0.95), "K": "#0D1230"},
    })),
    ("event_moon", "Imperador Lunar", "event", "Mythic", "hover", "celestial", ("#FFD54F", "#38F5FF"), lambda: build_epic_dragon("event_moon", {
        "lunar_crown": True, "wing_cols": ["T1", "T3", "T5"],
        "pal": {"B": "#17206B", "BL": "#2F3EA8", "BD": "#0B103D", "M": "#E6ECFF", "MS": "#A8B8E6", "G": ("#F7C23E", 0.35), "C": ("#38F5FF", 0.85), "CW": ("#FFFFFF", 0.95), "CL": "#FFFFFF", "T1": "#1C2985", "T2": "#3B52D6", "T3": ("#FFD54F", 0.45), "T4": ("#38F5FF", 0.75), "T5": ("#FFFFFF", 0.92)},
    })),
]

PET_BY_ID = {spec[0]: spec for spec in PET_SPECS}


def build_pet(pet_id):
    return PET_BY_ID[pet_id][7]()


if __name__ == "__main__":
    counts = []
    for spec in PET_SPECS:
        pid = spec[0]
        vb = spec[7]()
        missing = set(vb.v.values()) - set(vb.palette.keys())
        if missing:
            raise RuntimeError(f"Pet {pid} uses undefined color keys: {missing}")
        limbs = [p for p in vb.parts if p != "Body"]
        if len(limbs) < 2:
            raise RuntimeError(f"Pet {pid} has fewer than 2 limbs: {limbs}")
        for l in limbs:
            if l not in vb.pivots:
                raise RuntimeError(f"Pet {pid} missing pivot for limb {l}")
        counts.append((pid, len(vb.v), len(limbs), vb.gait))
    print(f"Validated ALL {len(counts)} articulated Epic LEGO-Voxel pets!")
    print(f"Min voxels: {min(c[1] for c in counts)} | Max voxels: {max(c[1] for c in counts)} | Avg: {sum(c[1] for c in counts) // len(counts)}")
    print(f"Min limbs:  {min(c[2] for c in counts)} | Max limbs:  {max(c[2] for c in counts)} | Total limbs: {sum(c[2] for c in counts)}")
