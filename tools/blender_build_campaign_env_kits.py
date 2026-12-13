"""Headless Blender 5.3 generator for LIALO v0.5.2 Campaign 3D Environment Kits.

Produces 25 sculpted, beveled, UV-mapped, multi-material .glb models in
`assets/models/env_kits/` with semantic material names (`mat_stone`,
`mat_sandstone`, `mat_marble`, `mat_brick`, `mat_roof`, `mat_wood`,
`mat_foliage`, `mat_gold`, `mat_steel`, `mat_window_glow`, `mat_rock`,
`mat_sail`) matching LIALO's Central European Woodcut Renaissance shader/material
skinning in `RegionalEnvDiorama25D` and `PirateOceanMap3D`.

Run:
  "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" --background --python tools/blender_build_campaign_env_kits.py
"""

import bpy
import bmesh
import math
import os
import random
from mathutils import Vector, Matrix, Euler

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
REPO_ROOT = os.path.abspath(os.path.join(SCRIPT_DIR, ".."))
OUT_DIR = os.path.join(REPO_ROOT, "assets", "models", "env_kits")

MAT_SPECS = {
    "mat_stone": ((0.48, 0.44, 0.39, 1.0), 0.88, 0.02),
    "mat_sandstone": ((0.76, 0.62, 0.41, 1.0), 0.86, 0.0),
    "mat_marble": ((0.84, 0.79, 0.70, 1.0), 0.62, 0.04),
    "mat_brick": ((0.44, 0.23, 0.17, 1.0), 0.85, 0.02),
    "mat_roof": ((0.52, 0.21, 0.15, 1.0), 0.78, 0.04),
    "mat_wood": ((0.29, 0.19, 0.12, 1.0), 0.82, 0.02),
    "mat_foliage": ((0.18, 0.36, 0.16, 1.0), 0.88, 0.0),
    "mat_gold": ((0.84, 0.64, 0.22, 1.0), 0.34, 0.82),
    "mat_steel": ((0.28, 0.30, 0.34, 1.0), 0.44, 0.76),
    "mat_rock": ((0.33, 0.31, 0.29, 1.0), 0.92, 0.0),
    "mat_sand": ((0.78, 0.67, 0.45, 1.0), 0.90, 0.0),
    "mat_sail": ((0.88, 0.82, 0.69, 1.0), 0.86, 0.0),
    "mat_window_glow": ((0.98, 0.76, 0.34, 1.0), 0.30, 0.0),
}


def ensure_materials():
    mats = {}
    for name, (col, rough, metal) in MAT_SPECS.items():
        mat = bpy.data.materials.get(name) or bpy.data.materials.new(name=name)
        mat.use_nodes = True
        bsdf = mat.node_tree.nodes.get("Principled BSDF")
        if bsdf:
            bsdf.inputs["Base Color"].default_value = col
            bsdf.inputs["Roughness"].default_value = rough
            bsdf.inputs["Metallic"].default_value = metal
            if name == "mat_window_glow" and "Emission Color" in bsdf.inputs:
                bsdf.inputs["Emission Color"].default_value = col
                bsdf.inputs["Emission Strength"].default_value = 1.6
        mats[name] = mat
    return mats


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    return ensure_materials()


def new_mesh_obj(name, bm, mat, col=None):
    mesh = bpy.data.meshes.new(name + "_Mesh")
    bm.normal_update()
    bm.to_mesh(mesh)
    bm.free()
    # Generate clean box/planar UVs directly from 3D coordinates so every face has valid UVs
    uv_layer = mesh.uv_layers.new(name="UVMap")
    for poly in mesh.polygons:
        n = poly.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for li in poly.loop_indices:
            v = mesh.vertices[mesh.loops[li].vertex_index].co
            if az >= ax and az >= ay:
                uv_layer.data[li].uv = (v.x * 0.45 + 0.5, v.y * 0.45 + 0.5)
            elif ax >= ay and ax >= az:
                uv_layer.data[li].uv = (v.y * 0.45 + 0.5, v.z * 0.45 + 0.5)
            else:
                uv_layer.data[li].uv = (v.x * 0.45 + 0.5, v.z * 0.45 + 0.5)
    for f in mesh.polygons:
        f.use_smooth = True
    obj = bpy.data.objects.new(name, mesh)
    if col is None:
        col = bpy.context.scene.collection
    col.objects.link(obj)
    obj.data.materials.append(mat)
    # Add light bevel where beneficial on hard surfaces
    return obj


def add_bevel(obj, width=0.025, segments=1):
    mod = obj.modifiers.new(name="Bevel", type="BEVEL")
    mod.width = width
    mod.segments = segments
    mod.limit_method = "ANGLE"
    mod.angle_limit = math.radians(32.0)
    mod.harden_normals = False
    return obj


def bm_box(bm, center, size):
    x, y, z = center
    sx, sy, sz = size
    mat = Matrix.Translation((x, y, z)) @ Matrix.Diagonal((sx, sy, sz, 1.0))
    bmesh.ops.create_cube(bm, size=1.0, matrix=mat)


def bm_tapered_prism(bm, center, r_bot, r_top, height, segs=8, rot_z=0.0, sx=1.0, sy=1.0):
    cx, cy, cz = center
    b_verts = []
    t_verts = []
    for i in range(segs):
        a = rot_z + (i * math.tau / segs)
        ca, sa = math.cos(a), math.sin(a)
        b_verts.append(bm.verts.new((cx + ca * r_bot * sx, cy + sa * r_bot * sy, cz)))
        t_verts.append(bm.verts.new((cx + ca * r_top * sx, cy + sa * r_top * sy, cz + height)))
    bm.faces.new(list(reversed(b_verts)))
    bm.faces.new(t_verts)
    for i in range(segs):
        j = (i + 1) % segs
        bm.faces.new([b_verts[i], b_verts[j], t_verts[j], t_verts[i]])


