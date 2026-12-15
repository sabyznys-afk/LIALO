"""Headless Blender 5.3 generator for LIALO Wave 5 High-Detail 3D Globe Diorama Kit.

Produces 25 varied, UV-mapped, multi-material .glb models in
`assets/models/globe_diorama/` featuring:
- 6 dense multi-tree forest groves (continuous interlocking canopy carpets)
- 5 distinct mountain formations (Matterhorn spires, massifs, Himalayan horns, tors, volcanoes)
- 4 distinct desert formations (crescent dunes, canyon buttes, sandstone arches, oasis)
- 2 historical vessels (Renaissance 3-masted caravel & classical Mediterranean galley)
- 8 detailed European & World hero landmarks (Gothic cathedral, walled town, Viking stave,
  windmill hamlet, Renaissance palace, Acropolis, minaret citadel, watchtower fortress)

Run:
  "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" --background --python tools/blender_build_globe_diorama_kit.py
"""

import math
import os
import random
import bpy
import bmesh
from mathutils import Matrix, Vector

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
REPO_ROOT = os.path.abspath(os.path.join(SCRIPT_DIR, ".."))
OUT_DIR = os.path.join(REPO_ROOT, "assets", "models", "globe_diorama")

MAT_SPECS = {
    "mat_trunk": ((0.30, 0.20, 0.12, 1.0), 0.90, 0.0),
    "mat_canopy": ((0.22, 0.44, 0.18, 1.0), 0.86, 0.0),
    "mat_conifer": ((0.14, 0.32, 0.16, 1.0), 0.88, 0.0),
    "mat_palm_frond": ((0.26, 0.48, 0.18, 1.0), 0.84, 0.0),
    "mat_rock": ((0.50, 0.45, 0.40, 1.0), 0.90, 0.0),
    "mat_snow": ((0.86, 0.89, 0.93, 1.0), 0.82, 0.0),
    "mat_sand": ((0.92, 0.81, 0.54, 1.0), 0.90, 0.0),
    "mat_sand_pale": ((0.96, 0.87, 0.62, 1.0), 0.90, 0.0),
    "mat_sandstone": ((0.70, 0.39, 0.22, 1.0), 0.88, 0.02),
    "mat_sandstone_red": ((0.68, 0.34, 0.20, 1.0), 0.88, 0.02),
    "mat_limestone": ((0.92, 0.84, 0.66, 1.0), 0.82, 0.02),
    "mat_stone": ((0.56, 0.52, 0.46, 1.0), 0.86, 0.02),
    "mat_terracotta": ((0.68, 0.30, 0.18, 1.0), 0.82, 0.02),
    "mat_roof": ((0.56, 0.22, 0.15, 1.0), 0.78, 0.04),
    "mat_slate": ((0.22, 0.25, 0.31, 1.0), 0.72, 0.06),
    "mat_wood": ((0.36, 0.23, 0.14, 1.0), 0.84, 0.02),
    "mat_marble": ((0.88, 0.84, 0.76, 1.0), 0.64, 0.04),
    "mat_gold": ((0.88, 0.68, 0.24, 1.0), 0.34, 0.82),
    "mat_sail": ((0.94, 0.90, 0.80, 1.0), 0.86, 0.0),
    "mat_bronze": ((0.52, 0.36, 0.18, 1.0), 0.40, 0.78),
    "mat_water": ((0.14, 0.46, 0.56, 1.0), 0.28, 0.06),
}


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats = {}
    for name, (col, rough, metal) in MAT_SPECS.items():
        mat = bpy.data.materials.new(name=name)
        mat.use_nodes = True
        bsdf = mat.node_tree.nodes.get("Principled BSDF")
        if bsdf:
            bsdf.inputs["Base Color"].default_value = col
            bsdf.inputs["Roughness"].default_value = rough
            bsdf.inputs["Metallic"].default_value = metal
        mats[name] = mat
    return mats


def create_mesh_obj(name, bm, mat, flat_shaded=False):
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
                uv_layer.data[li].uv = (v.x * 0.65 + 0.5, v.y * 0.65 + 0.5)
            elif ax >= ay and ax >= az:
                uv_layer.data[li].uv = (v.y * 0.65 + 0.5, v.z * 0.65 + 0.5)
            else:
                uv_layer.data[li].uv = (v.x * 0.65 + 0.5, v.z * 0.65 + 0.5)

    for poly in mesh.polygons:
        poly.use_smooth = not flat_shaded

    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(mat)
    return obj


def export_glb(filename):
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = bpy.data.objects[0]
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    os.makedirs(OUT_DIR, exist_ok=True)
    out_path = os.path.join(OUT_DIR, filename)
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format="GLB",
        use_selection=False,
        export_yup=True,
        export_apply=True,
        export_texcoords=True,
        export_normals=True,
        export_materials="EXPORT",
    )
    print("EXPORTED_DIORAMA_GLB:", filename, os.path.getsize(out_path))


# -----------------------------------------------------------------------------
# BMesh Geometric Primitives
# -----------------------------------------------------------------------------

def add_box(bm, center, size, rot_z=0.0, rot_y=0.0, rot_x=0.0):
    mat = (
        Matrix.Translation(center)
        @ Matrix.Rotation(rot_z, 4, "Z")
        @ Matrix.Rotation(rot_y, 4, "Y")
        @ Matrix.Rotation(rot_x, 4, "X")
        @ Matrix.Diagonal((size[0], size[1], size[2], 1.0))
    )
    bmesh.ops.create_cube(bm, size=1.0, matrix=mat)


def add_prism(bm, center, r_bot, r_top, height, segs=8, rot_z=0.0, sx=1.0, sy=1.0, tilt_x=0.0, tilt_y=0.0):
    cx, cy, cz = center
    rot = Matrix.Rotation(rot_z, 3, "Z") @ Matrix.Rotation(tilt_y, 3, "Y") @ Matrix.Rotation(tilt_x, 3, "X")
    b_verts, t_verts = [], []
    top_r = max(0.002, r_top)
    for i in range(segs):
        a = i * math.tau / segs
        ca, sa = math.cos(a), math.sin(a)
        vb = rot @ Vector((ca * r_bot * sx, sa * r_bot * sy, 0.0)) + Vector((cx, cy, cz))
        vt = rot @ Vector((ca * top_r * sx, sa * top_r * sy, height)) + Vector((cx, cy, cz))
        b_verts.append(bm.verts.new(vb))
        t_verts.append(bm.verts.new(vt))
    bm.faces.new(list(reversed(b_verts)))
    bm.faces.new(t_verts)
    for i in range(segs):
        j = (i + 1) % segs
        bm.faces.new([b_verts[i], b_verts[j], t_verts[j], t_verts[i]])


def add_cone(bm, center, r_bot, height, segs=7, rot_z=0.0, sx=1.0, sy=1.0, skew=(0.0, 0.0)):
    cx, cy, cz = center
    b_verts = []
    for i in range(segs):
        a = rot_z + i * math.tau / segs
        b_verts.append(bm.verts.new((cx + math.cos(a) * r_bot * sx, cy + math.sin(a) * r_bot * sy, cz)))
    apex = bm.verts.new((cx + skew[0], cy + skew[1], cz + height))
    bm.faces.new(list(reversed(b_verts)))
    for i in range(segs):
        j = (i + 1) % segs
        bm.faces.new([b_verts[i], b_verts[j], apex])


