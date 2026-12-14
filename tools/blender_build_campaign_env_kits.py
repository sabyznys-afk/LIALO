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
    "mat_sandstone_frieze": ((0.70, 0.56, 0.34, 1.0), 0.78, 0.04),
    "mat_limestone": ((0.86, 0.78, 0.60, 1.0), 0.80, 0.02),
    "mat_mudbrick": ((0.56, 0.41, 0.27, 1.0), 0.90, 0.0),
    "mat_turquoise": ((0.11, 0.48, 0.50, 1.0), 0.55, 0.08),
    "mat_marble": ((0.84, 0.79, 0.70, 1.0), 0.62, 0.04),
    "mat_travertine": ((0.78, 0.70, 0.56, 1.0), 0.74, 0.02),
    "mat_brick": ((0.44, 0.23, 0.17, 1.0), 0.85, 0.02),
    "mat_roof": ((0.52, 0.21, 0.15, 1.0), 0.78, 0.04),
    "mat_terracotta": ((0.64, 0.25, 0.14, 1.0), 0.80, 0.02),
    "mat_slate": ((0.20, 0.23, 0.29, 1.0), 0.72, 0.06),
    "mat_wood": ((0.29, 0.19, 0.12, 1.0), 0.82, 0.02),
    "mat_foliage": ((0.18, 0.36, 0.16, 1.0), 0.88, 0.0),
    "mat_gold": ((0.84, 0.64, 0.22, 1.0), 0.34, 0.82),
    "mat_bronze": ((0.46, 0.32, 0.16, 1.0), 0.42, 0.74),
    "mat_steel": ((0.28, 0.30, 0.34, 1.0), 0.44, 0.76),
    "mat_rock": ((0.33, 0.31, 0.29, 1.0), 0.92, 0.0),
    "mat_sand": ((0.78, 0.67, 0.45, 1.0), 0.90, 0.0),
    "mat_sail": ((0.88, 0.82, 0.69, 1.0), 0.86, 0.0),
    "mat_dark_arch": ((0.08, 0.06, 0.05, 1.0), 0.94, 0.0),
    "mat_banner": ((0.62, 0.12, 0.10, 1.0), 0.84, 0.0),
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


def _bm_oriented_box(bm, center, size, rot_z=0.0):
    cx, cy, cz = center
    sx, sy, sz = size
    mat = Matrix.Translation((cx, cy, cz)) @ Matrix.Rotation(rot_z, 4, "Z") @ Matrix.Diagonal((sx, sy, sz, 1.0))
    bmesh.ops.create_cube(bm, size=1.0, matrix=mat)


def bm_stepped_plinth(bm, center, sx, sy, steps=2, step_h=0.08, rot_z=0.0):
    cx, cy, cz = center
    for i in range(steps):
        shrink = 1.0 - (i * 0.08)
        _bm_oriented_box(bm, (cx, cy, cz + i * step_h + step_h * 0.5), (sx * shrink, sy * shrink, step_h), rot_z)


def bm_fluted_column(bm, base_pos, radius, height, flutes=12):
    cx, cy, cz = base_pos
    # Plinth & torus base
    bm_box(bm, (cx, cy, cz + 0.035), (radius * 2.75, radius * 2.75, 0.07))
    bm_tapered_prism(bm, (cx, cy, cz + 0.07), radius * 1.28, radius * 1.06, 0.05, segs=flutes)
    shaft_h = max(0.20, height - 0.24)
    # Multi-faceted fluted shaft
    bm_tapered_prism(bm, (cx, cy, cz + 0.12), radius * 1.02, radius * 0.84, shaft_h, segs=flutes)
    # Collar astragal + flared echinus + square abacus
    top_z = cz + 0.12 + shaft_h
    bm_tapered_prism(bm, (cx, cy, top_z), radius * 0.88, radius * 1.32, 0.06, segs=flutes)
    bm_box(bm, (cx, cy, top_z + 0.09), (radius * 2.65, radius * 2.65, 0.06))


def bm_arch_bay(bm_stone, bm_void, center, rot_z, bay_w, depth, bay_h, pier_w=0.14, arch_segs=6):
    """Builds left/right piers, a segmented semicircular arch ring, spandrel lintel, and recessed dark void."""
    cx, cy, cz = center
    rot = Matrix.Rotation(rot_z, 3, "Z")
    c_vec = Vector((cx, cy, cz))

    def place_box(bm, lx, ly, lz, sx, sy, sz):
        p = c_vec + rot @ Vector((lx, ly, lz))
        _bm_oriented_box(bm, (p.x, p.y, p.z), (sx, sy, sz), rot_z)

    open_w = max(0.14, bay_w - pier_w * 2.0)
    arch_r = open_w * 0.5
    spring_z = max(0.12, bay_h - arch_r - 0.09)
    # Flanking piers
    place_box(bm_stone, -open_w * 0.5 - pier_w * 0.5, 0.0, bay_h * 0.5, pier_w, depth, bay_h)
    place_box(bm_stone, open_w * 0.5 + pier_w * 0.5, 0.0, bay_h * 0.5, pier_w, depth, bay_h)
    # Impost caps at arch springline
    place_box(bm_stone, -open_w * 0.5 - pier_w * 0.5, 0.0, spring_z, pier_w * 1.18, depth * 1.12, 0.045)
    place_box(bm_stone, open_w * 0.5 + pier_w * 0.5, 0.0, spring_z, pier_w * 1.18, depth * 1.12, 0.045)
    # Top cornice / entablature above arch
    place_box(bm_stone, 0.0, 0.0, bay_h - 0.045, bay_w * 1.04, depth * 1.08, 0.09)
    # Curved stone voussoir arch segments & corner spandrels
    mid_r = arch_r + pier_w * 0.34
    seg_len = (math.pi * mid_r) / float(arch_segs) * 1.12
    for si in range(arch_segs):
        a = ((si + 0.5) / float(arch_segs)) * math.pi
        ax = math.cos(a) * mid_r
        az = spring_z + math.sin(a) * mid_r
        p = c_vec + rot @ Vector((ax, 0.0, az))
        m_v = Matrix.Translation(p) @ Matrix.Rotation(rot_z, 4, "Z") @ Matrix.Rotation(-(a - math.pi * 0.5), 4, "Y") @ Matrix.Diagonal((seg_len, depth * 0.96, pier_w * 0.62, 1.0))
        bmesh.ops.create_cube(bm_stone, size=1.0, matrix=m_v)
    # Recessed dark void behind arch opening
    if bm_void is not None:
        place_box(bm_void, 0.0, -depth * 0.16, spring_z * 0.62 + arch_r * 0.36, open_w * 0.92, depth * 0.42, spring_z + arch_r * 0.72)