def bm_gable_roof(bm, center, width, depth, wall_h, peak_h, rot_z=0.0, axis="x"):
    hw = width * 0.5
    hd = depth * 0.5
    x0, y0, z0 = center
    rot = Matrix.Rotation(rot_z, 3, "Z")
    c_off = Vector((x0, y0, z0))

    def mk(px, py, pz):
        v = rot @ Vector((px, py, pz)) + c_off
        return bm.verts.new(v)

    if axis == "x":
        v0 = mk(-hw, -hd, wall_h)
        v1 = mk(hw, -hd, wall_h)
        v2 = mk(hw, hd, wall_h)
        v3 = mk(-hw, hd, wall_h)
        p0 = mk(-hw, 0.0, wall_h + peak_h)
        p1 = mk(hw, 0.0, wall_h + peak_h)
        bm.faces.new([v0, v1, p1, p0])
        bm.faces.new([v2, v3, p0, p1])
        bm.faces.new([v3, v0, p0])
        bm.faces.new([v1, v2, p1])
        bm.faces.new([v3, v2, v1, v0])
    else:
        v0 = mk(-hw, -hd, wall_h)
        v1 = mk(hw, -hd, wall_h)
        v2 = mk(hw, hd, wall_h)
        v3 = mk(-hw, hd, wall_h)
        p0 = mk(0.0, -hd, wall_h + peak_h)
        p1 = mk(0.0, hd, wall_h + peak_h)
        bm.faces.new([v1, v2, p1, p0])
        bm.faces.new([v3, v0, p0, p1])
        bm.faces.new([v0, v1, p0])
        bm.faces.new([v2, v3, p1])
        bm.faces.new([v3, v2, v1, v0])


def bm_dome(bm, center, rx, ry, rz, u_segs=14, v_segs=7):
    cx, cy, cz = center
    rings = []
    for iv in range(v_segs):
        phi = (iv / float(v_segs)) * (math.pi * 0.5)
        r_mul = math.cos(phi)
        z = cz + math.sin(phi) * rz
        ring = []
        for iu in range(u_segs):
            th = iu * math.tau / u_segs
            ring.append(bm.verts.new((cx + math.cos(th) * rx * r_mul, cy + math.sin(th) * ry * r_mul, z)))
        rings.append(ring)
    apex = bm.verts.new((cx, cy, cz + rz))
    bm.faces.new(list(reversed(rings[0])))
    for iv in range(len(rings) - 1):
        r0, r1 = rings[iv], rings[iv + 1]
        for iu in range(u_segs):
            ju = (iu + 1) % u_segs
            bm.faces.new([r0[iu], r0[ju], r1[ju], r1[iu]])
    top = rings[-1]
    for iu in range(u_segs):
        ju = (iu + 1) % u_segs
        bm.faces.new([top[iu], top[ju], apex])


def bm_curved_trunk(bm, pts, radii, segs=7):
    rings = []
    for idx, (pt, rad) in enumerate(zip(pts, radii)):
        p = Vector(pt)
        if idx < len(pts) - 1:
            t = (Vector(pts[idx + 1]) - p).normalized()
        else:
            t = (p - Vector(pts[idx - 1])).normalized()
        up = Vector((0, 0, 1)) if abs(t.z) < 0.92 else Vector((1, 0, 0))
        u = t.cross(up).normalized()
        v = t.cross(u).normalized()
        ring = []
        for si in range(segs):
            a = si * math.tau / segs
            offset = (u * math.cos(a) + v * math.sin(a)) * rad
            ring.append(bm.verts.new(p + offset))
        rings.append(ring)
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    for ri in range(len(rings) - 1):
        r0, r1 = rings[ri], rings[ri + 1]
        for si in range(segs):
            sj = (si + 1) % segs
            bm.faces.new([r0[si], r0[sj], r1[sj], r1[si]])


def bm_cluster_ico(bm, center, scale_xyz, subdiv=2, seed=1, jitter=0.22):
    rng = random.Random(seed)
    res = bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=1.0)
    verts = res["verts"]
    sx, sy, sz = scale_xyz
    cx, cy, cz = center
    for v in verts:
        n_mod = 1.0 + rng.uniform(-jitter, jitter)
        v.co = Vector((v.co.x * sx * n_mod + cx, v.co.y * sy * n_mod + cy, v.co.z * sz * n_mod + cz))


def finalize_and_export(filename):
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = bpy.data.objects[0]
    bpy.ops.object.convert(target="MESH")
    # Apply transforms cleanly
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    os.makedirs(OUT_DIR, exist_ok=True)
    out_path = os.path.join(OUT_DIR, filename)
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format="GLB",
        use_selection=False,
        export_apply=True,
        export_texcoords=True,
        export_normals=True,
        export_materials="EXPORT",
    )
    print("EXPORTED_GLB:", out_path, os.path.getsize(out_path))


# =============================================================================
# 1. FOLIAGE & LANDFORMS (6 kits)
# =============================================================================

def build_palm_tree(mats):
    bm_t = bmesh.new()
    pts = [(0, 0, 0), (0.04, 0.02, 0.55), (0.14, 0.06, 1.15), (0.28, 0.08, 1.75), (0.36, 0.06, 2.30)]
    rads = [0.16, 0.13, 0.11, 0.09, 0.07]
    bm_curved_trunk(bm_t, pts, rads, segs=8)
    # Collar rings
    for z in (0.4, 0.9, 1.4, 1.95):
        bm_tapered_prism(bm_t, (pts[-1][0] * (z / 2.3), pts[-1][1] * (z / 2.3), z), 0.125 - z * 0.02, 0.095 - z * 0.015, 0.09, 8)
    new_mesh_obj("PalmTrunk", bm_t, mats["mat_wood"])

    bm_f = bmesh.new()
    crown = Vector((0.36, 0.06, 2.30))
    for i in range(9):
        ang = i * (math.tau / 9.0) + (0.2 if i % 2 else 0.0)
        tilt = 0.25 if i % 2 == 0 else 0.48
        length = 1.25 if i % 2 == 0 else 0.98
        segs_f = 6
        prev_l = prev_r = None
        for s in range(segs_f + 1):
            t = s / float(segs_f)
            r_dist = t * length
            droop = -0.58 * (t ** 1.85) + tilt * t
            w = 0.24 * math.sin(max(0.12, t) * math.pi)
            dir_v = Vector((math.cos(ang), math.sin(ang), 0.0))
            side_v = Vector((-math.sin(ang), math.cos(ang), 0.0))
            mid = crown + dir_v * r_dist + Vector((0, 0, droop))
            vl = bm_f.verts.new(mid + side_v * w + Vector((0, 0, -0.03 * (1.0 - t))))
            vr = bm_f.verts.new(mid - side_v * w + Vector((0, 0, -0.03 * (1.0 - t))))
            if prev_l is not None:
                bm_f.faces.new([prev_l, prev_r, vr, vl])
            prev_l, prev_r = vl, vr
    new_mesh_obj("PalmFronds", bm_f, mats["mat_foliage"])
    finalize_and_export("env_palm_tree.glb")