def add_gable_roof(bm, center, w, d, z_base, peak_h, rot_z=0.0, axis="x"):
    hw, hd = w * 0.5, d * 0.5
    rot = Matrix.Rotation(rot_z, 3, "Z")
    c_vec = Vector((center[0], center[1], center[2]))

    def mk(px, py, pz):
        return bm.verts.new(rot @ Vector((px, py, pz)) + c_vec)

    if axis == "x":
        v0, v1, v2, v3 = mk(-hw, -hd, z_base), mk(hw, -hd, z_base), mk(hw, hd, z_base), mk(-hw, hd, z_base)
        r0, r1 = mk(-hw, 0.0, z_base + peak_h), mk(hw, 0.0, z_base + peak_h)
        bm.faces.new([v0, v1, r1, r0])
        bm.faces.new([v2, v3, r0, r1])
        bm.faces.new([v3, v0, r0])
        bm.faces.new([v1, v2, r1])
        bm.faces.new([v3, v2, v1, v0])
    else:
        v0, v1, v2, v3 = mk(-hw, -hd, z_base), mk(hw, -hd, z_base), mk(hw, hd, z_base), mk(-hw, hd, z_base)
        r0, r1 = mk(0.0, -hd, z_base + peak_h), mk(0.0, hd, z_base + peak_h)
        bm.faces.new([v3, v0, r0, r1])
        bm.faces.new([v1, v2, r1, r0])
        bm.faces.new([v0, v1, r0])
        bm.faces.new([v2, v3, r1])
        bm.faces.new([v3, v2, v1, v0])


def add_dome(bm, center, rx, ry, rz, u_segs=10, v_segs=4):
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


def add_sculpted_blob(bm, center, scale_xyz, subdiv=2, seed=1, jitter=0.22):
    rng = random.Random(seed)
    res = bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=1.0)
    sx, sy, sz = scale_xyz
    cx, cy, cz = center
    for v in res["verts"]:
        wobble = 1.0 + rng.uniform(-jitter, jitter)
        if v.co.z < 0.0:
            z_mul = 0.65
        else:
            z_mul = 1.0
        v.co = Vector((v.co.x * sx * wobble + cx, v.co.y * sy * wobble + cy, v.co.z * sz * wobble * z_mul + cz))


def add_curved_tube(bm, pts, radii, segs=6):
    rings = []
    for idx, (pt, rad) in enumerate(zip(pts, radii)):
        p = Vector(pt)
        t = (Vector(pts[idx + 1]) - p).normalized() if idx < len(pts) - 1 else (p - Vector(pts[idx - 1])).normalized()
        up = Vector((0, 0, 1)) if abs(t.z) < 0.92 else Vector((1, 0, 0))
        u = t.cross(up).normalized()
        v = t.cross(u).normalized()
        rings.append([bm.verts.new(p + (u * math.cos(s * math.tau / segs) + v * math.sin(s * math.tau / segs)) * rad) for s in range(segs)])
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    for ri in range(len(rings) - 1):
        r0, r1 = rings[ri], rings[ri + 1]
        for si in range(segs):
            sj = (si + 1) % segs
            bm.faces.new([r0[si], r0[sj], r1[sj], r1[si]])


# -----------------------------------------------------------------------------
# 1. SIX DENSE MULTI-TREE FOREST GROVES
# -----------------------------------------------------------------------------

def build_forest_broadleaf(mats, variant_seed, filename, tree_specs):
    bm_trunk = bmesh.new()
    bm_canopy = bmesh.new()
    for idx, (ox, oy, h, crown_r, lobes) in enumerate(tree_specs):
        add_prism(bm_trunk, (ox, oy, 0.0), crown_r * 0.22, crown_r * 0.13, h * 0.56, segs=6, rot_z=idx * 0.7)
        for li in range(lobes):
            ang = li * math.tau / max(1, lobes) + variant_seed * 0.4
            dist = crown_r * (0.38 if li > 0 else 0.0)
            cx = ox + math.cos(ang) * dist
            cy = oy + math.sin(ang) * dist
            cz = h * (0.72 if li == 0 else 0.62 + (li % 2) * 0.10)
            rad = crown_r * (0.85 if li == 0 else 0.68)
            add_sculpted_blob(bm_canopy, (cx, cy, cz), (rad, rad * 0.94, rad * 0.78), subdiv=1, seed=variant_seed * 31 + idx * 7 + li, jitter=0.20)
    create_mesh_obj("TreeTrunk", bm_trunk, mats["mat_trunk"])
    create_mesh_obj("CanopyFoliage", bm_canopy, mats["mat_canopy"])
    export_glb(filename)


def build_forest_broadleaf_a(mats):
    trees = [
        (0.0, 0.0, 1.35, 0.58, 4),
        (-0.55, 0.35, 1.15, 0.50, 3),
        (0.58, 0.28, 1.22, 0.52, 3),
        (-0.42, -0.48, 1.08, 0.48, 3),
        (0.45, -0.44, 1.18, 0.50, 3),
        (0.05, 0.65, 1.02, 0.46, 3),
        (-0.78, -0.10, 0.96, 0.44, 2),
    ]
    build_forest_broadleaf(mats, 11, "globe_forest_broadleaf_dense_a.glb", trees)


def build_forest_broadleaf_b(mats):
    trees = [
        (0.10, -0.08, 1.42, 0.62, 4),
        (-0.62, 0.20, 1.25, 0.54, 3),
        (0.66, -0.15, 1.12, 0.48, 3),
        (-0.22, -0.60, 1.20, 0.52, 3),
        (0.32, 0.58, 1.15, 0.50, 3),
        (-0.50, -0.46, 0.95, 0.42, 2),
        (0.76, 0.36, 1.00, 0.45, 3),
        (-0.18, 0.68, 1.06, 0.46, 3),
    ]
    build_forest_broadleaf(mats, 29, "globe_forest_broadleaf_dense_b.glb", trees)


def build_forest_conifer(mats, seed, filename, tree_specs, height_bias=1.0):
    bm_trunk = bmesh.new()
    bm_canopy = bmesh.new()
    rng = random.Random(seed)
    for idx, (ox, oy, h, r) in enumerate(tree_specs):
        th = h * height_bias
        add_prism(bm_trunk, (ox, oy, 0.0), r * 0.20, r * 0.08, th * 0.42, segs=5)
        tiers = 4
        for t in range(tiers):
            f = t / float(tiers - 1)
            z0 = th * (0.20 + f * 0.48)
            rad = r * (1.08 - f * 0.56)
            cone_h = th * (0.38 - f * 0.06)
            skew = (rng.uniform(-0.04, 0.04), rng.uniform(-0.04, 0.04))
            add_cone(bm_canopy, (ox, oy, z0), rad, cone_h, segs=6, rot_z=idx * 0.5 + t * 0.45, sx=1.0, sy=0.95, skew=skew)
    create_mesh_obj("TreeTrunk", bm_trunk, mats["mat_trunk"])
    create_mesh_obj("CanopyFoliage", bm_canopy, mats["mat_conifer"])
    export_glb(filename)


def build_forest_conifer_alpine_a(mats):
    trees = [
        (0.0, 0.0, 1.48, 0.42),
        (-0.48, 0.26, 1.28, 0.38),
        (0.46, 0.30, 1.32, 0.38),
        (-0.44, -0.34, 1.18, 0.35),
        (0.42, -0.36, 1.24, 0.36),
        (0.04, 0.56, 1.10, 0.34),
        (-0.06, -0.58, 1.14, 0.34),
        (-0.74, -0.04, 1.02, 0.32),
        (0.74, 0.02, 1.06, 0.32),
    ]
    build_forest_conifer(mats, 41, "globe_forest_conifer_alpine_a.glb", trees, 1.0)


def build_forest_conifer_taiga_b(mats):
    trees = [
        (0.05, 0.05, 1.62, 0.36),
        (-0.44, 0.34, 1.44, 0.34),
        (0.50, 0.24, 1.48, 0.34),
        (-0.52, -0.28, 1.35, 0.32),
        (0.38, -0.44, 1.38, 0.33),
        (-0.08, 0.62, 1.25, 0.31),
        (0.08, -0.62, 1.22, 0.30),
        (0.76, -0.10, 1.16, 0.29),
    ]
    build_forest_conifer(mats, 57, "globe_forest_conifer_taiga_b.glb", trees, 1.08)