def bm_cavetto_pylon(bm_stone, bm_frieze, center, w, d, h):
    cx, cy, cz = center
    # Battered square tower base -> taper -> flared cavetto crown + frieze band
    bm_tapered_prism(bm_stone, (cx, cy, cz), w * 0.68, w * 0.53, h * 0.86, segs=4, rot_z=math.pi * 0.25, sx=1.0, sy=d / max(0.1, w))
    bm_tapered_prism(bm_stone, (cx, cy, cz + h * 0.88), w * 0.53, w * 0.62, h * 0.12, segs=4, rot_z=math.pi * 0.25, sx=1.0, sy=d / max(0.1, w))
    if bm_frieze is not None:
        bm_tapered_prism(bm_frieze, (cx, cy, cz + h * 0.84), w * 0.56, w * 0.56, h * 0.06, segs=4, rot_z=math.pi * 0.25, sx=1.0, sy=d / max(0.1, w))


def bm_crenellations(bm, center, span_len, wall_t, z_base, count=5, rot_z=0.0):
    cx, cy, cz = center
    rot = Matrix.Rotation(rot_z, 3, "Z")
    c_vec = Vector((cx, cy, cz))
    step = span_len / float(max(1, count))
    for i in range(count):
        lx = -span_len * 0.5 + (i + 0.5) * step
        p = c_vec + rot @ Vector((lx, 0.0, z_base + 0.07))
        _bm_oriented_box(bm, (p.x, p.y, p.z), (step * 0.54, wall_t, 0.14), rot_z)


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
    bm_tapered_prism(bm, (0.0, 0.0, 0.0), 1.98, 1.46, 0.44, segs=12, rot_z=0.15, sx=1.24, sy=0.90)
    bm_tapered_prism(bm, (-0.28, 0.22, 1.12), 0.78, 0.66, 0.48, segs=9, rot_z=0.2, sx=1.12, sy=0.88)
    o = new_mesh_obj("SandstoneMesa", bm, mats["mat_sandstone"])
    add_bevel(o, 0.04, 1)

    bm_m = bmesh.new()
    bm_tapered_prism(bm_m, (0.08, -0.06, 0.44), 1.32, 1.15, 0.68, segs=11, rot_z=0.45, sx=1.18, sy=0.84)
    add_bevel(new_mesh_obj("SandstoneMesaStrata", bm_m, mats["mat_mudbrick"]), 0.03, 1)

    bm_r = bmesh.new()
    for b_idx, (bx, by, sc) in enumerate([(-1.38, -0.68, 0.38), (1.44, 0.56, 0.34), (0.68, -1.08, 0.30), (-0.82, 0.96, 0.28)]):
        bm_cluster_ico(bm_r, (bx, by, 0.14), (sc * 1.25, sc, sc * 0.72), subdiv=1, seed=400 + b_idx, jitter=0.26)
    add_bevel(new_mesh_obj("SandstoneMesaTalus", bm_r, mats["mat_rock"]), 0.03, 1)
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
    # Great Pyramid with stepped Giza limestone terrace, mortuary valley colonnade, twin obelisks & sphinx guardian
    bm_s = bmesh.new()
    bm_stepped_plinth(bm_s, (0.0, 0.0, 0.0), 3.35, 3.35, steps=2, step_h=0.11)
    bm_box(bm_s, (0.0, 1.78, 0.28), (1.06, 0.92, 0.24))  # Causeway deck
    add_bevel(new_mesh_obj("EgyptPyramidSandstone", bm_s, mats["mat_sandstone"]), 0.025, 1)

    bm_l = bmesh.new()
    # 9 crisp limestone masonry courses forming monumental stepped pyramid body
    for ci in range(9):
        frac = ci / 9.0
        w_course = 2.68 * (1.0 - frac * 0.85)
        h_course = 0.19
        z_bot = 0.22 + ci * h_course
        bm_tapered_prism(bm_l, (0.0, 0.0, z_bot), w_course * 0.707, w_course * 0.65, h_course, segs=4, rot_z=math.pi * 0.25)
    # Recessed mortuary porch frame + 4 lotus columns on causeway + obelisk shafts
    bm_box(bm_l, (0.0, 1.44, 0.56), (0.76, 0.32, 0.52))
    for cx in (-0.36, -0.14, 0.14, 0.36):
        bm_fluted_column(bm_l, (cx, 1.98, 0.38), 0.055, 0.48, flutes=8)
    bm_box(bm_l, (0.0, 1.98, 0.90), (0.94, 0.24, 0.10))
    for ox in (-1.18, 1.18):
        bm_stepped_plinth(bm_l, (ox, 1.48, 0.22), 0.40, 0.40, steps=2, step_h=0.07)
        bm_tapered_prism(bm_l, (ox, 1.48, 0.36), 0.125, 0.082, 0.78, segs=4, rot_z=math.pi * 0.25)
    # Guardian Sphinx statue at causeway side
    bm_box(bm_l, (0.95, 1.95, 0.30), (0.34, 0.72, 0.14))
    bm_tapered_prism(bm_l, (0.95, 1.88, 0.37), 0.14, 0.11, 0.24, segs=8, sx=0.95, sy=1.6)
    bm_box(bm_l, (0.95, 2.20, 0.40), (0.24, 0.26, 0.07))
    add_bevel(new_mesh_obj("EgyptPyramidLimestone", bm_l, mats["mat_limestone"]), 0.02, 1)

    bm_f = bmesh.new()
    bm_box(bm_f, (0.0, 1.56, 0.86), (0.86, 0.22, 0.10))  # Turquoise-gold lintel frieze
    bm_box(bm_f, (0.0, 1.98, 0.96), (0.98, 0.26, 0.08))
    new_mesh_obj("EgyptPyramidFrieze", bm_f, mats["mat_sandstone_frieze"])

    bm_t = bmesh.new()
    bm_tapered_prism(bm_t, (0.95, 2.02, 0.56), 0.13, 0.09, 0.20, segs=4, rot_z=math.pi * 0.25)  # Nemes headdress
    bm_box(bm_t, (0.0, 1.98, 1.02), (0.44, 0.18, 0.06))
    new_mesh_obj("EgyptPyramidTurquoise", bm_t, mats["mat_turquoise"])

    bm_d = bmesh.new()
    bm_box(bm_d, (0.0, 1.58, 0.46), (0.34, 0.16, 0.44))  # Dark tomb entrance shaft
    new_mesh_obj("EgyptPyramidDarkPortal", bm_d, mats["mat_dark_arch"])

    bm_g = bmesh.new()
    # Gleaming electrum pyramidion capstone + obelisk caps + Sphinx uraeus crown
    bm_tapered_prism(bm_g, (0.0, 0.0, 1.93), 0.26, 0.015, 0.38, segs=4, rot_z=math.pi * 0.25)
    for ox in (-1.18, 1.18):
        bm_tapered_prism(bm_g, (ox, 1.48, 1.14), 0.085, 0.012, 0.20, segs=4, rot_z=math.pi * 0.25)
    bm_tapered_prism(bm_g, (0.95, 2.04, 0.76), 0.05, 0.015, 0.10, segs=6)
    new_mesh_obj("EgyptPyramidGold", bm_g, mats["mat_gold"])
    finalize_and_export("env_egypt_pyramid.glb")