def build_cypress_tree(mats):
    bm_t = bmesh.new()
    bm_tapered_prism(bm_t, (0, 0, 0), 0.14, 0.09, 0.55, 8)
    new_mesh_obj("CypressTrunk", bm_t, mats["mat_wood"])

    bm_f = bmesh.new()
    # Sculpted multi-lobe Mediterranean cypress (NEVER a single sharp cone)
    layers = [
        ((0.0, 0.0, 0.85), (0.34, 0.34, 0.42), 10),
        ((0.04, -0.03, 1.32), (0.38, 0.36, 0.48), 11),
        ((-0.04, 0.04, 1.82), (0.33, 0.35, 0.46), 12),
        ((0.02, 0.02, 2.30), (0.27, 0.26, 0.42), 13),
        ((0.0, -0.02, 2.74), (0.19, 0.18, 0.36), 14),
        ((0.0, 0.0, 3.08), (0.11, 0.11, 0.24), 15),
    ]
    for pos, sc, sd in layers:
        bm_cluster_ico(bm_f, pos, sc, subdiv=2, seed=sd, jitter=0.18)
    new_mesh_obj("CypressFoliage", bm_f, mats["mat_foliage"])
    finalize_and_export("env_cypress_tree.glb")


def build_bohemia_pine(mats):
    bm_t = bmesh.new()
    bm_tapered_prism(bm_t, (0, 0, 0), 0.17, 0.06, 1.85, 8)
    new_mesh_obj("PineTrunk", bm_t, mats["mat_wood"])

    bm_f = bmesh.new()
    # Multi-tiered organic pine bough skirts (star-faceted + clustered sub-boughs)
    rng = random.Random(42)
    tiers = [(0.65, 0.92, 0.52), (1.15, 0.78, 0.48), (1.62, 0.62, 0.44), (2.06, 0.45, 0.38), (2.42, 0.28, 0.30)]
    for ti, (z, r, h) in enumerate(tiers):
        bm_cluster_ico(bm_f, (0, 0, z + h * 0.25), (r * 0.75, r * 0.75, h * 0.62), subdiv=2, seed=100 + ti, jitter=0.22)
        for bi in range(6):
            ang = bi * math.tau / 6.0 + ti * 0.42
            bx = math.cos(ang) * r * 0.56
            by = math.sin(ang) * r * 0.56
            bm_cluster_ico(bm_f, (bx, by, z), (r * 0.42, r * 0.32, h * 0.36), subdiv=1, seed=200 + ti * 10 + bi, jitter=0.20 + rng.uniform(0.0, 0.05))
    new_mesh_obj("PineBoughs", bm_f, mats["mat_foliage"])
    finalize_and_export("env_bohemia_pine.glb")


def build_bohemia_oak(mats):
    bm_t = bmesh.new()
    bm_curved_trunk(bm_t, [(0, 0, 0), (-0.04, 0.02, 0.48), (0.02, -0.02, 0.96), (0.05, 0.03, 1.35)], [0.24, 0.18, 0.15, 0.11], segs=8)
    bm_curved_trunk(bm_t, [(0.02, -0.02, 0.90), (-0.34, 0.22, 1.38)], [0.10, 0.06], segs=6)
    bm_curved_trunk(bm_t, [(0.03, 0.01, 0.95), (0.38, -0.20, 1.40)], [0.10, 0.06], segs=6)
    new_mesh_obj("OakTrunk", bm_t, mats["mat_wood"])

    bm_f = bmesh.new()
    for i, (cx, cy, cz, rx, ry, rz) in enumerate([
        (0.0, 0.0, 1.62, 0.78, 0.74, 0.56),
        (-0.46, 0.24, 1.48, 0.52, 0.48, 0.42),
        (0.48, -0.22, 1.50, 0.54, 0.46, 0.42),
        (0.14, 0.44, 1.54, 0.46, 0.46, 0.38),
        (-0.22, -0.40, 1.44, 0.44, 0.44, 0.38),
    ]):
        bm_cluster_ico(bm_f, (cx, cy, cz), (rx, ry, rz), subdiv=2, seed=300 + i, jitter=0.22)
    new_mesh_obj("OakCanopy", bm_f, mats["mat_foliage"])
    finalize_and_export("env_bohemia_oak.glb")


def build_sandstone_mesa(mats):
    bm = bmesh.new()
    # Stratified canyon butte: broad talus skirt + sheer fluted mesa + crown cap
    bm_tapered_prism(bm, (0.0, 0.0, 0.0), 1.95, 1.42, 0.46, segs=11, rot_z=0.15, sx=1.22, sy=0.88)
    bm_tapered_prism(bm, (0.08, -0.06, 0.44), 1.28, 1.12, 0.72, segs=10, rot_z=0.45, sx=1.16, sy=0.82)
    bm_tapered_prism(bm, (-0.28, 0.22, 1.14), 0.74, 0.64, 0.48, segs=8, rot_z=0.2, sx=1.10, sy=0.86)
    for b_idx, (bx, by, sc) in enumerate([(-1.35, -0.65, 0.36), (1.42, 0.55, 0.32), (0.65, -1.05, 0.28)]):
        bm_cluster_ico(bm, (bx, by, 0.14), (sc * 1.2, sc, sc * 0.7), subdiv=1, seed=400 + b_idx, jitter=0.26)
    o = new_mesh_obj("SandstoneMesa", bm, mats["mat_sandstone"])
    add_bevel(o, 0.04, 1)
    finalize_and_export("env_sandstone_mesa.glb")


def build_alpine_crag(mats):
    bm = bmesh.new()
    bm_tapered_prism(bm, (0.0, 0.0, 0.0), 1.85, 0.92, 0.95, segs=9, rot_z=0.3, sx=1.25, sy=0.92)
    bm_tapered_prism(bm, (-0.36, 0.18, 0.52), 0.86, 0.34, 1.18, segs=7, rot_z=0.8, sx=1.0, sy=0.85)
    bm_tapered_prism(bm, (0.58, -0.22, 0.42), 0.78, 0.28, 0.94, segs=7, rot_z=1.3, sx=0.95, sy=1.1)
    for b_idx in range(4):
        ang = b_idx * 1.55
        bm_cluster_ico(bm, (math.cos(ang) * 1.35, math.sin(ang) * 1.1, 0.18), (0.42, 0.36, 0.26), subdiv=1, seed=500 + b_idx, jitter=0.28)
    o = new_mesh_obj("AlpineCrag", bm, mats["mat_rock"])
    add_bevel(o, 0.03, 1)
    finalize_and_export("env_alpine_crag.glb")


# =============================================================================
# 2. ANCIENT EGYPT & GREECE (4 kits)
# =============================================================================