def build_forest_mediterranean_grove(mats):
    bm_trunk = bmesh.new()
    bm_canopy = bmesh.new()
    cypress_pts = [(-0.45, 0.30, 1.55), (-0.18, -0.42, 1.42), (0.54, 0.22, 1.48), (0.28, -0.48, 1.30)]
    for i, (ox, oy, h) in enumerate(cypress_pts):
        add_prism(bm_trunk, (ox, oy, 0.0), 0.07, 0.04, h * 0.35, segs=5)
        add_prism(bm_canopy, (ox, oy, h * 0.18), 0.22, 0.04, h * 0.82, segs=7, rot_z=i * 0.6)
    pine_pts = [(0.05, 0.06, 1.18, 0.50), (-0.64, -0.18, 1.02, 0.44), (0.58, -0.20, 1.05, 0.42)]
    for i, (ox, oy, h, r) in enumerate(pine_pts):
        add_curved_tube(bm_trunk, [(ox, oy, 0.0), (ox + 0.04, oy, h * 0.45), (ox, oy + 0.03, h * 0.82)], [0.09, 0.07, 0.05], segs=5)
        add_sculpted_blob(bm_canopy, (ox, oy + 0.02, h * 0.88), (r * 1.15, r * 1.05, r * 0.42), subdiv=1, seed=71 + i, jitter=0.16)
    create_mesh_obj("TreeTrunk", bm_trunk, mats["mat_trunk"])
    create_mesh_obj("CanopyFoliage", bm_canopy, mats["mat_canopy"])
    export_glb("globe_forest_mediterranean_grove.glb")


def build_forest_palm_oasis(mats):
    bm_trunk = bmesh.new()
    bm_fronds = bmesh.new()
    palms = [
        (0.0, 0.0, 1.45, 0.14, 0.06),
        (-0.42, 0.28, 1.18, -0.18, 0.12),
        (0.44, 0.22, 1.24, 0.20, 0.08),
        (-0.34, -0.36, 1.08, -0.12, -0.16),
        (0.36, -0.34, 1.14, 0.16, -0.14),
        (0.04, 0.52, 0.98, 0.02, 0.20),
        (-0.62, -0.02, 0.94, -0.22, 0.0),
    ]
    for i, (ox, oy, h, dx, dy) in enumerate(palms):
        pts = [(ox, oy, 0.0), (ox + dx * 0.35, oy + dy * 0.35, h * 0.48), (ox + dx, oy + dy, h)]
        add_curved_tube(bm_trunk, pts, [0.08, 0.06, 0.038], segs=5)
        top = pts[-1]
        for fi in range(6):
            ang = fi * math.tau / 6.0 + i * 0.4
            dir_v = Vector((math.cos(ang), math.sin(ang), 0.0))
            v0 = bm_fronds.verts.new(Vector(top))
            v1 = bm_fronds.verts.new(Vector(top) + dir_v * 0.22 + Vector((0, 0, 0.08)) + Vector((-dir_v.y, dir_v.x, 0)) * 0.08)
            v2 = bm_fronds.verts.new(Vector(top) + dir_v * 0.22 + Vector((0, 0, 0.08)) - Vector((-dir_v.y, dir_v.x, 0)) * 0.08)
            v3 = bm_fronds.verts.new(Vector(top) + dir_v * 0.48 + Vector((0, 0, -0.10)))
            bm_fronds.faces.new([v0, v1, v3])
            bm_fronds.faces.new([v0, v3, v2])
    create_mesh_obj("TreeTrunk", bm_trunk, mats["mat_trunk"])
    create_mesh_obj("CanopyPalm", bm_fronds, mats["mat_palm_frond"])
    export_glb("globe_forest_palm_oasis.glb")


# -----------------------------------------------------------------------------
# 2. FIVE DISTINCT HIGH-DETAIL MOUNTAIN FORMATIONS (Rock + SnowCap)
# -----------------------------------------------------------------------------

def add_faceted_peak(bm_rock, bm_snow, center, rx, ry, h, segs=9, seed=1, snow_start=0.62, twist=0.18):
    rng = random.Random(seed)
    cx, cy, cz = center
    rings = []
    # Flared skirt below cz so mountains anchor deeply without floating at globe curvature edges
    ring_heights = [-0.26, 0.04, 0.32, snow_start, 0.82]
    ring_scales = [1.48, 1.12, 0.76, 0.46, 0.21]
    ang_offsets = [rng.uniform(-0.12, 0.12) for _ in range(segs)]
    for ri, (hf, sc) in enumerate(zip(ring_heights, ring_scales)):
        ring = []
        for si in range(segs):
            a = si * math.tau / segs + ri * twist + ang_offsets[si] * (0.4 if ri < 2 else 0.8)
            ridge_wob = 1.0 + (0.18 if si % 2 == 0 else -0.10) + rng.uniform(-0.14, 0.14)
            z_var = rng.uniform(-0.12, 0.12) * h if ri == 3 else (rng.uniform(-0.04, 0.04) * h if 1 <= ri <= 2 else 0.0)
            z_j = hf * h + z_var
            ring.append((cx + math.cos(a) * rx * sc * ridge_wob, cy + math.sin(a) * ry * sc * ridge_wob, cz + z_j))
        rings.append(ring)
    apex_pt = (cx + rng.uniform(-0.06, 0.06) * rx, cy + rng.uniform(-0.06, 0.06) * ry, cz + h)

    # Lower rock bands (rings 0 -> 1 -> 2 -> 3)
    for ri in range(3):
        r0 = [bm_rock.verts.new(p) for p in rings[ri]]
        r1 = [bm_rock.verts.new(p) for p in rings[ri + 1]]
        if ri == 0:
            bm_rock.faces.new(list(reversed(r0)))
        for si in range(segs):
            sj = (si + 1) % segs
            bm_rock.faces.new([r0[si], r0[sj], r1[sj], r1[si]])
    bm_rock.faces.new([bm_rock.verts.new(p) for p in rings[3]])

    # Upper alpine ridge snowfield (rings 3 -> 4 -> apex)
    if bm_snow is not None:
        s0 = [bm_snow.verts.new(p) for p in rings[3]]
        s1 = [bm_snow.verts.new(p) for p in rings[4]]
        ap = bm_snow.verts.new(apex_pt)
        bm_snow.faces.new(list(reversed(s0)))
        for si in range(segs):
            sj = (si + 1) % segs
            bm_snow.faces.new([s0[si], s0[sj], s1[sj], s1[si]])
            bm_snow.faces.new([s1[si], s1[sj], ap])


def build_mtn_alpine_spire(mats):
    bm_rock, bm_snow = bmesh.new(), bmesh.new()
    add_faceted_peak(bm_rock, bm_snow, (0.0, 0.0, 0.0), 0.86, 0.78, 1.48, segs=9, seed=101, snow_start=0.58)
    add_faceted_peak(bm_rock, bm_snow, (-0.58, 0.24, 0.0), 0.62, 0.56, 1.02, segs=8, seed=102, snow_start=0.64)
    add_faceted_peak(bm_rock, bm_snow, (0.56, -0.24, 0.0), 0.58, 0.54, 0.96, segs=8, seed=103, snow_start=0.66)
    add_faceted_peak(bm_rock, None, (-0.10, -0.58, 0.0), 0.56, 0.50, 0.66, segs=7, seed=104, snow_start=0.95)
    create_mesh_obj("MountainRock", bm_rock, mats["mat_rock"], flat_shaded=True)
    create_mesh_obj("MountainSnowCap", bm_snow, mats["mat_snow"], flat_shaded=True)
    export_glb("globe_mtn_alpine_spire.glb")


def build_mtn_ridge_massif(mats):
    bm_rock, bm_snow = bmesh.new(), bmesh.new()
    add_faceted_peak(bm_rock, bm_snow, (-0.68, -0.06, 0.0), 0.76, 0.68, 1.10, segs=9, seed=111, snow_start=0.64)
    add_faceted_peak(bm_rock, bm_snow, (0.0, 0.08, 0.0), 0.90, 0.74, 1.32, segs=9, seed=112, snow_start=0.60)
    add_faceted_peak(bm_rock, bm_snow, (0.72, -0.08, 0.0), 0.72, 0.64, 1.06, segs=8, seed=113, snow_start=0.66)
    add_faceted_peak(bm_rock, None, (-0.28, -0.50, 0.0), 0.56, 0.48, 0.68, segs=7, seed=114, snow_start=0.95)
    create_mesh_obj("MountainRock", bm_rock, mats["mat_rock"], flat_shaded=True)
    create_mesh_obj("MountainSnowCap", bm_snow, mats["mat_snow"], flat_shaded=True)
    export_glb("globe_mtn_ridge_massif.glb")