def build_egypt_temple(mats):
    bm_s = bmesh.new()
    bm_f = bmesh.new()
    bm_stepped_plinth(bm_s, (0.0, 0.0, 0.0), 2.95, 2.55, steps=2, step_h=0.11)
    # Twin grand Karnak battered pylons with flared cavetto cornices & checkered frieze
    bm_cavetto_pylon(bm_s, bm_f, (-0.78, 0.78, 0.22), 1.06, 0.62, 1.32)
    bm_cavetto_pylon(bm_s, bm_f, (0.78, 0.78, 0.22), 1.06, 0.62, 1.32)
    bm_box(bm_s, (0.0, 0.78, 0.94), (0.64, 0.46, 0.24))  # Gate lintel bridge
    # Winged sun-disk frieze architrave
    bm_box(bm_f, (0.0, 0.80, 1.08), (0.74, 0.50, 0.10))
    # Courtyard hypostyle portico + inner sanctum hall
    bm_box(bm_s, (0.0, -0.66, 0.66), (2.22, 0.92, 0.86))
    bm_box(bm_f, (0.0, -0.66, 1.12), (2.34, 1.02, 0.12))
    bm_box(bm_s, (0.0, -0.66, 1.24), (2.38, 1.06, 0.10))
    add_bevel(new_mesh_obj("EgyptTempleSandstone", bm_s, mats["mat_sandstone"]), 0.02, 1)
    new_mesh_obj("EgyptTempleFrieze", bm_f, mats["mat_sandstone_frieze"])

    bm_l = bmesh.new()
    # 6 Fluted limestone papyrus columns in courtyard + front obelisk shafts
    for px in (-0.84, 0.0, 0.84):
        for py in (0.02, 0.36):
            if px == 0.0 and py > 0.1:
                continue
            bm_fluted_column(bm_l, (px, py, 0.22), 0.11, 0.82, flutes=10)
    bm_box(bm_l, (-0.84, 0.19, 1.08), (0.24, 0.62, 0.10))
    bm_box(bm_l, (0.84, 0.19, 1.08), (0.24, 0.62, 0.10))
    for ox in (-0.42, 0.42):
        bm_box(bm_l, (ox, 1.24, 0.28), (0.28, 0.28, 0.14))
        bm_tapered_prism(bm_l, (ox, 1.24, 0.35), 0.105, 0.062, 0.92, segs=4, rot_z=math.pi * 0.25)
    add_bevel(new_mesh_obj("EgyptTempleLimestone", bm_l, mats["mat_limestone"]), 0.015, 1)

    bm_t = bmesh.new()
    bm_box(bm_t, (0.0, 0.82, 0.80), (0.52, 0.50, 0.06))
    bm_box(bm_t, (0.0, -0.18, 1.12), (1.85, 0.08, 0.08))
    new_mesh_obj("EgyptTempleTurquoise", bm_t, mats["mat_turquoise"])

    bm_d = bmesh.new()
    bm_box(bm_d, (0.0, 0.78, 0.52), (0.38, 0.38, 0.58))
    bm_box(bm_d, (0.0, -0.20, 0.54), (0.56, 0.14, 0.62))
    new_mesh_obj("EgyptTempleDarkPortal", bm_d, mats["mat_dark_arch"])

    bm_b = bmesh.new()
    # Ceremonial bronze pylon flagstaffs + double doors
    for fx in (-1.05, -0.52, 0.52, 1.05):
        bm_tapered_prism(bm_b, (fx, 1.06, 0.22), 0.03, 0.02, 1.56, segs=6)
    bm_box(bm_b, (0.0, 0.94, 0.48), (0.32, 0.06, 0.50))
    new_mesh_obj("EgyptTempleBronze", bm_b, mats["mat_bronze"])

    bm_g = bmesh.new()
    for ox in (-0.42, 0.42):
        bm_tapered_prism(bm_g, (ox, 1.24, 1.27), 0.064, 0.01, 0.18, segs=4, rot_z=math.pi * 0.25)
    for fx in (-1.05, -0.52, 0.52, 1.05):
        bm_box(bm_g, (fx, 1.09, 1.62), (0.05, 0.14, 0.26))
    new_mesh_obj("EgyptTempleGold", bm_g, mats["mat_gold"])
    finalize_and_export("env_egypt_temple.glb")


