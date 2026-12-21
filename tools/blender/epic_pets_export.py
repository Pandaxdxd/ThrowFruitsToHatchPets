"""
Headless Blender 5.3 Exporter for ALL 88 Articulated Epic LEGO-Voxel Pets (v3).
Run with:
  "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python c:\dev\tools\blender\epic_pets_export.py

Outputs:
  - c:\dev\assets\characters\epic_v2\individual\<pet_id>.glb   (88 articulated pet models)
  - c:\dev\assets\characters\epic_v2\zones\zone_<zone>.glb     (15 zone packs for fast Studio bulk import)
  - c:\dev\assets\characters\epic_v2\epic_pets_meta.json       (hex colors, neon flags, limb/pivot/gait metadata)

Naming convention per MeshPart inside each .glb (compatible with tools/studio/gen_import_pets.py):
  - Visible limb color mesh: <pet_id>_<Limb>__<ColorKey>   (stripped to <Limb>__<ColorKey> in CharacterModels)
  - Hidden joint pivot cube: <pet_id>_Pivot__<Limb>        (stripped to Pivot__<Limb> in CharacterModels)
"""

import json
import os
import sys
import time
import bpy
import bmesh

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

import epic_pets_core as core

OUT_ROOT = os.path.abspath(os.path.join(SCRIPT_DIR, "..", "..", "assets", "characters", "epic_v2"))
OUT_INDIV = os.path.join(OUT_ROOT, "individual")
OUT_ZONES = os.path.join(OUT_ROOT, "zones")
os.makedirs(OUT_INDIV, exist_ok=True)
os.makedirs(OUT_ZONES, exist_ok=True)

VOXEL = 0.065       # ~1.6m to 2.9m tall in Blender/glTF (CharacterFactory auto-scales to 4.7 studs in Roblox)
STUD_HALF = 0.27    # LEGO stud footprint (0.54 of a voxel)
STUD_H = 0.16       # Subtle crisp LEGO stud height on exposed +Z top faces
LIMB_SHRINK = 0.994 # Eliminates any Z-fighting at hip/shoulder overlap without visible gap
PIVOT_HALF = 0.35 * VOXEL  # Tiny 12-tri joint marker strictly inside the limb socket
MAX_QUADS_FOR_STUDS = 6500  # Keep every MeshPart well below Roblox's 20,000-tri limit

DIRS = [
    ((1, 0, 0), [(1, 0, 0), (1, 1, 0), (1, 1, 1), (1, 0, 1)]),
    ((-1, 0, 0), [(0, 0, 0), (0, 0, 1), (0, 1, 1), (0, 1, 0)]),
    ((0, 1, 0), [(0, 1, 0), (0, 1, 1), (1, 1, 1), (1, 1, 0)]),
    ((0, -1, 0), [(0, 0, 0), (1, 0, 0), (1, 0, 1), (0, 0, 1)]),
    ((0, 0, 1), [(0, 0, 1), (1, 0, 1), (1, 1, 1), (0, 1, 1)]),
    ((0, 0, -1), [(0, 0, 0), (0, 1, 0), (1, 1, 0), (1, 0, 0)]),
]