def build_egypt_pyramid(mats):
    bm_s = bmesh.new()
    # Stepped causeway platform + grand 4-sided pyramid + mortuary chapel
    bm_box(bm_s, (0.0, 0.0, 0.11), (3.1, 3.1, 0.22))
    bm_box(bm_s, (0.0, 1.85, 0.22), (0.88, 1.15, 0.44))
    bm_tapered_prism(bm_s, (0.0, 0.0, 0.22), 1.85, 0.18, 1.72, segs=4, rot_z=math.pi * 0.25)
    bm_box(bm_s, (-1.15, 1.45, 0.36), (0.28, 0.28, 0.72))
    bm_box(bm_s, (1.15, 1.45, 0.36), (0.28, 0.28, 0.72))
    add_bevel(new_mesh_obj("EgyptPyramidStone", bm_s, mats["mat_sandstone"]), 0.03, 1)

    bm_g = bmesh.new()
    # Golden benben capstone + obelisk tips
    bm_tapered_prism(bm_g, (0.0, 0.0, 1.94), 0.18, 0.02, 0.34, segs=4, rot_z=math.pi * 0.25)
    bm_tapered_prism(bm_g, (-1.15, 1.45, 0.72), 0.13, 0.02, 0.22, segs=4, rot_z=math.pi * 0.25)
    bm_tapered_prism(bm_g, (1.15, 1.45, 0.72), 0.13, 0.02, 0.22, segs=4, rot_z=math.pi * 0.25)
    new_mesh_obj("EgyptPyramidGold", bm_g, mats["mat_gold"])
    finalize_and_export("env_egypt_pyramid.glb")


def build_egypt_temple(mats):
    bm_s = bmesh.new()
    bm_box(bm_s, (0.0, 0.0, 0.12), (2.7, 2.2, 0.24))
    # Twin entrance pylons (battered walls)
    bm_tapered_prism(bm_s, (-0.74, 0.78, 0.24), 0.56, 0.44, 1.18, segs=4, rot_z=math.pi * 0.25, sx=1.25, sy=0.72)
    bm_tapered_prism(bm_s, (0.74, 0.78, 0.24), 0.56, 0.44, 1.18, segs=4, rot_z=math.pi * 0.25, sx=1.25, sy=0.72)
    # Courtyard hypostyle columns & rear sanctum
    bm_box(bm_s, (0.0, -0.58, 0.62), (2.05, 0.84, 0.76))
    bm_box(bm_s, (0.0, -0.58, 1.04), (2.18, 0.94, 0.12))
    for px in (-0.75, 0.75):
        for py in (-0.02, 0.34):
            bm_tapered_prism(bm_s, (px, py, 0.24), 0.12, 0.09, 0.74, segs=8)
    # Twin obelisks at gate
    for ox in (-0.42, 0.42):
        bm_tapered_prism(bm_s, (ox, 1.16, 0.24), 0.11, 0.06, 0.92, segs=4, rot_z=math.pi * 0.25)
    add_bevel(new_mesh_obj("EgyptTempleSandstone", bm_s, mats["mat_sandstone"]), 0.025, 1)

    bm_g = bmesh.new()
    bm_box(bm_g, (0.0, 0.78, 0.88), (0.64, 0.24, 0.16))
    for ox in (-0.42, 0.42):
        bm_tapered_prism(bm_g, (ox, 1.16, 1.16), 0.06, 0.01, 0.16, segs=4, rot_z=math.pi * 0.25)
    new_mesh_obj("EgyptTempleGold", bm_g, mats["mat_gold"])

    bm_w = bmesh.new()
    bm_box(bm_w, (0.0, 0.78, 0.52), (0.38, 0.34, 0.56))
    new_mesh_obj("EgyptTemplePortal", bm_w, mats["mat_wood"])
    finalize_and_export("env_egypt_temple.glb")


def build_egypt_lighthouse(mats):
    bm_m = bmesh.new()
    # Pharos 3-tier lighthouse: square battered base, octagonal mid, circular lantern pavilion
    bm_box(bm_m, (0.0, 0.0, 0.16), (2.1, 2.1, 0.32))
    bm_tapered_prism(bm_m, (0.0, 0.0, 0.32), 0.98, 0.76, 1.10, segs=4, rot_z=math.pi * 0.25)
    bm_tapered_prism(bm_m, (0.0, 0.0, 1.42), 0.58, 0.48, 0.86, segs=8)
    for bi in range(6):
        a = bi * math.tau / 6.0
        bm_tapered_prism(bm_m, (math.cos(a) * 0.34, math.sin(a) * 0.34, 2.28), 0.055, 0.05, 0.44, segs=6)
    bm_dome(bm_m, (0.0, 0.0, 2.72), 0.42, 0.42, 0.28)
    add_bevel(new_mesh_obj("PharosMarble", bm_m, mats["mat_marble"]), 0.025, 1)

    bm_f = bmesh.new()
    bm_cluster_ico(bm_f, (0.0, 0.0, 2.50), (0.22, 0.22, 0.26), subdiv=1, seed=71, jitter=0.14)
    new_mesh_obj("PharosBeacon", bm_f, mats["mat_window_glow"])

    bm_g = bmesh.new()
    bm_tapered_prism(bm_g, (0.0, 0.0, 3.00), 0.09, 0.02, 0.24, segs=6)
    new_mesh_obj("PharosCrown", bm_g, mats["mat_gold"])
    finalize_and_export("env_egypt_lighthouse.glb")


def build_egypt_village(mats):
    bm_s = bmesh.new()
    bm_box(bm_s, (0.0, 0.0, 0.08), (2.5, 2.0, 0.16))
    for cx, cy, w, d, h in [(-0.62, -0.28, 0.95, 0.82, 0.68), (0.58, 0.24, 0.86, 0.76, 0.56), (0.48, -0.45, 0.68, 0.62, 0.48)]:
        bm_box(bm_s, (cx, cy, 0.16 + h * 0.5), (w, d, h))
        bm_box(bm_s, (cx, cy, 0.16 + h + 0.04), (w + 0.08, d + 0.08, 0.08))
    bm_dome(bm_s, (-0.62, -0.28, 0.88), 0.34, 0.32, 0.24)
    add_bevel(new_mesh_obj("EgyptVillageMudbrick", bm_s, mats["mat_sandstone"]), 0.025, 1)

    bm_w = bmesh.new()
    for cx, cy, z in [(-0.62, 0.14, 0.48), (0.58, 0.62, 0.42)]:
        bm_box(bm_w, (cx, cy, z), (0.24, 0.06, 0.36))
    bm_box(bm_w, (0.05, 0.35, 0.54), (0.95, 0.52, 0.05))  # Market awning beam
    new_mesh_obj("EgyptVillageWood", bm_w, mats["mat_wood"])

    bm_c = bmesh.new()
    bm_box(bm_c, (0.05, 0.35, 0.58), (0.92, 0.48, 0.04))
    new_mesh_obj("EgyptVillageAwning", bm_c, mats["mat_roof"])
    finalize_and_export("env_egypt_village.glb")


