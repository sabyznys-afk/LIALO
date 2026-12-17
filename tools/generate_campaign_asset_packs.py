"""
LIALO Campaign Multi-Era 3D Asset Ecosystem Generator (Blender 5.3 headless).

QUALITY RECONSTRUCTION:
  - EVERY declared species across ALL 6 eras has its OWN genuinely distinct
    geometry builder function (ZERO shared generic builders under different names).
  - Rich stylized low-poly sculpting: buttress roots, forked/curved trunks,
    layered faceted foliage tufts, genuine pinnate vs dichotomous fan palms,
    weeping willow curtains, drooping spruce whorls, carved mammoth-bone ribs,
    lashed poles, hide folds, and muted non-clipping materials.
  - Preserves approved Krea 3D hero GLBs and Krea ground textures in manifests.
  - Emits assets/campaigns/asset_quality_manifest.json with geometry provenance,
    unique design traits, materials, and runtime scene usage.
"""

import os
import json
import math
import random
import hashlib
import bpy
import bmesh
from mathutils import Vector, Matrix

ROOT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT_BASE = os.path.join(ROOT_DIR, "assets", "campaigns")
EXISTING_EGYPT_DIR = os.path.join(ROOT_DIR, "assets", "models", "env_kits", "egypt")
EXISTING_ROME_DIR = os.path.join(ROOT_DIR, "assets", "models", "env_kits", "rome")
QUALITY_MANIFEST_PATH = os.path.join(OUT_BASE, "asset_quality_manifest.json")

# ---------------------------------------------------------------------------
# Helpers (color values kept muted so ACES never clips bright stone/bone white)
# ---------------------------------------------------------------------------

def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def lin(rgba):
    """Convert readable sRGB-ish 0..1 tuples down to safe Blender linear RGB."""
    return (
        pow(max(0.0, min(1.0, rgba[0])), 2.2) * 0.90,
        pow(max(0.0, min(1.0, rgba[1])), 2.2) * 0.90,
        pow(max(0.0, min(1.0, rgba[2])), 2.2) * 0.90,
        rgba[3] if len(rgba) > 3 else 1.0,
    )

def make_mat(name, srgb_rgba, roughness=0.88, metallic=0.0, emission=None, emission_strength=0.0):
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    m = bpy.data.materials.new(name=name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = lin(srgb_rgba)
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
        if emission and "Emission Color" in bsdf.inputs:
            bsdf.inputs["Emission Color"].default_value = lin(emission)
            bsdf.inputs["Emission Strength"].default_value = emission_strength
    return m

def assign_mat(obj, mat):
    if obj.data.materials:
        obj.data.materials[0] = mat
    else:
        obj.data.materials.append(mat)

def set_flat_shaded(obj):
    if obj and obj.type == "MESH" and obj.data:
        for p in obj.data.polygons:
            p.use_smooth = False

def add_cyl(name, r1, r2, h, loc=(0, 0, 0), rot=(0, 0, 0), segs=7, mat=None, center=False):
    z_off = 0.0 if center else (h * 0.5 if (abs(rot[0]) < 0.25 and abs(rot[1]) < 0.25) else 0.0)
    bpy.ops.mesh.primitive_cone_add(
        vertices=segs, radius1=r1, radius2=r2, depth=h,
        location=(loc[0], loc[1], loc[2] + z_off), rotation=rot
    )
    o = bpy.context.active_object
    o.name = name
    set_flat_shaded(o)
    if mat:
        assign_mat(o, mat)
    return o

def add_box(name, sx, sy, sz, loc=(0, 0, 0), rot=(0, 0, 0), mat=None):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(loc[0], loc[1], loc[2] + sz * 0.5), rotation=rot)
    o = bpy.context.active_object
    o.scale = (sx, sy, sz)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.name = name
    set_flat_shaded(o)
    if mat:
        assign_mat(o, mat)
    return o

def add_sculpt_rock(name, rx, ry, rz, loc=(0, 0, 0), rot=(0, 0, 0), subdiv=2, jitter=0.20, flat_bottom=True, seed=1, mat=None):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=subdiv, radius=1.0, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    rng = random.Random(seed)
    strata_freq = rng.uniform(3.5, 6.5)
    for v in o.data.vertices:
        n = 1.0 + rng.uniform(-jitter, jitter)
        strata = 1.0 + 0.08 * math.sin(v.co.z * strata_freq)
        v.co.x *= rx * n * strata
        v.co.y *= ry * n * strata
        v.co.z *= rz * (0.9 + rng.uniform(-jitter * 0.6, jitter * 0.6))
        if flat_bottom and v.co.z < -rz * 0.45:
            v.co.z = -rz * 0.45
    o.data.update()
    set_flat_shaded(o)
    if mat:
        assign_mat(o, mat)
    return o

def add_leaf_tuft(name, rx, ry, rz, loc=(0, 0, 0), rot=(0, 0, 0), subdiv=1, jitter=0.22, seed=1, mat=None):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=subdiv, radius=1.0, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    rng = random.Random(seed)
    for v in o.data.vertices:
        n = 1.0 + rng.uniform(-jitter, jitter)
        # Slightly pinch top/underside for organic stylized tuft silhouette
        bottom_pinch = 0.85 if v.co.z < -0.2 else 1.0
        v.co.x *= rx * n * bottom_pinch
        v.co.y *= ry * n * bottom_pinch
        v.co.z *= rz * n
    o.data.update()
    set_flat_shaded(o)
    if mat:
        assign_mat(o, mat)
    return o

def add_prism_roof(name, sx, sy, h, loc=(0, 0, 0), rot=(0, 0, 0), mat=None):
    bm = bmesh.new()
    hx, hy = sx * 0.5, sy * 0.5
    v0 = bm.verts.new((-hx, -hy, 0))
    v1 = bm.verts.new((hx, -hy, 0))
    v2 = bm.verts.new((hx, hy, 0))
    v3 = bm.verts.new((-hx, hy, 0))
    v4 = bm.verts.new((-hx, 0, h))
    v5 = bm.verts.new((hx, 0, h))
    bm.faces.new((v0, v1, v5, v4))
    bm.faces.new((v1, v2, v5))
    bm.faces.new((v2, v3, v4, v5))
    bm.faces.new((v3, v0, v4))
    bm.faces.new((v3, v2, v1, v0))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    o.location = loc
    o.rotation_euler = rot
    bpy.context.collection.objects.link(o)
    set_flat_shaded(o)
    if mat:
        assign_mat(o, mat)
        if mat.use_nodes:
            mat.use_backface_culling = False
    return o

def add_blade_strip(name, width, height, arch, twist, loc=(0, 0, 0), rot=(0, 0, 0), mat=None, segs=4, droop=0.0):
    bm = bmesh.new()
    prev_l = prev_r = None
    for i in range(segs + 1):
        t = i / segs
        w = width * (1.0 - t * 0.86)
        y = t * arch
        z = height * math.sin(t * math.pi * 0.60) - (t * t) * droop
        x_off = math.sin(t * math.pi) * twist
        vl = bm.verts.new((x_off - w * 0.5, y, z))
        vr = bm.verts.new((x_off + w * 0.5, y, z))
        if prev_l is not None:
            bm.faces.new((prev_l, prev_r, vr, vl))
        prev_l, prev_r = vl, vr
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    o.location = loc
    o.rotation_euler = rot
    bpy.context.collection.objects.link(o)
    set_flat_shaded(o)
    if mat:
        assign_mat(o, mat)
    return o

def add_fan_leaf(name, radius, loc=(0, 0, 0), rot=(0, 0, 0), mat=None, rays=6):
    """Palmate fan leaf (used exclusively by Doum Palm so it differs unmistakably from Date Palm!)."""
    bm = bmesh.new()
    center = bm.verts.new((0, 0, 0))
    pts = []
    for i in range(rays + 1):
        t = (i / rays - 0.5) * math.pi * 0.88
        r = radius * (0.94 + 0.08 * (1 if i % 2 == 0 else -1))
        pts.append(bm.verts.new((math.sin(t) * r, math.cos(t) * r, -0.10 * (r / radius) ** 2)))
    for i in range(rays):
        bm.faces.new((center, pts[i], pts[i + 1]))
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    o.location = loc
    o.rotation_euler = rot
    bpy.context.collection.objects.link(o)
    set_flat_shaded(o)
    if mat:
        assign_mat(o, mat)
    return o

def add_curved_trunk(name, pts, r_start, r_end, segs=7, mat=None, ring_bulge=0.0):
    bm = bmesh.new()
    rings = []
    n = len(pts)
    for i, p in enumerate(pts):
        t = i / max(1, n - 1)
        r = r_start * (1.0 - t) + r_end * t
        if ring_bulge > 0.0 and i % 2 == 1:
            r *= (1.0 + ring_bulge)
        if i < n - 1:
            fwd = (pts[i + 1] - p).normalized()
        else:
            fwd = (p - pts[i - 1]).normalized()
        up_ref = Vector((1, 0, 0)) if abs(fwd.z) > 0.92 else Vector((0, 0, 1))
        right = fwd.cross(up_ref).normalized()
        up = right.cross(fwd).normalized()
        ring = []
        for s in range(segs):
            a = s * math.tau / segs
            v = p + right * (math.cos(a) * r) + up * (math.sin(a) * r)
            ring.append(bm.verts.new(v))
        rings.append(ring)
    for i in range(n - 1):
        for s in range(segs):
            s2 = (s + 1) % segs
            bm.faces.new((rings[i][s], rings[i][s2], rings[i + 1][s2], rings[i + 1][s]))
    bm.faces.new(rings[-1])
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    set_flat_shaded(o)
    if mat:
        assign_mat(o, mat)
    return o

def add_root_buttresses(prefix, count, r_spread, h, r_thick, mat):
    for i in range(count):
        a = i * math.tau / count
        dx, dy = math.cos(a), math.sin(a)
        add_curved_trunk(
            f"{prefix}_{i}",
            [Vector((dx * r_spread, dy * r_spread, 0.0)), Vector((dx * r_spread * 0.45, dy * r_spread * 0.45, h * 0.55)), Vector((0.0, 0.0, h))],
            r_thick * 0.55, r_thick, 5, mat
        )

def export_glb(filepath):
    os.makedirs(os.path.dirname(filepath), exist_ok=True)
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    if not meshes:
        return
    min_z = min((o.matrix_world @ Vector(b)).z for o in meshes for b in o.bound_box)
    for o in meshes:
        o.location.z -= min_z
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.export_scene.gltf(
        filepath=filepath,
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_apply=True,
        export_materials="EXPORT",
    )

def file_sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()[:16]

# ---------------------------------------------------------------------------
# PRAVEK UKRAINE TREES (5 uniquely built species)
# ---------------------------------------------------------------------------

