"""Headless Blender 5.3 generator for 13 distinct Ancient Egyptian architectural
archetypes in LIALO (`assets/models/env_kits/egypt/*.glb`).

Every archetype has its own silhouette, structural proportions, roof treatment,
decorative features, semantic Woodcut Renaissance material slots, UV coordinates,
and an embedded -0.18 base skirt for slope-safe terrain grounding.

Run:
  "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" --background --python tools/blender_build_egypt_architecture_kit.py
"""

import bpy
import bmesh
import math
import os
from mathutils import Vector, Matrix

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
REPO_ROOT = os.path.abspath(os.path.join(SCRIPT_DIR, ".."))
OUT_DIR = os.path.join(REPO_ROOT, "assets", "models", "env_kits", "egypt")

MAT_SPECS = {
    "mat_limestone": ((0.86, 0.78, 0.60, 1.0), 0.80, 0.02),
    "mat_sandstone": ((0.76, 0.62, 0.41, 1.0), 0.86, 0.0),
    "mat_sandstone_frieze": ((0.70, 0.56, 0.34, 1.0), 0.78, 0.04),
    "mat_mudbrick": ((0.56, 0.41, 0.27, 1.0), 0.90, 0.0),
    "mat_turquoise": ((0.11, 0.48, 0.50, 1.0), 0.52, 0.08),
    "mat_gold": ((0.88, 0.68, 0.24, 1.0), 0.32, 0.84),
    "mat_wood": ((0.30, 0.20, 0.12, 1.0), 0.84, 0.02),
    "mat_terracotta": ((0.66, 0.28, 0.16, 1.0), 0.80, 0.02),
    "mat_banner": ((0.64, 0.13, 0.11, 1.0), 0.84, 0.0),
    "mat_dark_arch": ((0.07, 0.05, 0.04, 1.0), 0.95, 0.0),
    "mat_window_glow": ((0.98, 0.78, 0.34, 1.0), 0.30, 0.0),
    "mat_sail": ((0.90, 0.84, 0.70, 1.0), 0.86, 0.0),
    "mat_rock": ((0.38, 0.33, 0.27, 1.0), 0.92, 0.0),
    "mat_foliage": ((0.18, 0.38, 0.16, 1.0), 0.88, 0.0),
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


def add_bevel(obj, width=0.02, segments=1):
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


def bm_papyrus_column(bm, base_pos, radius, height, segs=10):
    cx, cy, cz = base_pos
    bm_tapered_prism(bm, (cx, cy, cz), radius * 1.35, radius * 1.25, 0.08, segs=segs)
    shaft_h = max(0.18, height - 0.24)
    bm_tapered_prism(bm, (cx, cy, cz + 0.08), radius * 1.0, radius * 0.86, shaft_h, segs=segs)
    top_z = cz + 0.08 + shaft_h
    bm_tapered_prism(bm, (cx, cy, top_z), radius * 0.88, radius * 1.38, 0.11, segs=segs)
    bm_box(bm, (cx, cy, top_z + 0.135), (radius * 2.4, radius * 2.4, 0.05))


def bm_cavetto_pylon(bm_stone, bm_frieze, center, w, d, h):
    cx, cy, cz = center
    sy = d / max(0.1, w)
    bm_tapered_prism(bm_stone, (cx, cy, cz), w * 0.68, w * 0.52, h * 0.86, segs=4, rot_z=math.pi * 0.25, sx=1.0, sy=sy)
    bm_tapered_prism(bm_stone, (cx, cy, cz + h * 0.88), w * 0.52, w * 0.62, h * 0.12, segs=4, rot_z=math.pi * 0.25, sx=1.0, sy=sy)
    if bm_frieze is not None:
        bm_tapered_prism(bm_frieze, (cx, cy, cz + h * 0.84), w * 0.55, w * 0.55, h * 0.06, segs=4, rot_z=math.pi * 0.25, sx=1.0, sy=sy)


def bm_skirt_plinth(bm, w, d, h=0.22):
    bm_box(bm, (0.0, 0.0, -0.09), (w, d, h))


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
    print("EXPORTED_EGYPT_GLB:", filename, os.path.getsize(out_path))


# -----------------------------------------------------------------------------
# 1. Ancient Egyptian Residential Courtyard House (Malqaf Windcatcher)
# -----------------------------------------------------------------------------
def build_residential_house(mats):
    bm_mud = bmesh.new()
    bm_skirt_plinth(bm_mud, 2.35, 1.95)
    # Courtyard enclosure wall
    bm_box(bm_mud, (0.0, 0.65, 0.26), (2.15, 0.14, 0.52))
    bm_box(bm_mud, (-0.98, 0.0, 0.26), (0.14, 1.44, 0.52))
    bm_box(bm_mud, (0.98, 0.0, 0.26), (0.14, 1.44, 0.52))
    # Main two-room mudbrick dwelling at back
    bm_tapered_prism(bm_mud, (-0.28, -0.35, 0.0), 0.78, 0.72, 0.88, segs=4, rot_z=math.pi * 0.25, sx=1.18, sy=0.82)
    # Upper terrace room + rooftop malqaf windcatcher scoop
    bm_tapered_prism(bm_mud, (0.48, -0.38, 0.0), 0.48, 0.43, 1.24, segs=4, rot_z=math.pi * 0.25, sx=0.92, sy=0.85)
    bm_box(bm_mud, (0.48, -0.38, 1.38), (0.48, 0.46, 0.30))
    # Exterior stepped mudbrick stairs climbing to roof terrace
    for si in range(5):
        bm_box(bm_mud, (-0.82 + si * 0.12, 0.14, 0.09 + si * 0.16), (0.16, 0.24, 0.18 + si * 0.32))
    # Parapet rim
    bm_box(bm_mud, (-0.28, -0.35, 0.92), (1.16, 0.80, 0.09))
    add_bevel(new_mesh_obj("HouseMudbrick", bm_mud, mats["mat_mudbrick"]), 0.02)

    bm_wood = bmesh.new()
    # Roof beam ends jutting out & pergola awning over courtyard
    for bx in (-0.65, -0.40, -0.15, 0.10):
        bm_box(bm_wood, (bx, -0.35, 0.84), (0.06, 0.96, 0.06))
    for px in (-0.64, -0.16):
        bm_box(bm_wood, (px, 0.34, 0.36), (0.07, 0.07, 0.72))
    bm_box(bm_wood, (-0.40, 0.18, 0.72), (0.72, 0.56, 0.05))
    bm_box(bm_wood, (-0.30, 0.04, 0.26), (0.28, 0.06, 0.48))
    add_bevel(new_mesh_obj("HouseTimber", bm_wood, mats["mat_wood"]), 0.01)

    bm_ter = bmesh.new()
    # Clay courtyard amphorae & woven awning stripes
    for ax, ay in ((0.44, 0.22), (0.62, 0.18), (0.52, 0.36)):
        bm_tapered_prism(bm_ter, (ax, ay, 0.0), 0.06, 0.09, 0.18, segs=8)
        bm_tapered_prism(bm_ter, (ax, ay, 0.18), 0.09, 0.04, 0.08, segs=8)
    bm_box(bm_ter, (-0.40, 0.18, 0.75), (0.68, 0.52, 0.03))
    new_mesh_obj("HouseTerracotta", bm_ter, mats["mat_terracotta"])

    bm_void = bmesh.new()
    bm_box(bm_void, (0.48, -0.16, 1.38), (0.34, 0.10, 0.22))
    bm_box(bm_void, (0.0, 0.65, 0.24), (0.34, 0.18, 0.42))
    new_mesh_obj("HouseOpenings", bm_void, mats["mat_dark_arch"])
    finalize_and_export("egypt_residential_house.glb")


# -----------------------------------------------------------------------------
# 2. Large Administrative Palace (Vizier's Colonnaded Hall)
# -----------------------------------------------------------------------------
def build_admin_palace(mats):
    bm_lim = bmesh.new()
    bm_skirt_plinth(bm_lim, 2.95, 2.30, 0.26)
    bm_box(bm_lim, (0.0, 0.0, 0.14), (2.75, 2.05, 0.28))
    # Approach staircase
    for si in range(3):
        bm_box(bm_lim, (0.0, 0.94 + si * 0.10, 0.05 + (2 - si) * 0.08), (1.05, 0.24, 0.10 + (2 - si) * 0.16))
    # Main battered administration hall
    bm_tapered_prism(bm_lim, (0.0, -0.26, 0.28), 1.48, 1.36, 1.12, segs=4, rot_z=math.pi * 0.25, sx=1.22, sy=0.72)
    # Raised clerestory central hall
    bm_tapered_prism(bm_lim, (0.0, -0.26, 1.40), 0.78, 0.72, 0.42, segs=4, rot_z=math.pi * 0.25, sx=1.28, sy=0.68)
    # 6-column portico along front facade
    for cx in (-1.05, -0.63, -0.21, 0.21, 0.63, 1.05):
        bm_papyrus_column(bm_lim, (cx, 0.64, 0.28), 0.085, 0.96, segs=10)
    bm_box(bm_lim, (0.0, 0.48, 1.28), (2.42, 0.62, 0.12))
    add_bevel(new_mesh_obj("PalaceLimestone", bm_lim, mats["mat_limestone"]), 0.02)

    bm_fr = bmesh.new()
    bm_box(bm_fr, (0.0, -0.26, 1.38), (2.36, 1.26, 0.08))
    bm_box(bm_fr, (0.0, 0.48, 1.36), (2.46, 0.66, 0.06))
    new_mesh_obj("PalaceFrieze", bm_fr, mats["mat_sandstone_frieze"])

    bm_tq = bmesh.new()
    bm_box(bm_tq, (0.0, 0.78, 1.32), (2.28, 0.08, 0.08))
    bm_box(bm_tq, (0.0, -0.26, 1.82), (1.28, 0.68, 0.08))
    new_mesh_obj("PalaceTurquoise", bm_tq, mats["mat_turquoise"])

    bm_ban = bmesh.new()
    for sx in (-1.28, 1.28):
        bm_box(bm_ban, (sx, 0.80, 1.02), (0.14, 0.03, 0.48))
    new_mesh_obj("PalaceBanners", bm_ban, mats["mat_banner"])

    bm_g = bmesh.new()
    for sx in (-1.28, 1.28):
        bm_tapered_prism(bm_g, (sx, 0.76, 0.28), 0.028, 0.02, 1.18, segs=6)
    bm_box(bm_g, (0.0, 0.79, 1.20), (0.56, 0.04, 0.10))
    new_mesh_obj("PalaceGold", bm_g, mats["mat_gold"])

    bm_v = bmesh.new()
    bm_box(bm_v, (0.0, 0.30, 0.66), (0.44, 0.16, 0.68))
    new_mesh_obj("PalacePortal", bm_v, mats["mat_dark_arch"])
    finalize_and_export("egypt_admin_palace.glb")


# -----------------------------------------------------------------------------
# 3. Egyptian Temple Complex (Twin Cavetto Pylons & Hypostyle Court)
# -----------------------------------------------------------------------------
def build_temple_complex(mats):
    bm_sd = bmesh.new()
    bm_skirt_plinth(bm_sd, 2.75, 2.85, 0.26)
    bm_box(bm_sd, (0.0, 0.0, 0.10), (2.45, 2.65, 0.20))
    bm_fr = bmesh.new()
    # Monumental twin pylons
    bm_cavetto_pylon(bm_sd, bm_fr, (-0.68, 0.82, 0.20), 0.94, 0.56, 1.65)
    bm_cavetto_pylon(bm_sd, bm_fr, (0.68, 0.82, 0.20), 0.94, 0.56, 1.65)
    bm_box(bm_sd, (0.0, 0.82, 1.08), (0.62, 0.44, 0.24))
    # Hypostyle courtyard walls & colonnade
    bm_box(bm_sd, (-0.98, -0.35, 0.68), (0.20, 1.95, 0.96))
    bm_box(bm_sd, (0.98, -0.35, 0.68), (0.20, 1.95, 0.96))
    bm_box(bm_sd, (0.0, -1.04, 0.76), (2.16, 0.62, 1.12))
    for cy in (0.22, -0.32):
        for cx in (-0.52, 0.52):
            bm_papyrus_column(bm_sd, (cx, cy, 0.20), 0.10, 0.96, segs=10)
    bm_box(bm_sd, (-0.52, -0.05, 1.20), (0.28, 1.04, 0.10))
    bm_box(bm_sd, (0.52, -0.05, 1.20), (0.28, 1.04, 0.10))
    add_bevel(new_mesh_obj("TempleSandstone", bm_sd, mats["mat_sandstone"]), 0.02)
    add_bevel(new_mesh_obj("TempleFrieze", bm_fr, mats["mat_sandstone_frieze"]), 0.015)

    bm_tq = bmesh.new()
    bm_box(bm_tq, (0.0, 0.82, 1.22), (0.66, 0.48, 0.08))
    bm_box(bm_tq, (0.0, -1.04, 1.34), (2.20, 0.66, 0.08))
    new_mesh_obj("TempleTurquoise", bm_tq, mats["mat_turquoise"])

    bm_w = bmesh.new()
    bm_ban = bmesh.new()
    for fx in (-0.92, -0.44, 0.44, 0.92):
        bm_tapered_prism(bm_w, (fx, 1.12, 0.20), 0.032, 0.02, 2.02, segs=6)
        bm_box(bm_ban, (fx + 0.10, 1.14, 1.96), (0.18, 0.02, 0.36))
    new_mesh_obj("TempleFlagstaffs", bm_w, mats["mat_wood"])
    new_mesh_obj("TempleBanners", bm_ban, mats["mat_banner"])

    bm_g = bmesh.new()
    for fx in (-0.92, -0.44, 0.44, 0.92):
        bm_tapered_prism(bm_g, (fx, 1.12, 2.22), 0.035, 0.004, 0.10, segs=4)
    bm_box(bm_g, (0.0, 0.84, 1.10), (0.48, 0.46, 0.08))
    new_mesh_obj("TempleGold", bm_g, mats["mat_gold"])

    bm_v = bmesh.new()
    bm_box(bm_v, (0.0, 0.82, 0.56), (0.44, 0.46, 0.76))
    new_mesh_obj("TempleGate", bm_v, mats["mat_dark_arch"])
    finalize_and_export("egypt_temple_complex.glb")


# -----------------------------------------------------------------------------
# 4. Pyramid Complex (Great Pyramid + Queen's Pyramid + Sphinx + Mortuary)
# -----------------------------------------------------------------------------
def build_pyramid_complex(mats):
    bm_lim = bmesh.new()
    bm_skirt_plinth(bm_lim, 3.60, 3.40, 0.26)
    bm_box(bm_lim, (0.0, 0.0, 0.06), (3.45, 3.25, 0.12))
    # Main Great Pyramid: 14 masonry courses
    courses = 14
    base_r = 1.60
    total_h = 2.05
    step_h = total_h / float(courses)
    for ci in range(courses - 1):
        t0 = float(ci) / float(courses)
        t1 = float(ci + 1) / float(courses)
        r0 = base_r * (1.0 - t0)
        r1 = base_r * (1.0 - t1) + 0.015
        bm_tapered_prism(bm_lim, (-0.18, -0.18, 0.12 + ci * step_h), r0, r1, step_h * 1.02, segs=4, rot_z=math.pi * 0.25)
    # Flanking Queen's Pyramid
    for qi in range(7):
        t0 = float(qi) / 8.0
        t1 = float(qi + 1) / 8.0
        bm_tapered_prism(bm_lim, (1.18, -0.95, 0.12 + qi * 0.11), 0.62 * (1.0 - t0), 0.62 * (1.0 - t1), 0.112, segs=4, rot_z=math.pi * 0.25)
    # Carved Great Sphinx facing East
    bm_box(bm_lim, (0.98, 0.84, 0.28), (0.48, 0.94, 0.34))
    bm_box(bm_lim, (0.84, 1.38, 0.19), (0.14, 0.36, 0.14))
    bm_box(bm_lim, (1.12, 1.38, 0.19), (0.14, 0.36, 0.14))
    bm_tapered_prism(bm_lim, (0.98, 1.10, 0.44), 0.22, 0.17, 0.34, segs=8)
    add_bevel(new_mesh_obj("PyramidLimestone", bm_lim, mats["mat_limestone"]), 0.015)

    bm_g = bmesh.new()
    # Gilded electrum pyramidion cap on Great Pyramid & Queen's Pyramid
    t_top = float(courses - 1) / float(courses)
    bm_tapered_prism(bm_g, (-0.18, -0.18, 0.12 + (courses - 1) * step_h), base_r * (1.0 - t_top) * 1.05, 0.01, step_h * 1.35, segs=4, rot_z=math.pi * 0.25)
    bm_tapered_prism(bm_g, (1.18, -0.95, 0.12 + 7 * 0.11), 0.62 * (1.0 - 7.0 / 8.0) * 1.06, 0.01, 0.14, segs=4, rot_z=math.pi * 0.25)
    new_mesh_obj("PyramidGoldCaps", bm_g, mats["mat_gold"])

    bm_tq = bmesh.new()
    bm_box(bm_tq, (0.98, 1.10, 0.64), (0.38, 0.32, 0.14))
    new_mesh_obj("SphinxNemes", bm_tq, mats["mat_turquoise"])

    bm_sd = bmesh.new()
    # Mortuary temple & causeway ramp
    bm_box(bm_sd, (-0.18, 1.08, 0.34), (0.96, 0.54, 0.44))
    bm_box(bm_sd, (-0.18, 1.48, 0.22), (0.48, 0.44, 0.20))
    add_bevel(new_mesh_obj("MortuaryChapel", bm_sd, mats["mat_sandstone"]), 0.02)
    finalize_and_export("egypt_pyramid_complex.glb")


# -----------------------------------------------------------------------------
# 5. Saqqara Step Pyramid (5-Tier Monumental Terraces + Enclosure Bastion)
# -----------------------------------------------------------------------------
def build_step_pyramid(mats):
    bm_lim = bmesh.new()
    bm_skirt_plinth(bm_lim, 3.30, 3.30, 0.26)
    bm_box(bm_lim, (0.0, 0.0, 0.06), (3.10, 3.10, 0.12))
    # 5 massive stepped mastaba tiers
    tiers = [
        (2.45, 2.20, 0.42),
        (1.98, 1.78, 0.38),
        (1.54, 1.38, 0.35),
        (1.12, 1.00, 0.32),
        (0.72, 0.64, 0.30),
    ]
    z_acc = 0.12
    for w, d, h in tiers:
        bm_tapered_prism(bm_lim, (0.0, -0.08, z_acc), w * 0.56, w * 0.51, h, segs=4, rot_z=math.pi * 0.25, sx=1.0, sy=d / w)
        z_acc += h
    # Niched outer precinct bastion walls
    for bx in (-1.38, 1.38):
        bm_box(bm_lim, (bx, 0.0, 0.32), (0.18, 2.75, 0.44))
    bm_box(bm_lim, (0.0, -1.38, 0.32), (2.75, 0.18, 0.44))
    bm_box(bm_lim, (-0.78, 1.38, 0.32), (1.18, 0.18, 0.44))
    bm_box(bm_lim, (0.78, 1.38, 0.32), (1.18, 0.18, 0.44))
    add_bevel(new_mesh_obj("StepPyramidLimestone", bm_lim, mats["mat_limestone"]), 0.02)

    bm_sd = bmesh.new()
    # Ceremonial offering altar in forecourt
    bm_box(bm_sd, (0.0, 1.18, 0.22), (0.48, 0.42, 0.20))
    for rx in (-0.34, 0.34):
        bm_tapered_prism(bm_sd, (rx, 1.38, 0.12), 0.22, 0.18, 0.58, segs=4, rot_z=math.pi * 0.25)
    add_bevel(new_mesh_obj("StepPyramidBastion", bm_sd, mats["mat_sandstone"]), 0.02)
    finalize_and_export("egypt_step_pyramid.glb")


# -----------------------------------------------------------------------------
# 6. Small & Large Obelisks Precinct
# -----------------------------------------------------------------------------
def build_obelisk_precinct(mats):
    bm_sd = bmesh.new()
    bm_skirt_plinth(bm_sd, 2.40, 2.40, 0.24)
    bm_box(bm_sd, (0.0, 0.0, 0.12), (2.15, 2.15, 0.24))
    bm_box(bm_sd, (0.0, 0.0, 0.32), (1.55, 1.55, 0.18))
    # Central monumental obelisk pedestal + shaft
    bm_box(bm_sd, (0.0, -0.15, 0.58), (0.56, 0.56, 0.36))
    bm_tapered_prism(bm_sd, (0.0, -0.15, 0.76), 0.22, 0.12, 2.15, segs=4, rot_z=math.pi * 0.25)
    # Two smaller companion obelisks flanking forecourt
    for sx in (-0.72, 0.72):
        bm_box(bm_sd, (sx, 0.56, 0.42), (0.34, 0.34, 0.24))
        bm_tapered_prism(bm_sd, (sx, 0.56, 0.54), 0.13, 0.075, 1.08, segs=4, rot_z=math.pi * 0.25)
    add_bevel(new_mesh_obj("ObeliskGranite", bm_sd, mats["mat_sandstone"]), 0.018)

    bm_g = bmesh.new()
    bm_tapered_prism(bm_g, (0.0, -0.15, 2.91), 0.125, 0.005, 0.28, segs=4, rot_z=math.pi * 0.25)
    for sx in (-0.72, 0.72):
        bm_tapered_prism(bm_g, (sx, 0.56, 1.62), 0.078, 0.005, 0.16, segs=4, rot_z=math.pi * 0.25)
    new_mesh_obj("ObeliskGoldTips", bm_g, mats["mat_gold"])

    bm_fr = bmesh.new()
    bm_box(bm_fr, (0.0, -0.15, 0.72), (0.58, 0.58, 0.08))
    bm_box(bm_fr, (0.0, 0.52, 0.44), (0.38, 0.32, 0.14))
    new_mesh_obj("ObeliskFrieze", bm_fr, mats["mat_sandstone_frieze"])
    finalize_and_export("egypt_obelisk_precinct.glb")


# -----------------------------------------------------------------------------
# 7. Ancient Tomb Complex (Rock-Cut Mastaba + Twin Colossal Statues)
# -----------------------------------------------------------------------------
def build_tomb_complex(mats):
    bm_rk = bmesh.new()
    bm_skirt_plinth(bm_rk, 2.85, 2.40, 0.26)
    # Carved rock-face escarpment backing the tomb facade
    bm_tapered_prism(bm_rk, (0.0, -0.45, 0.0), 1.48, 1.24, 1.75, segs=6, rot_z=0.15, sx=1.18, sy=0.68)
    add_bevel(new_mesh_obj("TombCliffFace", bm_rk, mats["mat_rock"]), 0.03)

    bm_sd = bmesh.new()
    # Sloped mastaba facade & sunken court floor
    bm_box(bm_sd, (0.0, 0.38, 0.08), (2.25, 1.45, 0.16))
    bm_tapered_prism(bm_sd, (0.0, 0.04, 0.16), 1.08, 0.94, 1.38, segs=4, rot_z=math.pi * 0.25, sx=1.24, sy=0.52)
    # Twin seated colossal guardian statues flanking portal
    for sx in (-0.64, 0.64):
        bm_box(bm_sd, (sx, 0.68, 0.38), (0.38, 0.48, 0.46))  # Throne
        bm_box(bm_sd, (sx, 0.72, 0.78), (0.28, 0.24, 0.44))  # Torso
        bm_tapered_prism(bm_sd, (sx, 0.74, 1.00), 0.15, 0.12, 0.24, segs=8)  # Crowned head
        bm_box(bm_sd, (sx, 0.92, 0.42), (0.24, 0.22, 0.36))  # Knees
    add_bevel(new_mesh_obj("TombSandstone", bm_sd, mats["mat_sandstone"]), 0.02)

    bm_fr = bmesh.new()
    bm_box(bm_fr, (0.0, 0.40, 1.24), (1.72, 0.22, 0.16))
    new_mesh_obj("TombFrieze", bm_fr, mats["mat_sandstone_frieze"])

    bm_v = bmesh.new()
    bm_box(bm_v, (0.0, 0.34, 0.60), (0.50, 0.22, 0.84))
    new_mesh_obj("TombPortalVoid", bm_v, mats["mat_dark_arch"])
    finalize_and_export("egypt_tomb_complex.glb")


# -----------------------------------------------------------------------------
# 8. Marketplace & Trading Bazaar
# -----------------------------------------------------------------------------
def build_marketplace(mats):
    bm_lim = bmesh.new()
    bm_skirt_plinth(bm_lim, 2.75, 2.45, 0.22)
    bm_box(bm_lim, (0.0, 0.0, 0.07), (2.60, 2.30, 0.14))
    # Central stone sundial pedestal
    bm_tapered_prism(bm_lim, (0.0, 0.0, 0.14), 0.28, 0.22, 0.32, segs=8)
    bm_tapered_prism(bm_lim, (0.0, 0.0, 0.46), 0.06, 0.02, 0.38, segs=4)
    new_mesh_obj("MarketPaving", bm_lim, mats["mat_limestone"])

    bm_w = bmesh.new()
    # 4 corner market stall timber frames + counters
    stall_coords = [(-0.76, -0.62, 0.12), (0.76, -0.62, -0.14), (-0.78, 0.60, -0.10), (0.78, 0.60, 0.16)]
    for sx, sy, rz in stall_coords:
        bm_box(bm_w, (sx, sy, 0.26), (0.74, 0.54, 0.22), rz)
        for ox in (-0.34, 0.34):
            for oy in (-0.24, 0.24):
                p = Matrix.Rotation(rz, 3, "Z") @ Vector((ox, oy, 0.46))
                bm_box(bm_w, (sx + p.x, sy + p.y, p.z), (0.05, 0.05, 0.64), rz)
    new_mesh_obj("MarketStallsWood", bm_w, mats["mat_wood"])

    bm_ter = bmesh.new()
    bm_tq = bmesh.new()
    bm_ban = bmesh.new()
    # Varied merchant awnings & amphorae
    for idx, (sx, sy, rz) in enumerate(stall_coords):
        target_bm = bm_ter if idx % 3 == 0 else (bm_tq if idx % 3 == 1 else bm_ban)
        bm_box(target_bm, (sx, sy, 0.80), (0.86, 0.66, 0.07), rz)
        bm_tapered_prism(bm_ter, (sx + 0.14, sy + 0.10, 0.37), 0.07, 0.09, 0.16, segs=8)
        bm_tapered_prism(bm_ter, (sx - 0.16, sy - 0.08, 0.37), 0.08, 0.05, 0.14, segs=8)
    new_mesh_obj("MarketAwningsTerra", bm_ter, mats["mat_terracotta"])
    new_mesh_obj("MarketAwningsTurq", bm_tq, mats["mat_turquoise"])
    new_mesh_obj("MarketAwningsCrimson", bm_ban, mats["mat_banner"])
    finalize_and_export("egypt_marketplace.glb")


# -----------------------------------------------------------------------------
# 9. Granaries & Agricultural Storage Compound
# -----------------------------------------------------------------------------
def build_granary_complex(mats):
    bm_mud = bmesh.new()
    bm_skirt_plinth(bm_mud, 2.70, 2.40, 0.24)
    bm_box(bm_mud, (0.0, 0.0, 0.08), (2.50, 2.20, 0.16))
    # Walled storage yard
    bm_box(bm_mud, (0.0, -0.98, 0.38), (2.40, 0.16, 0.44))
    bm_box(bm_mud, (-1.12, 0.0, 0.38), (0.16, 2.10, 0.44))
    bm_box(bm_mud, (1.12, 0.0, 0.38), (0.16, 2.10, 0.44))
    # 4 tall conical beehive-domed mudbrick grain silos
    silo_pos = [(-0.56, -0.44, 0.92), (0.46, -0.44, 0.98), (-0.56, 0.40, 0.84), (0.46, 0.40, 0.88)]
    for sx, sy, sh in silo_pos:
        bm_tapered_prism(bm_mud, (sx, sy, 0.16), 0.42, 0.36, sh, segs=14)
        bm_dome(bm_mud, (sx, sy, 0.16 + sh), 0.36, 0.36, 0.32, u_segs=14, v_segs=6)
    # Scribal counting porch on east entry
    bm_box(bm_mud, (0.94, 0.72, 0.38), (0.52, 0.56, 0.44))
    add_bevel(new_mesh_obj("GranaryMudbrick", bm_mud, mats["mat_mudbrick"]), 0.02)

    bm_w = bmesh.new()
    # Upper grain loading catwalk & ladders
    bm_box(bm_w, (-0.05, -0.44, 1.06), (1.35, 0.24, 0.06))
    bm_box(bm_w, (-0.05, 0.40, 0.98), (1.35, 0.24, 0.06))
    bm_box(bm_w, (-0.05, 0.78, 0.58), (0.14, 0.06, 0.86))
    new_mesh_obj("GranaryTimber", bm_w, mats["mat_wood"])

    bm_v = bmesh.new()
    for sx, sy, sh in silo_pos:
        bm_box(bm_v, (sx, sy, 0.16 + sh + 0.30), (0.18, 0.18, 0.08))
    new_mesh_obj("GranaryHatches", bm_v, mats["mat_dark_arch"])
    finalize_and_export("egypt_granary_complex.glb")


# -----------------------------------------------------------------------------
# 10. Fortified Border Citadel & Guard Towers
# -----------------------------------------------------------------------------
def build_fortress_tower(mats):
    bm_sd = bmesh.new()
    bm_skirt_plinth(bm_sd, 2.65, 2.25, 0.26)
    bm_box(bm_sd, (0.0, 0.0, 0.10), (2.45, 2.05, 0.20))
    # Heavy battered curtain wall
    bm_tapered_prism(bm_sd, (0.0, -0.18, 0.20), 1.12, 0.98, 0.96, segs=4, rot_z=math.pi * 0.25, sx=1.22, sy=0.72)
    # Twin tall projecting square guard towers
    for tx in (-0.74, 0.74):
        bm_tapered_prism(bm_sd, (tx, 0.34, 0.20), 0.48, 0.40, 1.62, segs=4, rot_z=math.pi * 0.25)
        bm_box(bm_sd, (tx, 0.34, 1.88), (0.72, 0.72, 0.14))
        # Scalloped Egyptian merlons on tower crown
        for mx in (-0.28, 0.0, 0.28):
            bm_dome(bm_sd, (tx + mx, 0.66, 1.95), 0.08, 0.06, 0.14, u_segs=8, v_segs=4)
            bm_dome(bm_sd, (tx + mx, 0.02, 1.95), 0.08, 0.06, 0.14, u_segs=8, v_segs=4)
    # Curtain wall merlons
    for mx in (-0.24, 0.0, 0.24):
        bm_dome(bm_sd, (mx, 0.34, 1.16), 0.08, 0.06, 0.14, u_segs=8, v_segs=4)
    add_bevel(new_mesh_obj("FortressSandstone", bm_sd, mats["mat_sandstone"]), 0.02)

    bm_w = bmesh.new()
    bm_box(bm_w, (0.0, 0.36, 0.56), (0.48, 0.10, 0.66))
    new_mesh_obj("FortressGateWood", bm_w, mats["mat_wood"])

    bm_ban = bmesh.new()
    bm_box(bm_ban, (-0.74, 0.72, 1.38), (0.18, 0.03, 0.44))
    bm_box(bm_ban, (0.74, 0.72, 1.38), (0.18, 0.03, 0.44))
    new_mesh_obj("FortressBanners", bm_ban, mats["mat_banner"])

    bm_gl = bmesh.new()
    bm_tapered_prism(bm_gl, (0.74, 0.34, 1.96), 0.14, 0.04, 0.26, segs=8)
    new_mesh_obj("FortressBrazierGlow", bm_gl, mats["mat_window_glow"])
    finalize_and_export("egypt_fortress_tower.glb")


# -----------------------------------------------------------------------------
# 11. Oasis Settlement & Nilometer Water Structure
# -----------------------------------------------------------------------------
def build_oasis_settlement(mats):
    bm_lim = bmesh.new()
    bm_skirt_plinth(bm_lim, 2.65, 2.35, 0.24)
    # Stepped circular stone spring rim & wellhouse arch
    bm_tapered_prism(bm_lim, (-0.24, 0.08, 0.0), 0.88, 0.82, 0.26, segs=16)
    bm_box(bm_lim, (-0.24, -0.56, 0.48), (0.86, 0.34, 0.56))
    bm_dome(bm_lim, (-0.24, -0.56, 0.76), 0.38, 0.34, 0.32, u_segs=12, v_segs=6)
    add_bevel(new_mesh_obj("OasisWellStone", bm_lim, mats["mat_limestone"]), 0.02)

    bm_tq = bmesh.new()
    # Shimmering spring water inside basin
    bm_tapered_prism(bm_tq, (-0.24, 0.08, 0.02), 0.68, 0.68, 0.16, segs=16)
    new_mesh_obj("OasisSpringWater", bm_tq, mats["mat_turquoise"])

    bm_mud = bmesh.new()
    # Whitewashed mudbrick oasis huts & shaded arcade
    bm_tapered_prism(bm_mud, (0.78, -0.22, 0.0), 0.56, 0.50, 0.74, segs=4, rot_z=math.pi * 0.25)
    bm_dome(bm_mud, (0.78, -0.22, 0.74), 0.40, 0.40, 0.28, u_segs=12, v_segs=5)
    bm_tapered_prism(bm_mud, (0.76, 0.56, 0.0), 0.42, 0.38, 0.58, segs=4, rot_z=math.pi * 0.25)
    add_bevel(new_mesh_obj("OasisHuts", bm_mud, mats["mat_mudbrick"]), 0.02)

    bm_w = bmesh.new()
    # Shaded timber pavilion & waterwheel frame
    for px in (0.34, 0.82):
        bm_box(bm_w, (px, 0.52, 0.42), (0.06, 0.06, 0.74))
    bm_box(bm_w, (0.58, 0.52, 0.80), (0.64, 0.56, 0.06))
    new_mesh_obj("OasisTimber", bm_w, mats["mat_wood"])
    finalize_and_export("egypt_oasis_settlement.glb")


# -----------------------------------------------------------------------------
# 12. Nile River Port, Pharos Beacon & Moored Felucca
# -----------------------------------------------------------------------------
def build_river_port(mats):
    bm_lim = bmesh.new()
    bm_skirt_plinth(bm_lim, 2.85, 2.55, 0.26)
    # Stepped limestone harbor quay & seawall
    bm_box(bm_lim, (-0.20, -0.15, 0.14), (2.35, 1.95, 0.28))
    bm_box(bm_lim, (-0.30, 0.88, 0.08), (1.85, 0.46, 0.16))
    # 3-tier stone Pharos harbor lighthouse
    bm_tapered_prism(bm_lim, (-0.64, -0.34, 0.28), 0.58, 0.46, 0.88, segs=4, rot_z=math.pi * 0.25)
    bm_tapered_prism(bm_lim, (-0.64, -0.34, 1.16), 0.40, 0.32, 0.68, segs=8)
    for cx in range(6):
        a = cx * math.tau / 6.0
        bm_tapered_prism(bm_lim, (-0.64 + math.cos(a) * 0.24, -0.34 + math.sin(a) * 0.24, 1.84), 0.05, 0.04, 0.34, segs=6)
    bm_dome(bm_lim, (-0.64, -0.34, 2.18), 0.28, 0.28, 0.22, u_segs=10, v_segs=5)
    add_bevel(new_mesh_obj("PortLimestone", bm_lim, mats["mat_limestone"]), 0.02)

    bm_mud = bmesh.new()
    # Harbor customs warehouse
    bm_tapered_prism(bm_mud, (0.52, -0.44, 0.28), 0.62, 0.56, 0.64, segs=4, rot_z=math.pi * 0.25, sx=1.18, sy=0.82)
    add_bevel(new_mesh_obj("PortWarehouse", bm_mud, mats["mat_mudbrick"]), 0.02)

    bm_w = bmesh.new()
    # Timber cargo crane & moored Nile felucca hull + mast
    bm_box(bm_w, (0.58, 0.64, 0.54), (0.08, 0.08, 0.62))
    bm_box(bm_w, (0.58, 0.86, 0.82), (0.07, 0.58, 0.07))
    # Moored sailboat hull at quay edge
    bm_tapered_prism(bm_w, (0.18, 1.24, 0.02), 0.16, 0.22, 0.16, segs=6, rot_z=0.0, sx=2.4, sy=0.75)
    bm_tapered_prism(bm_w, (0.18, 1.24, 0.18), 0.025, 0.015, 1.08, segs=6)
    new_mesh_obj("PortTimber", bm_w, mats["mat_wood"])

    bm_sail = bmesh.new()
    # Lateen triangular sail
    v0 = bm_sail.verts.new((0.18, 1.24, 0.34))
    v1 = bm_sail.verts.new((0.58, 1.24, 0.42))
    v2 = bm_sail.verts.new((-0.18, 1.24, 1.22))
    v3 = bm_sail.verts.new((0.18, 1.29, 0.34))
    v4 = bm_sail.verts.new((0.58, 1.29, 0.42))
    v5 = bm_sail.verts.new((-0.18, 1.29, 1.22))
    bm_sail.faces.new([v0, v1, v2])
    bm_sail.faces.new([v5, v4, v3])
    new_mesh_obj("PortFeluccaSail", bm_sail, mats["mat_sail"])

    bm_gl = bmesh.new()
    bm_tapered_prism(bm_gl, (-0.64, -0.34, 1.92), 0.14, 0.10, 0.24, segs=8)
    new_mesh_obj("PortBeaconGlow", bm_gl, mats["mat_window_glow"])
    finalize_and_export("egypt_river_port.glb")


# -----------------------------------------------------------------------------
# 13. Monumental Pylon Gateway (Winged Sun Lintel & Sphinx Pedestals)
# -----------------------------------------------------------------------------
def build_monumental_gateway(mats):
    bm_sd = bmesh.new()
    bm_skirt_plinth(bm_sd, 2.55, 1.75, 0.24)
    bm_box(bm_sd, (0.0, 0.0, 0.08), (2.40, 1.60, 0.16))
    bm_fr = bmesh.new()
    bm_cavetto_pylon(bm_sd, bm_fr, (-0.68, 0.0, 0.16), 0.86, 0.68, 1.78)
    bm_cavetto_pylon(bm_sd, bm_fr, (0.68, 0.0, 0.16), 0.86, 0.68, 1.78)
    bm_box(bm_sd, (0.0, 0.0, 1.18), (0.68, 0.56, 0.32))
    for sx in (-0.64, 0.64):
        bm_box(bm_sd, (sx, 0.62, 0.32), (0.28, 0.52, 0.32))
    add_bevel(new_mesh_obj("GatewaySandstone", bm_sd, mats["mat_sandstone"]), 0.02)
    add_bevel(new_mesh_obj("GatewayFrieze", bm_fr, mats["mat_sandstone_frieze"]), 0.015)

    bm_g = bmesh.new()
    bm_tapered_prism(bm_g, (0.0, 0.30, 1.18), 0.14, 0.14, 0.08, segs=12)
    bm_box(bm_g, (0.0, 0.30, 1.20), (0.56, 0.04, 0.10))
    new_mesh_obj("GatewayWingedSun", bm_g, mats["mat_gold"])

    bm_ban = bmesh.new()
    for sx in (-0.86, 0.86):
        bm_box(bm_ban, (sx, 0.38, 1.18), (0.16, 0.03, 0.52))
    new_mesh_obj("GatewayBanners", bm_ban, mats["mat_banner"])

    bm_v = bmesh.new()
    bm_box(bm_v, (0.0, 0.0, 0.58), (0.48, 0.58, 0.86))
    new_mesh_obj("GatewayPortal", bm_v, mats["mat_dark_arch"])
    finalize_and_export("egypt_monumental_gateway.glb")


BUILDERS = [
    ("egypt_residential_house.glb", build_residential_house),
    ("egypt_admin_palace.glb", build_admin_palace),
    ("egypt_temple_complex.glb", build_temple_complex),
    ("egypt_pyramid_complex.glb", build_pyramid_complex),
    ("egypt_step_pyramid.glb", build_step_pyramid),
    ("egypt_obelisk_precinct.glb", build_obelisk_precinct),
    ("egypt_tomb_complex.glb", build_tomb_complex),
    ("egypt_marketplace.glb", build_marketplace),
    ("egypt_granary_complex.glb", build_granary_complex),
    ("egypt_fortress_tower.glb", build_fortress_tower),
    ("egypt_oasis_settlement.glb", build_oasis_settlement),
    ("egypt_river_port.glb", build_river_port),
    ("egypt_monumental_gateway.glb", build_monumental_gateway),
]


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    for fname, fn in BUILDERS:
        mats = reset_scene()
        fn(mats)
    print(f"DONE: Built {len(BUILDERS)} distinct Egyptian architectural archetypes in {OUT_DIR}")


if __name__ == "__main__":
    main()