def build_egypt_lighthouse(mats):
    # Wonder of Alexandria (Pharos): seawall mole, battered limestone keep with arched niches, octagonal marble tier & lantern
    bm_st = bmesh.new()
    bm_stepped_plinth(bm_st, (0.0, 0.0, 0.0), 2.55, 2.55, steps=2, step_h=0.15)
    for bi in range(6):
        ang = bi * math.tau / 6.0
        bm_cluster_ico(bm_st, (math.cos(ang) * 1.28, math.sin(ang) * 1.28, 0.10), (0.28, 0.24, 0.18), subdiv=1, seed=60 + bi, jitter=0.22)
    add_bevel(new_mesh_obj("PharosSeawall", bm_st, mats["mat_stone"]), 0.025, 1)

    bm_l = bmesh.new()
    bm_v = bmesh.new()
    # Lower square battered limestone fortress + 4 side arched niches + parapet
    bm_tapered_prism(bm_l, (0.0, 0.0, 0.30), 1.06, 0.82, 1.12, segs=4, rot_z=math.pi * 0.25)
    for rot_z in (0.0, math.pi * 0.5, math.pi, math.pi * 1.5):
        rx = math.sin(rot_z) * 0.66
        ry = -math.cos(rot_z) * 0.66
        bm_arch_bay(bm_l, bm_v, (rx, ry, 0.32), rot_z, 0.58, 0.18, 0.68, pier_w=0.12, arch_segs=5)
    bm_box(bm_l, (0.0, 0.0, 1.44), (1.36, 1.36, 0.12))
    bm_crenellations(bm_l, (0.0, -0.64, 1.50), 1.28, 0.12, 0.0, count=5, rot_z=0.0)
    bm_crenellations(bm_l, (0.0, 0.64, 1.50), 1.28, 0.12, 0.0, count=5, rot_z=0.0)
    add_bevel(new_mesh_obj("PharosLimestone", bm_l, mats["mat_limestone"]), 0.02, 1)
    new_mesh_obj("PharosArchesVoid", bm_v, mats["mat_dark_arch"])

    bm_f = bmesh.new()
    bm_box(bm_f, (0.0, 0.0, 1.34), (1.28, 1.28, 0.09))
    new_mesh_obj("PharosFrieze", bm_f, mats["mat_sandstone_frieze"])

    bm_m = bmesh.new()
    # Octagonal white marble second story + 8 fluted lantern columns + stone cupola
    bm_tapered_prism(bm_m, (0.0, 0.0, 1.50), 0.62, 0.50, 0.90, segs=8)
    bm_tapered_prism(bm_m, (0.0, 0.0, 2.38), 0.58, 0.54, 0.08, segs=8)
    for bi in range(8):
        a = bi * math.tau / 8.0
        bm_fluted_column(bm_m, (math.cos(a) * 0.36, math.sin(a) * 0.36, 2.46), 0.048, 0.52, flutes=8)
    bm_dome(bm_m, (0.0, 0.0, 2.98), 0.44, 0.44, 0.28)
    add_bevel(new_mesh_obj("PharosMarble", bm_m, mats["mat_marble"]), 0.02, 1)

    bm_b = bmesh.new()
    bm_tapered_prism(bm_b, (0.0, 0.0, 2.48), 0.24, 0.20, 0.12, segs=8)  # Bronze fire brazier pan
    new_mesh_obj("PharosBrazierBronze", bm_b, mats["mat_bronze"])

    bm_f = bmesh.new()
    bm_cluster_ico(bm_f, (0.0, 0.0, 2.74), (0.22, 0.22, 0.26), subdiv=1, seed=71, jitter=0.14)
    new_mesh_obj("PharosBeacon", bm_f, mats["mat_window_glow"])

    bm_g = bmesh.new()
    bm_tapered_prism(bm_g, (0.0, 0.0, 3.26), 0.09, 0.02, 0.30, segs=6)
    new_mesh_obj("PharosCrown", bm_g, mats["mat_gold"])
    finalize_and_export("env_egypt_lighthouse.glb")


def build_egypt_village(mats):
    bm_s = bmesh.new()
    bm_stepped_plinth(bm_s, (0.0, 0.0, 0.0), 2.75, 2.25, steps=1, step_h=0.14)
    bm_v = bmesh.new()
    # Multi-tier mudbrick houses with flat parapets, courtyard wall & windcatcher
    houses = [
        (-0.68, -0.28, 1.02, 0.88, 0.74),
        (0.62, 0.22, 0.92, 0.82, 0.62),
        (0.54, -0.52, 0.74, 0.66, 0.52),
    ]
    for cx, cy, w, d, h in houses:
        bm_box(bm_s, (cx, cy, 0.14 + h * 0.5), (w, d, h))
        bm_box(bm_s, (cx, cy, 0.14 + h + 0.045), (w + 0.09, d + 0.09, 0.09))
        # Arched street doorway & upper recessed windows
        bm_box(bm_v, (cx, cy + d * 0.48, 0.34), (0.24, 0.08, 0.36))
        bm_box(bm_v, (cx - w * 0.24, cy + d * 0.48, 0.14 + h * 0.72), (0.12, 0.06, 0.16))
        bm_box(bm_v, (cx + w * 0.24, cy + d * 0.48, 0.14 + h * 0.72), (0.12, 0.06, 0.16))
    # Rooftop windcatcher cowl + 2 granary mudbrick domes
    bm_box(bm_s, (-0.72, -0.34, 1.08), (0.36, 0.32, 0.34))
    bm_dome(bm_s, (-0.54, -0.18, 0.94), 0.28, 0.28, 0.24)
    bm_dome(bm_s, (0.58, 0.22, 0.82), 0.26, 0.26, 0.22)
    add_bevel(new_mesh_obj("EgyptVillageMudbrick", bm_s, mats["mat_mudbrick"]), 0.02, 1)
    new_mesh_obj("EgyptVillageDarkOpenings", bm_v, mats["mat_dark_arch"])

    bm_l = bmesh.new()
    # Courtyard limestone colonnade & corner stairs
    for px in (-0.25, 0.05, 0.35):
        bm_fluted_column(bm_l, (px, 0.54, 0.14), 0.05, 0.48, flutes=8)
    for si in range(4):
        bm_box(bm_l, (-0.10, -0.14 - si * 0.14, 0.18 + si * 0.10), (0.24, 0.14, 0.10))
    add_bevel(new_mesh_obj("EgyptVillageLimestone", bm_l, mats["mat_limestone"]), 0.015, 1)

    bm_w = bmesh.new()
    # Roof beam ends jutting through adobe + market pergola
    for z in (0.64, 0.56):
        for bx in (-0.98, -0.68, -0.38):
            bm_box(bm_w, (bx, -0.28, z), (0.07, 1.02, 0.07))
    bm_box(bm_w, (0.05, 0.56, 0.64), (1.02, 0.46, 0.06))
    new_mesh_obj("EgyptVillageWood", bm_w, mats["mat_wood"])

    bm_t = bmesh.new()
    bm_box(bm_t, (0.05, 0.56, 0.68), (0.98, 0.42, 0.04))
    new_mesh_obj("EgyptVillageTurquoiseCanopy", bm_t, mats["mat_turquoise"])

    bm_c = bmesh.new()
    bm_box(bm_c, (-0.18, 0.54, 0.68), (0.34, 0.38, 0.05))
    new_mesh_obj("EgyptVillageAwning", bm_c, mats["mat_terracotta"])

    bm_g = bmesh.new()
    bm_box(bm_g, (-0.68, 0.17, 0.66), (0.14, 0.04, 0.14))
    bm_box(bm_g, (0.62, 0.64, 0.56), (0.14, 0.04, 0.14))
    new_mesh_obj("EgyptVillageGlow", bm_g, mats["mat_window_glow"])
    finalize_and_export("env_egypt_village.glb")