# =============================================================================
# 3. IMPERIAL ROME (4 kits)
# =============================================================================

def build_rome_aqueduct(mats):
    bm = bmesh.new()
    bm_box(bm, (0.0, 0.0, 0.08), (3.4, 0.72, 0.16))
    # Two-tier classical arched aqueduct span
    for px in (-1.35, -0.45, 0.45, 1.35):
        bm_box(bm, (px, 0.0, 0.78), (0.34, 0.46, 1.24))
    # Lower & upper lintels/cornices
    bm_box(bm, (0.0, 0.0, 0.82), (3.18, 0.42, 0.18))
    bm_box(bm, (0.0, 0.0, 1.44), (3.32, 0.50, 0.22))
    bm_box(bm, (-1.10, 0.0, 1.62), (0.98, 0.52, 0.14))
    bm_box(bm, (1.10, 0.0, 1.62), (0.98, 0.52, 0.14))
    # Arch spandrels between piers
    for ax in (-0.90, 0.0, 0.90):
        for side_s in (-1, 1):
            bm_box(bm, (ax + side_s * 0.28, 0.0, 1.24), (0.28, 0.38, 0.26))
    add_bevel(new_mesh_obj("RomeAqueductStone", bm, mats["mat_marble"]), 0.025, 1)
    finalize_and_export("env_rome_aqueduct.glb")


def build_rome_colosseum(mats):
    bm_s = bmesh.new()
    bm_tapered_prism(bm_s, (0.0, 0.0, 0.0), 1.65, 1.62, 0.18, segs=16, sx=1.18, sy=0.92)
    # Multi-tier elliptical travertine outer ring wall + recessed arena bowl
    bm_tapered_prism(bm_s, (0.0, 0.0, 0.18), 1.48, 1.44, 0.56, segs=16, sx=1.18, sy=0.92)
    bm_tapered_prism(bm_s, (0.0, 0.0, 0.74), 1.45, 1.40, 0.52, segs=16, sx=1.18, sy=0.92)
    # Pilaster buttresses around perimeter
    for i in range(16):
        a = i * math.tau / 16.0
        bm_box(bm_s, (math.cos(a) * 1.43 * 1.18, math.sin(a) * 1.43 * 0.92, 0.74), (0.14, 0.14, 1.10))
    add_bevel(new_mesh_obj("RomeColosseumMarble", bm_s, mats["mat_marble"]), 0.02, 1)

    bm_a = bmesh.new()
    bm_tapered_prism(bm_a, (0.0, 0.0, 1.24), 1.16, 1.16, 0.08, segs=16, sx=1.15, sy=0.88)
    new_mesh_obj("RomeColosseumArenaFloor", bm_a, mats["mat_sand"])

    bm_g = bmesh.new()
    for i in range(8):
        a = i * math.tau / 8.0
        bm_box(bm_g, (math.cos(a) * 1.38 * 1.18, math.sin(a) * 1.38 * 0.92, 1.34), (0.06, 0.06, 0.24))
    new_mesh_obj("RomeColosseumMasts", bm_g, mats["mat_gold"])
    finalize_and_export("env_rome_colosseum.glb")


def build_rome_temple(mats):
    bm_m = bmesh.new()
    bm_box(bm_m, (0.0, 0.0, 0.14), (2.2, 2.7, 0.28))
    bm_box(bm_m, (0.0, 1.38, 0.08), (1.35, 0.42, 0.16))  # Front steps
    bm_box(bm_m, (0.0, -0.30, 0.76), (1.58, 1.42, 0.96))  # Cella
    for cx in (-0.72, -0.24, 0.24, 0.72):
        bm_tapered_prism(bm_m, (cx, 0.98, 0.28), 0.095, 0.075, 0.94, segs=8)
    for cy in (-0.82, -0.22, 0.38):
        for cx in (-0.86, 0.86):
            bm_tapered_prism(bm_m, (cx, cy, 0.28), 0.08, 0.065, 0.94, segs=8)
    add_bevel(new_mesh_obj("RomeTempleMarble", bm_m, mats["mat_marble"]), 0.02, 1)

    bm_r = bmesh.new()
    bm_gable_roof(bm_r, (0.0, 0.05, 0.0), 2.02, 2.48, 1.24, 0.48, axis="y")
    add_bevel(new_mesh_obj("RomeTempleRoof", bm_r, mats["mat_roof"]), 0.02, 1)

    bm_g = bmesh.new()
    bm_tapered_prism(bm_g, (0.0, 1.26, 1.72), 0.10, 0.03, 0.24, segs=6)
    new_mesh_obj("RomeTempleAcroterion", bm_g, mats["mat_gold"])
    finalize_and_export("env_rome_temple.glb")


def build_rome_villa(mats):
    bm_m = bmesh.new()
    bm_box(bm_m, (0.0, 0.0, 0.09), (2.6, 2.2, 0.18))
    bm_box(bm_m, (0.0, -0.45, 0.56), (2.15, 0.82, 0.76))
    bm_box(bm_m, (-0.75, 0.38, 0.48), (0.64, 0.92, 0.60))
    bm_box(bm_m, (0.75, 0.38, 0.48), (0.64, 0.92, 0.60))
    bm_box(bm_m, (0.58, -0.52, 0.96), (0.62, 0.62, 0.42))  # Belvedere tower
    add_bevel(new_mesh_obj("RomeVillaWalls", bm_m, mats["mat_marble"]), 0.02, 1)

    bm_r = bmesh.new()
    bm_gable_roof(bm_r, (0.0, -0.45, 0.0), 2.28, 0.94, 0.94, 0.36, axis="x")
    bm_gable_roof(bm_r, (-0.75, 0.38, 0.0), 0.76, 1.02, 0.78, 0.26, axis="y")
    bm_gable_roof(bm_r, (0.75, 0.38, 0.0), 0.76, 1.02, 0.78, 0.26, axis="y")
    bm_tapered_prism(bm_r, (0.58, -0.52, 1.17), 0.48, 0.06, 0.28, segs=4, rot_z=math.pi * 0.25)
    add_bevel(new_mesh_obj("RomeVillaRoofs", bm_r, mats["mat_roof"]), 0.02, 1)

    bm_w = bmesh.new()
    bm_box(bm_w, (0.0, -0.02, 0.42), (0.34, 0.08, 0.44))
    new_mesh_obj("RomeVillaDoor", bm_w, mats["mat_wood"])
    finalize_and_export("env_rome_villa.glb")