def srgb_to_linear(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def hex_rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i : i + 2], 16) / 255.0 for i in (0, 2, 4))


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_material(name, hexc, is_neon):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    r, g, b = hex_rgb(hexc)
    lin = (srgb_to_linear(r), srgb_to_linear(g), srgb_to_linear(b), 1.0)
    bsdf = next(nd for nd in mat.node_tree.nodes if nd.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = lin
    bsdf.inputs["Roughness"].default_value = 0.55 if not is_neon else 0.35
    if is_neon and "Emission Strength" in bsdf.inputs:
        for key in ("Emission Color", "Emission"):
            if key in bsdf.inputs:
                bsdf.inputs[key].default_value = lin
                break
        bsdf.inputs["Emission Strength"].default_value = 2.0
    mat.diffuse_color = (r, g, b, 1.0)
    return mat


def scale_pt_around(pt, pivot, factor):
    if pivot is None or factor == 1.0:
        return pt
    return (
        pivot[0] + (pt[0] - pivot[0]) * factor,
        pivot[1] + (pt[1] - pivot[1]) * factor,
        pivot[2] + (pt[2] - pivot[2]) * factor,
    )


def add_stud_quads(faces_out, x0, y0, z_top, pivot, factor):
    """Adds a crisp 5-quad 3D LEGO stud cap centered on top of voxel (x0, y0, z_top)."""
    cx = x0 + 0.5
    cy = y0 + 0.5
    a = cx - STUD_HALF
    b = cx + STUD_HALF
    c = cy - STUD_HALF
    d = cy + STUD_HALF
    z0 = z_top
    z1 = z_top + STUD_H

    raw_quads = [
        [(a * VOXEL, c * VOXEL, z1 * VOXEL), (b * VOXEL, c * VOXEL, z1 * VOXEL),
         (b * VOXEL, d * VOXEL, z1 * VOXEL), (a * VOXEL, d * VOXEL, z1 * VOXEL)],
        [(b * VOXEL, c * VOXEL, z0 * VOXEL), (b * VOXEL, d * VOXEL, z0 * VOXEL),
         (b * VOXEL, d * VOXEL, z1 * VOXEL), (b * VOXEL, c * VOXEL, z1 * VOXEL)],
        [(a * VOXEL, d * VOXEL, z0 * VOXEL), (a * VOXEL, c * VOXEL, z0 * VOXEL),
         (a * VOXEL, c * VOXEL, z1 * VOXEL), (a * VOXEL, d * VOXEL, z1 * VOXEL)],
        [(a * VOXEL, d * VOXEL, z0 * VOXEL), (a * VOXEL, d * VOXEL, z1 * VOXEL),
         (b * VOXEL, d * VOXEL, z1 * VOXEL), (b * VOXEL, d * VOXEL, z0 * VOXEL)],
        [(a * VOXEL, c * VOXEL, z0 * VOXEL), (b * VOXEL, c * VOXEL, z0 * VOXEL),
         (b * VOXEL, c * VOXEL, z1 * VOXEL), (a * VOXEL, c * VOXEL, z1 * VOXEL)],
    ]
    for q in raw_quads:
        faces_out.append([scale_pt_around(p, pivot, factor) for p in q])


def make_pivot_cube(mesh_name, center, location):
    """Creates a tiny 12-tri cube centered exactly at the limb's 3D joint pivot."""
    cx, cy, cz = center
    h = PIVOT_HALF
    x0, x1 = cx - h, cx + h
    y0, y1 = cy - h, cy + h
    z0, z1 = cz - h, cz + h
    quads = [
        [(x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1)],
        [(x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0)],
        [(x0, y1, z0), (x0, y1, z1), (x1, y1, z1), (x1, y1, z0)],
        [(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)],
        [(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)],
        [(x0, y0, z0), (x0, y1, z0), (x1, y1, z0), (x1, y0, z0)],
    ]
    bm = bmesh.new()
    for quad in quads:
        bm.faces.new([bm.verts.new(p) for p in quad])
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=VOXEL * 0.001)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    tris = len(bm.faces)

    me = bpy.data.meshes.new(mesh_name)
    bm.to_mesh(me)
    bm.free()

    mat = make_material(mesh_name, "#00FFFF", False)
    me.materials.append(mat)
    ob = bpy.data.objects.new(mesh_name, me)
    ob.location = location
    ob["hex"] = "#00FFFF"
    ob["neon"] = False
    ob["isPivot"] = True
    bpy.context.scene.collection.objects.link(ob)
    return ob, tris