def build_mtn_himalaya_horn(mats):
    bm_rock, bm_snow = bmesh.new(), bmesh.new()
    add_faceted_peak(bm_rock, bm_snow, (-0.24, 0.04, 0.0), 0.96, 0.84, 1.72, segs=10, seed=121, snow_start=0.50)
    add_faceted_peak(bm_rock, bm_snow, (0.56, -0.14, 0.0), 0.76, 0.68, 1.38, segs=9, seed=122, snow_start=0.54)
    add_faceted_peak(bm_rock, bm_snow, (-0.72, -0.34, 0.0), 0.64, 0.56, 1.06, segs=8, seed=123, snow_start=0.58)
    create_mesh_obj("MountainRock", bm_rock, mats["mat_rock"], flat_shaded=True)
    create_mesh_obj("MountainSnowCap", bm_snow, mats["mat_snow"], flat_shaded=True)
    export_glb("globe_mtn_himalaya_horn.glb")


def build_mtn_highland_crag(mats):
    bm_rock = bmesh.new()
    add_faceted_peak(bm_rock, None, (0.0, 0.0, 0.0), 0.86, 0.78, 0.88, segs=9, seed=131, snow_start=0.95)
    add_faceted_peak(bm_rock, None, (-0.58, 0.26, 0.0), 0.64, 0.56, 0.70, segs=8, seed=132, snow_start=0.95)
    add_faceted_peak(bm_rock, None, (0.54, -0.22, 0.0), 0.60, 0.52, 0.64, segs=8, seed=133, snow_start=0.95)
    create_mesh_obj("MountainRock", bm_rock, mats["mat_rock"], flat_shaded=True)
    export_glb("globe_mtn_highland_crag.glb")


def build_mtn_volcanic_peak(mats):
    bm_rock, bm_rim = bmesh.new(), bmesh.new()
    segs = 14
    s_v, b_v, m_v, t_v, in_v = [], [], [], [], []
    for i in range(segs):
        a = i * math.tau / segs
        w = 1.0 + 0.10 * math.sin(i * 3.0)
        s_v.append(bm_rock.verts.new((math.cos(a) * 1.24 * w, math.sin(a) * 1.18 * w, -0.24)))
        b_v.append(bm_rock.verts.new((math.cos(a) * 0.96 * w, math.sin(a) * 0.92 * w, 0.05)))
        m_v.append(bm_rock.verts.new((math.cos(a) * 0.58 * w, math.sin(a) * 0.55 * w, 0.62)))
        t_v.append(bm_rock.verts.new((math.cos(a) * 0.30, math.sin(a) * 0.28, 1.18 + 0.05 * math.cos(i * 2.0))))
        in_v.append(bm_rock.verts.new((math.cos(a) * 0.14, math.sin(a) * 0.13, 0.98)))
    bm_rock.faces.new(list(reversed(s_v)))
    bm_rock.faces.new(in_v)
    for i in range(segs):
        j = (i + 1) % segs
        bm_rock.faces.new([s_v[i], s_v[j], b_v[j], b_v[i]])
        bm_rock.faces.new([b_v[i], b_v[j], m_v[j], m_v[i]])
        bm_rock.faces.new([m_v[i], m_v[j], t_v[j], t_v[i]])
        bm_rock.faces.new([t_v[i], t_v[j], in_v[j], in_v[i]])
    add_dome(bm_rim, (0.0, 0.0, 0.98), 0.14, 0.13, 0.06, u_segs=8, v_segs=2)
    create_mesh_obj("MountainRock", bm_rock, mats["mat_slate"], flat_shaded=True)
    create_mesh_obj("MountainCaldera", bm_rim, mats["mat_terracotta"])
    export_glb("globe_mtn_volcanic_peak.glb")


# -----------------------------------------------------------------------------
# 3. FOUR DISTINCT DESERT FORMATIONS (Golden Sand Dunes vs Terracotta Mesas)
# -----------------------------------------------------------------------------

def build_desert_dune_crescent(mats):
    bm_sand = bmesh.new()
    segs = 11
    for cx, cy, scale_xy, h in [(0.0, 0.08, 1.15, 0.52), (-0.36, -0.42, 0.82, 0.38), (0.42, -0.34, 0.70, 0.32)]:
        pts = [(cx - 1.02 * scale_xy + i * (2.04 * scale_xy / (segs - 1)), cy + math.sin(i * (math.pi / (segs - 1))) * 0.42 * scale_xy) for i in range(segs)]
        front, crest, back = [], [], []
        for idx, (px, py) in enumerate(pts):
            arch = math.sin((idx / float(segs - 1)) * math.pi)
            zh = h * (0.08 + 0.92 * arch)
            front.append(bm_sand.verts.new((px, py - 0.34 * arch - 0.14, -0.14)))
            crest.append(bm_sand.verts.new((px, py + 0.03 * arch, zh)))
            back.append(bm_sand.verts.new((px, py + 0.56 * arch + 0.16, -0.14)))
        for idx in range(segs - 1):
            bm_sand.faces.new([front[idx], front[idx + 1], crest[idx + 1], crest[idx]])
            bm_sand.faces.new([crest[idx], crest[idx + 1], back[idx + 1], back[idx]])
            bm_sand.faces.new([back[idx], back[idx + 1], front[idx + 1], front[idx]])
    create_mesh_obj("DesertSandPale", bm_sand, mats["mat_sand_pale"])
    export_glb("globe_desert_dune_crescent.glb")


def build_desert_canyon_butte(mats):
    bm_rock = bmesh.new()
    add_prism(bm_rock, (0.0, 0.0, -0.18), 0.96, 0.78, 0.40, segs=8, sx=1.20, sy=0.84)
    add_prism(bm_rock, (0.02, -0.02, 0.22), 0.60, 0.48, 0.38, segs=8, sx=1.12, sy=0.80)
    add_prism(bm_rock, (0.04, 0.0, 0.60), 0.42, 0.36, 0.30, segs=7, sx=1.04, sy=0.74)
    add_prism(bm_rock, (-0.50, 0.20, -0.16), 0.28, 0.14, 0.80, segs=6)
    create_mesh_obj("DesertSandstone", bm_rock, mats["mat_sandstone_red"], flat_shaded=True)
    export_glb("globe_desert_canyon_butte.glb")


def build_desert_rock_arch(mats):
    bm_rock = bmesh.new()
    add_prism(bm_rock, (-0.56, 0.0, -0.18), 0.34, 0.20, 0.88, segs=7)
    add_prism(bm_rock, (0.56, 0.0, -0.18), 0.34, 0.20, 0.88, segs=7)
    add_box(bm_rock, (0.0, 0.0, 0.68), (1.30, 0.34, 0.22))
    add_prism(bm_rock, (0.0, 0.0, 0.79), 0.38, 0.22, 0.18, segs=7, sx=1.55, sy=0.70)
    add_prism(bm_rock, (-0.42, 0.30, -0.18), 0.36, 0.20, 0.38, segs=6)
    create_mesh_obj("DesertSandstone", bm_rock, mats["mat_sandstone_red"], flat_shaded=True)
    export_glb("globe_desert_rock_arch.glb")