# =============================================================================
# 4. MEDIEVAL BOHEMIA & EUROPE (4 kits)
# =============================================================================

def build_medieval_castle(mats):
    bm_s = bmesh.new()
    bm_box(bm_s, (0.0, 0.0, 0.12), (2.7, 2.4, 0.24))
    # Outer curtain wall & twin gate towers
    bm_box(bm_s, (0.0, -0.78, 0.62), (2.15, 0.42, 0.76))
    bm_box(bm_s, (-0.88, 0.0, 0.62), (0.36, 1.56, 0.76))
    bm_box(bm_s, (0.88, 0.0, 0.62), (0.36, 1.56, 0.76))
    # Central Bergfried keep tower with corbelled parapet
    bm_box(bm_s, (0.0, -0.22, 1.08), (0.86, 0.86, 1.68))
    bm_box(bm_s, (0.0, -0.22, 1.88), (0.98, 0.98, 0.14))
    # 4 corner watch turrets
    for tx in (-0.95, 0.95):
        for ty in (-0.82, 0.82):
            bm_tapered_prism(bm_s, (tx, ty, 0.24), 0.26, 0.23, 0.96, segs=8)
            bm_tapered_prism(bm_s, (tx, ty, 1.20), 0.29, 0.29, 0.12, segs=8)
    add_bevel(new_mesh_obj("MedievalCastleStone", bm_s, mats["mat_stone"]), 0.025, 1)

    bm_r = bmesh.new()
    bm_tapered_prism(bm_r, (0.0, -0.22, 1.95), 0.62, 0.04, 0.68, segs=4, rot_z=math.pi * 0.25)
    for tx in (-0.95, 0.95):
        for ty in (-0.82, 0.82):
            bm_tapered_prism(bm_r, (tx, ty, 1.32), 0.30, 0.02, 0.44, segs=8)
    add_bevel(new_mesh_obj("MedievalCastleRoofs", bm_r, mats["mat_roof"]), 0.02, 1)

    bm_g = bmesh.new()
    bm_box(bm_g, (0.0, 0.23, 1.24), (0.14, 0.04, 0.28))
    bm_box(bm_g, (-0.32, -0.22, 1.28), (0.04, 0.14, 0.24))
    new_mesh_obj("MedievalCastleGlow", bm_g, mats["mat_window_glow"])
    finalize_and_export("env_medieval_castle.glb")


def build_medieval_village(mats):
    bm_s = bmesh.new()
    bm_box(bm_s, (0.0, 0.0, 0.07), (2.5, 2.0, 0.14))
    for cx, cy, w, d, h in [(-0.56, -0.22, 0.92, 0.72, 0.62), (0.58, 0.18, 0.84, 0.68, 0.54)]:
        bm_box(bm_s, (cx, cy, 0.14 + h * 0.5), (w, d, h))
    add_bevel(new_mesh_obj("VillageStoneBase", bm_s, mats["mat_marble"]), 0.02, 1)

    bm_w = bmesh.new()
    # Half-timber framing beams
    for cx, cy, w, d, h in [(-0.56, -0.22, 0.92, 0.72, 0.62), (0.58, 0.18, 0.84, 0.68, 0.54)]:
        bm_box(bm_w, (cx, cy, 0.14 + h * 0.52), (w + 0.04, d + 0.04, 0.07))
        for sx in (-1, 1):
            for sy in (-1, 1):
                bm_box(bm_w, (cx + sx * w * 0.48, cy + sy * d * 0.48, 0.14 + h * 0.5), (0.06, 0.06, h))
    new_mesh_obj("VillageTimber", bm_w, mats["mat_wood"])

    bm_r = bmesh.new()
    bm_gable_roof(bm_r, (-0.56, -0.22, 0.0), 1.06, 0.86, 0.76, 0.48, axis="x")
    bm_gable_roof(bm_r, (0.58, 0.18, 0.0), 0.98, 0.82, 0.68, 0.42, axis="y")
    add_bevel(new_mesh_obj("VillageRoofs", bm_r, mats["mat_roof"]), 0.02, 1)

    bm_g = bmesh.new()
    bm_box(bm_g, (-0.56, 0.15, 0.44), (0.22, 0.04, 0.22))
    bm_box(bm_g, (0.58, 0.53, 0.40), (0.20, 0.04, 0.20))
    new_mesh_obj("VillageWindows", bm_g, mats["mat_window_glow"])
    finalize_and_export("env_medieval_village.glb")


def build_medieval_bridge(mats):
    bm = bmesh.new()
    # Charles-style medieval stone arch bridge with gate tower & buttresses
    bm_box(bm, (0.0, 0.0, 0.52), (3.4, 0.84, 0.22))  # Deck
    bm_box(bm, (0.0, 0.38, 0.72), (3.4, 0.10, 0.22))  # Parapet R
    bm_box(bm, (0.0, -0.38, 0.72), (3.4, 0.10, 0.22))  # Parapet L
    for px in (-1.30, -0.44, 0.44, 1.30):
        bm_tapered_prism(bm, (px, 0.0, 0.0), 0.28, 0.22, 0.52, segs=6, sx=0.9, sy=1.7)
    # Bridge gatehouse on left abutment
    bm_box(bm, (-1.22, 0.0, 1.02), (0.64, 0.92, 0.82))
    add_bevel(new_mesh_obj("BridgeStone", bm, mats["mat_stone"]), 0.02, 1)

    bm_r = bmesh.new()
    bm_tapered_prism(bm_r, (-1.22, 0.0, 1.43), 0.48, 0.04, 0.52, segs=4, rot_z=math.pi * 0.25, sx=0.95, sy=1.25)
    add_bevel(new_mesh_obj("BridgeGateRoof", bm_r, mats["mat_roof"]), 0.02, 1)
    finalize_and_export("env_medieval_bridge.glb")