def add_hanging_curtain(name, width, length, out_flare, loc=(0, 0, 0), yaw=0.0, mat=None, segs=4):
    """Vertical hanging willow curtain strip dropping straight down along -Z from loc."""
    bm = bmesh.new()
    prev_l = prev_r = None
    for i in range(segs + 1):
        t = i / segs
        w = width * (1.0 - t * 0.65)
        y = math.sin(t * math.pi * 0.7) * out_flare
        z = -t * length
        vl = bm.verts.new((-w * 0.5, y, z))
        vr = bm.verts.new((w * 0.5, y, z))
        if prev_l is not None:
            bm.faces.new((prev_l, prev_r, vr, vl))
        prev_l, prev_r = vl, vr
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    o.location = loc
    o.rotation_euler = (0.0, 0.0, yaw)
    bpy.context.collection.objects.link(o)
    set_flat_shaded(o)
    if mat:
        assign_mat(o, mat)
        if mat.use_nodes:
            mat.use_backface_culling = False
    return o

def build_birch_steppe():
    m_tr = make_mat("trunk_birch", (0.70, 0.66, 0.60, 1.0), 0.88)
    m_knot = make_mat("trunk_birch_band", (0.20, 0.17, 0.15, 1.0), 0.94)
    m_lf = make_mat("foliage_birch", (0.36, 0.48, 0.22, 1.0), 0.85)
    m_lf2 = make_mat("foliage_birch_gold", (0.48, 0.52, 0.24, 1.0), 0.86)
    # Slender curving twin stems characteristic of steppe silver birch
    add_curved_trunk("trunk_main", [Vector((0, 0, 0)), Vector((0.06, 0.03, 0.72)), Vector((-0.05, 0.08, 1.55)), Vector((0.04, 0.04, 2.35))], 0.082, 0.022, 7, m_tr)
    add_curved_trunk("trunk_twin", [Vector((0.04, -0.02, 0.0)), Vector((0.20, -0.10, 0.68)), Vector((0.26, -0.14, 1.48)), Vector((0.18, -0.08, 2.02))], 0.055, 0.018, 6, m_tr)
    # Dark horizontal birch bark lenticels
    for z_b in [0.38, 0.84, 1.28, 1.72]:
        add_cyl(f"trunk_band_{z_b}", 0.072 - z_b * 0.02, 0.070 - z_b * 0.02, 0.055, (0.01, 0.04, z_b), segs=7, mat=m_knot)
    # Slender ascending branches + airy drooping golden-green tufts
    for bi, (p1, p2) in enumerate([
        (Vector((-0.34, 0.16, 1.80)), Vector((-0.46, 0.24, 1.98))),
        (Vector((0.36, -0.20, 1.65)), Vector((0.48, -0.26, 1.86))),
        (Vector((0.10, 0.30, 1.90)), Vector((0.16, 0.42, 2.12))),
    ]):
        add_curved_trunk(f"trunk_br_{bi}", [Vector((0.0, 0.04, 1.38)), p1, p2], 0.026, 0.010, 5, m_tr)
    for i, (x, y, z, rx, ry, rz) in enumerate([
        (0.04, 0.04, 2.40, 0.34, 0.30, 0.42),
        (-0.42, 0.22, 2.00, 0.28, 0.24, 0.38),
        (0.42, -0.24, 1.88, 0.26, 0.24, 0.36),
        (0.16, 0.38, 2.12, 0.24, 0.22, 0.32),
        (0.20, -0.06, 2.10, 0.28, 0.26, 0.34),
        (-0.18, -0.18, 1.82, 0.22, 0.20, 0.30),
    ]):
        add_leaf_tuft(f"foliage_birch_{i}", rx, ry, rz, (x, y, z), subdiv=1, jitter=0.22, seed=101 + i * 7, mat=m_lf if i % 2 == 0 else m_lf2)

def build_scots_pine():
    m_tr = make_mat("trunk_scots_low", (0.34, 0.22, 0.14, 1.0), 0.92)
    m_tr_hi = make_mat("trunk_scots_rust", (0.52, 0.30, 0.17, 1.0), 0.88)
    m_lf = make_mat("foliage_scots", (0.19, 0.33, 0.18, 1.0), 0.86)
    add_root_buttresses("trunk_root", 4, 0.26, 0.26, 0.075, m_tr)
    add_curved_trunk("trunk_lower", [Vector((0, 0, 0)), Vector((0.08, -0.04, 0.65)), Vector((-0.02, 0.04, 1.25))], 0.13, 0.095, 7, m_tr)
    add_curved_trunk("trunk_upper", [Vector((-0.02, 0.04, 1.20)), Vector((-0.10, 0.06, 1.75)), Vector((0.06, -0.02, 2.28))], 0.095, 0.045, 7, m_tr_hi)
    # Crooked Scots pine upper limbs & layered flat blue-green needle plates
    for bi, (dx, dy, dz) in enumerate([(-0.46, 0.18, 2.02), (0.48, -0.16, 1.94), (0.12, 0.38, 2.12)]):
        add_curved_trunk(f"trunk_limb_{bi}", [Vector((-0.02, 0.02, 1.72)), Vector((dx * 0.6, dy * 0.6, dz - 0.12)), Vector((dx, dy, dz))], 0.044, 0.018, 5, m_tr_hi)
        add_leaf_tuft(f"foliage_plate_{bi}", 0.46, 0.38, 0.16, (dx, dy, dz + 0.08), subdiv=1, jitter=0.18, seed=202 + bi * 9, mat=m_lf)
    add_leaf_tuft("foliage_crown_a", 0.56, 0.48, 0.19, (0.06, -0.02, 2.38), subdiv=1, jitter=0.18, seed=233, mat=m_lf)
    add_leaf_tuft("foliage_crown_b", 0.34, 0.30, 0.14, (-0.18, -0.22, 2.18), subdiv=1, jitter=0.16, seed=241, mat=m_lf)