def build_desert_oasis_palms(mats):
    bm_sand = bmesh.new()
    bm_water = bmesh.new()
    bm_trunk = bmesh.new()
    bm_frond = bmesh.new()
    add_prism(bm_water, (0.0, 0.0, 0.02), 0.46, 0.46, 0.06, segs=10)
    for i in range(6):
        a = i * math.tau / 6.0
        add_sculpted_blob(bm_sand, (math.cos(a) * 0.56, math.sin(a) * 0.52, 0.08), (0.38, 0.32, 0.14), subdiv=1, seed=220 + i)
    for i, (ox, oy, h) in enumerate([(-0.46, 0.18, 0.92), (0.48, -0.14, 0.86), (0.14, 0.46, 0.78)]):
        add_curved_tube(bm_trunk, [(ox, oy, 0.04), (ox * 0.85, oy * 0.85, h * 0.5), (ox * 0.72, oy * 0.72, h)], [0.06, 0.045, 0.03], segs=5)
        add_sculpted_blob(bm_frond, (ox * 0.72, oy * 0.72, h + 0.04), (0.32, 0.30, 0.14), subdiv=1, seed=230 + i, jitter=0.22)
    create_mesh_obj("DesertSand", bm_sand, mats["mat_sand"])
    create_mesh_obj("WaterBasin", bm_water, mats["mat_water"])
    create_mesh_obj("TreeTrunk", bm_trunk, mats["mat_trunk"])
    create_mesh_obj("CanopyPalm", bm_frond, mats["mat_palm_frond"])
    export_glb("globe_desert_oasis_palms.glb")


# -----------------------------------------------------------------------------
# 4. TWO DETAILED HISTORICAL SHIPS (Caravel & Mediterranean Galley)
# -----------------------------------------------------------------------------

def build_ship_caravel(mats):
    bm_hull, bm_sail, bm_gold = bmesh.new(), bmesh.new(), bmesh.new()
    # Curved ship hull keel -> wide waist -> tapered bow (+Y forward)
    hull_pts = [(0.0, -0.95, 0.18), (0.0, -0.45, 0.16), (0.0, 0.15, 0.14), (0.0, 0.72, 0.16), (0.0, 1.05, 0.24)]
    add_curved_tube(bm_hull, hull_pts, [0.22, 0.34, 0.36, 0.22, 0.04], segs=8)
    # Forecastle & High Stern Castle
    add_box(bm_hull, (0.0, -0.68, 0.40), (0.44, 0.52, 0.28))
    add_box(bm_hull, (0.0, 0.56, 0.34), (0.34, 0.32, 0.18))
    # Bowsprit
    add_prism(bm_hull, (0.0, 0.85, 0.38), 0.035, 0.015, 0.52, segs=5, tilt_x=-1.18)
    # 3 Masts & Yards + Crow's nest
    for my, mh, sw, sh in [(0.38, 0.92, 0.54, 0.44), (-0.08, 1.24, 0.72, 0.58), (-0.65, 0.84, 0.44, 0.38)]:
        add_prism(bm_hull, (0.0, my, 0.28), 0.032, 0.016, mh, segs=6)
        add_box(bm_hull, (0.0, my, 0.28 + mh * 0.72), (sw * 1.05, 0.035, 0.035))
        # Billowing curved sail quad strips
        z_bot = 0.28 + mh * 0.22
        add_box(bm_sail, (0.0, my + 0.06, z_bot + sh * 0.5), (sw, 0.06, sh), rot_x=-0.12)
    add_prism(bm_gold, (0.0, -0.08, 1.18), 0.09, 0.11, 0.08, segs=6)
    add_box(bm_gold, (0.0, -0.92, 0.44), (0.46, 0.06, 0.14))
    create_mesh_obj("ShipWood", bm_hull, mats["mat_wood"])
    create_mesh_obj("ShipSail", bm_sail, mats["mat_sail"])
    create_mesh_obj("GoldTrim", bm_gold, mats["mat_gold"])
    export_glb("globe_ship_caravel.glb")


def build_ship_galley(mats):
    bm_hull, bm_sail, bm_bronze = bmesh.new(), bmesh.new(), bmesh.new()
    hull_pts = [(0.0, -1.05, 0.16), (0.0, -0.45, 0.12), (0.0, 0.20, 0.12), (0.0, 0.82, 0.14), (0.0, 1.15, 0.18)]
    add_curved_tube(bm_hull, hull_pts, [0.16, 0.26, 0.26, 0.18, 0.05], segs=8)
    # Bronze ram prow & curved aplustre stern
    add_cone(bm_bronze, (0.0, 1.05, 0.14), 0.09, 0.28, segs=6, rot_z=0.0, sx=0.7, sy=1.1, skew=(0.0, 0.22))
    add_curved_tube(bm_hull, [(0.0, -0.95, 0.24), (0.0, -1.12, 0.46), (0.0, -1.02, 0.64)], [0.07, 0.05, 0.03], segs=5)
    # Side oars (5 per side)
    for oy in (-0.45, -0.22, 0.02, 0.25, 0.48):
        for sx_dir in (-1.0, 1.0):
            add_prism(bm_hull, (sx_dir * 0.24, oy, 0.16), 0.015, 0.012, 0.34, segs=4, tilt_y=sx_dir * 1.25)
    # Central Mast & Square Painted Sail
    add_prism(bm_hull, (0.0, 0.06, 0.20), 0.032, 0.018, 1.05, segs=6)
    add_box(bm_hull, (0.0, 0.06, 0.96), (0.76, 0.035, 0.035))
    add_box(bm_sail, (0.0, 0.12, 0.66), (0.70, 0.06, 0.52), rot_x=-0.10)
    create_mesh_obj("ShipWood", bm_hull, mats["mat_wood"])
    create_mesh_obj("ShipSail", bm_sail, mats["mat_sail"])
    create_mesh_obj("GoldRam", bm_bronze, mats["mat_bronze"])
    export_glb("globe_ship_galley.glb")


# -----------------------------------------------------------------------------
# 5. EIGHT HIGH-DETAIL HISTORICAL HERO LANDMARKS
# -----------------------------------------------------------------------------

def build_landmark_gothic_cathedral(mats):
    bm_stone, bm_roof, bm_gold = bmesh.new(), bmesh.new(), bmesh.new()
    # Nave, Transept & Apse
    add_box(bm_stone, (0.0, 0.0, 0.42), (0.78, 1.45, 0.84))
    add_box(bm_stone, (0.0, 0.15, 0.38), (1.28, 0.46, 0.76))
    add_gable_roof(bm_roof, (0.0, 0.0, 0.0), 0.82, 1.48, 0.84, 0.36, axis="y")
    add_gable_roof(bm_roof, (0.0, 0.15, 0.0), 1.32, 0.48, 0.76, 0.28, axis="x")
    # Flying buttresses along nave flanks
    for sy in (-0.42, -0.14, 0.46):
        for sx in (-0.50, 0.50):
            add_box(bm_stone, (sx, sy, 0.34), (0.20, 0.12, 0.68))
    # Twin Front Gothic Towers + Spires
    for tx in (-0.30, 0.30):
        add_box(bm_stone, (tx, -0.78, 0.64), (0.30, 0.30, 1.28))
        add_cone(bm_roof, (tx, -0.78, 1.28), 0.19, 0.62, segs=4, rot_z=math.pi * 0.25)
        add_prism(bm_gold, (tx, -0.78, 1.90), 0.025, 0.01, 0.12, segs=4)
    # Crossing Fleche Spire
    add_cone(bm_roof, (0.0, 0.15, 1.12), 0.12, 0.48, segs=4, rot_z=math.pi * 0.25)
    create_mesh_obj("StoneWall", bm_stone, mats["mat_stone"])
    create_mesh_obj("SlateRoof", bm_roof, mats["mat_slate"])
    create_mesh_obj("GoldCross", bm_gold, mats["mat_gold"])
    export_glb("globe_landmark_gothic_cathedral.glb")