def build_medieval_mine(mats):
    bm_rk = bmesh.new()
    bm_tapered_prism(bm_rk, (0.0, -0.32, 0.0), 1.45, 0.88, 1.15, segs=9, rot_z=0.3, sx=1.25, sy=0.9)
    bm_cluster_ico(bm_rk, (-0.82, 0.15, 0.38), (0.48, 0.42, 0.36), subdiv=1, seed=81, jitter=0.25)
    add_bevel(new_mesh_obj("MineCliff", bm_rk, mats["mat_rock"]), 0.03, 1)

    bm_w = bmesh.new()
    # Timber adit frame + ore cart track + headframe hoist
    bm_box(bm_w, (-0.32, 0.58, 0.34), (0.12, 0.12, 0.68))
    bm_box(bm_w, (0.32, 0.58, 0.34), (0.12, 0.12, 0.68))
    bm_box(bm_w, (0.0, 0.58, 0.68), (0.82, 0.16, 0.14))
    bm_box(bm_w, (0.0, 1.15, 0.04), (0.58, 1.15, 0.08))
    new_mesh_obj("MineTimber", bm_w, mats["mat_wood"])

    bm_g = bmesh.new()
    bm_box(bm_g, (0.0, 0.52, 0.32), (0.46, 0.08, 0.50))
    bm_cluster_ico(bm_g, (0.72, 0.62, 0.22), (0.24, 0.20, 0.16), subdiv=1, seed=82, jitter=0.22)
    new_mesh_obj("MineLanternGold", bm_g, mats["mat_window_glow"])
    finalize_and_export("env_medieval_mine.glb")


# =============================================================================
# 5. AGE OF PIRACY & CARIBBEAN (3 kits)
# =============================================================================

def build_pirate_island(mats):
    bm_sd = bmesh.new()
    bm_tapered_prism(bm_sd, (0.0, 0.0, -0.08), 2.15, 1.72, 0.26, segs=12, rot_z=0.2, sx=1.22, sy=0.92)
    new_mesh_obj("IslandBeach", bm_sd, mats["mat_sand"])

    bm_rk = bmesh.new()
    bm_tapered_prism(bm_rk, (-0.18, -0.12, 0.16), 1.24, 0.72, 0.78, segs=10, rot_z=0.5, sx=1.18, sy=0.86)
    bm_cluster_ico(bm_rk, (0.72, 0.32, 0.28), (0.52, 0.44, 0.32), subdiv=1, seed=91, jitter=0.26)
    add_bevel(new_mesh_obj("IslandCrag", bm_rk, mats["mat_rock"]), 0.03, 1)

    bm_f = bmesh.new()
    for i, (cx, cy, cz, rx, ry, rz) in enumerate([
        (-0.22, -0.10, 0.92, 0.88, 0.74, 0.26),
        (0.45, -0.28, 0.48, 0.48, 0.42, 0.22),
    ]):
        bm_cluster_ico(bm_f, (cx, cy, cz), (rx, ry, rz), subdiv=2, seed=92 + i, jitter=0.20)
    new_mesh_obj("IslandJungle", bm_f, mats["mat_foliage"])
    finalize_and_export("env_pirate_island.glb")


def build_pirate_fort(mats):
    bm_s = bmesh.new()
    bm_tapered_prism(bm_s, (0.0, 0.0, 0.0), 1.95, 1.65, 0.48, segs=5, rot_z=0.15)  # Star bastion base
    bm_tapered_prism(bm_s, (0.0, 0.0, 0.48), 1.48, 1.38, 0.46, segs=5, rot_z=0.15)
    bm_box(bm_s, (-0.36, -0.22, 1.02), (0.72, 0.64, 0.44))  # Powder magazine / keep
    bm_tapered_prism(bm_s, (0.58, 0.26, 0.94), 0.24, 0.20, 0.54, segs=8)  # Watch bastion
    add_bevel(new_mesh_obj("PirateFortStone", bm_s, mats["mat_sandstone"]), 0.025, 1)

    bm_r = bmesh.new()
    bm_gable_roof(bm_r, (-0.36, -0.22, 0.0), 0.84, 0.74, 1.24, 0.26, axis="x")
    bm_tapered_prism(bm_r, (0.58, 0.26, 1.48), 0.24, 0.02, 0.26, segs=8)
    add_bevel(new_mesh_obj("PirateFortRoof", bm_r, mats["mat_roof"]), 0.02, 1)

    bm_c = bmesh.new()
    for a_i in range(4):
        a = a_i * math.tau / 4.0 + 0.4
        bm_box(bm_c, (math.cos(a) * 1.42, math.sin(a) * 1.42, 0.86), (0.34, 0.10, 0.10))
    new_mesh_obj("PirateFortCannons", bm_c, mats["mat_steel"])
    finalize_and_export("env_pirate_fort.glb")


def build_pirate_harbor(mats):
    bm_w = bmesh.new()
    # Timber pier deck + pilings + crane mast
    bm_box(bm_w, (0.0, 0.35, 0.26), (1.35, 2.2, 0.12))
    bm_box(bm_w, (-1.05, 0.55, 0.26), (1.15, 0.72, 0.12))
    for px in (-0.56, 0.56):
        for py in (-0.55, 0.25, 1.15):
            bm_tapered_prism(bm_w, (px, py, -0.15), 0.08, 0.07, 0.56, segs=6)
    bm_box(bm_w, (-0.52, -0.45, 0.62), (0.86, 0.76, 0.62))
    bm_box(bm_w, (0.48, -0.35, 0.52), (0.68, 0.62, 0.44))
    add_bevel(new_mesh_obj("HarborTimber", bm_w, mats["mat_wood"]), 0.02, 1)

    bm_r = bmesh.new()
    bm_gable_roof(bm_r, (-0.52, -0.45, 0.0), 0.98, 0.88, 0.93, 0.34, axis="x")
    bm_gable_roof(bm_r, (0.48, -0.35, 0.0), 0.78, 0.74, 0.74, 0.28, axis="y")
    add_bevel(new_mesh_obj("HarborRoofs", bm_r, mats["mat_roof"]), 0.02, 1)

    bm_g = bmesh.new()
    bm_box(bm_g, (-0.52, -0.05, 0.54), (0.20, 0.04, 0.22))
    new_mesh_obj("HarborLanterns", bm_g, mats["mat_window_glow"])
    finalize_and_export("env_pirate_harbor.glb")


# =============================================================================
# 6. 1920s PROHIBITION AMERICA (4 kits)
# =============================================================================