# =============================================================================
# 3. IMPERIAL ROME (4 kits)
# =============================================================================

def build_rome_aqueduct(mats):
    # Pont du Gard 2-tier grand Roman arched aqueduct with cutwaters, true semicircular arch bays & terracotta water conduit
    bm_tr = bmesh.new()
    bm_v = bmesh.new()
    bm_stepped_plinth(bm_tr, (0.0, 0.0, 0.0), 3.65, 0.88, steps=1, step_h=0.14)
    # Tier 1: 3 bold wide semicircular Roman arches
    for bx in (-1.04, 0.0, 1.04):
        bm_arch_bay(bm_tr, bm_v, (bx, 0.0, 0.14), 0.0, 1.04, 0.50, 0.92, pier_w=0.17, arch_segs=7)
    # Strong middle belt cornice separating tiers
    bm_box(bm_tr, (0.0, 0.0, 1.08), (3.42, 0.58, 0.11))
    # Tier 2: 5 crisp upper arches aligned over the lower span
    for i in range(5):
        ux = -1.24 + i * 0.62
        bm_arch_bay(bm_tr, bm_v, (ux, 0.0, 1.13), 0.0, 0.62, 0.42, 0.64, pier_w=0.105, arch_segs=6)
    # Upper attic specus channel walls
    bm_box(bm_tr, (0.0, 0.17, 1.84), (3.32, 0.09, 0.16))
    bm_box(bm_tr, (0.0, -0.17, 1.84), (3.32, 0.09, 0.16))
    add_bevel(new_mesh_obj("RomeAqueductTravertine", bm_tr, mats["mat_travertine"]), 0.015, 1)
    new_mesh_obj("RomeAqueductVoid", bm_v, mats["mat_dark_arch"])

    bm_st = bmesh.new()
    # Heavy stone triangular cutwater buttresses at lower pier bases
    for px in (-1.56, -0.52, 0.52, 1.56):
        bm_tapered_prism(bm_st, (px, 0.0, 0.14), 0.28, 0.18, 0.46, segs=4, rot_z=math.pi * 0.25, sx=0.75, sy=1.35)
    add_bevel(new_mesh_obj("RomeAqueductPiers", bm_st, mats["mat_stone"]), 0.02, 1)

    bm_t = bmesh.new()
    bm_box(bm_t, (0.0, 0.0, 1.79), (3.30, 0.24, 0.06))  # Hydraulic terracotta water trough lining
    new_mesh_obj("RomeAqueductWaterBed", bm_t, mats["mat_terracotta"])

    bm_b = bmesh.new()
    for bx in (-1.04, 0.0, 1.04):
        bm_box(bm_b, (bx, 0.26, 0.96), (0.14, 0.04, 0.14))  # Bronze keystone medallions
        bm_box(bm_b, (bx, -0.26, 0.96), (0.14, 0.04, 0.14))
    new_mesh_obj("RomeAqueductBronze", bm_b, mats["mat_bronze"])
    finalize_and_export("env_rome_aqueduct.glb")