def build_blender_objects(vb, location=(0.0, 0.0, 0.0)):
    """
    Converts articulated VoxelBuilder (WebGL coords: +X right, +Y up, -Z front)
    into per-limb Blender Z-up objects (bx=vx, by=vz, bz=vy so front=-Y -> glTF +Z -> Roblox -Z!).
    Emits Body meshes first, then limb meshes, then tiny Pivot__<Limb> joint markers.
    """
    # Order: Body first, then deterministic sorted limb names
    part_names = ["Body"] + sorted(p for p in vb.parts.keys() if p != "Body")
    objs = []
    max_tris_in_pet = 0
    total_tris = 0
    color_meta = {}
    pivots_meta = {}

    for pname in part_names:
        pm = vb.parts.get(pname)
        if not pm:
            continue
        is_limb = pname != "Body"
        piv_bl = None
        if is_limb and pname in vb.pivots:
            px, py, pz, ang = vb.pivots[pname]
            # Voxel (vx, vy, vz) -> Blender (vx*VOXEL, vz*VOXEL, (vy+0.5)*VOXEL); py already includes +0.5!
            piv_bl = (px * VOXEL, pz * VOXEL, py * VOXEL)
            pivots_meta[pname] = {
                "vox": [round(px, 3), round(py, 3), round(pz, 3)],
                "ang": round(ang, 4) if ang is not None else None,
            }

        shrink = LIMB_SHRINK if is_limb else 1.0
        bmap = {(vx, vz, vy): col for (vx, vy, vz), col in pm.items()}

        by_color_faces = {}
        by_color_tops = {}
        for (x, y, z), c in bmap.items():
            for (nx, ny, nz), quad in DIRS:
                if (x + nx, y + ny, z + nz) not in bmap:
                    pts = [
                        scale_pt_around(
                            ((x - 0.5 + q[0]) * VOXEL, (y - 0.5 + q[1]) * VOXEL, (z + q[2]) * VOXEL),
                            piv_bl,
                            shrink,
                        )
                        for q in quad
                    ]
                    by_color_faces.setdefault(c, []).append(pts)
                    if nz == 1:
                        by_color_tops.setdefault(c, []).append((x - 0.5, y - 0.5, z + 1.0))

        for c in sorted(by_color_faces.keys()):
            faces = by_color_faces[c]
            hexc, emis = vb.palette.get(c, ("#FF00FF", 0.0))
            is_neon = emis >= 0.35
            tops = by_color_tops.get(c, [])
            if not is_neon and len(faces) + len(tops) * 5 <= MAX_QUADS_FOR_STUDS:
                for tx, ty, tz in tops:
                    add_stud_quads(faces, tx, ty, tz, piv_bl, shrink)

            bm = bmesh.new()
            for quad in faces:
                bm.faces.new([bm.verts.new(p) for p in quad])
            bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=VOXEL * 0.004)
            bmesh.ops.triangulate(bm, faces=bm.faces)
            tris = len(bm.faces)
            total_tris += tris
            if tris > max_tris_in_pet:
                max_tris_in_pet = tris

            mesh_name = f"{vb.id}_{pname}__{c}"
            me = bpy.data.meshes.new(mesh_name)
            bm.to_mesh(me)
            bm.free()

            mat = make_material(mesh_name, hexc, is_neon)
            me.materials.append(mat)

            ob = bpy.data.objects.new(mesh_name, me)
            ob.location = location
            ob["hex"] = hexc
            ob["neon"] = is_neon
            ob["limb"] = pname
            bpy.context.scene.collection.objects.link(ob)
            objs.append(ob)
            color_meta[mesh_name] = {"hex": hexc, "neon": is_neon, "tris": tris, "limb": pname}

    # Emit tiny hidden joint pivot cubes for every articulated limb
    for pname in part_names:
        if pname == "Body" or pname not in vb.pivots:
            continue
        px, py, pz, _ang = vb.pivots[pname]
        piv_bl = (px * VOXEL, pz * VOXEL, py * VOXEL)
        piv_name = f"{vb.id}_Pivot__{pname}"
        ob, tris = make_pivot_cube(piv_name, piv_bl, location)
        total_tris += tris
        objs.append(ob)
        color_meta[piv_name] = {"hex": "#00FFFF", "neon": False, "tris": tris, "limb": pname, "isPivot": True}

    return objs, total_tris, max_tris_in_pet, color_meta, pivots_meta