def build_chicago_tower(mats):
    bm_b = bmesh.new()
    # Art Deco 1920s stepped limestone/brick skyscraper with setback terraces
    bm_box(bm_b, (0.0, 0.0, 0.65), (1.42, 1.42, 1.30))
    bm_box(bm_b, (0.0, 0.0, 1.62), (1.08, 1.08, 0.86))
    bm_box(bm_b, (0.0, 0.0, 2.26), (0.72, 0.72, 0.52))
    # Vertical Art Deco pilasters
    for px in (-0.52, 0.0, 0.52):
        bm_box(bm_b, (px, 0.72, 0.65), (0.10, 0.08, 1.30))
        bm_box(bm_b, (px, -0.72, 0.65), (0.10, 0.08, 1.30))
    add_bevel(new_mesh_obj("ChicagoTowerMasonry", bm_b, mats["mat_stone"]), 0.02, 1)

    bm_g = bmesh.new()
    bm_tapered_prism(bm_g, (0.0, 0.0, 2.52), 0.36, 0.08, 0.54, segs=4, rot_z=math.pi * 0.25)
    bm_box(bm_g, (0.0, 0.0, 3.06), (0.06, 0.06, 0.42))
    new_mesh_obj("ChicagoTowerSpire", bm_g, mats["mat_gold"])

    bm_w = bmesh.new()
    for fz in (0.42, 0.78, 1.10, 1.48, 1.82):
        w = 1.44 if fz < 1.25 else 1.10
        bm_box(bm_w, (0.0, 0.0, fz), (w, w - 0.14, 0.14))
        bm_box(bm_w, (0.0, 0.0, fz), (w - 0.14, w, 0.14))
    new_mesh_obj("ChicagoTowerWindows", bm_w, mats["mat_window_glow"])
    finalize_and_export("env_chicago_tower.glb")


def build_chicago_warehouse(mats):
    bm_b = bmesh.new()
    bm_box(bm_b, (0.0, 0.0, 0.08), (2.7, 1.8, 0.16))
    bm_box(bm_b, (0.0, 0.0, 0.58), (2.35, 1.38, 0.84))
    # Sawtooth industrial bays + freight dock canopy
    for bx in (-0.75, 0.0, 0.75):
        bm_gable_roof(bm_b, (bx, 0.0, 0.0), 0.78, 1.40, 1.00, 0.32, axis="y")
    add_bevel(new_mesh_obj("WarehouseBrick", bm_b, mats["mat_brick"]), 0.02, 1)

    bm_s = bmesh.new()
    # Twin tall smokestacks + elevated water tower tank
    for sx in (-0.95, -0.58):
        bm_tapered_prism(bm_s, (sx, -0.48, 1.05), 0.11, 0.075, 1.25, segs=8)
    bm_box(bm_s, (0.86, 0.36, 1.20), (0.38, 0.38, 0.42))
    bm_tapered_prism(bm_s, (0.86, 0.36, 1.42), 0.24, 0.24, 0.46, segs=10)
    bm_tapered_prism(bm_s, (0.86, 0.36, 1.88), 0.26, 0.03, 0.20, segs=10)
    new_mesh_obj("WarehouseSteel", bm_s, mats["mat_steel"])

    bm_w = bmesh.new()
    for wx in (-0.75, 0.0, 0.75):
        bm_box(bm_w, (wx, 0.70, 0.66), (0.36, 0.04, 0.24))
    new_mesh_obj("WarehouseWindows", bm_w, mats["mat_window_glow"])
    finalize_and_export("env_chicago_warehouse.glb")


def build_chicago_speakeasy(mats):
    bm_b = bmesh.new()
    bm_box(bm_b, (0.0, 0.0, 0.08), (2.2, 1.8, 0.16))
    bm_box(bm_b, (0.0, 0.0, 0.64), (1.78, 1.28, 0.96))
    bm_box(bm_b, (0.0, 0.0, 1.15), (1.92, 1.42, 0.12))  # Art Deco cornice
    bm_box(bm_b, (0.0, 0.76, 0.48), (0.84, 0.36, 0.12))  # Neon theater marquee canopy
    add_bevel(new_mesh_obj("SpeakeasyBrick", bm_b, mats["mat_brick"]), 0.02, 1)

    bm_g = bmesh.new()
    bm_box(bm_g, (0.0, 0.80, 0.64), (0.78, 0.08, 0.20))
    bm_box(bm_g, (-0.52, 0.65, 0.76), (0.28, 0.04, 0.26))
    bm_box(bm_g, (0.52, 0.65, 0.76), (0.28, 0.04, 0.26))
    new_mesh_obj("SpeakeasyNeonWindows", bm_g, mats["mat_window_glow"])

    bm_d = bmesh.new()
    bm_box(bm_d, (0.0, 0.66, 0.30), (0.34, 0.06, 0.44))
    new_mesh_obj("SpeakeasyDoor", bm_d, mats["mat_wood"])
    finalize_and_export("env_chicago_speakeasy.glb")


def build_chicago_rail_bridge(mats):
    bm_s = bmesh.new()
    # Elevated steel truss viaduct + masonry piers
    bm_box(bm_s, (0.0, 0.0, 0.74), (3.4, 0.82, 0.14))
    for side_y in (-0.36, 0.36):
        bm_box(bm_s, (0.0, side_y, 1.32), (3.2, 0.08, 0.10))
        for px in (-1.35, -0.45, 0.45, 1.35):
            bm_box(bm_s, (px, side_y, 1.03), (0.09, 0.09, 0.58))
        for dx in (-0.90, 0.0, 0.90):
            # Diagonal truss strut
            bm_box(bm_s, (dx, side_y, 1.03), (0.52, 0.06, 0.07))
    add_bevel(new_mesh_obj("RailBridgeSteel", bm_s, mats["mat_steel"]), 0.015, 1)

    bm_p = bmesh.new()
    for px in (-1.25, 1.25):
        bm_tapered_prism(bm_p, (px, 0.0, 0.0), 0.36, 0.28, 0.68, segs=4, rot_z=math.pi * 0.25, sx=0.9, sy=1.45)
    add_bevel(new_mesh_obj("RailBridgePiers", bm_p, mats["mat_stone"]), 0.02, 1)
    finalize_and_export("env_chicago_rail_bridge.glb")


BUILDERS = [
    build_palm_tree,
    build_cypress_tree,
    build_bohemia_pine,
    build_bohemia_oak,
    build_sandstone_mesa,
    build_alpine_crag,
    build_egypt_pyramid,
    build_egypt_temple,
    build_egypt_lighthouse,
    build_egypt_village,
    build_rome_aqueduct,
    build_rome_colosseum,
    build_rome_temple,
    build_rome_villa,
    build_medieval_castle,
    build_medieval_village,
    build_medieval_bridge,
    build_medieval_mine,
    build_pirate_island,
    build_pirate_fort,
    build_pirate_harbor,
    build_chicago_tower,
    build_chicago_warehouse,
    build_chicago_speakeasy,
    build_chicago_rail_bridge,
]


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    for fn in BUILDERS:
        mats = reset_scene()
        fn(mats)
    print(f"DONE: Built {len(BUILDERS)} LIALO campaign 3D kits in {OUT_DIR}")


if __name__ == "__main__":
    main()