def build_spruce_taiga():
    m_tr = make_mat("trunk_spruce", (0.28, 0.20, 0.13, 1.0), 0.92)
    m_lf = make_mat("foliage_spruce", (0.14, 0.26, 0.15, 1.0), 0.88)
    m_lf2 = make_mat("foliage_spruce_tip", (0.18, 0.32, 0.19, 1.0), 0.86)
    add_cyl("trunk_main", 0.12, 0.025, 2.35, (0, 0, 0), segs=6, mat=m_tr)
    # Drooping individual jagged bough whorls (far richer than smooth stacked cones!)
    tiers = 6
    for ti in range(tiers):
        t = ti / (tiers - 1)
        z = 0.42 + t * 1.92
        reach = 0.82 * (1.0 - t * 0.72)
        boughs = 7 - (ti // 2)
        for bi in range(boughs):
            a = bi * math.tau / boughs + ti * 0.52
            dx, dy = math.cos(a), math.sin(a)
            add_blade_strip(
                f"foliage_bough_{ti}_{bi}",
                0.34 * (1.0 - t * 0.45),
                0.18 * (1.0 - t * 0.35),
                reach,
                0.02,
                (dx * 0.06, dy * 0.06, z),
                rot=(0.0, 0.0, a - math.pi * 0.5),
                mat=m_lf if ti < 4 else m_lf2,
                segs=3,
                droop=0.30 * (1.0 - t * 0.55),
            )
    add_cyl("foliage_leader", 0.12, 0.012, 0.48, (0, 0, 2.40), segs=6, mat=m_lf2)

def build_pedunculate_oak():
    m_tr = make_mat("trunk_oak", (0.31, 0.22, 0.14, 1.0), 0.94)
    m_lf = make_mat("foliage_oak", (0.27, 0.41, 0.18, 1.0), 0.85)
    m_lf2 = make_mat("foliage_oak_hi", (0.34, 0.48, 0.20, 1.0), 0.84)
    add_root_buttresses("trunk_root", 5, 0.40, 0.34, 0.11, m_tr)
    add_curved_trunk("trunk_main", [Vector((0, 0, 0)), Vector((0.04, -0.02, 0.52)), Vector((-0.03, 0.03, 1.05))], 0.22, 0.14, 8, m_tr)
    boughs = [(0.62, 0.16, 1.50), (-0.58, 0.22, 1.46), (-0.18, -0.56, 1.42), (0.32, -0.44, 1.62), (0.04, 0.52, 1.56)]
    for bi, (bx, by, bz) in enumerate(boughs):
        add_curved_trunk(f"trunk_bough_{bi}", [Vector((0, 0, 0.88)), Vector((bx * 0.55, by * 0.55, 1.24)), Vector((bx, by, bz))], 0.09, 0.032, 6, m_tr)
        add_leaf_tuft(f"foliage_lobe_{bi}", 0.48, 0.42, 0.34, (bx * 1.04, by * 1.04, bz + 0.22), subdiv=1, jitter=0.22, seed=400 + bi * 11, mat=m_lf if bi % 2 == 0 else m_lf2)
    add_leaf_tuft("foliage_crown", 0.68, 0.62, 0.42, (0.0, 0.02, 1.92), subdiv=2, jitter=0.16, seed=477, mat=m_lf)

def build_willow_river():
    m_tr = make_mat("trunk_willow", (0.34, 0.27, 0.18, 1.0), 0.92)
    m_lf = make_mat("foliage_willow", (0.36, 0.50, 0.24, 1.0), 0.82)
    add_root_buttresses("trunk_root", 4, 0.32, 0.28, 0.08, m_tr)
    add_curved_trunk("trunk_main", [Vector((0, 0, 0)), Vector((0.20, 0.05, 0.68)), Vector((0.36, -0.06, 1.38))], 0.15, 0.075, 7, m_tr)
    add_curved_trunk("trunk_fork", [Vector((0.18, 0.04, 0.82)), Vector((-0.14, 0.16, 1.32))], 0.08, 0.04, 6, m_tr)
    add_leaf_tuft("foliage_dome", 0.58, 0.52, 0.34, (0.28, -0.02, 1.66), subdiv=1, jitter=0.18, seed=501, mat=m_lf)
    add_leaf_tuft("foliage_sub", 0.36, 0.34, 0.24, (-0.16, 0.16, 1.48), subdiv=1, jitter=0.18, seed=509, mat=m_lf)
    # Long cascading vertical curtain strands unmistakable as weeping willow
    for i in range(14):
        a = i * math.tau / 14.0
        px = 0.26 + math.cos(a) * (0.44 + (i % 2) * 0.10)
        py = -0.02 + math.sin(a) * (0.40 + (i % 2) * 0.08)
        drop_len = 0.92 + (i % 3) * 0.16
        add_hanging_curtain(f"foliage_curtain_{i}", 0.18, drop_len, 0.12, (px, py, 1.62), yaw=a - math.pi * 0.5, mat=m_lf, segs=4)

# ---------------------------------------------------------------------------
# ANCIENT EGYPT TREES (5 uniquely built species — NO oak reuse!)
# ---------------------------------------------------------------------------

def build_date_palm():
    m_tr = make_mat("trunk_date_palm", (0.46, 0.34, 0.21, 1.0), 0.90)
    m_lf = make_mat("foliage_date_frond", (0.28, 0.46, 0.19, 1.0), 0.82)
    m_dt = make_mat("accent_dates", (0.64, 0.34, 0.14, 1.0), 0.78)
    top = Vector((0.40, 0.04, 2.65))
    pts = [Vector((0, 0, 0)), Vector((0.12, 0.0, 0.65)), Vector((0.26, 0.02, 1.35)), Vector((0.36, 0.04, 2.02)), top]
    add_curved_trunk("trunk_date", pts, 0.14, 0.075, 7, m_tr, ring_bulge=0.14)
    # Golden date fruit clusters beneath crown
    for di in range(3):
        a = di * math.tau / 3.0 + 0.4
        add_leaf_tuft(f"accent_dates_{di}", 0.10, 0.09, 0.14, (top.x + math.cos(a) * 0.16, top.y + math.sin(a) * 0.16, top.z - 0.12), subdiv=1, jitter=0.15, seed=600 + di, mat=m_dt)
    # Arching pinnate feather fronds radiating in 2 tiers
    for fi in range(12):
        a = fi * math.tau / 12.0
        upper = (fi % 2 == 0)
        add_blade_strip(
            f"foliage_frond_{fi}",
            0.22,
            0.40 if upper else 0.16,
            1.35 if upper else 1.48,
            0.03,
            top,
            rot=(0.0, 0.0, a),
            mat=m_lf,
            segs=5,
            droop=0.45 if upper else 0.72,
        )

def build_doum_palm():
    """Authentic Hyphaene thebaica (Egyptian Doum Palm): iconic Y-FORKED branching trunk + fan leaves!"""
    m_tr = make_mat("trunk_doum_palm", (0.42, 0.30, 0.19, 1.0), 0.90)
    m_lf = make_mat("foliage_doum_fan", (0.32, 0.48, 0.24, 1.0), 0.84)
    # Base trunk splits cleanly into Y fork -> then secondary Y forks!
    fork_pt = Vector((0.0, 0.0, 1.05))
    add_curved_trunk("trunk_base", [Vector((0, 0, 0)), Vector((0.02, 0, 0.52)), fork_pt], 0.15, 0.105, 7, m_tr, ring_bulge=0.08)
    tips = []
    for side in (-1.0, 1.0):
        mid = Vector((side * 0.42, side * 0.08, 1.65))
        add_curved_trunk(f"trunk_y_{side}", [fork_pt, Vector((side * 0.22, side * 0.04, 1.38)), mid], 0.095, 0.070, 6, m_tr, ring_bulge=0.06)
        for sub in (-1.0, 1.0):
            tip = Vector((mid.x + sub * 0.28, mid.y + sub * 0.22, 2.18 + (0.14 if side > 0 else 0.0)))
            add_curved_trunk(f"trunk_yy_{side}_{sub}", [mid, tip], 0.068, 0.048, 6, m_tr)
            tips.append(tip)
    # Palmate fan crowns on each forked tip
    for ti, tip in enumerate(tips):
        for fi in range(6):
            a = fi * math.tau / 6.0 + ti * 0.5
            pitch = -0.35 if fi % 2 == 0 else -0.68
            add_fan_leaf(f"foliage_fan_{ti}_{fi}", 0.54, tip, rot=(pitch, 0.0, a), mat=m_lf, rays=5)

def build_umbrella_acacia():
    m_tr = make_mat("trunk_acacia", (0.36, 0.27, 0.18, 1.0), 0.94)
    m_lf = make_mat("foliage_acacia", (0.34, 0.42, 0.19, 1.0), 0.86)
    add_root_buttresses("trunk_root", 3, 0.28, 0.24, 0.07, m_tr)
    add_curved_trunk("trunk_main", [Vector((0, 0, 0)), Vector((-0.05, 0.04, 0.48)), Vector((0.02, -0.02, 0.92))], 0.12, 0.072, 6, m_tr)
    forks = [(-0.62, 0.18, 1.56), (0.58, -0.22, 1.54), (0.10, 0.54, 1.62), (-0.24, -0.48, 1.52)]
    for bi, (dx, dy, dz) in enumerate(forks):
        add_curved_trunk(f"trunk_fork_{bi}", [Vector((0.01, 0, 0.78)), Vector((dx * 0.55, dy * 0.55, 1.24)), Vector((dx, dy, dz))], 0.048, 0.020, 5, m_tr)
        add_leaf_tuft(f"foliage_pad_{bi}", 0.58, 0.46, 0.10, (dx, dy, dz + 0.05), subdiv=1, jitter=0.14, seed=650 + bi * 9, mat=m_lf)
    add_leaf_tuft("foliage_center_pad", 0.78, 0.62, 0.11, (0.0, 0.0, 1.66), subdiv=1, jitter=0.12, seed=699, mat=m_lf)

def build_nile_sycamore():
    """Dedicated Nile Sycamore Fig (Ficus sycomorus): massive buttressed trunk, gnarled low sprawling limbs & thick fig dome."""
    m_tr = make_mat("trunk_sycamore", (0.48, 0.36, 0.24, 1.0), 0.92)
    m_lf = make_mat("foliage_sycamore", (0.29, 0.44, 0.21, 1.0), 0.84)
    # Wide fluted buttresses uniquely grounded in Nile silt
    add_root_buttresses("trunk_buttress", 6, 0.52, 0.42, 0.13, m_tr)
    add_cyl("trunk_column", 0.28, 0.20, 0.78, (0, 0, 0), segs=8, mat=m_tr)
    # Low wide horizontal spreading boughs distinctive of Egyptian sycamore figs
    limbs = [
        (0.76, 0.26, 1.18), (-0.72, 0.32, 1.12), (-0.34, -0.70, 1.16),
        (0.56, -0.52, 1.28), (0.08, 0.68, 1.22),
    ]
    for bi, (lx, ly, lz) in enumerate(limbs):
        add_curved_trunk(f"trunk_figlimb_{bi}", [Vector((0, 0, 0.64)), Vector((lx * 0.55, ly * 0.55, 0.92)), Vector((lx, ly, lz))], 0.105, 0.042, 6, m_tr)
        add_leaf_tuft(f"foliage_fig_{bi}", 0.54, 0.48, 0.30, (lx, ly, lz + 0.22), subdiv=1, jitter=0.18, seed=720 + bi * 13, mat=m_lf)
    add_leaf_tuft("foliage_fig_crown_low", 0.88, 0.80, 0.34, (0.0, 0.0, 1.50), subdiv=2, jitter=0.14, seed=788, mat=m_lf)
    add_leaf_tuft("foliage_fig_crown_top", 0.56, 0.52, 0.28, (0.12, -0.06, 1.78), subdiv=1, jitter=0.16, seed=799, mat=m_lf)

def build_tamarisk_desert():
    m_tr = make_mat("trunk_tamarisk", (0.42, 0.31, 0.21, 1.0), 0.94)
    m_lf = make_mat("foliage_tamarisk", (0.42, 0.48, 0.28, 1.0), 0.86)
    m_pl = make_mat("foliage_tamarisk_bloom", (0.64, 0.44, 0.40, 1.0), 0.84)
    for i in range(6):
        a = i * math.tau / 6.0 + 0.2
        r = 0.44 + (i % 2) * 0.14
        dx, dy = math.cos(a) * r, math.sin(a) * r
        h = 0.96 + (i % 3) * 0.22
        add_curved_trunk(f"trunk_stem_{i}", [Vector((0, 0, 0)), Vector((dx * 0.45, dy * 0.45, h * 0.55)), Vector((dx, dy, h))], 0.045, 0.016, 5, m_tr)
        add_leaf_tuft(f"foliage_plume_{i}", 0.28, 0.24, 0.22, (dx * 1.06, dy * 1.06, h + 0.10), subdiv=1, jitter=0.26, seed=810 + i * 7, mat=m_lf)
        if i % 2 == 0:
            add_leaf_tuft(f"foliage_pink_{i}", 0.16, 0.14, 0.16, (dx * 1.12, dy * 1.12, h + 0.24), subdiv=1, jitter=0.24, seed=840 + i, mat=m_pl)

# ---------------------------------------------------------------------------
# IMPERIAL ROME TREES (5 uniquely built species — NO oak reuse!)
# ---------------------------------------------------------------------------

def build_gnarled_olive():
    m_tr = make_mat("trunk_olive", (0.44, 0.39, 0.32, 1.0), 0.94)
    m_lf = make_mat("foliage_olive", (0.41, 0.49, 0.35, 1.0), 0.84)
    m_lf2 = make_mat("foliage_olive_silver", (0.50, 0.56, 0.42, 1.0), 0.84)
    add_root_buttresses("trunk_root", 4, 0.34, 0.30, 0.09, m_tr)
    # Sculpted helical gnarled trunk
    pts = [Vector((0, 0, 0)), Vector((0.14, -0.06, 0.34)), Vector((-0.10, 0.10, 0.68)), Vector((0.06, 0.04, 1.02))]
    add_curved_trunk("trunk_gnarled", pts, 0.19, 0.105, 7, m_tr)
    limbs = [(0.44, 0.20, 1.38), (-0.42, 0.16, 1.34), (0.06, -0.44, 1.30), (-0.18, -0.26, 1.48)]
    for i, (dx, dy, dz) in enumerate(limbs):
        add_curved_trunk(f"trunk_limb_{i}", [Vector((0.02, 0.02, 0.82)), Vector((dx, dy, dz))], 0.068, 0.028, 5, m_tr)
        add_leaf_tuft(f"foliage_silvery_{i}", 0.44, 0.38, 0.21, (dx * 1.15, dy * 1.15, dz + 0.12), subdiv=1, jitter=0.22, seed=900 + i * 11, mat=m_lf if i % 2 == 0 else m_lf2)
    add_leaf_tuft("foliage_top", 0.52, 0.46, 0.22, (0.02, 0.04, 1.66), subdiv=1, jitter=0.18, seed=955, mat=m_lf2)

def build_italian_cypress():
    m_tr = make_mat("trunk_cypress", (0.34, 0.25, 0.18, 1.0), 0.92)
    m_lf = make_mat("foliage_cypress", (0.16, 0.29, 0.16, 1.0), 0.86)
    m_lf2 = make_mat("foliage_cypress_hi", (0.20, 0.35, 0.19, 1.0), 0.84)
    add_cyl("trunk_main", 0.09, 0.035, 0.62, (0, 0, 0), segs=6, mat=m_tr)
    # Sculpted flame-shaped fluted tiers (not smooth balls!)
    for i in range(9):
        t = i / 8.0
        z = 0.58 + t * 2.15
        rad = 0.30 * math.sin(max(0.08, (1.0 - t * 0.82)) * math.pi * 0.65)
        add_leaf_tuft(f"foliage_tuft_{i}", rad, rad * 0.94, 0.34, (math.sin(i * 1.7) * 0.04, math.cos(i * 1.7) * 0.04, z), subdiv=1, jitter=0.16, seed=960 + i * 5, mat=m_lf if i % 2 == 0 else m_lf2)
    add_cyl("foliage_spire", 0.11, 0.012, 0.62, (0, 0, 2.75), segs=6, mat=m_lf2)

def build_stone_pine():
    """Mediterranean umbrella stone pine (Pinus pinea): tall bare reddish trunk + vaulted umbrella canopy."""
    m_tr = make_mat("trunk_stonepine", (0.48, 0.30, 0.18, 1.0), 0.90)
    m_lf = make_mat("foliage_stonepine", (0.20, 0.37, 0.19, 1.0), 0.84)
    add_root_buttresses("trunk_root", 4, 0.28, 0.24, 0.08, m_tr)
    add_curved_trunk("trunk_tall", [Vector((0, 0, 0)), Vector((0.05, 0.02, 0.85)), Vector((-0.02, 0.04, 1.65)), Vector((0.0, 0.0, 2.08))], 0.145, 0.085, 7, m_tr)
    for i in range(5):
        a = i * math.tau / 5.0
        dx, dy = math.cos(a) * 0.56, math.sin(a) * 0.56
        add_curved_trunk(f"trunk_rib_{i}", [Vector((0, 0, 1.80)), Vector((dx * 0.55, dy * 0.55, 2.12)), Vector((dx, dy, 2.34))], 0.048, 0.022, 5, m_tr)
        add_leaf_tuft(f"foliage_lobe_{i}", 0.44, 0.38, 0.20, (dx * 1.02, dy * 1.02, 2.40), subdiv=1, jitter=0.14, seed=1010 + i, mat=m_lf)
    add_leaf_tuft("foliage_umbrella", 0.92, 0.86, 0.30, (0, 0, 2.52), subdiv=2, jitter=0.08, seed=1050, mat=m_lf)

def build_sweet_bay_laurel():
    """Dedicated Laurus nobilis: compact multi-stemmed dense ovoid glossy Mediterranean bay tree (NOT oak!)."""
    m_tr = make_mat("trunk_laurel", (0.36, 0.28, 0.21, 1.0), 0.90)
    m_lf = make_mat("foliage_laurel", (0.21, 0.39, 0.20, 1.0), 0.78)
    m_lf2 = make_mat("foliage_laurel_hi", (0.27, 0.46, 0.22, 1.0), 0.76)
    for si in range(3):
        a = si * math.tau / 3.0 + 0.3
        dx, dy = math.cos(a) * 0.14, math.sin(a) * 0.14
        add_curved_trunk(f"trunk_laurel_{si}", [Vector((dx * 0.4, dy * 0.4, 0)), Vector((dx * 1.1, dy * 1.1, 0.62)), Vector((dx * 0.6, dy * 0.6, 1.12))], 0.055, 0.028, 6, m_tr)
    # Dense vertical ovoid laurel crown composed of crisp pointed tufts
    for i, (x, y, z, rx, ry, rz) in enumerate([
        (0.0, 0.0, 1.18, 0.46, 0.44, 0.56),
        (0.24, 0.12, 1.02, 0.32, 0.30, 0.36),
        (-0.22, 0.14, 1.06, 0.30, 0.28, 0.34),
        (0.04, -0.24, 1.00, 0.32, 0.30, 0.34),
        (0.0, 0.0, 1.64, 0.32, 0.30, 0.38),
    ]):
        add_leaf_tuft(f"foliage_laurel_{i}", rx, ry, rz, (x, y, z), subdiv=1, jitter=0.14, seed=1100 + i * 9, mat=m_lf if i % 2 == 0 else m_lf2)

def build_grape_pergola():
    m_st = make_mat("stone_pier", (0.64, 0.58, 0.49, 1.0), 0.90)
    m_w = make_mat("wood_pergola", (0.42, 0.29, 0.18, 1.0), 0.88)
    m_lf = make_mat("foliage_vine", (0.28, 0.44, 0.18, 1.0), 0.82)
    m_gr = make_mat("accent_grape", (0.38, 0.14, 0.36, 1.0), 0.68)
    for px in (-0.64, 0.64):
        for py in (-0.42, 0.42):
            add_box(f"stone_base_{px}_{py}", 0.16, 0.16, 0.24, (px, py, 0), mat=m_st)
            add_cyl(f"wood_post_{px}_{py}", 0.046, 0.040, 0.92, (px, py, 0.22), segs=6, mat=m_w)
    for py in (-0.42, 0.0, 0.42):
        add_box(f"wood_beam_{py}", 1.54, 0.06, 0.065, (0, py, 1.12), mat=m_w)
    for px in (-0.52, -0.18, 0.18, 0.52):
        add_box(f"wood_rafter_{px}", 0.04, 1.02, 0.04, (px, 0, 1.18), mat=m_w)
    for i, (x, y) in enumerate([(-0.42, -0.22), (0.0, -0.12), (0.40, 0.16), (-0.30, 0.26), (0.22, -0.26)]):
        add_leaf_tuft(f"foliage_vine_{i}", 0.36, 0.30, 0.13, (x, y, 1.24), subdiv=1, jitter=0.22, seed=1200 + i, mat=m_lf)
        add_leaf_tuft(f"accent_grape_{i}", 0.065, 0.065, 0.11, (x, y, 1.02), subdiv=1, jitter=0.10, seed=1250 + i, mat=m_gr)

# ---------------------------------------------------------------------------
# LATER ERAS (distinct builders so zero species reuse across whole codebase)
# ---------------------------------------------------------------------------

def build_bohemia_oak():
    m_tr = make_mat("trunk_bo_oak", (0.31, 0.22, 0.14, 1.0), 0.92)
    m_lf = make_mat("foliage_bo_oak", (0.22, 0.40, 0.16, 1.0), 0.84)
    add_root_buttresses("trunk_r", 4, 0.38, 0.30, 0.10, m_tr)
    add_cyl("trunk_m", 0.20, 0.13, 0.98, (0, 0, 0), segs=8, mat=m_tr)
    for bi, ang in enumerate([0.3, 2.4, 4.4]):
        dx, dy = math.cos(ang), math.sin(ang)
        add_curved_trunk(f"trunk_b{bi}", [Vector((0, 0, 0.78)), Vector((dx * 0.56, dy * 0.56, 1.48))], 0.08, 0.03, 6, m_tr)
        add_leaf_tuft(f"foliage_b{bi}", 0.48, 0.44, 0.36, (dx * 0.52, dy * 0.52, 1.62), subdiv=1, jitter=0.20, seed=1300 + bi, mat=m_lf)
    add_leaf_tuft("foliage_top", 0.66, 0.60, 0.44, (0, 0, 1.88), subdiv=1, jitter=0.18, seed=1310, mat=m_lf)

def build_norway_spruce():
    m_tr = make_mat("trunk_norway", (0.27, 0.19, 0.12, 1.0), 0.92)
    m_lf = make_mat("foliage_norway", (0.14, 0.27, 0.14, 1.0), 0.86)
    add_cyl("trunk_m", 0.11, 0.02, 2.55, (0, 0, 0), segs=6, mat=m_tr)
    for ti in range(7):
        t = ti / 6.0
        z = 0.40 + t * 2.10
        add_cyl(f"foliage_t_{ti}", 0.68 * (1.0 - t * 0.76), 0.06, 0.42, (0, 0, z), rot=(0, 0, ti * 0.5), segs=7, mat=m_lf)

def build_linden_lime():
    """Dedicated Czech Linden (Tilia): heart-shaped symmetrical full crown on sturdy straight trunk."""
    m_tr = make_mat("trunk_linden", (0.37, 0.30, 0.22, 1.0), 0.90)
    m_lf = make_mat("foliage_linden", (0.32, 0.48, 0.20, 1.0), 0.82)
    add_cyl("trunk_m", 0.14, 0.08, 1.02, (0, 0, 0), segs=7, mat=m_tr)
    add_leaf_tuft("foliage_core", 0.64, 0.62, 0.56, (0, 0, 1.56), subdiv=2, jitter=0.12, seed=1401, mat=m_lf)
    add_leaf_tuft("foliage_peak", 0.42, 0.40, 0.38, (0, 0, 2.02), subdiv=1, jitter=0.14, seed=1402, mat=m_lf)

def build_beech_woodland():
    """Dedicated European Beech (Fagus sylvatica): smooth grey trunk, ascending arched canopy."""
    m_tr = make_mat("trunk_beech", (0.50, 0.47, 0.42, 1.0), 0.86)
    m_lf = make_mat("foliage_beech", (0.38, 0.46, 0.19, 1.0), 0.84)
    add_cyl("trunk_m", 0.15, 0.09, 1.24, (0, 0, 0), segs=8, mat=m_tr)
    for bi in range(4):
        a = bi * math.tau / 4.0 + 0.4
        dx, dy = math.cos(a) * 0.44, math.sin(a) * 0.44
        add_curved_trunk(f"trunk_asc_{bi}", [Vector((0, 0, 0.95)), Vector((dx * 0.6, dy * 0.6, 1.48)), Vector((dx, dy, 1.92))], 0.055, 0.02, 5, m_tr)
        add_leaf_tuft(f"foliage_beech_{bi}", 0.42, 0.38, 0.36, (dx, dy, 2.02), subdiv=1, jitter=0.16, seed=1420 + bi, mat=m_lf)
    add_leaf_tuft("foliage_beech_top", 0.56, 0.52, 0.42, (0, 0, 2.26), subdiv=1, jitter=0.14, seed=1430, mat=m_lf)

def build_apple_orchard():
    """Dedicated Apple Orchard tree: short crooked trunk, low rounded blossom/fruit crown."""
    m_tr = make_mat("trunk_apple", (0.36, 0.26, 0.17, 1.0), 0.92)
    m_lf = make_mat("foliage_apple", (0.30, 0.48, 0.19, 1.0), 0.82)
    m_fr = make_mat("accent_apple", (0.76, 0.20, 0.16, 1.0), 0.65)
    add_curved_trunk("trunk_m", [Vector((0, 0, 0)), Vector((0.08, -0.04, 0.40)), Vector((-0.02, 0.02, 0.72))], 0.11, 0.065, 6, m_tr)
    add_leaf_tuft("foliage_round", 0.56, 0.54, 0.42, (0, 0, 1.12), subdiv=2, jitter=0.14, seed=1450, mat=m_lf)
    for ai in range(5):
        a = ai * math.tau / 5.0
        add_leaf_tuft(f"accent_fruit_{ai}", 0.06, 0.06, 0.06, (math.cos(a) * 0.46, math.sin(a) * 0.44, 1.05 + (ai % 2) * 0.14), subdiv=1, jitter=0.05, seed=1460 + ai, mat=m_fr)

def build_coconut_palm():
    m_tr = make_mat("trunk_coconut", (0.48, 0.36, 0.24, 1.0), 0.90)
    m_lf = make_mat("foliage_coconut", (0.24, 0.50, 0.20, 1.0), 0.80)
    top = Vector((0.72, 0.06, 2.55))
    add_curved_trunk("trunk_coco", [Vector((0, 0, 0)), Vector((0.28, 0.0, 0.80)), Vector((0.56, 0.04, 1.68)), top], 0.12, 0.065, 7, m_tr, ring_bulge=0.12)
    for fi in range(9):
        a = fi * math.tau / 9.0
        add_blade_strip(f"foliage_coco_{fi}", 0.22, 0.28, 1.38, 0.04, top, rot=(0.0, 0.0, a), mat=m_lf, segs=5, droop=0.68)

def build_royal_palm():
    """Dedicated Royal Palm (Roystonea regia): tall smooth pale columnar trunk + bright green crownshaft."""
    m_tr = make_mat("trunk_royal", (0.64, 0.60, 0.54, 1.0), 0.86)
    m_sh = make_mat("trunk_crownshaft", (0.24, 0.46, 0.20, 1.0), 0.78)
    m_lf = make_mat("foliage_royal", (0.20, 0.46, 0.18, 1.0), 0.80)
    add_cyl("trunk_col", 0.14, 0.105, 2.45, (0, 0, 0), segs=8, mat=m_tr)
    add_cyl("trunk_shaft", 0.105, 0.09, 0.46, (0, 0, 2.42), segs=8, mat=m_sh)
    top = Vector((0, 0, 2.86))
    for fi in range(11):
        a = fi * math.tau / 11.0
        add_blade_strip(f"foliage_roy_{fi}", 0.24, 0.34, 1.18, 0.02, top, rot=(0.0, 0.0, a), mat=m_lf, segs=4, droop=0.40)

def build_mangrove_stilt():
    m_tr = make_mat("trunk_mangrove", (0.38, 0.28, 0.18, 1.0), 0.92)
    m_lf = make_mat("foliage_mangrove", (0.20, 0.40, 0.20, 1.0), 0.82)
    for i in range(7):
        a = i * math.tau / 7.0
        add_curved_trunk(f"trunk_stilt_{i}", [Vector((math.cos(a) * 0.52, math.sin(a) * 0.52, 0)), Vector((math.cos(a) * 0.22, math.sin(a) * 0.22, 0.50)), Vector((0, 0, 0.86))], 0.044, 0.030, 5, m_tr)
    add_cyl("trunk_core", 0.10, 0.06, 0.58, (0, 0, 0.68), segs=6, mat=m_tr)
    for i, (x, y, z) in enumerate([(0, 0, 1.38), (0.34, 0.16, 1.24), (-0.30, -0.18, 1.28)]):
        add_leaf_tuft(f"foliage_m_{i}", 0.44, 0.38, 0.26, (x, y, z), subdiv=1, jitter=0.20, seed=1510 + i, mat=m_lf)

def build_sea_grape():
    """Dedicated Coccoloba uvifera: sprawling coastal multi-branch bush-tree with wide round plate leaves."""
    m_tr = make_mat("trunk_seagrape", (0.44, 0.34, 0.24, 1.0), 0.92)
    m_lf = make_mat("foliage_seagrape", (0.28, 0.46, 0.22, 1.0), 0.78)
    for i in range(5):
        a = i * math.tau / 5.0
        dx, dy = math.cos(a) * 0.48, math.sin(a) * 0.48
        add_curved_trunk(f"trunk_sg_{i}", [Vector((0, 0, 0)), Vector((dx * 0.6, dy * 0.6, 0.38)), Vector((dx, dy, 0.78))], 0.05, 0.025, 5, m_tr)
        add_leaf_tuft(f"foliage_sg_{i}", 0.36, 0.34, 0.12, (dx, dy, 0.88), subdiv=1, jitter=0.14, seed=1530 + i, mat=m_lf)

def build_banyan_coastal():
    """Dedicated Ficus benghalensis: wide vaulted crown with hanging aerial prop roots."""
    m_tr = make_mat("trunk_banyan", (0.42, 0.34, 0.24, 1.0), 0.92)
    m_lf = make_mat("foliage_banyan", (0.19, 0.40, 0.18, 1.0), 0.84)
    add_cyl("trunk_main", 0.24, 0.18, 1.05, (0, 0, 0), segs=8, mat=m_tr)
    for i in range(6):
        a = i * math.tau / 6.0
        px, py = math.cos(a) * 0.64, math.sin(a) * 0.64
        add_cyl(f"trunk_aerial_{i}", 0.032, 0.024, 1.28, (px, py, 0), segs=5, mat=m_tr)
        add_leaf_tuft(f"foliage_b_{i}", 0.46, 0.42, 0.26, (px * 0.9, py * 0.9, 1.42), subdiv=1, jitter=0.18, seed=1550 + i, mat=m_lf)
    add_leaf_tuft("foliage_vault", 0.86, 0.80, 0.34, (0, 0, 1.62), subdiv=2, jitter=0.14, seed=1565, mat=m_lf)

def build_street_elm():
    m_tr = make_mat("trunk_elm", (0.28, 0.24, 0.20, 1.0), 0.90)
    m_lf = make_mat("foliage_elm", (0.24, 0.37, 0.19, 1.0), 0.84)
    add_cyl("trunk_m", 0.11, 0.06, 1.18, (0, 0, 0), segs=7, mat=m_tr)
    add_leaf_tuft("foliage_vase", 0.66, 0.60, 0.50, (0, 0, 1.62), subdiv=1, jitter=0.14, seed=1601, mat=m_lf)
    add_leaf_tuft("foliage_crown", 0.46, 0.42, 0.32, (0.12, -0.08, 1.98), subdiv=1, jitter=0.14, seed=1602, mat=m_lf)

def build_park_maple():
    m_tr = make_mat("trunk_maple", (0.30, 0.24, 0.18, 1.0), 0.90)
    m_lf = make_mat("foliage_maple", (0.50, 0.32, 0.16, 1.0), 0.82)
    add_cyl("trunk_m", 0.10, 0.055, 0.92, (0, 0, 0), segs=7, mat=m_tr)
    for i, (x, y, z, r) in enumerate([(0, 0, 1.48, 0.46), (0.34, 0.18, 1.28, 0.30), (-0.30, -0.16, 1.32, 0.32)]):
        add_leaf_tuft(f"foliage_m_{i}", r, r * 0.92, r * 0.82, (x, y, z), subdiv=1, jitter=0.16, seed=1610 + i, mat=m_lf)

def build_lakeshore_cottonwood():
    m_tr = make_mat("trunk_cotton", (0.40, 0.36, 0.30, 1.0), 0.90)
    m_lf = make_mat("foliage_cotton", (0.34, 0.44, 0.22, 1.0), 0.82)
    add_curved_trunk("trunk_m", [Vector((0, 0, 0)), Vector((0.04, -0.02, 0.82)), Vector((-0.02, 0.03, 1.66))], 0.14, 0.055, 7, m_tr)
    add_curved_trunk("trunk_sub", [Vector((0.02, 0.0, 1.05)), Vector((0.28, 0.14, 1.62))], 0.055, 0.022, 5, m_tr)
    add_leaf_tuft("foliage_lo", 0.50, 0.46, 0.44, (0, 0, 1.48), subdiv=1, jitter=0.18, seed=1620, mat=m_lf)
    add_leaf_tuft("foliage_mid", 0.34, 0.30, 0.32, (0.28, 0.14, 1.72), subdiv=1, jitter=0.18, seed=1622, mat=m_lf)
    add_leaf_tuft("foliage_hi", 0.40, 0.38, 0.48, (-0.04, 0.02, 2.12), subdiv=1, jitter=0.18, seed=1621, mat=m_lf)

def build_ornamental_locust():
    m_tr = make_mat("trunk_locust", (0.28, 0.24, 0.20, 1.0), 0.92)
    m_lf = make_mat("foliage_locust", (0.26, 0.38, 0.20, 1.0), 0.84)
    add_curved_trunk("trunk_m", [Vector((0, 0, 0)), Vector((0.08, 0.04, 0.85)), Vector((-0.06, 0.06, 1.42))], 0.10, 0.045, 6, m_tr)
    for i, (x, y, z) in enumerate([(-0.36, 0.18, 1.48), (0.34, -0.14, 1.54), (0.04, 0.28, 1.62)]):
        add_leaf_tuft(f"foliage_loc_{i}", 0.40, 0.34, 0.16, (x, y, z), subdiv=1, jitter=0.20, seed=1630 + i, mat=m_lf)

def build_trimmed_hedge():
    m_tr = make_mat("trunk_hedge", (0.26, 0.22, 0.18, 1.0), 0.92)
    m_lf = make_mat("foliage_hedge", (0.20, 0.34, 0.18, 1.0), 0.84)
    add_cyl("trunk_b", 0.06, 0.05, 0.32, (0, 0, 0), segs=6, mat=m_tr)
    add_box("foliage_box", 0.54, 0.54, 0.84, (0, 0, 0.32), mat=m_lf)
    add_leaf_tuft("foliage_cap", 0.30, 0.30, 0.24, (0, 0, 1.24), subdiv=1, jitter=0.06, seed=1640, mat=m_lf)

# ---------------------------------------------------------------------------
# ROCK & VEGETATION GENERATORS (5 rocks + 6 vegetation per era)
# ---------------------------------------------------------------------------

def generate_rocks(era_dir, palette, seed_base):
    r_dir = os.path.join(era_dir, "rocks")
    os.makedirs(r_dir, exist_ok=True)
    specs = [
        ("rock_boulder_a", [(0.48, 0.42, 0.30, (0, 0, 0.20))]),
        ("rock_slab_b", [(0.72, 0.38, 0.16, (0, 0, 0.10)), (0.44, 0.28, 0.14, (0.18, 0.08, 0.22))]),
        ("rock_cluster_c", [(0.34, 0.30, 0.28, (-0.18, -0.06, 0.18)), (0.26, 0.24, 0.42, (0.20, 0.12, 0.24)), (0.22, 0.18, 0.16, (0.02, -0.22, 0.10))]),
        ("rock_spire_d", [(0.30, 0.26, 0.58, (0, 0, 0.36)), (0.22, 0.20, 0.28, (0.22, 0.0, 0.18))]),
        ("rock_flat_outcrop_e", [(0.78, 0.54, 0.15, (0, 0, 0.08)), (0.38, 0.28, 0.21, (-0.22, 0.12, 0.16))]),
    ]
    names = []
    for i, (rname, parts) in enumerate(specs):
        clear_scene()
        m1 = make_mat("rock_main", palette["rock"], 0.94)
        m2 = make_mat("rock_alt", palette["rock_alt"], 0.92)
        for pi, (rx, ry, rz, loc) in enumerate(parts):
            add_sculpt_rock(f"stone_{pi}", rx, ry, rz, loc, subdiv=2, jitter=0.22, seed=seed_base + i * 17 + pi * 5, mat=m1 if pi % 2 == 0 else m2)
        export_glb(os.path.join(r_dir, f"{rname}.glb"))
        names.append(rname)
    return names

def generate_vegetation(era_dir, palette, seed_base, era_id):
    v_dir = os.path.join(era_dir, "vegetation")
    os.makedirs(v_dir, exist_ok=True)
    names = []

    # 1. Grass tuft (multi-layered arched blades)
    clear_scene()
    m_g = make_mat("foliage_grass", palette["grass"], 0.86)
    rng = random.Random(seed_base + 1)
    for bi in range(11):
        a = bi * math.tau / 11.0 + rng.uniform(-0.18, 0.18)
        r = 0.04 if bi < 5 else 0.12
        add_blade_strip(f"foliage_blade_{bi}", 0.085, rng.uniform(0.32, 0.56), rng.uniform(0.14, 0.28), 0.03, (math.cos(a) * r, math.sin(a) * r, 0), rot=(0.15, 0, a), mat=m_g, segs=3, droop=0.10)
    export_glb(os.path.join(v_dir, "veg_grass_tuft.glb"))
    names.append("veg_grass_tuft")

    # 2. Layered low bush / desert scrub
    clear_scene()
    m_b = make_mat("foliage_bush", palette["shrub"], 0.88)
    m_b2 = make_mat("foliage_bush_hi", (min(1.0, palette["shrub"][0] + 0.06), min(1.0, palette["shrub"][1] + 0.06), palette["shrub"][2], 1.0), 0.86)
    for i, (x, y, z, r) in enumerate([(0, 0, 0.22, 0.28), (0.22, 0.08, 0.17, 0.22), (-0.20, -0.10, 0.18, 0.21), (0.04, -0.18, 0.15, 0.18)]):
        add_leaf_tuft(f"foliage_shrub_{i}", r, r * 0.9, r * 0.72, (x, y, z), subdiv=1, jitter=0.24, seed=seed_base + 10 + i, mat=m_b if i % 2 == 0 else m_b2)
    export_glb(os.path.join(v_dir, "veg_shrub_low.glb"))
    names.append("veg_shrub_low")

    # 3. Reeds / authentic Egyptian papyrus umbels / cattails
    clear_scene()
    m_r = make_mat("foliage_reed", palette["reed"], 0.84)
    m_t = make_mat("accent_reed_head", palette["flower"], 0.84)
    for i in range(7):
        a = i * math.tau / 7.0
        px, py = math.cos(a) * 0.16, math.sin(a) * 0.16
        rh = 0.68 + (i % 3) * 0.18
        add_cyl(f"foliage_stalk_{i}", 0.018, 0.009, rh, (px, py, 0), rot=(0.06 * math.sin(a), 0.06 * math.cos(a), 0), segs=5, mat=m_r)
        if era_id == "antika":
            for ui in range(6):
                ua = ui * math.tau / 6.0
                add_blade_strip(f"foliage_papyrus_{i}_{ui}", 0.028, 0.06, 0.16, 0.01, (px, py, rh), rot=(0.0, 0.0, ua), mat=m_r, segs=3, droop=0.06)
        else:
            add_cyl(f"accent_head_{i}", 0.032, 0.022, 0.14, (px, py, rh - 0.06), segs=5, mat=m_t)
    export_glb(os.path.join(v_dir, "veg_reeds_tall.glb"))
    names.append("veg_reeds_tall")

    # 4. Wildflowers / poppies / lotus blooms with basal leaves
    clear_scene()
    m_g = make_mat("foliage_stem", palette["grass"], 0.86)
    m_f = make_mat("accent_flower", palette["flower"], 0.78)
    for i in range(6):
        a = i * math.tau / 6.0
        px, py = math.cos(a) * 0.17, math.sin(a) * 0.17
        h = 0.24 + (i % 2) * 0.11
        add_cyl(f"foliage_stem_{i}", 0.013, 0.009, h, (px, py, 0), segs=5, mat=m_g)
        add_blade_strip(f"foliage_leaf_{i}", 0.06, 0.04, 0.14, 0.01, (px * 0.5, py * 0.5, 0.01), rot=(0, 0, a), mat=m_g, segs=2)
        add_leaf_tuft(f"accent_bloom_{i}", 0.075, 0.075, 0.04, (px, py, h + 0.02), subdiv=1, jitter=0.14, seed=seed_base + 30 + i, mat=m_f)
    export_glb(os.path.join(v_dir, "veg_wildflower_clump.glb"))
    names.append("veg_wildflower_clump")

    # 5. Arching fern cluster
    clear_scene()
    m_fn = make_mat("foliage_fern", palette["shrub"], 0.84)
    for i in range(8):
        a = i * math.tau / 8.0
        add_blade_strip(f"foliage_fern_{i}", 0.14, 0.18, 0.58 if i % 2 == 0 else 0.44, 0.02, (0, 0, 0.03), rot=(-0.18, 0, a), mat=m_fn, segs=4, droop=0.18)
    export_glb(os.path.join(v_dir, "veg_fern_cluster.glb"))
    names.append("veg_fern_cluster")

    # 6. Fallen mossy weathered branch / driftwood
    clear_scene()
    m_w = make_mat("wood_fallen", palette["trunk"], 0.94)
    m_m = make_mat("foliage_moss", palette["grass"], 0.90)
    add_curved_trunk("wood_log", [Vector((-0.44, -0.08, 0.06)), Vector((-0.05, 0.04, 0.10)), Vector((0.42, 0.12, 0.07))], 0.10, 0.062, 7, m_w)
    add_curved_trunk("wood_twig", [Vector((0.08, 0.04, 0.10)), Vector((0.26, 0.24, 0.24))], 0.038, 0.016, 5, m_w)
    add_leaf_tuft("foliage_moss", 0.18, 0.13, 0.055, (-0.12, 0.02, 0.16), subdiv=1, jitter=0.18, seed=seed_base + 40, mat=m_m)
    export_glb(os.path.join(v_dir, "veg_fallen_branch.glb"))
    names.append("veg_fallen_branch")

    return names

# ---------------------------------------------------------------------------
# PREHISTORIC BUILDINGS (10 richly detailed structures — muted bone/hide/wood)
# ---------------------------------------------------------------------------

def generate_pravek_buildings(b_dir):
    os.makedirs(b_dir, exist_ok=True)
    names = []

    # 1. Mezin Mammoth-Bone Hut (ribbed tusk dome, stone base ring, hide door flap)
    clear_scene()
    m_hide = make_mat("wall_hide", (0.50, 0.38, 0.26, 1.0), 0.94)
    m_fur = make_mat("roof_fur", (0.38, 0.28, 0.20, 1.0), 0.96)
    m_bone = make_mat("accent_ivory", (0.68, 0.61, 0.50, 1.0), 0.84)
    m_wood = make_mat("wood_dark", (0.32, 0.22, 0.14, 1.0), 0.92)
    m_st = make_mat("stone_ring", (0.40, 0.37, 0.33, 1.0), 0.95)
    for si in range(10):
        a = si * math.tau / 10.0
        add_sculpt_rock(f"stone_base_{si}", 0.16, 0.14, 0.12, (math.cos(a) * 0.84, math.sin(a) * 0.78, 0.06), subdiv=1, jitter=0.18, seed=100 + si, mat=m_st)
    add_leaf_tuft("wall_dome", 0.84, 0.76, 0.66, (0, 0, 0.14), subdiv=2, jitter=0.05, seed=101, mat=m_hide)
    add_leaf_tuft("roof_pelt_cap", 0.56, 0.50, 0.28, (0, 0, 0.64), subdiv=1, jitter=0.08, seed=102, mat=m_fur)
    for i in range(8):
        a = i * math.tau / 8.0
        add_curved_trunk(f"accent_tusk_{i}", [Vector((math.cos(a) * 0.90, math.sin(a) * 0.82, 0.0)), Vector((math.cos(a) * 0.62, math.sin(a) * 0.56, 0.52)), Vector((math.cos(a) * 0.18, math.sin(a) * 0.16, 0.92))], 0.055, 0.022, 5, m_bone)
    add_box("wood_door_l", 0.08, 0.30, 0.44, (-0.20, -0.76, 0.0), mat=m_wood)
    add_box("wood_door_r", 0.08, 0.30, 0.44, (0.20, -0.76, 0.0), mat=m_wood)
    add_box("wood_lintel", 0.50, 0.32, 0.08, (0.0, -0.76, 0.42), mat=m_bone)
    export_glb(os.path.join(b_dir, "prv_mezin_mammoth_hut.glb")); names.append("prv_mezin_mammoth_hut")

    # 2. Hide Long Tent (ridge pole, guy-stakes, overlapping sewn hide panels)
    clear_scene()
    m_hide = make_mat("wall_hide2", (0.48, 0.35, 0.24, 1.0), 0.94)
    m_hide2 = make_mat("wall_hide_patch", (0.58, 0.44, 0.30, 1.0), 0.92)
    m_w = make_mat("wood_pole", (0.34, 0.23, 0.14, 1.0), 0.92)
    add_prism_roof("wall_tent", 1.82, 1.02, 0.90, (0, 0, 0), mat=m_hide)
    add_prism_roof("wall_patch", 0.72, 1.06, 0.88, (0.18, 0, 0.04), mat=m_hide2)
    add_cyl("wood_ridge", 0.036, 0.036, 2.08, (0, 0, 0.92), rot=(0, math.pi * 0.5, 0), segs=6, mat=m_w)
    for px in (-0.90, 0.90):
        for ang in (-0.42, 0.42):
            add_cyl(f"wood_a_{px}_{ang}", 0.032, 0.024, 1.16, (px, ang * 0.5, 0.54), rot=(-ang, 0, 0), segs=5, mat=m_w, center=True)
    export_glb(os.path.join(b_dir, "prv_hide_long_tent.glb")); names.append("prv_hide_long_tent")

    # 3. Bone-Frame Totem Shelter
    clear_scene()
    m_w = make_mat("wood_shelter", (0.34, 0.24, 0.15, 1.0), 0.92)
    m_b = make_mat("accent_bone", (0.64, 0.57, 0.46, 1.0), 0.85)
    m_h = make_mat("roof_pelt", (0.44, 0.31, 0.21, 1.0), 0.95)
    m_st = make_mat("stone_pad", (0.38, 0.36, 0.32, 1.0), 0.95)
    add_cyl("accent_totem", 0.075, 0.055, 1.66, (0, 0.38, 0), segs=6, mat=m_b)
    add_curved_trunk("accent_horn_l", [Vector((0, 0.38, 1.30)), Vector((-0.36, 0.34, 1.54))], 0.040, 0.014, 5, m_b)
    add_curved_trunk("accent_horn_r", [Vector((0, 0.38, 1.30)), Vector((0.36, 0.34, 1.54))], 0.040, 0.014, 5, m_b)
    add_box("roof_lean", 1.36, 1.06, 0.08, (0, -0.04, 0.68), rot=(0.35, 0, 0), mat=m_h)
    # Side hide windbreak walls & carved bone rafters
    for sx in (-0.64, 0.64):
        add_cyl(f"wood_post_{sx}", 0.044, 0.036, 0.90, (sx, -0.44, 0), segs=5, mat=m_w)
        add_cyl(f"wood_rear_{sx}", 0.040, 0.034, 1.08, (sx, 0.34, 0), segs=5, mat=m_w)
        add_box(f"wall_side_{sx}", 0.05, 0.80, 0.56, (sx, -0.05, 0.0), mat=m_h)
    for rx in (-0.42, 0.0, 0.42):
        add_curved_trunk(f"accent_rafter_{rx}", [Vector((rx, -0.48, 0.86)), Vector((rx, 0.42, 1.18))], 0.028, 0.022, 5, m_b)
    add_sculpt_rock("stone_hearth", 0.24, 0.20, 0.14, (0, -0.22, 0.06), subdiv=1, seed=108, mat=m_st)
    export_glb(os.path.join(b_dir, "prv_bone_totem_shelter.glb")); names.append("prv_bone_totem_shelter")

    # 4. Smokehouse Pit (stone hearth ring, warm embers, lashed tripod, hanging meat rack)
    clear_scene()
    m_st = make_mat("stone_ring", (0.40, 0.38, 0.34, 1.0), 0.95)
    m_em = make_mat("window_glow_ember", (0.95, 0.44, 0.12, 1.0), 0.6, emission=(0.95, 0.42, 0.08, 1.0), emission_strength=1.8)
    m_w = make_mat("wood_tripod", (0.32, 0.22, 0.13, 1.0), 0.92)
    for i in range(9):
        a = i * math.tau / 9.0
        add_sculpt_rock(f"stone_r_{i}", 0.15, 0.13, 0.11, (math.cos(a) * 0.46, math.sin(a) * 0.46, 0.06), subdiv=1, seed=110 + i, mat=m_st)
    add_leaf_tuft("window_glow_fire", 0.22, 0.20, 0.14, (0, 0, 0.08), subdiv=1, seed=119, mat=m_em)
    for i in range(3):
        a = i * math.tau / 3.0
        add_curved_trunk(f"wood_tri_{i}", [Vector((math.cos(a) * 0.64, math.sin(a) * 0.64, 0.0)), Vector((0, 0, 1.22))], 0.032, 0.020, 5, m_w)
    export_glb(os.path.join(b_dir, "prv_smokehouse_pit.glb")); names.append("prv_smokehouse_pit")

    # 5. Hide Drying Rack Frame
    clear_scene()
    m_w = make_mat("wood_rack", (0.36, 0.25, 0.15, 1.0), 0.92)
    m_h = make_mat("wall_skin", (0.58, 0.44, 0.28, 1.0), 0.94)
    for px in (-0.68, 0.68):
        add_cyl(f"wood_l_{px}", 0.042, 0.034, 1.12, (px, 0, 0), segs=5, mat=m_w)
        add_cyl(f"wood_b_{px}", 0.030, 0.025, 0.56, (px, 0.14, 0.25), rot=(-0.45, 0, 0), segs=5, mat=m_w, center=True)
    add_cyl("wood_bar", 0.032, 0.032, 1.56, (0, 0, 1.02), rot=(0, math.pi * 0.5, 0), segs=6, mat=m_w, center=True)
    add_box("wall_pelt", 0.98, 0.04, 0.72, (0, 0, 0.26), rot=(0.06, 0, 0), mat=m_h)
    export_glb(os.path.join(b_dir, "prv_drying_rack_frame.glb")); names.append("prv_drying_rack_frame")

    # 6. Watch Mound Cairn
    clear_scene()
    m_st = make_mat("stone_cairn", (0.44, 0.41, 0.36, 1.0), 0.95)
    m_st2 = make_mat("stone_cairn_alt", (0.36, 0.34, 0.30, 1.0), 0.96)
    add_sculpt_rock("stone_mound", 0.90, 0.84, 0.42, (0, 0, 0.22), subdiv=2, jitter=0.14, seed=121, mat=m_st)
    add_sculpt_rock("stone_cap1", 0.44, 0.38, 0.30, (0, 0, 0.68), subdiv=1, seed=122, mat=m_st2)
    add_sculpt_rock("stone_cap2", 0.22, 0.20, 0.24, (0, 0, 1.04), subdiv=1, seed=123, mat=m_st)
    export_glb(os.path.join(b_dir, "prv_watch_mound_cairn.glb")); names.append("prv_watch_mound_cairn")

    # 7. Shaman Dome Lodge (tall ribbed bone-and-hide communal sanctuary)
    clear_scene()
    m_h = make_mat("wall_shaman", (0.40, 0.29, 0.20, 1.0), 0.94)
    m_b = make_mat("accent_horn", (0.68, 0.60, 0.48, 1.0), 0.84)
    m_em = make_mat("window_glow_hearth", (0.98, 0.50, 0.16, 1.0), 0.5, emission=(0.98, 0.48, 0.14, 1.0), emission_strength=1.7)
    add_cyl("wall_base", 0.96, 0.78, 0.66, (0, 0, 0), segs=9, mat=m_h)
    add_cyl("roof_cone", 1.02, 0.12, 1.24, (0, 0, 0.60), segs=9, mat=m_h)
    for bi in range(6):
        a = bi * math.tau / 6.0
        add_curved_trunk(f"accent_rib_{bi}", [Vector((math.cos(a) * 0.98, math.sin(a) * 0.98, 0.54)), Vector((math.cos(a) * 0.32, math.sin(a) * 0.32, 1.72))], 0.042, 0.018, 5, m_b)
    add_curved_trunk("accent_crown_l", [Vector((-0.14, -0.78, 0.84)), Vector((-0.44, -0.82, 1.18))], 0.04, 0.014, 5, m_b)
    add_curved_trunk("accent_crown_r", [Vector((0.14, -0.78, 0.84)), Vector((0.44, -0.82, 1.18))], 0.04, 0.014, 5, m_b)
    add_box("window_glow_door", 0.28, 0.12, 0.36, (0, -0.88, 0.04), mat=m_em)
    export_glb(os.path.join(b_dir, "prv_shaman_dome_lodge.glb")); names.append("prv_shaman_dome_lodge")

    # 8. Storage Granary Pit (earth-bermed ring + woven thatch cap)
    clear_scene()
    m_e = make_mat("stone_earth", (0.38, 0.31, 0.22, 1.0), 0.95)
    m_r = make_mat("roof_thatch", (0.54, 0.45, 0.27, 1.0), 0.94)
    add_cyl("stone_berm", 0.74, 0.58, 0.36, (0, 0, 0), segs=8, mat=m_e)
    add_cyl("roof_cap", 0.70, 0.08, 0.44, (0, 0, 0.34), segs=8, mat=m_r)
    export_glb(os.path.join(b_dir, "prv_storage_granary_pit.glb")); names.append("prv_storage_granary_pit")

    # 9. Pelts Workshop Awning (pitched hide canopy, bone poles, skinning table & stacked pelts)
    clear_scene()
    m_w = make_mat("wood_work", (0.34, 0.24, 0.14, 1.0), 0.92)
    m_h = make_mat("roof_hide_tan", (0.50, 0.37, 0.24, 1.0), 0.94)
    m_h2 = make_mat("wall_hide_roll", (0.60, 0.46, 0.31, 1.0), 0.92)
    m_s = make_mat("stone_bench", (0.42, 0.39, 0.35, 1.0), 0.94)
    for px in (-0.70, 0.70):
        for py in (-0.42, 0.42):
            add_cyl(f"wood_p_{px}_{py}", 0.045, 0.036, 0.98 if py < 0 else 0.76, (px, py, 0), segs=5, mat=m_w)
    add_prism_roof("roof_tarp", 1.62, 1.08, 0.36, (0, 0, 0.80), mat=m_h)
    add_cyl("wood_ridge", 0.032, 0.032, 1.78, (0, 0, 1.16), rot=(0, math.pi * 0.5, 0), segs=6, mat=m_w, center=True)
    add_box("stone_table", 0.88, 0.44, 0.24, (0, 0.08, 0.0), mat=m_s)
    add_cyl("wall_rolled_pelt", 0.09, 0.09, 0.56, (-0.12, 0.08, 0.32), rot=(0, math.pi * 0.5, 0.15), segs=7, mat=m_h2, center=True)
    add_box("wall_drape_side", 0.04, 0.84, 0.52, (0.70, 0, 0.18), mat=m_h2)
    export_glb(os.path.join(b_dir, "prv_pelts_workshop_awning.glb")); names.append("prv_pelts_workshop_awning")

    # 10. Hearth Circle Shrine (standing monoliths — muted weathered granite, zero white glare!)
    clear_scene()
    m_st = make_mat("stone_mono", (0.42, 0.39, 0.34, 1.0), 0.95)
    m_em = make_mat("window_glow_altar", (0.86, 0.56, 0.22, 1.0), 0.5, emission=(0.86, 0.52, 0.18, 1.0), emission_strength=1.5)
    for i in range(6):
        a = i * math.tau / 6.0
        sh = 0.82 + (i % 3) * 0.28
        add_box(f"stone_m_{i}", 0.22, 0.14, sh, (math.cos(a) * 0.78, math.sin(a) * 0.78, 0), rot=(0.04, -0.03, a), mat=m_st)
    add_sculpt_rock("window_glow_hearth", 0.18, 0.16, 0.20, (0, 0, 0.16), subdiv=1, seed=139, mat=m_em)
    export_glb(os.path.join(b_dir, "prv_hearth_circle_shrine.glb")); names.append("prv_hearth_circle_shrine")
    return names

def preserve_or_list_existing_buildings(era_dir, era_id):
    if era_id == "antika":
        return [f"res://assets/models/env_kits/egypt/{f}" for f in sorted(os.listdir(EXISTING_EGYPT_DIR)) if f.endswith(".glb")]
    if era_id == "rim":
        return [f"res://assets/models/env_kits/rome/{f}" for f in sorted(os.listdir(EXISTING_ROME_DIR)) if f.endswith(".glb")]
    b_dir = os.path.join(era_dir, "buildings")
    if not os.path.isdir(b_dir):
        return []
    return [f"res://assets/campaigns/{era_id}/environment/buildings/{f}" for f in sorted(os.listdir(b_dir)) if f.endswith(".glb")]

# ---------------------------------------------------------------------------
# ERA CONFIGURATIONS (EVERY tree maps to its OWN unique builder function!)
# ---------------------------------------------------------------------------

ERAS = {
    "pravek_ua": {
        "rock": (0.44, 0.41, 0.37, 1.0),
        "rock_alt": (0.35, 0.33, 0.29, 1.0),
        "grass": (0.38, 0.47, 0.22, 1.0),
        "shrub": (0.28, 0.38, 0.18, 1.0),
        "reed": (0.46, 0.48, 0.24, 1.0),
        "flower": (0.82, 0.68, 0.28, 1.0),
        "trunk": (0.34, 0.25, 0.17, 1.0),
        "trees": [
            ("tree_birch_steppe", build_birch_steppe, "Slender twin white-barked trunk with dark lenticels & airy drooping golden-green tufts"),
            ("tree_scots_pine", build_scots_pine, "Reddish-barked crooked upper trunk with buttress roots & flat asymmetric needle plates"),
            ("tree_spruce_taiga", build_spruce_taiga, "Six layered whorls of individually drooping jagged conifer bough strips"),
            ("tree_pedunculate_oak", build_pedunculate_oak, "Wide buttressed trunk, five spreading boughs & multi-lobed broad crown"),
            ("tree_willow_river", build_willow_river, "Leaning riverside trunk with fourteen cascading weeping curtain fronds"),
        ],
        "ground": {
            "main": "res://assets/campaigns/pravek_ua/environment/ground/pravek_ua_steppe_grass.png",
            "secondary": "res://assets/campaigns/pravek_ua/environment/ground/pravek_ua_forest_soil.png",
        },
        "krea_hero_buildings": [
            "res://assets/campaigns/pravek_ua/environment/buildings/krea_pravek_mammoth_hut.glb",
        ],
    },
    "antika": {
        "rock": (0.64, 0.50, 0.34, 1.0),
        "rock_alt": (0.50, 0.38, 0.24, 1.0),
        "grass": (0.52, 0.52, 0.24, 1.0),
        "shrub": (0.46, 0.42, 0.24, 1.0),
        "reed": (0.36, 0.48, 0.21, 1.0),
        "flower": (0.80, 0.62, 0.28, 1.0),
        "trunk": (0.44, 0.33, 0.21, 1.0),
        "trees": [
            ("tree_date_palm", build_date_palm, "Single curved ringed trunk with golden date clusters & 12 arching pinnate fronds"),
            ("tree_doum_palm", build_doum_palm, "Dichotomous Y-forked branching trunk topped with palmate fan leaf crowns"),
            ("tree_umbrella_acacia", build_umbrella_acacia, "Multi-forked gnarled thorny trunk supporting flat layered umbrella foliage pads"),
            ("tree_nile_sycamore", build_nile_sycamore, "Massive buttressed fig trunk with low wide horizontal sprawling limbs & dense dome"),
            ("tree_tamarisk_desert", build_tamarisk_desert, "Six thin arching scrub stems topped with feathery pink-tipped desert plumes"),
        ],
        "ground": {
            "main": "res://assets/campaigns/antika/environment/ground/antika_desert_sand.png",
        },
    },
    "rim": {
        "rock": (0.62, 0.58, 0.50, 1.0),
        "rock_alt": (0.48, 0.44, 0.38, 1.0),
        "grass": (0.44, 0.48, 0.26, 1.0),
        "shrub": (0.32, 0.41, 0.24, 1.0),
        "reed": (0.44, 0.47, 0.26, 1.0),
        "flower": (0.76, 0.26, 0.22, 1.0),
        "trunk": (0.40, 0.32, 0.24, 1.0),
        "trees": [
            ("tree_olive_gnarled", build_gnarled_olive, "Helical twisted silver-bark trunk with open silvery-olive leafy boughs"),
            ("tree_italian_cypress", build_italian_cypress, "Nine stacked fluted tuft whorls forming a slender Mediterranean flame spire"),
            ("tree_stone_pine", build_stone_pine, "Tall bare terracotta trunk splitting into 5 ribs under a vaulted umbrella dome"),
            ("tree_sweet_bay_laurel", build_sweet_bay_laurel, "Multi-stemmed compact ovoid glossy-leaf Mediterranean laurel crown"),
            ("tree_grape_pergola", build_grape_pergola, "Stone-pier timber pergola draped with vineyard canopy & purple grape clusters"),
        ],
        "ground": {
            "main": "res://assets/campaigns/rim/environment/ground/rim_mediterranean_earth.png",
        },
        # krea_rim_olive_tree.glb REJECTED by Asset Quality Gate (baked canopy atlas is pitch-black)
        "krea_hero_trees": [],
    },
    "stredovek": {
        "rock": (0.46, 0.44, 0.40, 1.0),
        "rock_alt": (0.34, 0.33, 0.30, 1.0),
        "grass": (0.29, 0.42, 0.20, 1.0),
        "shrub": (0.22, 0.35, 0.16, 1.0),
        "reed": (0.36, 0.43, 0.22, 1.0),
        "flower": (0.82, 0.72, 0.30, 1.0),
        "trunk": (0.32, 0.22, 0.14, 1.0),
        "trees": [
            ("tree_bohemia_oak", build_bohemia_oak, "Sturdy Bohemian oak with three ascending spreading boughs"),
            ("tree_norway_spruce", build_norway_spruce, "Seven dense tiered spruce bough cones"),
            ("tree_linden_lime", build_linden_lime, "Symmetrical full heart-shaped Czech linden crown"),
            ("tree_beech_woodland", build_beech_woodland, "Smooth grey trunk with four ascending arching beech limbs"),
            ("tree_apple_orchard", build_apple_orchard, "Short crooked trunk with rounded orchard crown & red apples"),
        ],
    },
    "objavy": {
        "rock": (0.40, 0.38, 0.36, 1.0),
        "rock_alt": (0.52, 0.46, 0.38, 1.0),
        "grass": (0.32, 0.48, 0.22, 1.0),
        "shrub": (0.22, 0.42, 0.20, 1.0),
        "reed": (0.40, 0.50, 0.24, 1.0),
        "flower": (0.84, 0.36, 0.26, 1.0),
        "trunk": (0.42, 0.30, 0.18, 1.0),
        "trees": [
            ("tree_coconut_palm", build_coconut_palm, "Swept leaning ringed coastal palm trunk with drooping fronds"),
            ("tree_royal_palm", build_royal_palm, "Tall straight pale trunk with distinct green crownshaft"),
            ("tree_mangrove_stilt", build_mangrove_stilt, "Seven arched coastal stilt roots elevating dense mangrove crown"),
            ("tree_sea_grape", build_sea_grape, "Sprawling low coastal branches with broad flat plate tufts"),
            ("tree_banyan_coastal", build_banyan_coastal, "Vaulted coastal banyan crown anchored by six hanging aerial roots"),
        ],
    },
    "prohibicia": {
        "rock": (0.36, 0.36, 0.38, 1.0),
        "rock_alt": (0.48, 0.46, 0.44, 1.0),
        "grass": (0.28, 0.36, 0.20, 1.0),
        "shrub": (0.22, 0.30, 0.18, 1.0),
        "reed": (0.36, 0.38, 0.24, 1.0),
        "flower": (0.80, 0.64, 0.26, 1.0),
        "trunk": (0.28, 0.24, 0.20, 1.0),
        "trees": [
            ("tree_street_elm", build_street_elm, "High vase-shaped urban boulevard elm"),
            ("tree_park_maple", build_park_maple, "Autumn-russet multi-lobed Chicago park maple"),
            ("tree_lakeshore_cottonwood", build_lakeshore_cottonwood, "Tall columnar lakeshore cottonwood"),
            ("tree_ornamental_locust", build_ornamental_locust, "Crooked ornamental street locust with flat canopy tiers"),
            ("tree_trimmed_hedge", build_trimmed_hedge, "Box-trimmed formal park hedge with rounded finial"),
        ],
    },
}

def main():
    # Assert zero builder function reuse anywhere across all 30 species!
    seen_builders = {}
    for era_id, cfg in ERAS.items():
        for tname, bfunc, _desc in cfg["trees"]:
            assert bfunc.__name__ not in seen_builders, (
                f"BUILDER REUSE DETECTED: {era_id}/{tname} reuses {bfunc.__name__} already used by {seen_builders[bfunc.__name__]}"
            )
            seen_builders[bfunc.__name__] = f"{era_id}/{tname}"

    quality_entries = []
    seed_i = 100
    for era_id, cfg in ERAS.items():
        era_dir = os.path.join(OUT_BASE, era_id, "environment")
        t_dir = os.path.join(era_dir, "trees")
        b_dir = os.path.join(era_dir, "buildings")
        os.makedirs(t_dir, exist_ok=True)
        os.makedirs(b_dir, exist_ok=True)

        # Preserve any existing manifest ground textures
        old_m_path = os.path.join(era_dir, "manifest.json")
        ground_dict = dict(cfg.get("ground", {}))
        if os.path.isfile(old_m_path):
            try:
                old_m = json.load(open(old_m_path, "r", encoding="utf-8"))
                for gk, gv in old_m.get("ground", {}).items():
                    if gk not in ground_dict:
                        ground_dict[gk] = gv
            except Exception:
                pass

        tree_paths = []
        for kt in cfg.get("krea_hero_trees", []):
            abs_kt = os.path.join(ROOT_DIR, kt.replace("res://", ""))
            if os.path.isfile(abs_kt):
                tree_paths.append(kt)
                quality_entries.append({
                    "asset": os.path.basename(kt), "era_id": era_id, "category": "trees",
                    "geometry_source": "krea_3d", "builder": "krea_trellis",
                    "design_notes": "Approved Krea 3D hero tree model",
                    "sha256_16": file_sha256(abs_kt), "res_path": kt,
                })

        for tname, builder, desc in cfg["trees"]:
            clear_scene()
            builder()
            out_p = os.path.join(t_dir, f"{tname}.glb")
            export_glb(out_p)
            res_p = f"res://assets/campaigns/{era_id}/environment/trees/{tname}.glb"
            tree_paths.append(res_p)
            quality_entries.append({
                "asset": tname, "era_id": era_id, "category": "trees",
                "geometry_source": "blender_bespoke", "builder": builder.__name__,
                "design_notes": desc, "sha256_16": file_sha256(out_p), "res_path": res_p,
            })

        rock_names = generate_rocks(era_dir, cfg, seed_i)
        rock_paths = [f"res://assets/campaigns/{era_id}/environment/rocks/{rn}.glb" for rn in rock_names]
        veg_names = generate_vegetation(era_dir, cfg, seed_i + 50, era_id)
        veg_paths = [f"res://assets/campaigns/{era_id}/environment/vegetation/{vn}.glb" for vn in veg_names]

        bldg_paths = []
        for kb in cfg.get("krea_hero_buildings", []):
            abs_kb = os.path.join(ROOT_DIR, kb.replace("res://", ""))
            if os.path.isfile(abs_kb):
                bldg_paths.append(kb)
                quality_entries.append({
                    "asset": os.path.basename(kb), "era_id": era_id, "category": "buildings",
                    "geometry_source": "krea_3d", "builder": "krea_trellis",
                    "design_notes": "Approved Krea 3D hero building model",
                    "sha256_16": file_sha256(abs_kb), "res_path": kb,
                })

        if era_id == "pravek_ua":
            for bn in generate_pravek_buildings(b_dir):
                res_p = f"res://assets/campaigns/{era_id}/environment/buildings/{bn}.glb"
                bldg_paths.append(res_p)
                quality_entries.append({
                    "asset": bn, "era_id": era_id, "category": "buildings",
                    "geometry_source": "blender_bespoke", "builder": f"pravek_{bn}",
                    "design_notes": "Detailed Paleolithic bone/hide/wood/stone shelter",
                    "sha256_16": file_sha256(os.path.join(b_dir, f"{bn}.glb")), "res_path": res_p,
                })
        else:
            existing = preserve_or_list_existing_buildings(era_dir, era_id)
            for ep in existing:
                if ep not in bldg_paths:
                    bldg_paths.append(ep)

        manifest = {
            "era_id": era_id,
            "trees": tree_paths,
            "buildings": bldg_paths,
            "rocks": rock_paths,
            "vegetation": veg_paths,
            "ground": ground_dict,
        }
        with open(os.path.join(era_dir, "manifest.json"), "w", encoding="utf-8") as mf:
            json.dump(manifest, mf, indent=2)
        print(f"ERA_PACK_READY {era_id}: trees={len(tree_paths)} buildings={len(bldg_paths)} rocks={len(rock_paths)} vegetation={len(veg_paths)}")
        seed_i += 100

    with open(QUALITY_MANIFEST_PATH, "w", encoding="utf-8") as qf:
        json.dump({
            "version": 2,
            "unique_tree_builders": len(seen_builders),
            "assets": quality_entries,
        }, qf, indent=2)
    print(f"QUALITY_MANIFEST_READY: {len(quality_entries)} assets, {len(seen_builders)} unique tree builders")

if __name__ == "__main__":
    main()