def export_selected_glb(filepath, objs):
    bpy.ops.object.select_all(action="DESELECT")
    for ob in objs:
        ob.select_set(True)
    if objs:
        bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.gltf(
        filepath=filepath,
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_apply=True,
        export_materials="EXPORT",
    )


def main():
    t0 = time.time()
    meta = {
        "version": "epic_lego_voxel_v3_rigged",
        "totalPets": len(core.PET_SPECS),
        "voxelMeters": VOXEL,
        "has3DStuds": True,
        "hasArticulatedLimbs": True,
        "pets": {},
    }

    zones_order = []
    by_zone = {}
    for spec in core.PET_SPECS:
        z = spec[2]
        if z not in by_zone:
            zones_order.append(z)
            by_zone[z] = []
        by_zone[z].append(spec)

    global_max_mesh_tris = 0
    global_max_zone_meshes = 0
    global_max_pet_meshes = 0

    for z_idx, zone_id in enumerate(zones_order, start=1):
        clear_scene()
        zone_objs = []
        specs = by_zone[zone_id]

        for idx, spec in enumerate(specs):
            pet_id, name, z_id, rarity, motion, aura, aura_cols, builder_fn = spec
            vb = builder_fn()
            indiv_objs, total_tris, max_mesh_tris, color_meta, pivots_meta = build_blender_objects(vb, location=(0.0, 0.0, 0.0))
            if max_mesh_tris > global_max_mesh_tris:
                global_max_mesh_tris = max_mesh_tris
            if len(indiv_objs) > global_max_pet_meshes:
                global_max_pet_meshes = len(indiv_objs)

            indiv_path = os.path.join(OUT_INDIV, f"{pet_id}.glb")
            export_selected_glb(indiv_path, indiv_objs)

            # Shift X cleanly inside zone pack GLB
            x_offset = idx * 4.2
            for ob in indiv_objs:
                ob.location = (x_offset, 0.0, 0.0)
                zone_objs.append(ob)

            meta["pets"][pet_id] = {
                "name": name,
                "zone": z_id,
                "rarity": rarity,
                "motion": motion,
                "gait": vb.gait,
                "aura": aura,
                "auraColors": list(aura_cols),
                "voxels": len(vb.v),
                "bounds": vb.bounds,
                "limbs": sorted(p for p in vb.parts.keys() if p != "Body"),
                "pivots": pivots_meta,
                "meshCount": len(indiv_objs),
                "totalTris": total_tris,
                "maxMeshTris": max_mesh_tris,
                "meshes": color_meta,
            }

        if len(zone_objs) > global_max_zone_meshes:
            global_max_zone_meshes = len(zone_objs)
        zone_path = os.path.join(OUT_ZONES, f"zone_{zone_id}.glb")
        export_selected_glb(zone_path, zone_objs)
        print(f"[{z_idx:02d}/{len(zones_order)}] Exported zone_{zone_id}.glb ({len(specs)} pets, {len(zone_objs)} meshes)", flush=True)

    meta_path = os.path.join(OUT_ROOT, "epic_pets_meta.json")
    with open(meta_path, "w", encoding="utf-8") as f:
        json.dump(meta, f, ensure_ascii=False, indent=2)

    elapsed = time.time() - t0
    print(f"\nDONE! Exported {len(core.PET_SPECS)} articulated individual GLBs + {len(zones_order)} zone GLBs in {elapsed:.1f}s.")
    print(f"Max triangles in any single MeshPart: {global_max_mesh_tris} (Roblox limit: 20,000)")
    print(f"Max meshes in any single pet GLB:     {global_max_pet_meshes}")
    print(f"Max meshes in any zone pack GLB:      {global_max_zone_meshes} (Roblox 3D Importer limit: 300)")
    print(f"Metadata saved to: {meta_path}")


if __name__ == "__main__":
    main()
