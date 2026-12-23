"""Headless Blender 5.3 generator for 13 distinct Imperial Roman architectural
archetypes in LIALO (`assets/models/env_kits/rome/*.glb`).

Every archetype has its own silhouette, classical proportions, arches/domes/colonnades,
semantic Woodcut Renaissance material slots (`mat_travertine`, `mat_marble`, `mat_brick`,
`mat_terracotta`, `mat_stone`, `mat_bronze`, `mat_gold`, `mat_banner`, `mat_dark_arch`,
`mat_window_glow`, `mat_turquoise`, `mat_wood`, `mat_sand`), UV coordinates, and an
embedded -0.18 base skirt for slope-safe terrain grounding.

Run:
  "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" --background --python tools/blender_build_rome_architecture_kit.py
"""

import bpy
import bmesh
import math
import os
from mathutils import Vector, Matrix

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
REPO_ROOT = os.path.abspath(os.path.join(SCRIPT_DIR, ".."))
OUT_DIR = os.path.join(REPO_ROOT, "assets", "models", "env_kits", "rome")

MAT_SPECS = {
    "mat_travertine": ((0.84, 0.78, 0.67, 1.0), 0.78, 0.02),
    "mat_marble": ((0.90, 0.87, 0.82, 1.0), 0.62, 0.04),
    "mat_brick": ((0.56, 0.28, 0.20, 1.0), 0.85, 0.02),
    "mat_terracotta": ((0.70, 0.28, 0.16, 1.0), 0.78, 0.02),
    "mat_stone": ((0.64, 0.60, 0.54, 1.0), 0.86, 0.02),
    "mat_wood": ((0.30, 0.20, 0.12, 1.0), 0.84, 0.02),
    "mat_bronze": ((0.50, 0.34, 0.17, 1.0), 0.38, 0.76),
    "mat_gold": ((0.90, 0.70, 0.24, 1.0), 0.30, 0.84),
    "mat_banner": ((0.68, 0.13, 0.11, 1.0), 0.84, 0.0),
    "mat_dark_arch": ((0.07, 0.05, 0.04, 1.0), 0.96, 0.0),
    "mat_window_glow": ((0.98, 0.80, 0.38, 1.0), 0.30, 0.0),
    "mat_turquoise": ((0.14, 0.56, 0.58, 1.0), 0.45, 0.06),
    "mat_sand": ((0.82, 0.71, 0.48, 1.0), 0.92, 0.0),
    "mat_foliage": ((0.18, 0.36, 0.16, 1.0), 0.88, 0.0),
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


def new_mesh_obj(name, bm, mat):
    mesh = bpy.data.meshes.new(name + "_Mesh")
    bm.normal_update()
    bm.to_mesh(mesh)
    bm.free()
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
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(mat)
    return obj


def add_bevel(obj, width=0.018, segments=1):
    mod = obj.modifiers.new(name="Bevel", type="BEVEL")
    mod.width = width
    mod.segments = segments
    mod.limit_method = "ANGLE"
    mod.angle_limit = math.radians(32.0)
    mod.harden_normals = False
    return obj


def bm_box(bm, center, size, rot_z=0.0):
    cx, cy, cz = center
    sx, sy, sz = size
    mat = Matrix.Translation((cx, cy, cz)) @ Matrix.Rotation(rot_z, 4, "Z") @ Matrix.Diagonal((sx, sy, sz, 1.0))
    bmesh.ops.create_cube(bm, size=1.0, matrix=mat)


def _bm_oriented_box(bm, center, size, rot_z=0.0):
    bm_box(bm, center, size, rot_z=rot_z)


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
        return bm.verts.new(rot @ Vector((px, py, pz)) + c_off)

    if axis == "x":
        v0, v1, v2, v3 = mk(-hw, -hd, wall_h), mk(hw, -hd, wall_h), mk(hw, hd, wall_h), mk(-hw, hd, wall_h)
        p0, p1 = mk(-hw, 0.0, wall_h + peak_h), mk(hw, 0.0, wall_h + peak_h)
        bm.faces.new([v0, v1, p1, p0])
        bm.faces.new([v2, v3, p0, p1])
        bm.faces.new([v3, v0, p0])
        bm.faces.new([v1, v2, p1])
        bm.faces.new([v3, v2, v1, v0])
    else:
        v0, v1, v2, v3 = mk(-hw, -hd, wall_h), mk(hw, -hd, wall_h), mk(hw, hd, wall_h), mk(-hw, hd, wall_h)
        p0, p1 = mk(0.0, -hd, wall_h + peak_h), mk(0.0, hd, wall_h + peak_h)
        bm.faces.new([v0, v3, p1, p0])
        bm.faces.new([v1, v2, p1, p0])
        bm.faces.new([v0, v1, p0])
        bm.faces.new([v2, v3, p1])
        bm.faces.new([v3, v2, v1, v0])


def bm_dome(bm, center, rx, ry, rz, u_segs=16, v_segs=7):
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


def bm_fluted_column(bm, base_pos, radius, height, flutes=10):
    cx, cy, cz = base_pos
    bm_box(bm, (cx, cy, cz + 0.045), (radius * 2.5, radius * 2.5, 0.09))
    bm_tapered_prism(bm, (cx, cy, cz + 0.09), radius * 1.16, radius * 0.96, 0.06, segs=flutes)
    shaft_h = max(0.20, height - 0.25)
    bm_tapered_prism(bm, (cx, cy, cz + 0.15), radius * 0.96, radius * 0.84, shaft_h, segs=flutes)
    top_z = cz + 0.15 + shaft_h
    bm_tapered_prism(bm, (cx, cy, top_z), radius * 0.84, radius * 1.24, 0.06, segs=flutes)
    bm_box(bm, (cx, cy, top_z + 0.08), (radius * 2.5, radius * 2.5, 0.05))


def bm_arch_bay(bm_wall, bm_void, center, yaw, bay_w, depth, height, pier_w=0.14, arch_segs=6):
    cx, cy, cz = center
    rot = Matrix.Rotation(yaw, 3, "Z")
    c_vec = Vector((cx, cy, cz))

    def mk_box(bm, lx, ly, lz, sx, sy, sz):
        p = rot @ Vector((lx, ly, lz)) + c_vec
        mat = Matrix.Translation(p) @ Matrix.Rotation(yaw, 4, "Z") @ Matrix.Diagonal((sx, sy, sz, 1.0))
        bmesh.ops.create_cube(bm, size=1.0, matrix=mat)

    hw = bay_w * 0.5
    inner_hw = max(0.08, hw - pier_w)
    spring_z = height * 0.55
    arch_r = min(inner_hw, height - spring_z - 0.06)
    arch_r = max(0.06, arch_r)
    mk_box(bm_wall, -hw + pier_w * 0.5, 0.0, height * 0.5, pier_w, depth, height)
    mk_box(bm_wall, hw - pier_w * 0.5, 0.0, height * 0.5, pier_w, depth, height)
    top_h = max(0.05, height - (spring_z + arch_r))
    mk_box(bm_wall, 0.0, 0.0, height - top_h * 0.5, bay_w, depth, top_h)

    if bm_void is not None:
        mk_box(bm_void, 0.0, 0.0, spring_z * 0.5, inner_hw * 1.92, depth * 0.65, spring_z)
        for si in range(arch_segs):
            a0 = (si / float(arch_segs)) * math.pi
            a1 = ((si + 1) / float(arch_segs)) * math.pi
            am = 0.5 * (a0 + a1)
            seg_len = max(0.04, arch_r * (a1 - a0) * 1.08)
            lx = math.cos(am) * (arch_r * 0.65)
            lz = spring_z + math.sin(am) * (arch_r * 0.65)
            mk_box(bm_void, lx, 0.0, lz, seg_len, depth * 0.62, arch_r * 0.72)

    for si in range(arch_segs):
        a0 = (si / float(arch_segs)) * math.pi
        a1 = ((si + 1) / float(arch_segs)) * math.pi
        am = 0.5 * (a0 + a1)
        seg_w = max(0.05, (a1 - a0) * arch_r * 1.25)
        lx = math.cos(am) * (arch_r + 0.04)
        lz = spring_z + math.sin(am) * (arch_r + 0.04)
        p = rot @ Vector((lx, 0.0, lz)) + c_vec
        mat = (
            Matrix.Translation(p)
            @ Matrix.Rotation(yaw, 4, "Z")
            @ Matrix.Rotation(-(am - math.pi * 0.5), 4, "Y")
            @ Matrix.Diagonal((seg_w, depth * 1.02, 0.08, 1.0))
        )
        bmesh.ops.create_cube(bm_wall, size=1.0, matrix=mat)


def bm_crenellations(bm, start_pos, length, width, yaw, count=5):
    cx, cy, cz = start_pos
    rot = Matrix.Rotation(yaw, 3, "Z")
    c_vec = Vector((cx, cy, cz))
    step = length / max(1, count)
    for i in range(count):
        lx = -length * 0.5 + step * (i + 0.5)
        p = rot @ Vector((lx, 0.0, 0.08)) + c_vec
        mat = Matrix.Translation(p) @ Matrix.Rotation(yaw, 4, "Z") @ Matrix.Diagonal((step * 0.54, width, 0.16, 1.0))
        bmesh.ops.create_cube(bm, size=1.0, matrix=mat)


def bm_pitched_awning(bm, center, width, depth, z_high, z_low, thick=0.045):
    """Sloped canvas awning sloping downward along +Y (toward front of stall)."""
    cx, cy, _ = center
    hw = width * 0.5
    hd = depth * 0.5
    t = thick * 0.5
    # Top 4 verts, bottom 4 verts
    v = [
        bm.verts.new((cx - hw, cy - hd, z_high + t)),
        bm.verts.new((cx + hw, cy - hd, z_high + t)),
        bm.verts.new((cx + hw, cy + hd, z_low + t)),
        bm.verts.new((cx - hw, cy + hd, z_low + t)),
        bm.verts.new((cx - hw, cy - hd, z_high - t)),
        bm.verts.new((cx + hw, cy - hd, z_high - t)),
        bm.verts.new((cx + hw, cy + hd, z_low - t)),
        bm.verts.new((cx - hw, cy + hd, z_low - t)),
    ]
    bm.faces.new([v[0], v[1], v[2], v[3]])
    bm.faces.new([v[7], v[6], v[5], v[4]])
    bm.faces.new([v[0], v[4], v[5], v[1]])
    bm.faces.new([v[1], v[5], v[6], v[2]])
    bm.faces.new([v[2], v[6], v[7], v[3]])
    bm.faces.new([v[3], v[7], v[4], v[0]])


def bm_skirt_plinth(bm, w, d, h=0.22):
    bm_box(bm, (0.0, 0.0, -0.09), (w, d, h))


def bm_stepped_plinth(bm, center, w, d, steps=2, step_h=0.12):
    cx, cy, cz = center
    bm_skirt_plinth(bm, w * 1.04, d * 1.04, 0.22)
    for si in range(steps):
        shrink = si * 0.16
        bm_box(bm, (cx, cy, cz + si * step_h + step_h * 0.5), (w - shrink, d - shrink, step_h))


def finalize_and_export(filename):
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = bpy.data.objects[0]
    bpy.ops.object.convert(target="MESH")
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
    print("EXPORTED_ROME_GLB:", filename, os.path.getsize(out_path))


# 1. Colosseum Arena
def build_colosseum_arena(mats):
    bm_st = bmesh.new()
    bm_skirt_plinth(bm_st, 3.85, 3.05, 0.24)
    bm_tapered_prism(bm_st, (0.0, 0.0, 0.0), 1.82, 1.76, 0.14, segs=16, sx=1.18, sy=0.92)
    add_bevel(new_mesh_obj("ColosseumPodium", bm_st, mats["mat_stone"]), 0.02)

    bm_tr = bmesh.new()
    bm_v = bmesh.new()
    n_bays = 16
    rx, ry = 1.54 * 1.16, 1.54 * 0.90
    bay_chord = (math.tau * 1.54) / float(n_bays)
    for bi in range(n_bays):
        ang = (bi + 0.5) * math.tau / float(n_bays)
        sin_a = math.sin(ang)
        stories = 3 if sin_a > -0.1 else 2
        if sin_a > 0.35:
            stories = 4
        bx = math.cos(ang) * rx
        by = math.sin(ang) * ry
        yaw = math.atan2(math.sin(ang) * 0.90, math.cos(ang) * 1.16) + math.pi * 0.5
        for st in range(stories):
            sz = 0.14 + st * 0.38
            if st < 3:
                bm_arch_bay(bm_tr, bm_v, (bx, by, sz), yaw, bay_chord * 0.98, 0.22, 0.38, pier_w=0.105, arch_segs=5)
            else:
                _bm_oriented_box(bm_tr, (bx, by, sz + 0.19), (bay_chord * 0.98, 0.20, 0.38), yaw)
        ang_p = bi * math.tau / float(n_bays)
        px = math.cos(ang_p) * rx * 1.03
        py = math.sin(ang_p) * ry * 1.03
        bm_tapered_prism(bm_tr, (px, py, 0.14), 0.075, 0.068, stories * 0.38, segs=6)
    add_bevel(new_mesh_obj("ColosseumTravertine", bm_tr, mats["mat_travertine"]), 0.012)
    new_mesh_obj("ColosseumArchVoid", bm_v, mats["mat_dark_arch"])

    bm_m = bmesh.new()
    for r_in, r_out, z0, h_c in [(1.10, 1.32, 0.14, 0.56), (0.96, 1.14, 0.14, 0.40), (0.84, 0.98, 0.14, 0.27)]:
        for ci in range(18):
            ang = (ci + 0.5) * math.tau / 18.0
            yaw_c = math.atan2(math.sin(ang) * 0.90, math.cos(ang) * 1.16) + math.pi * 0.5
            r_mid = 0.5 * (r_in + r_out)
            cx, cy = math.cos(ang) * r_mid * 1.16, math.sin(ang) * r_mid * 0.90
            _bm_oriented_box(bm_m, (cx, cy, z0 + h_c * 0.5), ((math.tau * r_mid * 1.06) / 18.0, (r_out - r_in) * 1.05, h_c), yaw_c)
    add_bevel(new_mesh_obj("ColosseumCavea", bm_m, mats["mat_marble"]), 0.012)

    bm_a = bmesh.new()
    bm_tapered_prism(bm_a, (0.0, 0.0, 0.14), 0.88, 0.88, 0.09, segs=16, sx=1.16, sy=0.90)
    new_mesh_obj("ColosseumSand", bm_a, mats["mat_sand"])

    bm_br = bmesh.new()
    bm_box(bm_br, (0.0, 0.0, 0.25), (1.36, 0.09, 0.09))
    bm_box(bm_br, (0.0, 0.0, 0.25), (0.09, 0.86, 0.09))
    bm_box(bm_br, (0.0, 0.34, 0.25), (0.98, 0.07, 0.08))
    bm_box(bm_br, (0.0, -0.34, 0.25), (0.98, 0.07, 0.08))
    new_mesh_obj("ColosseumHypogeum", bm_br, mats["mat_brick"])

    bm_g = bmesh.new()
    for i in range(10):
        a = i * math.tau / 10.0
        if math.sin(a) > 0.25:
            bm_tapered_prism(bm_g, (math.cos(a) * rx * 1.02, math.sin(a) * ry * 1.02, 1.56), 0.03, 0.018, 0.34, segs=6)
    new_mesh_obj("ColosseumMasts", bm_g, mats["mat_gold"])

    bm_bn = bmesh.new()
    for bi in range(0, n_bays, 2):
        ang = (bi + 0.5) * math.tau / float(n_bays)
        if math.sin(ang) > -0.1:
            yaw = math.atan2(math.sin(ang) * 0.90, math.cos(ang) * 1.16) + math.pi * 0.5
            _bm_oriented_box(bm_bn, (math.cos(ang) * (rx + 0.08), math.sin(ang) * (ry + 0.08), 1.06), (0.18, 0.04, 0.34), yaw)
    new_mesh_obj("ColosseumBanners", bm_bn, mats["mat_banner"])
    finalize_and_export("rome_colosseum_arena.glb")


# 2. Capitoline Temple
def build_capitoline_temple(mats):
    bm_st = bmesh.new()
    bm_stepped_plinth(bm_st, (0.0, -0.05, 0.0), 2.45, 2.95, steps=2, step_h=0.14)
    for si in range(5):
        bm_box(bm_st, (0.0, 1.40 + si * 0.10, 0.03 + (4 - si) * 0.055), (1.62, 0.12, 0.06))
    add_bevel(new_mesh_obj("TemplePodium", bm_st, mats["mat_stone"]), 0.018)

    bm_m = bmesh.new()
    for cx in (-0.85, -0.51, -0.17, 0.17, 0.51, 0.85):
        bm_fluted_column(bm_m, (cx, 1.14, 0.28), 0.082, 1.02, flutes=12)
    for cy in (-1.04, -0.44, 0.14, 0.68):
        for cx in (-0.90, 0.90):
            bm_fluted_column(bm_m, (cx, cy, 0.28), 0.075, 1.02, flutes=10)
    bm_box(bm_m, (0.0, 0.06, 1.36), (2.10, 2.52, 0.14))
    bm_gable_roof(bm_m, (0.0, 0.06, 0.0), 2.06, 2.48, 1.42, 0.46, axis="y")
    add_bevel(new_mesh_obj("TempleMarble", bm_m, mats["mat_marble"]), 0.015)

    bm_tr = bmesh.new()
    bm_box(bm_tr, (0.0, -0.34, 0.80), (1.62, 1.50, 1.04))
    add_bevel(new_mesh_obj("TempleCella", bm_tr, mats["mat_travertine"]), 0.02)

    bm_v = bmesh.new()
    bm_box(bm_v, (0.0, 0.44, 0.74), (0.64, 0.10, 0.88))
    new_mesh_obj("TempleVoid", bm_v, mats["mat_dark_arch"])

    bm_b = bmesh.new()
    bm_box(bm_b, (0.0, 0.46, 0.72), (0.48, 0.06, 0.80))
    new_mesh_obj("TempleBronzeDoors", bm_b, mats["mat_bronze"])

    bm_r = bmesh.new()
    bm_gable_roof(bm_r, (0.0, 0.06, 0.0), 2.26, 2.68, 1.46, 0.52, axis="y")
    bm_box(bm_r, (0.0, 0.06, 1.98), (0.14, 2.70, 0.09))
    add_bevel(new_mesh_obj("TempleTerracotta", bm_r, mats["mat_terracotta"]), 0.015)

    bm_g = bmesh.new()
    bm_tapered_prism(bm_g, (0.0, 1.34, 2.02), 0.12, 0.025, 0.28, segs=6)
    bm_box(bm_g, (0.0, 1.33, 1.62), (0.30, 0.05, 0.20))
    new_mesh_obj("TempleGold", bm_g, mats["mat_gold"])
    finalize_and_export("rome_capitoline_temple.glb")


# 3. Pantheon Rotunda (balanced classical hemisphere, muted limestone/travertine attic)
def build_pantheon_rotunda(mats):
    bm_st = bmesh.new()
    bm_skirt_plinth(bm_st, 3.05, 3.25, 0.42)
    bm_stepped_plinth(bm_st, (0.0, 0.0, 0.0), 2.85, 3.05, steps=2, step_h=0.12)
    add_bevel(new_mesh_obj("PantheonPodium", bm_st, mats["mat_stone"]), 0.018)

    bm_br = bmesh.new()
    # Classical rotunda lower & mid drum (muted brick opus)
    bm_tapered_prism(bm_br, (0.0, -0.32, 0.24), 1.18, 1.17, 0.68, segs=24)
    bm_box(bm_br, (0.0, 0.56, 0.66), (1.34, 0.42, 0.84))  # Intermediate portico connector block
    add_bevel(new_mesh_obj("PantheonDrum", bm_br, mats["mat_brick"]), 0.015)

    bm_tr = bmesh.new()
    # Muted travertine upper attic drum + subtle cornice moldings (softens harsh red/white contrast)
    bm_tapered_prism(bm_tr, (0.0, -0.32, 0.92), 1.19, 1.18, 0.28, segs=24)
    bm_tapered_prism(bm_tr, (0.0, -0.32, 0.60), 1.21, 1.21, 0.06, segs=24)
    bm_tapered_prism(bm_tr, (0.0, -0.32, 0.91), 1.21, 1.21, 0.055, segs=24)
    bm_tapered_prism(bm_tr, (0.0, -0.32, 1.18), 1.23, 1.23, 0.08, segs=24)
    # Tight low stepped compression rings hugging the base of the dome
    for si in range(3):
        bm_tapered_prism(bm_tr, (0.0, -0.32, 1.26 + si * 0.065), 1.14 - si * 0.06, 1.10 - si * 0.06, 0.07, segs=24)
    # Proud classical hemispherical dome
    bm_dome(bm_tr, (0.0, -0.32, 1.40), 1.06, 1.06, 0.68, u_segs=24, v_segs=10)
    add_bevel(new_mesh_obj("PantheonDome", bm_tr, mats["mat_travertine"]), 0.014)

    bm_m = bmesh.new()
    # 6-column grand front portico + pediment
    for cx in (-0.64, -0.38, -0.13, 0.13, 0.38, 0.64):
        bm_fluted_column(bm_m, (cx, 1.18, 0.24), 0.068, 0.86, flutes=10)
    for cx in (-0.64, 0.64):
        bm_fluted_column(bm_m, (cx, 0.88, 0.24), 0.068, 0.86, flutes=10)
    bm_box(bm_m, (0.0, 0.96, 1.16), (1.52, 0.68, 0.13))
    bm_gable_roof(bm_m, (0.0, 0.96, 0.0), 1.50, 0.66, 1.22, 0.36, axis="y")
    add_bevel(new_mesh_obj("PantheonMarble", bm_m, mats["mat_marble"]), 0.014)

    bm_v = bmesh.new()
    bm_tapered_prism(bm_v, (0.0, -0.32, 2.04), 0.22, 0.22, 0.06, segs=16)
    bm_box(bm_v, (0.0, 0.78, 0.56), (0.48, 0.08, 0.66))
    new_mesh_obj("PantheonOculusVoid", bm_v, mats["mat_dark_arch"])

    bm_gl = bmesh.new()
    bm_tapered_prism(bm_gl, (0.0, -0.32, 2.06), 0.16, 0.16, 0.04, segs=14)
    new_mesh_obj("PantheonOculusGlow", bm_gl, mats["mat_window_glow"])

    bm_b = bmesh.new()
    bm_tapered_prism(bm_b, (0.0, -0.32, 2.03), 0.25, 0.24, 0.05, segs=16)
    bm_box(bm_b, (0.0, 0.80, 0.54), (0.38, 0.05, 0.60))
    new_mesh_obj("PantheonBronze", bm_b, mats["mat_bronze"])
    finalize_and_export("rome_pantheon_rotunda.glb")


# 4. Aqueduct Span
def build_aqueduct_span(mats):
    bm_tr = bmesh.new()
    bm_v = bmesh.new()
    bm_stepped_plinth(bm_tr, (0.0, 0.0, 0.0), 3.70, 0.90, steps=1, step_h=0.14)
    for bx in (-1.04, 0.0, 1.04):
        bm_arch_bay(bm_tr, bm_v, (bx, 0.0, 0.14), 0.0, 1.04, 0.50, 0.94, pier_w=0.17, arch_segs=7)
    bm_box(bm_tr, (0.0, 0.0, 1.10), (3.46, 0.60, 0.11))
    for i in range(5):
        ux = -1.24 + i * 0.62
        bm_arch_bay(bm_tr, bm_v, (ux, 0.0, 1.15), 0.0, 0.62, 0.42, 0.66, pier_w=0.105, arch_segs=6)
    bm_box(bm_tr, (0.0, 0.17, 1.88), (3.36, 0.09, 0.16))
    bm_box(bm_tr, (0.0, -0.17, 1.88), (3.36, 0.09, 0.16))
    add_bevel(new_mesh_obj("AqueductTravertine", bm_tr, mats["mat_travertine"]), 0.015)
    new_mesh_obj("AqueductVoid", bm_v, mats["mat_dark_arch"])

    bm_st = bmesh.new()
    for px in (-1.56, -0.52, 0.52, 1.56):
        # Deeper pier footings down to z=-0.55 so aqueduct seats cleanly on sloped hills
        bm_box(bm_st, (px, 0.0, -0.22), (0.34, 0.62, 0.68))
        bm_tapered_prism(bm_st, (px, 0.0, 0.14), 0.28, 0.18, 0.46, segs=4, rot_z=math.pi * 0.25, sx=0.75, sy=1.35)
    bm_box(bm_st, (0.0, 0.0, -0.32), (3.70, 0.90, 0.46))
    add_bevel(new_mesh_obj("AqueductPiers", bm_st, mats["mat_stone"]), 0.02)

    bm_t = bmesh.new()
    bm_box(bm_t, (0.0, 0.0, 1.82), (3.34, 0.24, 0.06))
    new_mesh_obj("AqueductWaterChannel", bm_t, mats["mat_turquoise"])

    bm_b = bmesh.new()
    for bx in (-1.04, 0.0, 1.04):
        bm_box(bm_b, (bx, 0.26, 0.98), (0.14, 0.04, 0.14))
        bm_box(bm_b, (bx, -0.26, 0.98), (0.14, 0.04, 0.14))
    new_mesh_obj("AqueductBronze", bm_b, mats["mat_bronze"])
    finalize_and_export("rome_aqueduct_span.glb")


# 5. Triumphal Arch (Constantine / Titus Triple Bay)
def build_triumphal_arch(mats):
    bm_m = bmesh.new()
    bm_v = bmesh.new()
    bm_stepped_plinth(bm_m, (0.0, 0.0, 0.0), 2.75, 1.25, steps=1, step_h=0.14)
    # Central tall arch + flanking smaller arches
    bm_arch_bay(bm_m, bm_v, (0.0, 0.0, 0.14), 0.0, 0.92, 0.62, 1.24, pier_w=0.17, arch_segs=7)
    bm_arch_bay(bm_m, bm_v, (-0.74, 0.0, 0.14), 0.0, 0.58, 0.60, 0.92, pier_w=0.14, arch_segs=5)
    bm_arch_bay(bm_m, bm_v, (0.74, 0.0, 0.14), 0.0, 0.58, 0.60, 0.92, pier_w=0.14, arch_segs=5)
    # 4 Free-standing Corinthian marble columns on plinths
    for cx in (-1.00, -0.45, 0.45, 1.00):
        for sy in (-0.36, 0.36):
            bm_box(bm_m, (cx, sy, 0.24), (0.18, 0.18, 0.20))
            bm_fluted_column(bm_m, (cx, sy, 0.34), 0.055, 0.94, flutes=8)
    # Entablature & heavy sculpted attic block
    bm_box(bm_m, (0.0, 0.0, 1.38), (2.34, 0.78, 0.14))
    bm_box(bm_m, (0.0, 0.0, 1.66), (2.16, 0.68, 0.44))
    bm_box(bm_m, (0.0, 0.0, 1.90), (2.28, 0.76, 0.08))
    add_bevel(new_mesh_obj("TriumphalMarble", bm_m, mats["mat_marble"]), 0.014)
    new_mesh_obj("TriumphalVoid", bm_v, mats["mat_dark_arch"])

    bm_g = bmesh.new()
    # Gilded quadriga triumphal chariot crown & flanking eagles
    bm_box(bm_g, (0.0, 0.0, 2.02), (0.58, 0.32, 0.16))
    for hx in (-0.22, -0.07, 0.07, 0.22):
        bm_tapered_prism(bm_g, (hx, 0.16, 2.04), 0.04, 0.025, 0.22, segs=6)
    for px in (-0.98, 0.98):
        bm_tapered_prism(bm_g, (px, 0.0, 1.94), 0.07, 0.02, 0.20, segs=6)
    new_mesh_obj("TriumphalGold", bm_g, mats["mat_gold"])

    bm_b = bmesh.new()
    bm_box(bm_b, (0.0, 0.36, 1.66), (1.06, 0.05, 0.26))  # Bronze dedicatory tablet
    bm_box(bm_b, (0.0, -0.36, 1.66), (1.06, 0.05, 0.26))
    new_mesh_obj("TriumphalBronze", bm_b, mats["mat_bronze"])
    finalize_and_export("rome_triumphal_arch.glb")


# 6. Forum Basilica & Curia
def build_forum_basilica(mats):
    bm_tr = bmesh.new()
    bm_v = bmesh.new()
    bm_stepped_plinth(bm_tr, (0.0, 0.0, 0.0), 3.15, 2.25, steps=2, step_h=0.11)
    # Lower side aisle arcades + central tall clerestory nave
    bm_box(bm_tr, (0.0, 0.0, 0.88), (2.36, 1.06, 1.32))
    for bx in (-0.82, -0.28, 0.28, 0.82):
        bm_arch_bay(bm_tr, bm_v, (bx, 0.72, 0.22), 0.0, 0.54, 0.32, 0.72, pier_w=0.09, arch_segs=5)
        bm_arch_bay(bm_tr, bm_v, (bx, -0.72, 0.22), 0.0, 0.54, 0.32, 0.72, pier_w=0.09, arch_segs=5)
    # Apse rotunda on east end
    bm_tapered_prism(bm_tr, (1.26, 0.0, 0.22), 0.52, 0.50, 0.88, segs=10)
    add_bevel(new_mesh_obj("BasilicaTravertine", bm_tr, mats["mat_travertine"]), 0.015)
    new_mesh_obj("BasilicaVoid", bm_v, mats["mat_dark_arch"])

    bm_m = bmesh.new()
    for cx in (-1.05, -0.52, 0.0, 0.52, 1.05):
        bm_fluted_column(bm_m, (cx, 0.94, 0.22), 0.055, 0.72, flutes=8)
    bm_box(bm_m, (0.0, 0.0, 1.56), (2.46, 1.14, 0.10))
    add_bevel(new_mesh_obj("BasilicaMarble", bm_m, mats["mat_marble"]), 0.012)

    bm_r = bmesh.new()
    bm_gable_roof(bm_r, (0.0, 0.0, 0.0), 2.52, 1.24, 1.60, 0.44, axis="x")
    bm_gable_roof(bm_r, (0.0, 0.72, 0.0), 2.38, 0.48, 0.94, 0.18, axis="x")
    bm_gable_roof(bm_r, (0.0, -0.72, 0.0), 2.38, 0.48, 0.94, 0.18, axis="x")
    bm_dome(bm_r, (1.26, 0.0, 1.10), 0.52, 0.52, 0.24, u_segs=10, v_segs=5)
    add_bevel(new_mesh_obj("BasilicaTerracotta", bm_r, mats["mat_terracotta"]), 0.015)

    bm_bn = bmesh.new()
    for bx in (-0.88, 0.88):
        bm_box(bm_bn, (bx, 0.98, 0.78), (0.16, 0.03, 0.46))
    new_mesh_obj("BasilicaBanners", bm_bn, mats["mat_banner"])
    finalize_and_export("rome_forum_basilica.glb")


# 7. Imperial Palatine Palace
def build_imperial_palace(mats):
    bm_tr = bmesh.new()
    bm_v = bmesh.new()
    bm_stepped_plinth(bm_tr, (0.0, 0.0, 0.0), 3.35, 2.75, steps=2, step_h=0.14)
    # Multi-wing Imperial palace complex wrapping a courtyard
    bm_box(bm_tr, (0.0, -0.68, 0.84), (2.75, 0.92, 1.12))
    bm_box(bm_tr, (-1.02, 0.24, 0.66), (0.72, 1.18, 0.76))
    bm_box(bm_tr, (1.02, 0.24, 0.66), (0.72, 1.18, 0.76))
    for bx in (-0.72, 0.0, 0.72):
        bm_arch_bay(bm_tr, bm_v, (bx, -0.18, 0.28), 0.0, 0.68, 0.24, 0.76, pier_w=0.10, arch_segs=5)
    # Upper Palatine belvedere pavilion
    bm_box(bm_tr, (0.0, -0.72, 1.56), (1.38, 0.64, 0.38))
    add_bevel(new_mesh_obj("PalaceTravertine", bm_tr, mats["mat_travertine"]), 0.015)
    new_mesh_obj("PalaceVoid", bm_v, mats["mat_dark_arch"])

    bm_m = bmesh.new()
    for cx in (-0.54, -0.18, 0.18, 0.54):
        bm_fluted_column(bm_m, (cx, 0.94, 0.28), 0.055, 0.68, flutes=8)
    bm_box(bm_m, (0.0, 0.94, 0.98), (1.38, 0.34, 0.10))
    add_bevel(new_mesh_obj("PalaceMarble", bm_m, mats["mat_marble"]), 0.014)

    bm_r = bmesh.new()
    bm_gable_roof(bm_r, (0.0, -0.68, 0.0), 2.88, 1.04, 1.40, 0.36, axis="x")
    bm_gable_roof(bm_r, (-1.02, 0.24, 0.0), 0.82, 1.28, 1.04, 0.26, axis="y")
    bm_gable_roof(bm_r, (1.02, 0.24, 0.0), 0.82, 1.28, 1.04, 0.26, axis="y")
    bm_tapered_prism(bm_r, (0.0, -0.72, 1.75), 0.82, 0.06, 0.32, segs=4, rot_z=math.pi * 0.25)
    add_bevel(new_mesh_obj("PalaceTerracotta", bm_r, mats["mat_terracotta"]), 0.015)

    bm_tq = bmesh.new()
    bm_box(bm_tq, (0.0, 0.32, 0.29), (0.86, 0.56, 0.06))  # Courtyard fountain pool
    new_mesh_obj("PalacePool", bm_tq, mats["mat_turquoise"])

    bm_g = bmesh.new()
    bm_tapered_prism(bm_g, (0.0, -0.72, 2.07), 0.07, 0.015, 0.20, segs=6)
    new_mesh_obj("PalaceGold", bm_g, mats["mat_gold"])
    finalize_and_export("rome_imperial_palace.glb")


# 8. Tuscan Peristyle Villa
def build_tuscan_villa(mats):
    bm_tr = bmesh.new()
    bm_v = bmesh.new()
    bm_stepped_plinth(bm_tr, (0.0, 0.0, 0.0), 2.78, 2.38, steps=1, step_h=0.16)
    bm_box(bm_tr, (0.0, -0.48, 0.56), (2.24, 0.84, 0.80))
    for bx in (-0.54, 0.0, 0.54):
        bm_arch_bay(bm_tr, bm_v, (bx, 0.02, 0.16), 0.0, 0.54, 0.22, 0.64, pier_w=0.10, arch_segs=5)
    bm_box(bm_tr, (0.64, -0.54, 1.12), (0.64, 0.64, 0.44))
    add_bevel(new_mesh_obj("VillaTravertine", bm_tr, mats["mat_travertine"]), 0.015)
    new_mesh_obj("VillaVoid", bm_v, mats["mat_dark_arch"])

    bm_br = bmesh.new()
    bm_box(bm_br, (-0.82, 0.42, 0.48), (0.62, 0.94, 0.64))
    bm_box(bm_br, (0.82, 0.42, 0.48), (0.62, 0.94, 0.64))
    bm_box(bm_br, (0.0, 0.96, 0.24), (1.12, 0.16, 0.24))
    add_bevel(new_mesh_obj("VillaBrick", bm_br, mats["mat_brick"]), 0.018)

    bm_m = bmesh.new()
    for px in (-0.38, 0.38):
        for py in (0.34, 0.72):
            bm_fluted_column(bm_m, (px, py, 0.16), 0.055, 0.56, flutes=8)
    add_bevel(new_mesh_obj("VillaMarble", bm_m, mats["mat_marble"]), 0.012)

    bm_t = bmesh.new()
    bm_box(bm_t, (0.0, 0.52, 0.18), (0.52, 0.42, 0.06))
    new_mesh_obj("VillaImpluvium", bm_t, mats["mat_turquoise"])

    bm_r = bmesh.new()
    bm_gable_roof(bm_r, (0.0, -0.48, 0.0), 2.38, 0.98, 0.96, 0.38, axis="x")
    bm_gable_roof(bm_r, (-0.82, 0.42, 0.0), 0.76, 1.08, 0.80, 0.28, axis="y")
    bm_gable_roof(bm_r, (0.82, 0.42, 0.0), 0.76, 1.08, 0.80, 0.28, axis="y")
    bm_tapered_prism(bm_r, (0.64, -0.54, 1.34), 0.52, 0.05, 0.30, segs=4, rot_z=math.pi * 0.25)
    add_bevel(new_mesh_obj("VillaTerracotta", bm_r, mats["mat_terracotta"]), 0.015)

    bm_v2 = bmesh.new()
    bm_w = bmesh.new()
    for sx in (-0.82, 0.82):
        # Recessed dark shuttered window openings replacing glowing white strips
        bm_box(bm_v2, (sx, 0.90, 0.54), (0.20, 0.04, 0.22))
        bm_box(bm_w, (sx, 0.91, 0.66), (0.28, 0.06, 0.04))
        bm_box(bm_w, (sx, 0.91, 0.42), (0.26, 0.06, 0.04))
        bm_box(bm_w, (sx - 0.13, 0.91, 0.54), (0.05, 0.04, 0.22))
        bm_box(bm_w, (sx + 0.13, 0.91, 0.54), (0.05, 0.04, 0.22))
    new_mesh_obj("VillaWindowRecess", bm_v2, mats["mat_dark_arch"])
    new_mesh_obj("VillaShutters", bm_w, mats["mat_wood"])
    finalize_and_export("rome_tuscan_villa.glb")


# 9. Ostia Harbor Port & Lighthouse (deep retaining seawall skirt & stepped breakwater plinth)
def build_harbor_port(mats):
    bm_st = bmesh.new()
    # Deep masonry seawall retaining skirt descending to z=-0.85 so quay never floats over coastal drop
    bm_box(bm_st, (0.0, 0.0, -0.34), (3.18, 2.38, 1.02))
    bm_box(bm_st, (-0.86, 0.52, -0.34), (0.94, 1.24, 1.02))  # Solid pier breakwater retaining wall
    bm_box(bm_st, (0.0, 0.0, 0.12), (2.95, 2.05, 0.24))
    bm_box(bm_st, (-0.86, 0.52, 0.12), (0.86, 1.16, 0.24))  # Harbor stone mole pier
    # Wider stepped breakwater plinth anchoring the Pharos beacon tower
    bm_stepped_plinth(bm_st, (-0.86, -0.24, 0.12), 1.06, 1.06, steps=2, step_h=0.10)
    add_bevel(new_mesh_obj("HarborQuay", bm_st, mats["mat_stone"]), 0.02)

    bm_tr = bmesh.new()
    bm_v = bmesh.new()
    # 3-tier Ostia Roman Pharos Beacon tower on left mole
    bm_tapered_prism(bm_tr, (-0.86, -0.24, 0.30), 0.48, 0.40, 0.72, segs=4, rot_z=math.pi * 0.25)
    bm_tapered_prism(bm_tr, (-0.86, -0.24, 1.02), 0.35, 0.28, 0.56, segs=8)
    bm_tapered_prism(bm_tr, (-0.86, -0.24, 1.54), 0.31, 0.30, 0.08, segs=8)  # Beacon gallery ledge
    # Vaulted Horrea grain warehouse on right
    for bx in (0.12, 0.74):
        bm_arch_bay(bm_tr, bm_v, (bx, 0.12, 0.24), 0.0, 0.62, 0.96, 0.76, pier_w=0.11, arch_segs=5)
    add_bevel(new_mesh_obj("HarborTravertine", bm_tr, mats["mat_travertine"]), 0.015)
    new_mesh_obj("HarborVoid", bm_v, mats["mat_dark_arch"])

    bm_r = bmesh.new()
    bm_gable_roof(bm_r, (0.43, 0.12, 0.0), 1.38, 1.08, 1.00, 0.34, axis="x")
    add_bevel(new_mesh_obj("HarborTerracotta", bm_r, mats["mat_terracotta"]), 0.015)

    bm_w = bmesh.new()
    # Timber cargo crane & moored Roman galley dock pilings
    bm_box(bm_w, (-0.42, 0.74, 0.54), (0.08, 0.08, 0.64))
    bm_box(bm_w, (-0.24, 0.74, 0.80), (0.46, 0.06, 0.06))
    for px in (-1.18, -0.54, 0.22):
        bm_tapered_prism(bm_w, (px, 1.02, -0.45), 0.055, 0.04, 0.88, segs=6)
    new_mesh_obj("HarborTimber", bm_w, mats["mat_wood"])

    bm_gl = bmesh.new()
    bm_tapered_prism(bm_gl, (-0.86, -0.24, 1.62), 0.16, 0.12, 0.24, segs=8)
    new_mesh_obj("HarborBeaconGlow", bm_gl, mats["mat_window_glow"])
    finalize_and_export("rome_harbor_port.glb")


# 10. Roman Castrum Fortress
def build_castrum_fort(mats):
    bm_st = bmesh.new()
    bm_skirt_plinth(bm_st, 2.95, 2.75, 0.24)
    bm_box(bm_st, (0.0, 0.0, 0.08), (2.75, 2.55, 0.16))
    # Outer perimeter stone walls + 4 corner towers
    bm_box(bm_st, (0.0, -1.04, 0.48), (2.40, 0.24, 0.68))
    bm_box(bm_st, (-1.10, 0.0, 0.48), (0.24, 2.24, 0.68))
    bm_box(bm_st, (1.10, 0.0, 0.48), (0.24, 2.24, 0.68))
    bm_box(bm_st, (-0.68, 1.04, 0.48), (1.04, 0.24, 0.68))
    bm_box(bm_st, (0.68, 1.04, 0.48), (1.04, 0.24, 0.68))
    for cx in (-1.08, 1.08):
        for cy in (-1.04, 1.04):
            bm_box(bm_st, (cx, cy, 0.66), (0.44, 0.44, 1.02))
            bm_crenellations(bm_st, (cx, cy - 0.18, 1.17), 0.40, 0.08, 0.0, count=2)
            bm_crenellations(bm_st, (cx, cy + 0.18, 1.17), 0.40, 0.08, 0.0, count=2)
    # Central Principia command headquarters
    bm_box(bm_st, (0.0, -0.24, 0.56), (1.18, 0.88, 0.82))
    add_bevel(new_mesh_obj("CastrumStone", bm_st, mats["mat_stone"]), 0.018)

    bm_w = bmesh.new()
    # Twin gatehouse towers & wooden palisade gate doors
    for gx in (-0.30, 0.30):
        bm_box(bm_w, (gx, 1.08, 0.56), (0.22, 0.28, 0.82))
    bm_box(bm_w, (0.0, 1.08, 0.40), (0.38, 0.08, 0.48))
    new_mesh_obj("CastrumTimber", bm_w, mats["mat_wood"])

    bm_r = bmesh.new()
    bm_gable_roof(bm_r, (0.0, -0.24, 0.0), 1.32, 0.98, 0.96, 0.32, axis="x")
    for gx in (-0.30, 0.30):
        bm_tapered_prism(bm_r, (gx, 1.08, 0.97), 0.22, 0.03, 0.24, segs=4, rot_z=math.pi * 0.25)
    add_bevel(new_mesh_obj("CastrumTerracotta", bm_r, mats["mat_terracotta"]), 0.014)

    bm_bn = bmesh.new()
    for gx in (-0.30, 0.30):
        bm_box(bm_bn, (gx, 1.23, 0.72), (0.14, 0.03, 0.38))
    new_mesh_obj("CastrumBanners", bm_bn, mats["mat_banner"])

    bm_v = bmesh.new()
    bm_box(bm_v, (0.0, 1.04, 0.36), (0.32, 0.28, 0.42))
    new_mesh_obj("CastrumVoid", bm_v, mats["mat_dark_arch"])
    finalize_and_export("rome_castrum_fort.glb")


# 11. Roman Multi-Arch Stone Bridge (Pons)
def build_stone_bridge(mats):
    bm_tr = bmesh.new()
    bm_v = bmesh.new()
    bm_skirt_plinth(bm_tr, 3.65, 1.15, 0.24)
    for bx in (-1.02, 0.0, 1.02):
        bm_arch_bay(bm_tr, bm_v, (bx, 0.0, 0.04), 0.0, 1.02, 0.78, 0.86, pier_w=0.16, arch_segs=7)
    # Bridge roadway deck & parapets
    bm_box(bm_tr, (0.0, 0.0, 0.92), (3.48, 0.92, 0.14))
    bm_box(bm_tr, (0.0, 0.41, 1.06), (3.44, 0.10, 0.18))
    bm_box(bm_tr, (0.0, -0.41, 1.06), (3.44, 0.10, 0.18))
    add_bevel(new_mesh_obj("BridgeTravertine", bm_tr, mats["mat_travertine"]), 0.016)
    new_mesh_obj("BridgeVoid", bm_v, mats["mat_dark_arch"])

    bm_st = bmesh.new()
    for px in (-1.53, -0.51, 0.51, 1.53):
        bm_tapered_prism(bm_st, (px, 0.0, 0.0), 0.28, 0.20, 0.58, segs=4, rot_z=math.pi * 0.25, sx=0.72, sy=1.75)
    add_bevel(new_mesh_obj("BridgeCutwaters", bm_st, mats["mat_stone"]), 0.02)

    bm_m = bmesh.new()
    # Twin triumphal bridgehead gate pillars at west end
    for py in (-0.42, 0.42):
        bm_fluted_column(bm_m, (-1.54, py, 1.15), 0.055, 0.58, flutes=8)
    bm_box(bm_m, (-1.54, 0.0, 1.76), (0.18, 0.98, 0.10))
    new_mesh_obj("BridgeGate", bm_m, mats["mat_marble"])

    bm_g = bmesh.new()
    bm_tapered_prism(bm_g, (-1.54, 0.0, 1.81), 0.07, 0.015, 0.18, segs=6)
    new_mesh_obj("BridgeGold", bm_g, mats["mat_gold"])
    finalize_and_export("rome_stone_bridge.glb")


# 12. Roman Insulae & Forum Market
def build_insulae_market(mats):
    bm_br = bmesh.new()
    bm_skirt_plinth(bm_br, 2.75, 2.25, 0.22)
    bm_box(bm_br, (-0.68, -0.34, 0.62), (1.06, 0.96, 1.24))  # 3-story brick apartment block
    bm_box(bm_br, (0.64, -0.44, 0.48), (0.94, 0.82, 0.96))   # 2-story adjacent insula
    add_bevel(new_mesh_obj("InsulaeBrick", bm_br, mats["mat_brick"]), 0.016)

    bm_tr = bmesh.new()
    bm_box(bm_tr, (-0.68, -0.34, 0.20), (1.10, 1.00, 0.40))
    bm_box(bm_tr, (0.64, -0.44, 0.18), (0.98, 0.86, 0.36))
    new_mesh_obj("InsulaeGroundStone", bm_tr, mats["mat_travertine"])

    bm_r = bmesh.new()
    bm_gable_roof(bm_r, (-0.68, -0.34, 0.0), 1.18, 1.08, 1.24, 0.28, axis="x")
    bm_gable_roof(bm_r, (0.64, -0.44, 0.0), 1.04, 0.94, 0.96, 0.24, axis="x")
    add_bevel(new_mesh_obj("InsulaeTerracotta", bm_r, mats["mat_terracotta"]), 0.014)

    bm_w = bmesh.new()
    for sx in (-0.62, 0.10, 0.72):
        for px in (-0.20, 0.20):
            bm_box(bm_w, (sx + px, 0.36, 0.30), (0.045, 0.045, 0.60))  # Taller rear awning poles
            bm_box(bm_w, (sx + px, 0.76, 0.22), (0.045, 0.045, 0.44))  # Lower front poles
            bm_box(bm_w, (sx + px, 0.56, 0.50), (0.04, 0.44, 0.04))    # Side rafters
        bm_box(bm_w, (sx, 0.56, 0.14), (0.44, 0.26, 0.24))             # Stall counter
    # Timber window frames, lintels & sills on Insulae upper stories
    for wx in (-0.90, -0.68, -0.46):
        for wz in (0.92, 0.62):
            bm_box(bm_w, (wx, 0.155, wz + 0.10), (0.16, 0.05, 0.035))
            bm_box(bm_w, (wx, 0.155, wz - 0.10), (0.16, 0.05, 0.03))
            bm_box(bm_w, (wx - 0.075, 0.155, wz), (0.025, 0.04, 0.20))
            bm_box(bm_w, (wx + 0.075, 0.155, wz), (0.025, 0.04, 0.20))
    for wx in (0.44, 0.78):
        bm_box(bm_w, (wx, -0.025, 0.80), (0.15, 0.05, 0.035))
        bm_box(bm_w, (wx, -0.025, 0.62), (0.15, 0.05, 0.03))
    new_mesh_obj("MarketStallsWood", bm_w, mats["mat_wood"])

    bm_cnv = bmesh.new()
    # Sloped woven-canvas pitched awnings replacing flat red slabs
    for sx in (-0.62, 0.10, 0.72):
        bm_pitched_awning(bm_cnv, (sx, 0.56, 0.0), 0.54, 0.48, 0.61, 0.43, thick=0.04)
    new_mesh_obj("MarketCanopies", bm_cnv, mats["mat_travertine"])

    bm_win = bmesh.new()
    # Recessed dark openings replacing glowing white quads
    for wx in (-0.90, -0.68, -0.46):
        bm_box(bm_win, (wx, 0.145, 0.92), (0.12, 0.03, 0.18))
        bm_box(bm_win, (wx, 0.145, 0.62), (0.12, 0.03, 0.18))
    for wx in (0.44, 0.78):
        bm_box(bm_win, (wx, -0.03, 0.71), (0.11, 0.03, 0.16))
    new_mesh_obj("InsulaeWindows", bm_win, mats["mat_dark_arch"])
    finalize_and_export("rome_insulae_market.glb")


# 13. Roman Thermae (Imperial Baths & Hypocaust)
def build_thermae_baths(mats):
    bm_br = bmesh.new()
    bm_v = bmesh.new()
    bm_skirt_plinth(bm_br, 3.05, 2.45, 0.24)
    bm_box(bm_br, (0.0, -0.38, 0.54), (2.46, 1.12, 0.92))
    for bx in (-0.72, 0.0, 0.72):
        bm_arch_bay(bm_br, bm_v, (bx, 0.18, 0.12), 0.0, 0.68, 0.22, 0.72, pier_w=0.11, arch_segs=5)
    # Hypocaust flue chimneys
    for cx in (-1.04, 1.04):
        bm_box(bm_br, (cx, -0.78, 0.76), (0.28, 0.28, 1.32))
    add_bevel(new_mesh_obj("ThermaeBrick", bm_br, mats["mat_brick"]), 0.016)
    new_mesh_obj("ThermaeVoid", bm_v, mats["mat_dark_arch"])

    bm_tr = bmesh.new()
    bm_box(bm_tr, (0.0, 0.62, 0.12), (2.28, 0.94, 0.24))  # Natatio pool terrace
    add_bevel(new_mesh_obj("ThermaeTerrace", bm_tr, mats["mat_travertine"]), 0.015)

    bm_r = bmesh.new()
    # Barrel-vaulted terracotta roof & twin octagonal caldarium domes
    bm_dome(bm_r, (-0.64, -0.38, 1.00), 0.54, 0.52, 0.34, u_segs=12, v_segs=6)
    bm_dome(bm_r, (0.64, -0.38, 1.00), 0.54, 0.52, 0.34, u_segs=12, v_segs=6)
    bm_gable_roof(bm_r, (0.0, -0.38, 0.0), 1.02, 1.18, 1.00, 0.32, axis="y")
    add_bevel(new_mesh_obj("ThermaeTerracotta", bm_r, mats["mat_terracotta"]), 0.014)

    bm_tq = bmesh.new()
    bm_box(bm_tq, (0.0, 0.64, 0.25), (1.76, 0.62, 0.05))  # Steaming turquoise bath pool
    new_mesh_obj("ThermaePool", bm_tq, mats["mat_turquoise"])

    bm_m = bmesh.new()
    for px in (-0.98, 0.98):
        for py in (0.34, 0.92):
            bm_fluted_column(bm_m, (px, py, 0.24), 0.052, 0.58, flutes=8)
    new_mesh_obj("ThermaeMarble", bm_m, mats["mat_marble"])
    finalize_and_export("rome_thermae_baths.glb")


BUILDERS = [
    ("rome_colosseum_arena.glb", build_colosseum_arena),
    ("rome_capitoline_temple.glb", build_capitoline_temple),
    ("rome_pantheon_rotunda.glb", build_pantheon_rotunda),
    ("rome_aqueduct_span.glb", build_aqueduct_span),
    ("rome_triumphal_arch.glb", build_triumphal_arch),
    ("rome_forum_basilica.glb", build_forum_basilica),
    ("rome_imperial_palace.glb", build_imperial_palace),
    ("rome_tuscan_villa.glb", build_tuscan_villa),
    ("rome_harbor_port.glb", build_harbor_port),
    ("rome_castrum_fort.glb", build_castrum_fort),
    ("rome_stone_bridge.glb", build_stone_bridge),
    ("rome_insulae_market.glb", build_insulae_market),
    ("rome_thermae_baths.glb", build_thermae_baths),
]


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    for fname, fn in BUILDERS:
        mats = reset_scene()
        fn(mats)
    print(f"DONE: Built {len(BUILDERS)} distinct Roman architectural archetypes in {OUT_DIR}")


if __name__ == "__main__":
    main()