def build_rome_colosseum(mats):
    # Flavian Amphitheater with true 16-bay curved travertine arcades, broken cutaway wall, cavea steps & hypogeum arena
    bm_st = bmesh.new()
    bm_tapered_prism(bm_st, (0.0, 0.0, 0.0), 1.78, 1.72, 0.14, segs=16, sx=1.18, sy=0.92)
    add_bevel(new_mesh_obj("RomeColosseumPodium", bm_st, mats["mat_stone"]), 0.02, 1)

    bm_tr = bmesh.new()
    bm_v = bmesh.new()
    n_bays = 16
    rx, ry = 1.50 * 1.16, 1.50 * 0.90
    bay_chord = (math.tau * 1.50) / float(n_bays)
    for bi in range(n_bays):
        ang = (bi + 0.5) * math.tau / float(n_bays)
        sin_a = math.sin(ang)
        # Authentic broken wall silhouette: 2 stories front south, 3-4 stories north back
        stories = 3 if sin_a > -0.1 else 2
        if sin_a > 0.35:
            stories = 4
        bx = math.cos(ang) * rx
        by = math.sin(ang) * ry
        # Local X runs tangent along ellipse perimeter; local Y faces inward/outward
        yaw = math.atan2(math.sin(ang) * 0.90, math.cos(ang) * 1.16) + math.pi * 0.5
        for st in range(stories):
            sz = 0.14 + st * 0.38
            if st < 3:
                bm_arch_bay(bm_tr, bm_v, (bx, by, sz), yaw, bay_chord * 0.98, 0.22, 0.38, pier_w=0.105, arch_segs=5)
            else:
                _bm_oriented_box(bm_tr, (bx, by, sz + 0.19), (bay_chord * 0.98, 0.20, 0.38), yaw)
        # Engaged exterior Roman half-column buttress between bays
        ang_p = bi * math.tau / float(n_bays)
        px = math.cos(ang_p) * rx * 1.03
        py = math.sin(ang_p) * ry * 1.03
        h_p = stories * 0.38
        bm_tapered_prism(bm_tr, (px, py, 0.14), 0.075, 0.068, h_p, segs=6)
    add_bevel(new_mesh_obj("RomeColosseumTravertine", bm_tr, mats["mat_travertine"]), 0.012, 1)
    new_mesh_obj("RomeColosseumArchVoid", bm_v, mats["mat_dark_arch"])

    bm_m = bmesh.new()
    # Concentric HOLLOW annular marble cavea seating bowls descending toward sunken sandy arena!
    cavea_tiers = [
        (1.08, 1.30, 0.14, 0.56),
        (0.95, 1.12, 0.14, 0.40),
        (0.84, 0.98, 0.14, 0.27),
    ]
    n_c = 18
    for r_in, r_out, z0, h_c in cavea_tiers:
        for ci in range(n_c):
            ang = (ci + 0.5) * math.tau / float(n_c)
            yaw_c = math.atan2(math.sin(ang) * 0.90, math.cos(ang) * 1.16) + math.pi * 0.5
            r_mid = 0.5 * (r_in + r_out)
            thick = (r_out - r_in) * 1.05
            chord_c = (math.tau * r_mid * 1.06) / float(n_c)
            cx = math.cos(ang) * r_mid * 1.16
            cy = math.sin(ang) * r_mid * 0.90
            _bm_oriented_box(bm_m, (cx, cy, z0 + h_c * 0.5), (chord_c, thick, h_c), yaw_c)
    add_bevel(new_mesh_obj("RomeColosseumCavea", bm_m, mats["mat_marble"]), 0.012, 1)

    bm_a = bmesh.new()
    # Visible sunken sandy oval arena floor & hypogeum brick corridor walls at center!
    bm_tapered_prism(bm_a, (0.0, 0.0, 0.14), 0.86, 0.86, 0.09, segs=16, sx=1.16, sy=0.90)
    new_mesh_obj("RomeColosseumArenaFloor", bm_a, mats["mat_sand"])

    bm_br = bmesh.new()
    bm_box(bm_br, (0.0, 0.0, 0.25), (1.34, 0.09, 0.09))
    bm_box(bm_br, (0.0, 0.0, 0.25), (0.09, 0.86, 0.09))
    bm_box(bm_br, (0.0, 0.34, 0.25), (0.98, 0.07, 0.08))
    bm_box(bm_br, (0.0, -0.34, 0.25), (0.98, 0.07, 0.08))
    new_mesh_obj("RomeColosseumHypogeum", bm_br, mats["mat_brick"])

    bm_b = bmesh.new()
    # Attic bronze clipeus shields & gold velarium masts on high north wall
    for bi in range(n_bays):
        ang = (bi + 0.5) * math.tau / float(n_bays)
        if math.sin(ang) > 0.35:
            bx = math.cos(ang) * (rx + 0.09)
            by = math.sin(ang) * (ry + 0.09)
            bm_box(bm_b, (bx, by, 1.48), (0.14, 0.14, 0.14))
    new_mesh_obj("RomeColosseumShields", bm_b, mats["mat_bronze"])

    bm_g = bmesh.new()
    for i in range(10):
        a = i * math.tau / 10.0
        if math.sin(a) > 0.25:
            bm_tapered_prism(bm_g, (math.cos(a) * rx * 1.02, math.sin(a) * ry * 1.02, 1.56), 0.028, 0.018, 0.34, segs=6)
    new_mesh_obj("RomeColosseumMasts", bm_g, mats["mat_gold"])

    bm_bn = bmesh.new()
    for bi in range(0, n_bays, 2):
        ang = (bi + 0.5) * math.tau / float(n_bays)
        if math.sin(ang) > -0.1:
            bx = math.cos(ang) * (rx + 0.08)
            by = math.sin(ang) * (ry + 0.08)
            yaw = math.atan2(math.sin(ang) * 0.90, math.cos(ang) * 1.16) + math.pi * 0.5
            _bm_oriented_box(bm_bn, (bx, by, 1.06), (0.18, 0.04, 0.34), yaw)
    new_mesh_obj("RomeColosseumBanners", bm_bn, mats["mat_banner"])
    finalize_and_export("env_rome_colosseum.glb")


def build_rome_temple(mats):
    # Grand Capitoline Hexastyle Roman Temple with stepped podium stairs, 6 fluted front columns, bronze doors & terracotta roof
    bm_st = bmesh.new()
    bm_stepped_plinth(bm_st, (0.0, -0.05, 0.0), 2.38, 2.86, steps=2, step_h=0.14)
    # Grand sweeping front stair treads (+Y approach)
    for si in range(5):
        bm_box(bm_st, (0.0, 1.38 + si * 0.10, 0.03 + (4 - si) * 0.055), (1.58, 0.12, 0.06))
    add_bevel(new_mesh_obj("RomeTemplePodium", bm_st, mats["mat_stone"]), 0.018, 1)

    bm_m = bmesh.new()
    # Hexastyle fluted front colonnade (6 columns) + flank half-columns + cella portico cornice
    for cx in (-0.85, -0.51, -0.17, 0.17, 0.51, 0.85):
        bm_fluted_column(bm_m, (cx, 1.12, 0.28), 0.082, 0.98, flutes=12)
    for cy in (-1.02, -0.44, 0.14, 0.68):
        for cx in (-0.90, 0.90):
            bm_fluted_column(bm_m, (cx, cy, 0.28), 0.075, 0.98, flutes=10)
    # Recessed architrave & dentil cornice under pediment
    bm_box(bm_m, (0.0, 0.06, 1.32), (2.06, 2.48, 0.14))
    bm_box(bm_m, (0.0, -0.28, 1.24), (1.72, 1.56, 0.10))
    # Pediment stone tympanum triangle + interior glowing altar alcove frame
    bm_gable_roof(bm_m, (0.0, 0.06, 0.0), 2.02, 2.44, 1.38, 0.44, axis="y")
    add_bevel(new_mesh_obj("RomeTempleMarble", bm_m, mats["mat_marble"]), 0.015, 1)

    bm_tr = bmesh.new()
    bm_box(bm_tr, (0.0, -0.32, 0.78), (1.60, 1.48, 0.98))  # Warm travertine cella core
    add_bevel(new_mesh_obj("RomeTempleTravertineCella", bm_tr, mats["mat_travertine"]), 0.02, 1)

    bm_v = bmesh.new()
    bm_box(bm_v, (0.0, 0.44, 0.72), (0.62, 0.10, 0.86))  # Deep cella vestibule shadow
    new_mesh_obj("RomeTempleVoid", bm_v, mats["mat_dark_arch"])

    bm_b = bmesh.new()
    bm_box(bm_b, (0.0, 0.46, 0.70), (0.48, 0.06, 0.78))  # Embossed bronze cella doors
    new_mesh_obj("RomeTempleBronzeDoors", bm_b, mats["mat_bronze"])

    bm_r = bmesh.new()
    # Overhanging terracotta roof tiles + ridge cap beam
    bm_gable_roof(bm_r, (0.0, 0.06, 0.0), 2.22, 2.62, 1.42, 0.50, axis="y")
    bm_box(bm_r, (0.0, 0.06, 1.92), (0.14, 2.66, 0.09))
    add_bevel(new_mesh_obj("RomeTempleTerracotta", bm_r, mats["mat_terracotta"]), 0.015, 1)

    bm_g = bmesh.new()
    bm_tapered_prism(bm_g, (0.0, 1.32, 1.95), 0.12, 0.025, 0.28, segs=6)  # Apex eagle acroterion
    bm_tapered_prism(bm_g, (-1.04, 1.32, 1.46), 0.06, 0.02, 0.18, segs=6)
    bm_tapered_prism(bm_g, (1.04, 1.32, 1.46), 0.06, 0.02, 0.18, segs=6)
    bm_box(bm_g, (0.0, 1.31, 1.56), (0.28, 0.05, 0.20))  # Tympanum gold eagle crest
    new_mesh_obj("RomeTempleGold", bm_g, mats["mat_gold"])
    finalize_and_export("env_rome_temple.glb")