def build_landmark_walled_town(mats):
    bm_stone, bm_roof, bm_wood = bmesh.new(), bmesh.new(), bmesh.new()
    # Defensive curtain walls + 4 corner bastion towers
    for wx, wy, ww, wd in [(0.0, -0.78, 1.56, 0.16), (0.0, 0.78, 1.56, 0.16), (-0.78, 0.0, 0.16, 1.56), (0.78, 0.0, 0.16, 1.56)]:
        add_box(bm_stone, (wx, wy, 0.22), (ww, wd, 0.44))
    for cx, cy in [(-0.78, -0.78), (0.78, -0.78), (-0.78, 0.78), (0.78, 0.78)]:
        add_prism(bm_stone, (cx, cy, 0.0), 0.18, 0.16, 0.62, segs=8)
        add_cone(bm_roof, (cx, cy, 0.62), 0.21, 0.28, segs=8)
    # Central Town Hall Bell Tower + 4 Gable Burgher Houses
    add_box(bm_stone, (0.0, 0.0, 0.46), (0.34, 0.34, 0.92))
    add_cone(bm_roof, (0.0, 0.0, 0.92), 0.24, 0.40, segs=4, rot_z=math.pi * 0.25)
    for hx, hy, hw, hd, hh, ax in [(-0.38, -0.34, 0.38, 0.32, 0.34, "x"), (0.38, -0.32, 0.36, 0.34, 0.36, "y"), (-0.36, 0.38, 0.40, 0.32, 0.32, "y"), (0.38, 0.38, 0.36, 0.34, 0.38, "x")]:
        add_box(bm_wood, (hx, hy, hh * 0.5), (hw, hd, hh))
        add_gable_roof(bm_roof, (hx, hy, 0.0), hw + 0.04, hd + 0.04, hh, 0.20, axis=ax)
    create_mesh_obj("StoneWall", bm_stone, mats["mat_stone"])
    create_mesh_obj("TerracottaRoof", bm_roof, mats["mat_roof"])
    create_mesh_obj("TimberHouses", bm_wood, mats["mat_wood"])
    export_glb("globe_landmark_walled_town.glb")


def build_landmark_viking_stave(mats):
    bm_wood, bm_roof, bm_gold = bmesh.new(), bmesh.new(), bmesh.new()
    # Multi-tiered dark timber stave church
    add_box(bm_wood, (0.0, 0.0, 0.24), (1.10, 0.92, 0.48))
    add_gable_roof(bm_roof, (0.0, 0.0, 0.0), 1.24, 1.04, 0.48, 0.34, axis="y")
    add_box(bm_wood, (0.0, 0.0, 0.66), (0.76, 0.66, 0.36))
    add_gable_roof(bm_roof, (0.0, 0.0, 0.0), 0.88, 0.78, 0.84, 0.32, axis="y")
    add_box(bm_wood, (0.0, 0.0, 1.05), (0.44, 0.44, 0.32))
    add_cone(bm_roof, (0.0, 0.0, 1.21), 0.30, 0.48, segs=4, rot_z=math.pi * 0.25)
    # Dragon-prow gable finials
    for py in (-0.54, 0.54):
        add_prism(bm_gold, (0.0, py, 0.82), 0.04, 0.015, 0.22, segs=4, tilt_x=(-0.3 if py < 0 else 0.3))
    create_mesh_obj("TimberWood", bm_wood, mats["mat_wood"])
    create_mesh_obj("SlateRoof", bm_roof, mats["mat_slate"])
    create_mesh_obj("GoldFinials", bm_gold, mats["mat_gold"])
    export_glb("globe_landmark_viking_stave.glb")


def build_landmark_windmill_hamlet(mats):
    bm_stone, bm_wood, bm_roof, bm_sail = bmesh.new(), bmesh.new(), bmesh.new(), bmesh.new()
    # Tapered octagonal windmill tower + rotating cap roof
    add_prism(bm_stone, (0.0, 0.0, 0.0), 0.40, 0.26, 0.96, segs=8)
    add_cone(bm_roof, (0.0, 0.0, 0.96), 0.32, 0.30, segs=8)
    # 4 Timber Windmill Sails tilted nicely at front (+Y)
    for si in range(4):
        ang = si * (math.pi * 0.5) + 0.35
        dx, dz = math.cos(ang), math.sin(ang)
        add_box(bm_wood, (dx * 0.26, -0.32, 0.86 + dz * 0.26), (0.05, 0.05, 0.54), rot_y=ang - math.pi * 0.5)
        add_box(bm_sail, (dx * 0.30, -0.35, 0.86 + dz * 0.30), (0.14, 0.02, 0.42), rot_y=ang - math.pi * 0.5)
    # Adjacent timber farm cottage
    add_box(bm_wood, (0.64, 0.16, 0.18), (0.48, 0.42, 0.36))
    add_gable_roof(bm_roof, (0.64, 0.16, 0.0), 0.54, 0.48, 0.36, 0.24, axis="x")
    create_mesh_obj("StoneTower", bm_stone, mats["mat_stone"])
    create_mesh_obj("TimberWood", bm_wood, mats["mat_wood"])
    create_mesh_obj("TerracottaRoof", bm_roof, mats["mat_roof"])
    create_mesh_obj("ShipSail", bm_sail, mats["mat_sail"])
    export_glb("globe_landmark_windmill_hamlet.glb")


def build_landmark_renaissance_palace(mats):
    bm_stone, bm_roof, bm_marble, bm_gold = bmesh.new(), bmesh.new(), bmesh.new(), bmesh.new()
    # Palazzo wings & raised drum
    add_box(bm_stone, (0.0, 0.0, 0.32), (1.36, 0.92, 0.64))
    add_prism(bm_marble, (0.0, 0.0, 0.64), 0.36, 0.34, 0.30, segs=12)
    add_dome(bm_roof, (0.0, 0.0, 0.94), 0.36, 0.36, 0.38, u_segs=12, v_segs=4)
    add_prism(bm_gold, (0.0, 0.0, 1.32), 0.06, 0.02, 0.16, segs=6)
    # Tall Venetian Campanile bell tower
    add_box(bm_stone, (-0.82, -0.18, 0.66), (0.28, 0.28, 1.32))
    add_cone(bm_roof, (-0.82, -0.18, 1.32), 0.22, 0.42, segs=4, rot_z=math.pi * 0.25)
    create_mesh_obj("TerracottaWall", bm_stone, mats["mat_terracotta"])
    create_mesh_obj("TerracottaRoof", bm_roof, mats["mat_roof"])
    create_mesh_obj("MarbleDrum", bm_marble, mats["mat_marble"])
    create_mesh_obj("GoldLantern", bm_gold, mats["mat_gold"])
    export_glb("globe_landmark_renaissance_palace.glb")


def build_landmark_acropolis(mats):
    bm_marble, bm_roof = bmesh.new(), bmesh.new()
    # 3-stepped Stylobate platform
    for st in range(3):
        add_box(bm_marble, (0.0, 0.0, 0.05 + st * 0.08), (1.42 - st * 0.10, 0.96 - st * 0.08, 0.08))
    # Peristyle fluted columns
    for ix in range(6):
        px = -0.52 + ix * (1.04 / 5.0)
        for py in (-0.34, 0.34):
            add_prism(bm_marble, (px, py, 0.25), 0.048, 0.040, 0.48, segs=8)
    for py in (-0.12, 0.12):
        for px in (-0.52, 0.52):
            add_prism(bm_marble, (px, py, 0.25), 0.048, 0.040, 0.48, segs=8)
    # Inner cella & entablature + pediment roof
    add_box(bm_marble, (0.0, 0.0, 0.48), (0.82, 0.46, 0.44))
    add_box(bm_marble, (0.0, 0.0, 0.77), (1.18, 0.80, 0.09))
    add_gable_roof(bm_roof, (0.0, 0.0, 0.0), 1.22, 0.84, 0.81, 0.22, axis="x")
    create_mesh_obj("MarbleParthenon", bm_marble, mats["mat_marble"])
    create_mesh_obj("TerracottaRoof", bm_roof, mats["mat_terracotta"])
    export_glb("globe_landmark_acropolis.glb")