def build_rome_villa(mats):
    # Imperial Roman Peristyle Villa: travertine podium, red Roman brick & travertine wings, colonnade, turquoise impluvium & terracotta roofs
    bm_tr = bmesh.new()
    bm_v = bmesh.new()
    bm_stepped_plinth(bm_tr, (0.0, 0.0, 0.0), 2.78, 2.38, steps=1, step_h=0.16)
    # Main rear hall + side arcade loggia wings + corner belvedere lookout
    bm_box(bm_tr, (0.0, -0.48, 0.56), (2.24, 0.84, 0.80))
    bm_arch_bay(bm_tr, bm_v, (-0.54, 0.02, 0.16), 0.0, 0.54, 0.22, 0.64, pier_w=0.10, arch_segs=5)
    bm_arch_bay(bm_tr, bm_v, (0.0, 0.02, 0.16), 0.0, 0.54, 0.22, 0.64, pier_w=0.10, arch_segs=5)
    bm_arch_bay(bm_tr, bm_v, (0.54, 0.02, 0.16), 0.0, 0.54, 0.22, 0.64, pier_w=0.10, arch_segs=5)
    bm_box(bm_tr, (0.64, -0.54, 1.12), (0.64, 0.64, 0.44))  # Belvedere attic
    add_bevel(new_mesh_obj("RomeVillaTravertine", bm_tr, mats["mat_travertine"]), 0.015, 1)
    new_mesh_obj("RomeVillaArchesVoid", bm_v, mats["mat_dark_arch"])

    bm_br = bmesh.new()
    # Warm Roman opus latericium brick side wings
    bm_box(bm_br, (-0.82, 0.42, 0.48), (0.62, 0.94, 0.64))
    bm_box(bm_br, (0.82, 0.42, 0.48), (0.62, 0.94, 0.64))
    bm_box(bm_br, (0.0, 0.96, 0.24), (1.12, 0.16, 0.24))  # Atrium garden parapet wall
    add_bevel(new_mesh_obj("RomeVillaBrick", bm_br, mats["mat_brick"]), 0.018, 1)

    bm_m = bmesh.new()
    # Peristyle courtyard colonnade framing the impluvium
    for px in (-0.38, 0.38):
        for py in (0.34, 0.72):
            bm_fluted_column(bm_m, (px, py, 0.16), 0.055, 0.56, flutes=8)
    add_bevel(new_mesh_obj("RomeVillaMarbleCols", bm_m, mats["mat_marble"]), 0.012, 1)

    bm_t = bmesh.new()
    bm_box(bm_t, (0.0, 0.52, 0.18), (0.52, 0.42, 0.06))  # Shimmering impluvium water basin
    new_mesh_obj("RomeVillaImpluvium", bm_t, mats["mat_turquoise"])

    bm_r = bmesh.new()
    bm_gable_roof(bm_r, (0.0, -0.48, 0.0), 2.38, 0.98, 0.96, 0.38, axis="x")
    bm_gable_roof(bm_r, (-0.82, 0.42, 0.0), 0.76, 1.08, 0.80, 0.28, axis="y")
    bm_gable_roof(bm_r, (0.82, 0.42, 0.0), 0.76, 1.08, 0.80, 0.28, axis="y")
    bm_tapered_prism(bm_r, (0.64, -0.54, 1.34), 0.52, 0.05, 0.30, segs=4, rot_z=math.pi * 0.25)
    add_bevel(new_mesh_obj("RomeVillaTerracotta", bm_r, mats["mat_terracotta"]), 0.015, 1)

    bm_g = bmesh.new()
    bm_box(bm_g, (-0.82, 0.42, 0.56), (0.20, 0.96, 0.14))
    bm_box(bm_g, (0.82, 0.42, 0.56), (0.20, 0.96, 0.14))
    new_mesh_obj("RomeVillaGlow", bm_g, mats["mat_window_glow"])

    bm_b = bmesh.new()
    bm_box(bm_b, (0.0, 0.97, 0.32), (0.34, 0.18, 0.36))
    new_mesh_obj("RomeVillaBronzeGate", bm_b, mats["mat_bronze"])
    finalize_and_export("env_rome_villa.glb")


# =============================================================================
# 4. MEDIEVAL BOHEMIA & EUROPE (4 kits)
# =============================================================================