def build_landmark_minaret_citadel(mats):
    bm_sandstone, bm_marble, bm_gold = bmesh.new(), bmesh.new(), bmesh.new()
    add_box(bm_sandstone, (0.0, 0.0, 0.30), (1.18, 1.06, 0.60))
    add_prism(bm_marble, (0.0, 0.0, 0.60), 0.40, 0.38, 0.20, segs=12)
    add_dome(bm_gold, (0.0, 0.0, 0.80), 0.42, 0.42, 0.40, u_segs=12, v_segs=4)
    for mx, my in [(-0.54, -0.48), (0.54, -0.48)]:
        add_prism(bm_sandstone, (mx, my, 0.0), 0.12, 0.09, 1.18, segs=8)
        add_cone(bm_gold, (mx, my, 1.18), 0.11, 0.28, segs=8)
    create_mesh_obj("DesertCitadel", bm_sandstone, mats["mat_sandstone"])
    create_mesh_obj("MarbleDrum", bm_marble, mats["mat_marble"])
    create_mesh_obj("GoldDomes", bm_gold, mats["mat_gold"])
    export_glb("globe_landmark_minaret_citadel.glb")


def build_landmark_watchtower_fortress(mats):
    bm_stone, bm_roof = bmesh.new(), bmesh.new()
    add_prism(bm_stone, (0.0, 0.0, 0.0), 0.56, 0.48, 0.45, segs=6)
    add_box(bm_stone, (0.0, 0.0, 0.72), (0.52, 0.52, 0.74))
    for cx, cy in [(-0.24, -0.24), (0.24, -0.24), (-0.24, 0.24), (0.24, 0.24)]:
        add_box(bm_stone, (cx, cy, 1.16), (0.14, 0.14, 0.16))
    add_cone(bm_roof, (0.0, 0.0, 1.12), 0.34, 0.42, segs=4, rot_z=math.pi * 0.25)
    add_prism(bm_stone, (0.48, 0.22, 0.0), 0.22, 0.18, 0.72, segs=6)
    add_cone(bm_roof, (0.48, 0.22, 0.72), 0.22, 0.24, segs=6)
    create_mesh_obj("StoneFortress", bm_stone, mats["mat_stone"])
    create_mesh_obj("SlateRoof", bm_roof, mats["mat_slate"])
    export_glb("globe_landmark_watchtower_fortress.glb")


# -----------------------------------------------------------------------------
# 6. WAVE 6 HIGH-DETAIL EGYPTIAN MONUMENTS & 3D CONSTRUCTING STONE BRIDGE KIT
# -----------------------------------------------------------------------------

def add_egyptian_pyramid(bm_limestone, bm_gold, cx, cy, base_r, h, gold_tip_frac=0.14, terraces=4):
    """Sculpts a crisp stepped/cased 4-sided pyramid with gleaming electrum pyramidion (deeply grounded skirt)."""
    rot = math.pi * 0.25
    split_h = h * (1.0 - gold_tip_frac)
    top_r = base_r * gold_tip_frac
    # Deep masonry skirt (-0.18..0.06) so pyramid sits firmly in terrain without any giant saucer plinth
    apron_h = h * 0.08
    add_box(bm_limestone, (cx, cy, apron_h * 0.5 - 0.09), (base_r * 1.46, base_r * 1.46, apron_h + 0.18))
    for ti in range(terraces):
        f0 = ti / float(terraces)
        f1 = (ti + 1) / float(terraces)
        z0 = apron_h + f0 * (split_h - apron_h)
        zh = (split_h - apron_h) / float(terraces)
        r0 = base_r * (1.0 - f0 * (1.0 - gold_tip_frac))
        r1 = base_r * (1.0 - f1 * (1.0 - gold_tip_frac))
        add_prism(bm_limestone, (cx, cy, z0), r0, r1, zh, segs=4, rot_z=rot)
    add_cone(bm_gold, (cx, cy, split_h), top_r, h * gold_tip_frac, segs=4, rot_z=rot)


def build_landmark_giza_complex(mats):
    bm_lime = bmesh.new()
    bm_sandstone = bmesh.new()
    bm_gold = bmesh.new()

    # 1) Great Pyramid of Khufu (North-East)
    add_egyptian_pyramid(bm_lime, bm_gold, -0.40, 0.34, 0.68, 1.18, gold_tip_frac=0.14, terraces=4)
    # 2) Pyramid of Khafre (Center-West)
    add_egyptian_pyramid(bm_lime, bm_gold, 0.42, 0.14, 0.58, 0.98, gold_tip_frac=0.16, terraces=4)
    # 3) Pyramid of Menkaure (South-West) + 2 Queen's Pyramids
    add_egyptian_pyramid(bm_lime, bm_gold, 0.64, -0.48, 0.36, 0.64, gold_tip_frac=0.17, terraces=3)
    for qx, qy in [(-0.88, -0.20), (-0.64, -0.48)]:
        add_egyptian_pyramid(bm_lime, bm_gold, qx, qy, 0.18, 0.34, gold_tip_frac=0.19, terraces=2)

    # 4) Great Sphinx facing South-East (+X/-Y) with lion body, extended paws & royal nemes headdress
    sx, sy = -0.14, -0.46
    add_box(bm_sandstone, (sx, sy, 0.08), (0.30, 0.60, 0.36), rot_z=0.35)
    add_box(bm_sandstone, (sx + 0.12, sy - 0.32, 0.04), (0.09, 0.28, 0.22), rot_z=0.35)
    add_box(bm_sandstone, (sx - 0.02, sy - 0.36, 0.04), (0.09, 0.28, 0.22), rot_z=0.35)
    add_box(bm_lime, (sx + 0.04, sy - 0.18, 0.34), (0.26, 0.20, 0.24), rot_z=0.35)
    add_dome(bm_lime, (sx + 0.05, sy - 0.20, 0.44), 0.12, 0.12, 0.11, u_segs=8, v_segs=3)
    add_prism(bm_gold, (sx + 0.08, sy - 0.26, 0.48), 0.024, 0.008, 0.08, segs=4)

    # 5) Ceremonial Mortuary Causeway & Twin Obelisks (grounded into desert terrain)
    add_box(bm_sandstone, (-0.16, -0.10, -0.02), (0.16, 0.68, 0.18), rot_z=0.32)
    for ox, oy in [(-0.08, -0.76), (0.22, -0.66)]:
        add_prism(bm_sandstone, (ox, oy, -0.10), 0.07, 0.038, 0.56, segs=4, rot_z=math.pi * 0.25)
        add_cone(bm_gold, (ox, oy, 0.46), 0.040, 0.09, segs=4, rot_z=math.pi * 0.25)

    create_mesh_obj("LimestonePyramid", bm_lime, mats["mat_limestone"], flat_shaded=True)
    create_mesh_obj("DesertSandstone", bm_sandstone, mats["mat_sandstone_red"], flat_shaded=True)
    create_mesh_obj("GoldTrim", bm_gold, mats["mat_gold"], flat_shaded=True)
    export_glb("globe_landmark_giza_complex.glb")


def build_landmark_step_pyramid(mats):
    bm_sandstone, bm_lime, bm_gold = bmesh.new(), bmesh.new(), bmesh.new()
    # Courtyard perimeter wall
    add_box(bm_sandstone, (0.0, 0.0, -0.06), (1.42, 1.18, 0.18))
    for wx, wy, ww, wd in [(0.0, -0.56, 1.38, 0.10), (0.0, 0.56, 1.38, 0.10), (-0.66, 0.0, 0.10, 1.12), (0.66, 0.0, 0.10, 1.12)]:
        add_box(bm_sandstone, (wx, wy, 0.14), (ww, wd, 0.22))
    # 6-tier Djoser Step Pyramid
    for ti in range(6):
        s_xy = 0.88 - ti * 0.125
        add_box(bm_lime, (0.0, 0.0, 0.09 + ti * 0.16), (s_xy, s_xy * 0.86, 0.16))
    add_cone(bm_gold, (0.0, 0.0, 0.97), 0.10, 0.12, segs=4, rot_z=math.pi * 0.25)
    create_mesh_obj("DesertSandstone", bm_sandstone, mats["mat_sandstone_red"], flat_shaded=True)
    create_mesh_obj("LimestonePyramid", bm_lime, mats["mat_limestone"], flat_shaded=True)
    create_mesh_obj("GoldTrim", bm_gold, mats["mat_gold"], flat_shaded=True)
    export_glb("globe_landmark_step_pyramid.glb")