def build_medieval_castle(mats):
    bm_s = bmesh.new()
    bm_v = bmesh.new()
    bm_stepped_plinth(bm_s, (0.0, 0.0, 0.0), 2.86, 2.56, steps=1, step_h=0.22)
    # Gatehouse front curtain with true Gothic arch bay & crenellations
    bm_arch_bay(bm_s, bm_v, (0.0, 0.80, 0.22), 0.0, 0.76, 0.44, 0.84, pier_w=0.16, arch_segs=5)
    bm_box(bm_s, (-0.64, 0.78, 0.64), (0.62, 0.38, 0.84))
    bm_box(bm_s, (0.64, 0.78, 0.64), (0.62, 0.38, 0.84))
    bm_box(bm_s, (0.0, -0.78, 0.64), (2.15, 0.42, 0.84))
    bm_box(bm_s, (-0.88, 0.0, 0.64), (0.36, 1.56, 0.84))
    bm_box(bm_s, (0.88, 0.0, 0.64), (0.36, 1.56, 0.84))
    bm_crenellations(bm_s, (0.0, 0.78, 1.06), 1.80, 0.30, 0.0, count=6, rot_z=0.0)
    bm_crenellations(bm_s, (0.0, -0.78, 1.06), 1.80, 0.30, 0.0, count=6, rot_z=0.0)
    # Central Bergfried keep tower with corbelled machicolation parapet
    bm_box(bm_s, (0.0, -0.22, 1.08), (0.88, 0.88, 1.72))
    bm_box(bm_s, (0.0, -0.22, 1.90), (1.02, 1.02, 0.14))
    bm_crenellations(bm_s, (0.0, 0.22, 1.97), 0.94, 0.14, 0.0, count=4, rot_z=0.0)
    bm_crenellations(bm_s, (0.0, -0.66, 1.97), 0.94, 0.14, 0.0, count=4, rot_z=0.0)
    # 4 corner watch turrets
    for tx in (-0.95, 0.95):
        for ty in (-0.82, 0.82):
            bm_tapered_prism(bm_s, (tx, ty, 0.22), 0.27, 0.24, 1.02, segs=8)
            bm_tapered_prism(bm_s, (tx, ty, 1.24), 0.31, 0.31, 0.12, segs=8)
    add_bevel(new_mesh_obj("MedievalCastleStone", bm_s, mats["mat_stone"]), 0.02, 1)
    new_mesh_obj("MedievalCastleGateVoid", bm_v, mats["mat_dark_arch"])

    bm_r = bmesh.new()
    bm_tapered_prism(bm_r, (0.0, -0.22, 1.97), 0.64, 0.04, 0.72, segs=4, rot_z=math.pi * 0.25)
    for tx in (-0.95, 0.95):
        for ty in (-0.82, 0.82):
            bm_tapered_prism(bm_r, (tx, ty, 1.36), 0.32, 0.02, 0.46, segs=8)
    add_bevel(new_mesh_obj("MedievalCastleRoofs", bm_r, mats["mat_slate"]), 0.02, 1)

    bm_bn = bmesh.new()
    bm_box(bm_bn, (0.0, 0.32, 1.46), (0.28, 0.04, 0.48))
    new_mesh_obj("MedievalCastleBanner", bm_bn, mats["mat_banner"])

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
    bm_v = bmesh.new()
    bm_tapered_prism(bm_s, (0.0, 0.0, 0.0), 1.98, 1.68, 0.48, segs=5, rot_z=0.15)  # Star bastion base
    bm_tapered_prism(bm_s, (0.0, 0.0, 0.48), 1.50, 1.40, 0.48, segs=5, rot_z=0.15)
    bm_arch_bay(bm_s, bm_v, (0.0, 1.02, 0.48), 0.0, 0.64, 0.30, 0.56, pier_w=0.14, arch_segs=5)
    bm_box(bm_s, (-0.36, -0.22, 1.06), (0.76, 0.66, 0.46))  # Powder magazine / keep
    bm_tapered_prism(bm_s, (0.58, 0.26, 0.96), 0.26, 0.21, 0.56, segs=8)  # Watch bastion
    add_bevel(new_mesh_obj("PirateFortStone", bm_s, mats["mat_sandstone"]), 0.02, 1)
    new_mesh_obj("PirateFortArchVoid", bm_v, mats["mat_dark_arch"])

    bm_r = bmesh.new()
    bm_gable_roof(bm_r, (-0.36, -0.22, 0.0), 0.88, 0.76, 1.29, 0.28, axis="x")
    bm_tapered_prism(bm_r, (0.58, 0.26, 1.52), 0.26, 0.02, 0.28, segs=8)
    add_bevel(new_mesh_obj("PirateFortRoof", bm_r, mats["mat_terracotta"]), 0.02, 1)

    bm_c = bmesh.new()
    for a_i in range(5):
        a = a_i * math.tau / 5.0 + 0.15
        bm_tapered_prism(bm_c, (math.cos(a) * 1.40, math.sin(a) * 1.40, 0.88), 0.06, 0.04, 0.32, segs=6)
    new_mesh_obj("PirateFortCannons", bm_c, mats["mat_bronze"])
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
    bm_stepped_plinth(bm_b, (0.0, 0.0, 0.0), 1.72, 1.72, steps=1, step_h=0.14)
    # Art Deco 1920s stepped limestone/travertine skyscraper with setback terraces
    bm_box(bm_b, (0.0, 0.0, 0.72), (1.44, 1.44, 1.26))
    bm_box(bm_b, (0.0, 0.0, 1.68), (1.10, 1.10, 0.84))
    bm_box(bm_b, (0.0, 0.0, 2.30), (0.74, 0.74, 0.50))
    # Vertical Art Deco fluted limestone pilasters
    for px in (-0.54, 0.0, 0.54):
        bm_box(bm_b, (px, 0.74, 0.72), (0.11, 0.09, 1.26))
        bm_box(bm_b, (px, -0.74, 0.72), (0.11, 0.09, 1.26))
    add_bevel(new_mesh_obj("ChicagoTowerMasonry", bm_b, mats["mat_travertine"]), 0.02, 1)

    bm_sl = bmesh.new()
    bm_box(bm_sl, (0.0, 0.0, 1.35), (1.48, 1.48, 0.07))
    bm_box(bm_sl, (0.0, 0.0, 2.08), (1.14, 1.14, 0.07))
    new_mesh_obj("ChicagoTowerSlateTrim", bm_sl, mats["mat_slate"])

    bm_g = bmesh.new()
    bm_tapered_prism(bm_g, (0.0, 0.0, 2.55), 0.36, 0.08, 0.56, segs=4, rot_z=math.pi * 0.25)
    bm_box(bm_g, (0.0, 0.0, 3.12), (0.06, 0.06, 0.42))
    new_mesh_obj("ChicagoTowerSpire", bm_g, mats["mat_gold"])

    bm_w = bmesh.new()
    for fz in (0.44, 0.80, 1.12, 1.54, 1.88, 2.26):
        w = 1.46 if fz < 1.30 else (1.12 if fz < 2.05 else 0.76)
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