def build_landmark_karnak_temple(mats):
    bm_lime, bm_sandstone, bm_water, bm_gold = bmesh.new(), bmesh.new(), bmesh.new(), bmesh.new()
    add_box(bm_sandstone, (0.0, 0.0, -0.06), (1.44, 1.10, 0.16))
    # Monumental entrance twin pylons (battered walls)
    for px in (-0.34, 0.34):
        add_prism(bm_lime, (px, -0.44, 0.02), 0.26, 0.20, 0.72, segs=4, rot_z=math.pi * 0.25, sx=1.1, sy=0.72)
    add_box(bm_lime, (0.0, -0.44, 0.42), (0.28, 0.18, 0.18))
    # Hypostyle colonnade (3 rows x 4 columns) + sanctuary
    for rx in (-0.36, -0.12, 0.12, 0.36):
        for ry in (-0.12, 0.08, 0.28):
            add_prism(bm_lime, (rx, ry, 0.02), 0.055, 0.048, 0.48, segs=8)
    add_box(bm_lime, (0.0, 0.08, 0.52), (0.88, 0.52, 0.08))
    add_box(bm_sandstone, (0.0, 0.42, 0.22), (0.64, 0.24, 0.40))
    # Twin Obelisks + Sacred Lake
    for ox in (-0.54, 0.54):
        add_prism(bm_sandstone, (ox, -0.22, 0.02), 0.06, 0.034, 0.56, segs=4, rot_z=math.pi * 0.25)
        add_cone(bm_gold, (ox, -0.22, 0.58), 0.036, 0.10, segs=4, rot_z=math.pi * 0.25)
    add_box(bm_water, (0.58, 0.28, 0.03), (0.34, 0.38, 0.04))
    create_mesh_obj("LimestonePyramid", bm_lime, mats["mat_limestone"], flat_shaded=True)
    create_mesh_obj("DesertSandstone", bm_sandstone, mats["mat_sandstone_red"], flat_shaded=True)
    create_mesh_obj("WaterBasin", bm_water, mats["mat_water"])
    create_mesh_obj("GoldTrim", bm_gold, mats["mat_gold"], flat_shaded=True)
    export_glb("globe_landmark_karnak_temple.glb")


def build_bridge_arch_span(mats):
    """Modular stone-and-timber arched bridge span along Blender Y (-0.5..+0.5 -> Godot Z)."""
    bm_stone, bm_deck, bm_marble, bm_gold = bmesh.new(), bmesh.new(), bmesh.new(), bmesh.new()
    # Solid pier abutments anchored deeply (-0.48 .. +0.26)
    for py in (-0.43, 0.43):
        add_box(bm_stone, (0.0, py, -0.11), (0.52, 0.16, 0.74))
        # Cutwater buttresses on flanks
        for sx in (-0.28, 0.28):
            add_prism(bm_stone, (sx, py, -0.46), 0.10, 0.07, 0.68, segs=4, rot_z=math.pi * 0.25)

    # Vaulted arch ring (spandrels + voussoir blocks framing an open arch opening)
    arch_steps = 8
    for i in range(arch_steps):
        t0 = i / float(arch_steps)
        t1 = (i + 1) / float(arch_steps)
        tm = (t0 + t1) * 0.5
        ang = tm * math.pi
        yc = -0.34 + tm * 0.68
        z_arch = -0.06 + math.sin(ang) * 0.22
        spandrel_h = max(0.05, 0.26 - z_arch)
        add_box(bm_stone, (0.0, yc, z_arch + spandrel_h * 0.5), (0.48, 0.10, spandrel_h))
        # Voussoir arch rim highlights on both faces
        for sx in (-0.245, 0.245):
            add_box(bm_marble, (sx, yc, z_arch), (0.04, 0.095, 0.055), rot_x=math.cos(ang) * 0.45)

    # Upper deck & timber cobbled roadway
    add_box(bm_stone, (0.0, 0.0, 0.24), (0.56, 1.02, 0.07))
    add_box(bm_deck, (0.0, 0.0, 0.285), (0.38, 1.02, 0.03))

    # Carved parapet walls + battlements on both edges
    for sx in (-0.245, 0.245):
        add_box(bm_stone, (sx, 0.0, 0.315), (0.07, 1.02, 0.07))
        for my in (-0.34, -0.11, 0.11, 0.34):
            add_box(bm_marble, (sx, my, 0.375), (0.08, 0.11, 0.055))

    # Antique-gold lantern finials on pier corners
    for py in (-0.43, 0.43):
        for sx in (-0.25, 0.25):
            add_prism(bm_gold, (sx, py, 0.36), 0.038, 0.022, 0.10, segs=6)
            add_dome(bm_gold, (sx, py, 0.46), 0.036, 0.036, 0.04, u_segs=6, v_segs=2)

    create_mesh_obj("BridgeStone", bm_stone, mats["mat_stone"], flat_shaded=True)
    create_mesh_obj("BridgeDeckWood", bm_deck, mats["mat_wood"], flat_shaded=True)
    create_mesh_obj("BridgeMarbleTrim", bm_marble, mats["mat_marble"], flat_shaded=True)
    create_mesh_obj("GoldTrim", bm_gold, mats["mat_gold"], flat_shaded=True)
    export_glb("globe_bridge_arch_span.glb")


def build_bridge_pier_tower(mats):
    """Monumental bridge bastion pier tower placed at regular intervals along the bridge."""
    bm_stone, bm_roof, bm_gold = bmesh.new(), bmesh.new(), bmesh.new()
    # Deeply grounded hexagonal stone base (-0.52 .. 0.16)
    add_prism(bm_stone, (0.0, 0.0, -0.52), 0.46, 0.34, 0.68, segs=6)
    # Gatehouse tower shaft & cornice
    add_box(bm_stone, (0.0, 0.0, 0.34), (0.44, 0.44, 0.38))
    add_box(bm_stone, (0.0, 0.0, 0.54), (0.50, 0.50, 0.06))
    # Turret roof + golden beacon finial
    add_cone(bm_roof, (0.0, 0.0, 0.57), 0.32, 0.26, segs=4, rot_z=math.pi * 0.25)
    add_prism(bm_gold, (0.0, 0.0, 0.82), 0.05, 0.015, 0.14, segs=6)
    create_mesh_obj("BridgeStone", bm_stone, mats["mat_stone"], flat_shaded=True)
    create_mesh_obj("TerracottaRoof", bm_roof, mats["mat_roof"], flat_shaded=True)
    create_mesh_obj("GoldTrim", bm_gold, mats["mat_gold"], flat_shaded=True)
    export_glb("globe_bridge_pier_tower.glb")


BUILDERS = [
    build_forest_broadleaf_a,
    build_forest_broadleaf_b,
    build_forest_conifer_alpine_a,
    build_forest_conifer_taiga_b,
    build_forest_mediterranean_grove,
    build_forest_palm_oasis,
    build_mtn_alpine_spire,
    build_mtn_ridge_massif,
    build_mtn_himalaya_horn,
    build_mtn_highland_crag,
    build_mtn_volcanic_peak,
    build_desert_dune_crescent,
    build_desert_canyon_butte,
    build_desert_rock_arch,
    build_desert_oasis_palms,
    build_ship_caravel,
    build_ship_galley,
    build_landmark_gothic_cathedral,
    build_landmark_walled_town,
    build_landmark_viking_stave,
    build_landmark_windmill_hamlet,
    build_landmark_renaissance_palace,
    build_landmark_acropolis,
    build_landmark_minaret_citadel,
    build_landmark_watchtower_fortress,
    build_landmark_giza_complex,
    build_landmark_step_pyramid,
    build_landmark_karnak_temple,
    build_bridge_arch_span,
    build_bridge_pier_tower,
]


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    for fn in BUILDERS:
        mats = reset_scene()
        fn(mats)
    print(f"DONE: Exported {len(BUILDERS)} Globe Diorama 3D GLBs -> {OUT_DIR}")


if __name__ == "__main__":
    main()
