"""
LIALO Campaign Multi-Era 3D Asset Ecosystem Generator (Blender 5.3 headless).

Generates genuinely distinct, period-specific, low-poly stylized 3D GLB assets
for ALL 6 campaign eras into:
  assets/campaigns/{era_id}/environment/trees/       (5 distinct species/era = 30)
  assets/campaigns/{era_id}/environment/buildings/   (10 distinct designs for pravek_ua, stredovek, objavy, prohibicia = 40;
                                                      antika & rim integrate their existing 13 unique GLB kits each)
  assets/campaigns/{era_id}/environment/rocks/       (5 distinct rock/stone types/era = 30)
  assets/campaigns/{era_id}/environment/vegetation/  (6 distinct grass/shrub/reed/fern/prop types/era = 36)
  assets/campaigns/{era_id}/environment/manifest.json

Every mesh is grounded at Y=0 (Blender Z=0) with clean material slot names
('trunk', 'foliage', 'stone', 'wall', 'roof', 'accent', 'window_glow', 'wood')
so Godot's wind shader animates ONLY foliage/fronds/grass/reeds cleanly from root=0.
"""

import os
import json
import math
import random
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

ROOT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT_BASE = os.path.join(ROOT_DIR, "assets", "campaigns")
EXISTING_EGYPT_DIR = os.path.join(ROOT_DIR, "assets", "models", "env_kits", "egypt")
EXISTING_ROME_DIR = os.path.join(ROOT_DIR, "assets", "models", "env_kits", "rome")

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def make_mat(name, rgba, roughness=0.84, metallic=0.0, emission=None, emission_strength=0.0):
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    m = bpy.data.materials.new(name=name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = rgba
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
        if emission and "Emission Color" in bsdf.inputs:
            bsdf.inputs["Emission Color"].default_value = emission
            bsdf.inputs["Emission Strength"].default_value = emission_strength
    return m

def assign_mat(obj, mat):
    if obj.data.materials:
        obj.data.materials[0] = mat
    else:
        obj.data.materials.append(mat)

def add_cyl(name, r1, r2, h, loc=(0, 0, 0), rot=(0, 0, 0), segs=7, mat=None):
    bpy.ops.mesh.primitive_cone_add(vertices=segs, radius1=r1, radius2=r2, depth=h, location=(loc[0], loc[1], loc[2] + h * 0.5), rotation=rot)
    o = bpy.context.active_object
    o.name = name
    if mat:
        assign_mat(o, mat)
    return o

def add_box(name, sx, sy, sz, loc=(0, 0, 0), rot=(0, 0, 0), mat=None):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(loc[0], loc[1], loc[2] + sz * 0.5), rotation=rot)
    o = bpy.context.active_object
    o.scale = (sx, sy, sz)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.name = name
    if mat:
        assign_mat(o, mat)
    return o

def add_ico(name, rx, ry, rz, loc=(0, 0, 0), rot=(0, 0, 0), subdiv=1, jitter=0.14, seed=1, mat=None):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=subdiv, radius=1.0, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    rng = random.Random(seed)
    for v in o.data.vertices:
        n = 1.0 + rng.uniform(-jitter, jitter)
        v.co.x *= rx * n
        v.co.y *= ry * n
        v.co.z *= rz * n
    o.data.update()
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
    bm.faces.new((v2, v3, v4, v5))
    bm.faces.new((v0, v4, v3))
    bm.faces.new((v1, v2, v5))
    bm.faces.new((v3, v2, v1, v0))
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    o.location = loc
    o.rotation_euler = rot
    bpy.context.collection.objects.link(o)
    if mat:
        assign_mat(o, mat)
    return o

def add_blade_strip(name, width, height, arch, twist, loc=(0, 0, 0), rot=(0, 0, 0), mat=None, segs=4):
    bm = bmesh.new()
    prev_l = prev_r = None
    for i in range(segs + 1):
        t = i / segs
        w = width * (1.0 - t * 0.88)
        y = t * arch
        z = height * math.sin(t * math.pi * 0.55) if arch < height else (height * t - (t ** 2) * (arch * 0.35))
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
    if mat:
        assign_mat(o, mat)
    return o

def add_curved_trunk(name, pts, r_start, r_end, segs=7, mat=None):
    bm = bmesh.new()
    rings = []
    n = len(pts)
    for i, p in enumerate(pts):
        t = i / max(1, n - 1)
        r = r_start * (1.0 - t) + r_end * t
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
    if mat:
        assign_mat(o, mat)
    return o

def export_glb(filepath):
    os.makedirs(os.path.dirname(filepath), exist_ok=True)
    # Ground entire scene to min Z = 0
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

# ---------------------------------------------------------------------------
# TREE GENERATORS (5 genuinely distinct species per era)
# ---------------------------------------------------------------------------

def build_birch(trunk_col, leaf_col, seed=1):
    m_tr = make_mat("trunk_birch", trunk_col, 0.85)
    m_lf = make_mat("foliage_birch", leaf_col, 0.78)
    pts = [Vector((0, 0, 0)), Vector((0.05, 0.03, 0.6)), Vector((-0.04, 0.06, 1.35)), Vector((0.06, 0.02, 2.05))]
    add_curved_trunk("trunk_main", pts, 0.085, 0.028, 7, m_tr)
    # Slender twin side branch
    add_curved_trunk("trunk_br1", [Vector((-0.02, 0.04, 1.05)), Vector((-0.24, 0.16, 1.55)), Vector((-0.38, 0.22, 1.95))], 0.035, 0.015, 5, m_tr)
    add_curved_trunk("trunk_br2", [Vector((0.02, 0.04, 1.25)), Vector((0.28, -0.14, 1.72)), Vector((0.36, -0.22, 2.02))], 0.032, 0.014, 5, m_tr)
    # Airy weeping oval puffs
    for i, (x, y, z, rx, ry, rz) in enumerate([
        (0.06, 0.02, 2.18, 0.34, 0.32, 0.44),
        (-0.34, 0.20, 1.92, 0.28, 0.25, 0.36),
        (0.32, -0.18, 1.98, 0.26, 0.28, 0.38),
        (0.0, -0.18, 1.75, 0.24, 0.24, 0.30),
        (-0.12, 0.22, 2.02, 0.22, 0.20, 0.28),
    ]):
        add_ico(f"foliage_puff_{i}", rx, ry, rz, (x, y, z), subdiv=1, jitter=0.18, seed=seed + i * 7, mat=m_lf)

def build_scots_pine(trunk_col, leaf_col, seed=2):
    m_tr = make_mat("trunk_scots", trunk_col, 0.90)
    m_lf = make_mat("foliage_scots", leaf_col, 0.84)
    pts = [Vector((0, 0, 0)), Vector((0.08, -0.05, 0.7)), Vector((-0.05, 0.04, 1.45)), Vector((0.02, 0.0, 2.05))]
    add_curved_trunk("trunk_main", pts, 0.13, 0.05, 7, m_tr)
    # Flat-topped umbrella Scots pine plates
    for i, (x, y, z, rx, ry, rz) in enumerate([
        (0.02, 0.0, 2.16, 0.62, 0.56, 0.20),
        (-0.38, 0.22, 1.88, 0.44, 0.38, 0.17),
        (0.40, -0.18, 1.82, 0.42, 0.36, 0.16),
        (0.18, 0.36, 1.96, 0.36, 0.32, 0.14),
    ]):
        add_ico(f"foliage_pad_{i}", rx, ry, rz, (x, y, z), subdiv=1, jitter=0.16, seed=seed + i * 11, mat=m_lf)

def build_spruce(trunk_col, leaf_col, tiers=5, h=2.55, r_base=0.68):
    m_tr = make_mat("trunk_spruce", trunk_col, 0.90)
    m_lf = make_mat("foliage_spruce", leaf_col, 0.86)
    add_cyl("trunk_main", 0.11, 0.03, h * 0.65, (0, 0, 0), segs=6, mat=m_tr)
    for i in range(tiers):
        t = i / max(1, tiers - 1)
        z = 0.42 + t * (h - 0.88)
        r = r_base * (1.0 - t * 0.72)
        th = 0.58 - t * 0.14
        add_cyl(f"foliage_tier_{i}", r, 0.04, th, (0, 0, z), rot=(0, 0, i * 0.42), segs=7, mat=m_lf)

def build_broad_oak(trunk_col, leaf_col, seed=4):
    m_tr = make_mat("trunk_oak", trunk_col, 0.92)
    m_lf = make_mat("foliage_oak", leaf_col, 0.82)
    add_cyl("trunk_main", 0.19, 0.11, 0.95, (0, 0, 0), segs=8, mat=m_tr)
    for bi, ang in enumerate([0.2, 2.2, 4.1]):
        dx, dy = math.cos(ang), math.sin(ang)
        add_curved_trunk(f"trunk_b{bi}", [Vector((0, 0, 0.75)), Vector((dx * 0.34, dy * 0.34, 1.15)), Vector((dx * 0.52, dy * 0.52, 1.42))], 0.08, 0.035, 6, m_tr)
    for i, (x, y, z, rx, ry, rz) in enumerate([
        (0.0, 0.0, 1.65, 0.68, 0.64, 0.48),
        (0.46, 0.18, 1.44, 0.46, 0.44, 0.36),
        (-0.44, 0.24, 1.48, 0.48, 0.42, 0.38),
        (-0.18, -0.46, 1.40, 0.45, 0.42, 0.35),
        (0.32, -0.34, 1.56, 0.38, 0.36, 0.30),
    ]):
        add_ico(f"foliage_canopy_{i}", rx, ry, rz, (x, y, z), subdiv=1, jitter=0.16, seed=seed + i * 9, mat=m_lf)

def build_weeping_willow(trunk_col, leaf_col, seed=5):
    m_tr = make_mat("trunk_willow", trunk_col, 0.90)
    m_lf = make_mat("foliage_willow", leaf_col, 0.80)
    pts = [Vector((0, 0, 0)), Vector((0.16, 0.04, 0.62)), Vector((0.28, -0.05, 1.28))]
    add_curved_trunk("trunk_main", pts, 0.14, 0.07, 7, m_tr)
    add_ico("foliage_crown", 0.56, 0.52, 0.38, (0.26, -0.04, 1.56), subdiv=1, jitter=0.14, seed=seed, mat=m_lf)
    for i in range(9):
        a = i * math.tau / 9.0
        px = 0.26 + math.cos(a) * 0.48
        py = -0.04 + math.sin(a) * 0.44
        add_blade_strip(f"foliage_drape_{i}", 0.22, 0.95, 0.18, 0.05, (px, py, 1.46), rot=(math.pi * 0.92, 0, a), mat=m_lf, segs=3)

def build_date_palm(trunk_col, leaf_col, height=2.4, fronds=10, lean=0.35, doubled=False):
    m_tr = make_mat("trunk_palm", trunk_col, 0.88)
    m_lf = make_mat("foliage_frond", leaf_col, 0.80)
    stems = [(0.0, lean, 1.0)] if not doubled else [(0.0, lean, 1.0), (-0.38, -lean * 0.85, 0.82)]
    for si, (ox, ln, sc) in enumerate(stems):
        h = height * sc
        top = Vector((ox + ln, 0.06 * si, h))
        pts = [Vector((ox, 0, 0)), Vector((ox + ln * 0.35, 0, h * 0.4)), Vector((ox + ln * 0.78, 0.03 * si, h * 0.75)), top]
        add_curved_trunk(f"trunk_palm_{si}", pts, 0.12 * sc, 0.065 * sc, 7, m_tr)
        for fi in range(fronds):
            a = fi * math.tau / fronds + si * 0.3
            pitch = 0.15 if fi % 2 == 0 else -0.18
            add_blade_strip(f"foliage_frond_{si}_{fi}", 0.24 * sc, 0.25 * sc, 1.25 * sc, 0.04, top, rot=(pitch, 0, a), mat=m_lf, segs=5)

def build_umbrella_acacia(trunk_col, leaf_col, seed=12):
    m_tr = make_mat("trunk_acacia", trunk_col, 0.92)
    m_lf = make_mat("foliage_acacia", leaf_col, 0.84)
    add_cyl("trunk_main", 0.11, 0.06, 0.82, (0, 0, 0), segs=6, mat=m_tr)
    for bi, (dx, dy) in enumerate([(-0.48, 0.12), (0.44, -0.18), (0.06, 0.42), (-0.18, -0.36)]):
        add_curved_trunk(f"trunk_fork_{bi}", [Vector((0, 0, 0.68)), Vector((dx * 0.55, dy * 0.55, 1.15)), Vector((dx, dy, 1.48))], 0.048, 0.022, 5, m_tr)
        add_ico(f"foliage_table_{bi}", 0.55, 0.44, 0.12, (dx, dy, 1.54), subdiv=1, jitter=0.14, seed=seed + bi * 5, mat=m_lf)
    add_ico("foliage_center", 0.72, 0.58, 0.13, (0.0, 0.0, 1.60), subdiv=1, jitter=0.12, seed=seed + 31, mat=m_lf)

def build_tamarisk(trunk_col, leaf_col, seed=15):
    m_tr = make_mat("trunk_tamarisk", trunk_col, 0.92)
    m_lf = make_mat("foliage_tamarisk", leaf_col, 0.86)
    for i, a in enumerate([0.0, 1.6, 3.2, 4.7]):
        dx, dy = math.cos(a) * 0.36, math.sin(a) * 0.36
        add_curved_trunk(f"trunk_stem_{i}", [Vector((0, 0, 0)), Vector((dx * 0.5, dy * 0.5, 0.55)), Vector((dx, dy, 1.05))], 0.055, 0.02, 5, m_tr)
        add_ico(f"foliage_plume_{i}", 0.32, 0.28, 0.26, (dx * 1.1, dy * 1.1, 1.15), subdiv=1, jitter=0.22, seed=seed + i * 7, mat=m_lf)

def build_gnarled_olive(trunk_col, leaf_col, seed=21):
    m_tr = make_mat("trunk_olive", trunk_col, 0.94)
    m_lf = make_mat("foliage_olive", leaf_col, 0.82)
    pts = [Vector((0, 0, 0)), Vector((0.12, -0.06, 0.35)), Vector((-0.08, 0.08, 0.72)), Vector((0.06, 0.04, 1.02))]
    add_curved_trunk("trunk_gnarled", pts, 0.18, 0.095, 7, m_tr)
    for i, (dx, dy) in enumerate([(0.34, 0.18), (-0.36, 0.14), (0.04, -0.34)]):
        add_curved_trunk(f"trunk_limb_{i}", [Vector((0.02, 0.02, 0.78)), Vector((dx, dy, 1.24))], 0.065, 0.028, 5, m_tr)
        add_ico(f"foliage_silvery_{i}", 0.42, 0.38, 0.22, (dx * 1.15, dy * 1.15, 1.38 + (i % 2) * 0.1), subdiv=1, jitter=0.18, seed=seed + i * 11, mat=m_lf)
    add_ico("foliage_top", 0.52, 0.46, 0.24, (0.02, 0.04, 1.56), subdiv=1, jitter=0.15, seed=seed + 9, mat=m_lf)

def build_italian_cypress(trunk_col, leaf_col):
    m_tr = make_mat("trunk_cypress", trunk_col, 0.90)
    m_lf = make_mat("foliage_cypress", leaf_col, 0.84)
    add_cyl("trunk_main", 0.08, 0.04, 0.55, (0, 0, 0), segs=6, mat=m_tr)
    add_ico("foliage_flame_low", 0.26, 0.26, 0.88, (0, 0, 1.18), subdiv=1, jitter=0.08, seed=31, mat=m_lf)
    add_ico("foliage_flame_mid", 0.22, 0.22, 0.76, (0, 0, 1.95), subdiv=1, jitter=0.08, seed=32, mat=m_lf)
    add_cyl("foliage_flame_tip", 0.14, 0.015, 0.68, (0, 0, 2.38), segs=7, mat=m_lf)

def build_stone_pine(trunk_col, leaf_col, seed=23):
    m_tr = make_mat("trunk_stonepine", trunk_col, 0.90)
    m_lf = make_mat("foliage_stonepine", leaf_col, 0.82)
    add_curved_trunk("trunk_main", [Vector((0, 0, 0)), Vector((0.04, 0.03, 0.85)), Vector((-0.02, 0.01, 1.72))], 0.14, 0.08, 7, m_tr)
    for i, (dx, dy) in enumerate([(-0.36, 0.20), (0.36, -0.18), (0.04, 0.36)]):
        add_curved_trunk(f"trunk_rib_{i}", [Vector((0, 0, 1.55)), Vector((dx, dy, 1.98))], 0.05, 0.025, 5, m_tr)
    add_ico("foliage_dome", 0.86, 0.80, 0.32, (0, 0, 2.16), subdiv=2, jitter=0.09, seed=seed, mat=m_lf)

def build_grape_pergola(wood_col, leaf_col, grape_col):
    m_w = make_mat("wood_pergola", wood_col, 0.88)
    m_lf = make_mat("foliage_vine", leaf_col, 0.80)
    m_gr = make_mat("accent_grape", grape_col, 0.65)
    for px in (-0.62, 0.62):
        for py in (-0.42, 0.42):
            add_cyl(f"wood_post_{px}_{py}", 0.045, 0.04, 1.05, (px, py, 0), segs=6, mat=m_w)
    for py in (-0.42, 0.0, 0.42):
        add_box(f"wood_beam_{py}", 1.48, 0.055, 0.06, (0, py, 1.04), mat=m_w)
    for i, (x, y) in enumerate([(-0.4, -0.2), (0.0, -0.1), (0.38, 0.18), (-0.28, 0.25), (0.18, -0.28)]):
        add_ico(f"foliage_vine_{i}", 0.34, 0.28, 0.14, (x, y, 1.14), subdiv=1, jitter=0.22, seed=40 + i, mat=m_lf)
        add_ico(f"accent_cluster_{i}", 0.07, 0.07, 0.11, (x, y, 0.94), subdiv=1, jitter=0.10, seed=50 + i, mat=m_gr)

def build_mangrove(trunk_col, leaf_col, seed=41):
    m_tr = make_mat("trunk_mangrove", trunk_col, 0.92)
    m_lf = make_mat("foliage_mangrove", leaf_col, 0.80)
    for i in range(6):
        a = i * math.tau / 6.0
        add_curved_trunk(f"trunk_root_{i}", [Vector((math.cos(a) * 0.46, math.sin(a) * 0.46, 0.0)), Vector((math.cos(a) * 0.22, math.sin(a) * 0.22, 0.46)), Vector((0, 0, 0.82))], 0.042, 0.032, 5, m_tr)
    add_cyl("trunk_core", 0.10, 0.06, 0.62, (0, 0, 0.65), segs=6, mat=m_tr)
    for i, (x, y, z) in enumerate([(0, 0, 1.38), (0.32, 0.18, 1.24), (-0.28, -0.20, 1.28)]):
        add_ico(f"foliage_mang_{i}", 0.44, 0.40, 0.28, (x, y, z), subdiv=1, jitter=0.18, seed=seed + i * 7, mat=m_lf)

def build_trimmed_urban_tree(trunk_col, leaf_col, style="elm"):
    m_tr = make_mat("trunk_city", trunk_col, 0.90)
    m_lf = make_mat("foliage_city", leaf_col, 0.82)
    if style == "hedge":
        add_cyl("trunk_base", 0.06, 0.05, 0.35, (0, 0, 0), segs=6, mat=m_tr)
        add_box("foliage_cube", 0.56, 0.56, 0.88, (0, 0, 0.34), mat=m_lf)
        add_ico("foliage_top", 0.32, 0.32, 0.28, (0, 0, 1.28), subdiv=1, jitter=0.05, seed=71, mat=m_lf)
    elif style == "elm":
        add_cyl("trunk_main", 0.11, 0.06, 1.15, (0, 0, 0), segs=7, mat=m_tr)
        add_ico("foliage_vase", 0.68, 0.62, 0.52, (0, 0, 1.62), subdiv=1, jitter=0.14, seed=72, mat=m_lf)
        add_ico("foliage_crown", 0.48, 0.44, 0.34, (0.14, -0.1, 1.98), subdiv=1, jitter=0.14, seed=73, mat=m_lf)
    else:
        add_cyl("trunk_main", 0.10, 0.05, 0.92, (0, 0, 0), segs=7, mat=m_tr)
        for i, (x, y, z, r) in enumerate([(0, 0, 1.48, 0.48), (0.34, 0.20, 1.28, 0.30), (-0.30, -0.16, 1.32, 0.32)]):
            add_ico(f"foliage_puff_{i}", r, r * 0.92, r * 0.85, (x, y, z), subdiv=1, jitter=0.15, seed=74 + i, mat=m_lf)

# ---------------------------------------------------------------------------
# ROCK & VEGETATION GENERATORS (5 rocks + 6 vegetation per era)
# ---------------------------------------------------------------------------

def generate_rocks(era_dir, palette, seed_base):
    r_dir = os.path.join(era_dir, "rocks")
    os.makedirs(r_dir, exist_ok=True)
    m_main = make_mat("rock_main", palette["rock"], 0.92)
    m_alt = make_mat("rock_alt", palette["rock_alt"], 0.90)
    names = []
    specs = [
        ("rock_boulder_a", [(0.48, 0.42, 0.30, (0, 0, 0.20), m_main)]),
        ("rock_slab_b", [(0.68, 0.36, 0.16, (0, 0, 0.10), m_alt), (0.42, 0.28, 0.14, (0.18, 0.08, 0.22), m_main)]),
        ("rock_cluster_c", [(0.34, 0.30, 0.28, (-0.18, -0.06, 0.18), m_main), (0.26, 0.24, 0.40, (0.20, 0.12, 0.24), m_alt), (0.20, 0.18, 0.16, (0.02, -0.22, 0.10), m_main)]),
        ("rock_spire_d", [(0.32, 0.28, 0.56, (0, 0, 0.36), m_alt), (0.22, 0.20, 0.26, (0.22, 0.0, 0.18), m_main)]),
        ("rock_flat_outcrop_e", [(0.74, 0.52, 0.14, (0, 0, 0.08), m_main), (0.36, 0.26, 0.20, (-0.22, 0.12, 0.16), m_alt)]),
    ]
    for i, (rname, parts) in enumerate(specs):
        clear_scene()
        m1 = make_mat("rock_main", palette["rock"], 0.92)
        m2 = make_mat("rock_alt", palette["rock_alt"], 0.90)
        for pi, (rx, ry, rz, loc, _m) in enumerate(parts):
            add_ico(f"stone_{pi}", rx, ry, rz, loc, subdiv=1, jitter=0.22, seed=seed_base + i * 17 + pi * 5, mat=m1 if pi % 2 == 0 else m2)
        out_p = os.path.join(r_dir, f"{rname}.glb")
        export_glb(out_p)
        names.append(rname)
    return names

def generate_vegetation(era_dir, palette, seed_base, era_id):
    v_dir = os.path.join(era_dir, "vegetation")
    os.makedirs(v_dir, exist_ok=True)
    names = []

    # 1. Grass tuft
    clear_scene()
    m_g = make_mat("foliage_grass", palette["grass"], 0.85)
    rng = random.Random(seed_base + 1)
    for bi in range(7):
        a = bi * math.tau / 7.0 + rng.uniform(-0.2, 0.2)
        add_blade_strip(f"foliage_blade_{bi}", 0.09, rng.uniform(0.32, 0.52), rng.uniform(0.14, 0.26), 0.03, (math.cos(a) * 0.06, math.sin(a) * 0.06, 0), rot=(0.18, 0, a), mat=m_g, segs=3)
    export_glb(os.path.join(v_dir, "veg_grass_tuft.glb"))
    names.append("veg_grass_tuft")

    # 2. Low bush / shrub
    clear_scene()
    m_b = make_mat("foliage_bush", palette["shrub"], 0.86)
    for i, (x, y, z, r) in enumerate([(0, 0, 0.20, 0.28), (0.20, 0.08, 0.16, 0.22), (-0.18, -0.10, 0.17, 0.20)]):
        add_ico(f"foliage_shrub_{i}", r, r * 0.9, r * 0.72, (x, y, z), subdiv=1, jitter=0.22, seed=seed_base + 10 + i, mat=m_b)
    export_glb(os.path.join(v_dir, "veg_shrub_low.glb"))
    names.append("veg_shrub_low")

    # 3. Reeds / papyrus / tall grass
    clear_scene()
    m_r = make_mat("foliage_reed", palette["reed"], 0.82)
    m_t = make_mat("accent_reed_head", palette["flower"], 0.84)
    for i in range(6):
        a = i * math.tau / 6.0
        px, py = math.cos(a) * 0.14, math.sin(a) * 0.14
        rh = 0.65 + (i % 3) * 0.16
        add_cyl(f"foliage_stalk_{i}", 0.018, 0.010, rh, (px, py, 0), rot=(0.06 * math.sin(a), 0.06 * math.cos(a), 0), segs=5, mat=m_r)
        if era_id == "antika":
            add_ico(f"foliage_papyrus_{i}", 0.12, 0.12, 0.06, (px, py, rh), subdiv=1, jitter=0.18, seed=seed_base + 20 + i, mat=m_r)
        else:
            add_cyl(f"accent_head_{i}", 0.032, 0.022, 0.14, (px, py, rh - 0.06), segs=5, mat=m_t)
    export_glb(os.path.join(v_dir, "veg_reeds_tall.glb"))
    names.append("veg_reeds_tall")

    # 4. Wildflowers / poppy / desert bloom
    clear_scene()
    m_g = make_mat("foliage_stem", palette["grass"], 0.84)
    m_f = make_mat("accent_flower", palette["flower"], 0.72)
    for i in range(5):
        a = i * math.tau / 5.0
        px, py = math.cos(a) * 0.16, math.sin(a) * 0.16
        h = 0.24 + (i % 2) * 0.10
        add_cyl(f"foliage_stem_{i}", 0.014, 0.010, h, (px, py, 0), segs=5, mat=m_g)
        add_ico(f"accent_bloom_{i}", 0.07, 0.07, 0.04, (px, py, h + 0.02), subdiv=1, jitter=0.15, seed=seed_base + 30 + i, mat=m_f)
    export_glb(os.path.join(v_dir, "veg_wildflower_clump.glb"))
    names.append("veg_wildflower_clump")

    # 5. Fern / frond clump
    clear_scene()
    m_fn = make_mat("foliage_fern", palette["shrub"], 0.82)
    for i in range(6):
        a = i * math.tau / 6.0
        add_blade_strip(f"foliage_fern_{i}", 0.14, 0.14, 0.56, 0.02, (0, 0, 0.03), rot=(-0.22, 0, a), mat=m_fn, segs=4)
    export_glb(os.path.join(v_dir, "veg_fern_cluster.glb"))
    names.append("veg_fern_cluster")

    # 6. Fallen branch / mossy log / dry wood
    clear_scene()
    m_w = make_mat("wood_fallen", palette["trunk"], 0.92)
    m_m = make_mat("foliage_moss", palette["grass"], 0.88)
    add_cyl("wood_log", 0.095, 0.070, 0.92, (-0.18, 0.0, 0.08), rot=(0, math.pi * 0.48, 0.22), segs=6, mat=m_w)
    add_cyl("wood_twig", 0.035, 0.018, 0.36, (0.14, 0.08, 0.12), rot=(-0.6, 0.3, 0.8), segs=5, mat=m_w)
    add_ico("foliage_patch", 0.16, 0.12, 0.05, (-0.08, 0.02, 0.16), subdiv=1, jitter=0.16, seed=seed_base + 40, mat=m_m)
    export_glb(os.path.join(v_dir, "veg_fallen_branch.glb"))
    names.append("veg_fallen_branch")

    return names

# ---------------------------------------------------------------------------
# BUILDING GENERATORS (10 genuinely unique structures per era)
# ---------------------------------------------------------------------------

def generate_pravek_buildings(b_dir):
    os.makedirs(b_dir, exist_ok=True)
    names = []
    # 1. Mezin Mammoth-Bone Hut (dome with curved tusk ribs)
    clear_scene()
    m_hide = make_mat("wall_hide", (0.58, 0.45, 0.30, 1.0), 0.92)
    m_bone = make_mat("accent_ivory", (0.88, 0.83, 0.72, 1.0), 0.78)
    m_wood = make_mat("wood_dark", (0.34, 0.22, 0.14, 1.0), 0.90)
    add_ico("wall_dome", 0.82, 0.74, 0.62, (0, 0, 0.12), subdiv=2, jitter=0.06, seed=101, mat=m_hide)
    for i in range(6):
        a = i * math.tau / 6.0
        add_curved_trunk(f"accent_tusk_{i}", [Vector((math.cos(a) * 0.85, math.sin(a) * 0.76, 0.0)), Vector((math.cos(a) * 0.56, math.sin(a) * 0.50, 0.56)), Vector((math.cos(a) * 0.12, math.sin(a) * 0.12, 0.82))], 0.055, 0.022, 5, m_bone)
    add_box("wood_doorway", 0.36, 0.36, 0.42, (0, -0.70, 0.0), mat=m_wood)
    export_glb(os.path.join(b_dir, "prv_mezin_mammoth_hut.glb")); names.append("prv_mezin_mammoth_hut")

    # 2. Hide Long Tent
    clear_scene()
    m_hide = make_mat("wall_hide2", (0.52, 0.38, 0.26, 1.0), 0.92)
    m_w = make_mat("wood_pole", (0.36, 0.24, 0.14, 1.0), 0.90)
    add_prism_roof("wall_tent", 1.75, 0.96, 0.88, (0, 0, 0), mat=m_hide)
    for px in (-0.86, 0.86):
        add_cyl(f"wood_p_{px}", 0.035, 0.025, 1.12, (px, 0, 0), segs=5, mat=m_w)
    export_glb(os.path.join(b_dir, "prv_hide_long_tent.glb")); names.append("prv_hide_long_tent")

    # 3. Bone Totem Shelter
    clear_scene()
    m_w = make_mat("wood_shelter", (0.38, 0.26, 0.15, 1.0), 0.92)
    m_b = make_mat("accent_bone", (0.86, 0.80, 0.68, 1.0), 0.78)
    m_h = make_mat("roof_pelt", (0.48, 0.34, 0.22, 1.0), 0.94)
    add_cyl("accent_totem", 0.08, 0.06, 1.55, (0, 0.36, 0), segs=6, mat=m_b)
    add_box("wood_cross", 0.56, 0.08, 0.08, (0, 0.36, 1.25), mat=m_b)
    add_box("roof_lean", 1.25, 0.96, 0.08, (0, -0.04, 0.65), rot=(0.35, 0, 0), mat=m_h)
    for px in (-0.52, 0.52):
        add_cyl(f"wood_post_{px}", 0.04, 0.035, 0.85, (px, -0.42, 0), segs=5, mat=m_w)
    export_glb(os.path.join(b_dir, "prv_bone_totem_shelter.glb")); names.append("prv_bone_totem_shelter")

    # 4. Smokehouse Pit
    clear_scene()
    m_st = make_mat("stone_ring", (0.46, 0.44, 0.40, 1.0), 0.94)
    m_em = make_mat("window_glow_ember", (1.0, 0.46, 0.12, 1.0), 0.6, emission=(1.0, 0.42, 0.08, 1.0), emission_strength=2.2)
    m_w = make_mat("wood_tripod", (0.34, 0.22, 0.13, 1.0), 0.90)
    for i in range(8):
        a = i * math.tau / 8.0
        add_ico(f"stone_r_{i}", 0.16, 0.14, 0.12, (math.cos(a) * 0.46, math.sin(a) * 0.46, 0.08), subdiv=1, seed=110 + i, mat=m_st)
    add_ico("window_glow_fire", 0.22, 0.22, 0.14, (0, 0, 0.08), subdiv=1, seed=119, mat=m_em)
    for i in range(3):
        a = i * math.tau / 3.0
        add_curved_trunk(f"wood_tri_{i}", [Vector((math.cos(a) * 0.62, math.sin(a) * 0.62, 0.0)), Vector((0, 0, 1.15))], 0.032, 0.02, 5, m_w)
    export_glb(os.path.join(b_dir, "prv_smokehouse_pit.glb")); names.append("prv_smokehouse_pit")

    # 5. Hide Drying Rack Frame
    clear_scene()
    m_w = make_mat("wood_rack", (0.38, 0.26, 0.16, 1.0), 0.90)
    m_h = make_mat("wall_skin", (0.64, 0.48, 0.30, 1.0), 0.92)
    for px in (-0.64, 0.64):
        add_cyl(f"wood_l_{px}", 0.04, 0.035, 1.08, (px, 0, 0), segs=5, mat=m_w)
    add_box("wood_bar", 1.52, 0.06, 0.06, (0, 0, 0.98), mat=m_w)
    add_box("wall_pelt", 0.96, 0.04, 0.72, (0, 0, 0.26), rot=(0.06, 0, 0), mat=m_h)
    export_glb(os.path.join(b_dir, "prv_drying_rack_frame.glb")); names.append("prv_drying_rack_frame")

    # 6. Watch Mound Cairn
    clear_scene()
    m_st = make_mat("stone_cairn", (0.50, 0.46, 0.40, 1.0), 0.94)
    add_cyl("stone_mound", 0.92, 0.48, 0.64, (0, 0, 0), segs=8, mat=m_st)
    add_ico("stone_cap1", 0.34, 0.30, 0.34, (0, 0, 0.78), subdiv=1, seed=122, mat=m_st)
    add_ico("stone_cap2", 0.18, 0.16, 0.22, (0, 0, 1.12), subdiv=1, seed=123, mat=m_st)
    export_glb(os.path.join(b_dir, "prv_watch_mound_cairn.glb")); names.append("prv_watch_mound_cairn")

    # 7. Shaman Dome Lodge (taller ribbed sanctuary)
    clear_scene()
    m_h = make_mat("wall_shaman", (0.44, 0.32, 0.22, 1.0), 0.92)
    m_b = make_mat("accent_horn", (0.86, 0.78, 0.62, 1.0), 0.76)
    m_em = make_mat("window_glow_hearth", (1.0, 0.52, 0.18, 1.0), 0.5, emission=(1.0, 0.50, 0.14, 1.0), emission_strength=2.0)
    add_cyl("wall_base", 0.92, 0.74, 0.62, (0, 0, 0), segs=9, mat=m_h)
    add_cyl("roof_cone", 0.98, 0.08, 1.18, (0, 0, 0.58), segs=9, mat=m_h)
    add_ico("accent_skull_crest", 0.22, 0.16, 0.22, (0, -0.78, 0.72), subdiv=1, seed=126, mat=m_b)
    add_box("window_glow_door", 0.28, 0.12, 0.34, (0, -0.84, 0.04), mat=m_em)
    export_glb(os.path.join(b_dir, "prv_shaman_dome_lodge.glb")); names.append("prv_shaman_dome_lodge")

    # 8. Storage Granary Pit (earth-bermed ring)
    clear_scene()
    m_e = make_mat("stone_earth", (0.42, 0.34, 0.24, 1.0), 0.95)
    m_r = make_mat("roof_thatch", (0.62, 0.52, 0.30, 1.0), 0.92)
    add_cyl("stone_berm", 0.72, 0.56, 0.36, (0, 0, 0), segs=8, mat=m_e)
    add_cyl("roof_cap", 0.66, 0.06, 0.42, (0, 0, 0.34), segs=8, mat=m_r)
    export_glb(os.path.join(b_dir, "prv_storage_granary_pit.glb")); names.append("prv_storage_granary_pit")

    # 9. Pelts Workshop Awning
    clear_scene()
    m_w = make_mat("wood_work", (0.36, 0.25, 0.15, 1.0), 0.90)
    m_h = make_mat("roof_hide_tan", (0.60, 0.46, 0.30, 1.0), 0.92)
    m_s = make_mat("stone_bench", (0.50, 0.48, 0.44, 1.0), 0.92)
    for px in (-0.68, 0.68):
        for py in (-0.42, 0.42):
            add_cyl(f"wood_p_{px}_{py}", 0.04, 0.035, 0.88 if py < 0 else 0.72, (px, py, 0), segs=5, mat=m_w)
    add_box("roof_tarp", 1.56, 1.04, 0.06, (0, 0, 0.82), rot=(0.14, 0, 0), mat=m_h)
    add_box("stone_table", 0.88, 0.44, 0.24, (0, 0.08, 0.0), mat=m_s)
    export_glb(os.path.join(b_dir, "prv_pelts_workshop_awning.glb")); names.append("prv_pelts_workshop_awning")

    # 10. Hearth Circle Shrine (standing monoliths)
    clear_scene()
    m_st = make_mat("stone_mono", (0.48, 0.45, 0.40, 1.0), 0.94)
    m_em = make_mat("window_glow_altar", (0.30, 0.86, 0.88, 1.0), 0.4, emission=(0.24, 0.82, 0.86, 1.0), emission_strength=1.8)
    for i in range(5):
        a = i * math.tau / 5.0
        sh = 0.88 + (i % 3) * 0.28
        add_box(f"stone_m_{i}", 0.22, 0.14, sh, (math.cos(a) * 0.78, math.sin(a) * 0.78, 0), rot=(0, 0, a), mat=m_st)
    add_ico("window_glow_shard", 0.14, 0.14, 0.24, (0, 0, 0.24), subdiv=1, seed=139, mat=m_em)
    export_glb(os.path.join(b_dir, "prv_hearth_circle_shrine.glb")); names.append("prv_hearth_circle_shrine")
    return names

def generate_stredovek_buildings(b_dir):
    os.makedirs(b_dir, exist_ok=True)
    names = []
    # 10 distinct medieval Bohemian architectural archetypes
    specs = [
        ("med_timber_cottage", 1.1, 0.85, 0.65, 0.55, "gable", (0.76, 0.70, 0.58, 1.0), (0.62, 0.24, 0.16, 1.0)),
        ("med_gothic_chapel", 0.88, 1.45, 0.92, 0.78, "spire", (0.68, 0.64, 0.58, 1.0), (0.28, 0.30, 0.36, 1.0)),
        ("med_watchtower_keep", 0.78, 0.78, 1.65, 0.45, "turret", (0.58, 0.54, 0.48, 1.0), (0.52, 0.20, 0.16, 1.0)),
        ("med_windmill_stone", 0.82, 0.82, 1.38, 0.42, "windmill", (0.72, 0.66, 0.56, 1.0), (0.44, 0.30, 0.20, 1.0)),
        ("med_blacksmith_forge", 1.25, 0.92, 0.58, 0.48, "forge", (0.52, 0.48, 0.44, 1.0), (0.34, 0.26, 0.22, 1.0)),
        ("med_tavern_inn", 1.48, 1.02, 0.92, 0.62, "gable", (0.80, 0.74, 0.60, 1.0), (0.68, 0.28, 0.18, 1.0)),
        ("med_town_gatehouse", 1.62, 0.72, 1.18, 0.48, "gate", (0.62, 0.58, 0.52, 1.0), (0.32, 0.34, 0.38, 1.0)),
        ("med_granary_silo", 0.92, 0.92, 1.12, 0.56, "round", (0.70, 0.62, 0.48, 1.0), (0.58, 0.42, 0.22, 1.0)),
        ("med_market_hall", 1.68, 0.88, 0.62, 0.58, "gable", (0.78, 0.72, 0.62, 1.0), (0.72, 0.32, 0.20, 1.0)),
        ("med_silver_mine_shaft", 1.18, 1.12, 0.72, 0.42, "mine", (0.46, 0.44, 0.42, 1.0), (0.36, 0.26, 0.18, 1.0)),
    ]
    for bname, sx, sy, sh, rh, kind, wcol, rcol in specs:
        clear_scene()
        m_w = make_mat(f"wall_{bname}", wcol, 0.88)
        m_r = make_mat(f"roof_{bname}", rcol, 0.84)
        m_g = make_mat(f"window_glow_{bname}", (1.0, 0.78, 0.34, 1.0), 0.4, emission=(1.0, 0.72, 0.28, 1.0), emission_strength=1.8)
        if kind == "round":
            add_cyl("wall_silo", sx * 0.5, sx * 0.46, sh, (0, 0, 0), segs=10, mat=m_w)
            add_cyl("roof_silo", sx * 0.58, 0.04, rh, (0, 0, sh), segs=10, mat=m_r)
        elif kind == "turret":
            add_box("wall_keep", sx, sy, sh, (0, 0, 0), mat=m_w)
            add_cyl("roof_keep", sx * 0.66, 0.04, rh * 1.4, (0, 0, sh), segs=4, rot=(0, 0, math.pi * 0.25), mat=m_r)
            add_box("window_glow_slit", 0.12, 0.08, 0.24, (0, -sy * 0.5, sh * 0.65), mat=m_g)
        elif kind == "spire":
            add_box("wall_nave", sx, sy, sh, (0, 0, 0), mat=m_w)
            add_prism_roof("roof_nave", sx * 1.08, sy * 1.06, rh * 0.7, (0, 0, sh), rot=(0, 0, math.pi * 0.5), mat=m_r)
            add_box("wall_tower", sx * 0.46, sx * 0.46, sh + 0.65, (0, sy * 0.38, 0), mat=m_w)
            add_cyl("roof_spire", sx * 0.34, 0.02, rh * 1.35, (0, sy * 0.38, sh + 0.65), segs=6, mat=m_r)
        elif kind == "windmill":
            add_cyl("wall_mill", sx * 0.55, sx * 0.36, sh, (0, 0, 0), segs=8, mat=m_w)
            add_cyl("roof_cap", sx * 0.42, 0.05, rh, (0, 0, sh), segs=8, mat=m_r)
            m_sail = make_mat("accent_sail", (0.88, 0.82, 0.70, 1.0), 0.82)
            for si in range(4):
                add_box(f"accent_blade_{si}", 0.16, 0.03, 0.92, (0.0, -sx * 0.48, sh * 0.88), rot=(0, si * math.pi * 0.5 + 0.3, 0), mat=m_sail)
        elif kind == "gate":
            for gx in (-sx * 0.35, sx * 0.35):
                add_box(f"wall_t_{gx}", sx * 0.32, sy * 0.9, sh * 1.15, (gx, 0, 0), mat=m_w)
                add_cyl(f"roof_t_{gx}", sx * 0.24, 0.04, rh, (gx, 0, sh * 1.15), segs=6, mat=m_r)
            add_box("wall_arch", sx * 0.44, sy * 0.65, sh * 0.45, (0, 0, sh * 0.55), mat=m_w)
        elif kind == "forge":
            add_box("wall_forge", sx, sy, sh, (0, 0, 0), mat=m_w)
            add_prism_roof("roof_forge", sx * 1.1, sy * 1.08, rh, (0, 0, sh), mat=m_r)
            add_box("stone_chimney", 0.28, 0.28, sh + rh + 0.48, (sx * 0.34, sy * 0.2, 0), mat=m_w)
            add_box("window_glow_hearth", 0.28, 0.12, 0.22, (-0.12, -sy * 0.48, 0.08), mat=m_g)
        elif kind == "mine":
            add_ico("stone_hill", sx * 0.65, sy * 0.6, sh * 0.95, (0, 0.15, sh * 0.4), subdiv=1, seed=205, mat=m_w)
            add_box("wood_frame", 0.56, 0.24, 0.52, (0, -sy * 0.38, 0), mat=m_r)
        else:
            add_box("wall_main", sx, sy, sh, (0, 0, 0), mat=m_w)
            add_prism_roof("roof_main", sx * 1.12, sy * 1.14, rh, (0, 0, sh), mat=m_r)
            add_box("window_glow_1", 0.20, 0.08, 0.20, (-sx * 0.22, -sy * 0.5, sh * 0.38), mat=m_g)
            add_box("window_glow_2", 0.20, 0.08, 0.20, (sx * 0.22, -sy * 0.5, sh * 0.38), mat=m_g)
        export_glb(os.path.join(b_dir, f"{bname}.glb")); names.append(bname)
    return names

def generate_objavy_buildings(b_dir):
    os.makedirs(b_dir, exist_ok=True)
    names = []
    specs = [
        ("pir_colonial_tavern", 1.38, 0.95, 0.78, 0.48, (0.86, 0.80, 0.68, 1.0), (0.68, 0.26, 0.18, 1.0)),
        ("pir_harbor_warehouse", 1.65, 0.92, 0.68, 0.36, (0.58, 0.44, 0.30, 1.0), (0.42, 0.30, 0.20, 1.0)),
        ("pir_lighthouse_stone", 0.66, 0.66, 1.85, 0.36, (0.88, 0.84, 0.78, 1.0), (0.76, 0.22, 0.18, 1.0)),
        ("pir_bastion_fort", 1.42, 1.38, 0.92, 0.26, (0.68, 0.62, 0.52, 1.0), (0.52, 0.46, 0.38, 1.0)),
        ("pir_shipwright_shed", 1.52, 1.05, 0.58, 0.38, (0.48, 0.34, 0.22, 1.0), (0.56, 0.42, 0.26, 1.0)),
        ("pir_governor_mansion", 1.58, 1.12, 1.12, 0.44, (0.90, 0.84, 0.72, 1.0), (0.72, 0.28, 0.20, 1.0)),
        ("pir_stilt_hut", 0.95, 0.85, 0.52, 0.46, (0.56, 0.42, 0.26, 1.0), (0.70, 0.58, 0.30, 1.0)),
        ("pir_powder_magazine", 1.05, 0.95, 0.62, 0.28, (0.62, 0.58, 0.52, 1.0), (0.34, 0.36, 0.40, 1.0)),
        ("pir_bell_chapel", 0.88, 1.25, 0.86, 0.62, (0.90, 0.86, 0.78, 1.0), (0.74, 0.30, 0.20, 1.0)),
        ("pir_customs_house", 1.32, 0.98, 0.92, 0.38, (0.82, 0.74, 0.58, 1.0), (0.48, 0.34, 0.24, 1.0)),
    ]
    for i, (bname, sx, sy, sh, rh, wcol, rcol) in enumerate(specs):
        clear_scene()
        m_w = make_mat(f"wall_{bname}", wcol, 0.86)
        m_r = make_mat(f"roof_{bname}", rcol, 0.82)
        m_g = make_mat(f"window_glow_{bname}", (1.0, 0.78, 0.32, 1.0), 0.3, emission=(1.0, 0.76, 0.28, 1.0), emission_strength=2.2)
        if "lighthouse" in bname:
            add_cyl("wall_tower", sx * 0.54, sx * 0.34, sh, (0, 0, 0), segs=10, mat=m_w)
            add_cyl("window_glow_lamp", sx * 0.30, sx * 0.30, 0.32, (0, 0, sh), segs=8, mat=m_g)
            add_cyl("roof_cap", sx * 0.38, 0.04, rh, (0, 0, sh + 0.32), segs=8, mat=m_r)
        elif "stilt" in bname:
            for px in (-0.36, 0.36):
                for py in (-0.32, 0.32):
                    add_cyl(f"wood_stilt_{px}_{py}", 0.04, 0.035, 0.42, (px, py, 0), segs=5, mat=m_w)
            add_box("wall_hut", sx, sy, sh, (0, 0, 0.40), mat=m_w)
            add_prism_roof("roof_thatch", sx * 1.18, sy * 1.18, rh, (0, 0, 0.92), mat=m_r)
        elif "bastion" in bname:
            add_box("wall_keep", sx, sy, sh, (0, 0, 0), mat=m_w)
            for cx in (-sx * 0.48, sx * 0.48):
                for cy in (-sy * 0.48, sy * 0.48):
                    add_cyl(f"wall_b_{cx}_{cy}", 0.24, 0.22, sh + 0.22, (cx, cy, 0), segs=7, mat=m_r)
        else:
            add_box("wall_main", sx, sy, sh, (0, 0, 0), mat=m_w)
            add_prism_roof("roof_main", sx * 1.12, sy * 1.12, rh, (0, 0, sh), mat=m_r)
            add_box("window_glow_1", 0.22, 0.08, 0.24, (0, -sy * 0.5, sh * 0.42), mat=m_g)
            if "chapel" in bname:
                add_box("wall_belfry", 0.38, 0.38, 0.65, (0, sy * 0.32, sh + rh * 0.4), mat=m_w)
        export_glb(os.path.join(b_dir, f"{bname}.glb")); names.append(bname)
    return names

def generate_prohibicia_buildings(b_dir):
    os.makedirs(b_dir, exist_ok=True)
    names = []
    specs = [
        ("chi_art_deco_tower", 0.95, 0.95, 2.35, "deco", (0.72, 0.66, 0.56, 1.0), (0.82, 0.68, 0.32, 1.0)),
        ("chi_brick_speakeasy", 1.25, 0.95, 0.85, "block", (0.48, 0.24, 0.20, 1.0), (0.24, 0.22, 0.24, 1.0)),
        ("chi_jazz_marquee", 1.42, 1.05, 1.08, "marquee", (0.38, 0.26, 0.22, 1.0), (0.96, 0.78, 0.32, 1.0)),
        ("chi_river_warehouse", 1.72, 0.96, 0.92, "block", (0.44, 0.30, 0.24, 1.0), (0.28, 0.28, 0.30, 1.0)),
        ("chi_train_station", 1.85, 1.02, 0.82, "station", (0.58, 0.54, 0.48, 1.0), (0.28, 0.36, 0.34, 1.0)),
        ("chi_bank_columns", 1.48, 1.18, 0.95, "bank", (0.76, 0.72, 0.66, 1.0), (0.62, 0.58, 0.52, 1.0)),
        ("chi_corner_diner", 1.22, 0.86, 0.52, "block", (0.78, 0.76, 0.72, 1.0), (0.72, 0.22, 0.20, 1.0)),
        ("chi_tenement_apt", 1.15, 0.98, 1.48, "block", (0.54, 0.34, 0.26, 1.0), (0.30, 0.28, 0.28, 1.0)),
        ("chi_water_tower_roof", 0.92, 0.92, 0.82, "wtower", (0.46, 0.38, 0.34, 1.0), (0.42, 0.30, 0.20, 1.0)),
        ("chi_garage_depot", 1.56, 1.08, 0.64, "block", (0.42, 0.42, 0.44, 1.0), (0.26, 0.26, 0.28, 1.0)),
    ]
    for bname, sx, sy, sh, kind, wcol, acol in specs:
        clear_scene()
        m_w = make_mat(f"wall_{bname}", wcol, 0.82)
        m_a = make_mat(f"accent_{bname}", acol, 0.45, metallic=0.35)
        m_g = make_mat(f"window_glow_{bname}", (1.0, 0.80, 0.38, 1.0), 0.3, emission=(1.0, 0.76, 0.32, 1.0), emission_strength=2.2)
        if kind == "deco":
            add_box("wall_base", sx, sy, sh * 0.56, (0, 0, 0), mat=m_w)
            add_box("wall_mid", sx * 0.74, sy * 0.74, sh * 0.30, (0, 0, sh * 0.56), mat=m_w)
            add_box("wall_crown", sx * 0.48, sy * 0.48, sh * 0.14, (0, 0, sh * 0.86), mat=m_a)
            add_cyl("accent_spire", 0.08, 0.015, 0.52, (0, 0, sh), segs=6, mat=m_a)
            add_box("window_glow_band", sx * 0.80, 0.06, sh * 0.40, (0, -sy * 0.5, sh * 0.14), mat=m_g)
        elif kind == "wtower":
            add_box("wall_base", sx, sy, sh, (0, 0, 0), mat=m_w)
            for lx in (-0.24, 0.24):
                for ly in (-0.24, 0.24):
                    add_cyl(f"accent_leg_{lx}_{ly}", 0.03, 0.025, 0.45, (lx, ly, sh), segs=5, mat=m_a)
            add_cyl("accent_tank", 0.32, 0.32, 0.46, (0, 0, sh + 0.45), segs=9, mat=m_a)
            add_cyl("accent_cap", 0.36, 0.04, 0.22, (0, 0, sh + 0.91), segs=9, mat=m_a)
        elif kind == "bank":
            add_box("wall_hall", sx, sy, sh, (0, 0, 0), mat=m_w)
            for cx in (-0.52, -0.18, 0.18, 0.52):
                add_cyl(f"accent_col_{cx}", 0.075, 0.065, sh * 0.88, (cx, -sy * 0.54, 0), segs=8, mat=m_a)
            add_prism_roof("accent_pediment", sx * 1.06, 0.36, 0.32, (0, -sy * 0.52, sh * 0.88), mat=m_a)
        elif kind == "marquee":
            add_box("wall_hall", sx, sy, sh, (0, 0, 0), mat=m_w)
            add_box("window_glow_sign", sx * 0.72, 0.28, 0.24, (0, -sy * 0.56, sh * 0.34), mat=m_g)
            add_box("accent_trim", sx * 1.04, sy * 1.04, 0.10, (0, 0, sh), mat=m_a)
        elif kind == "station":
            add_box("wall_main", sx, sy, sh * 0.72, (0, 0, 0), mat=m_w)
            add_ico("accent_barrel_roof", sx * 0.50, sy * 0.52, sh * 0.34, (0, 0, sh * 0.72), subdiv=1, jitter=0.02, seed=301, mat=m_a)
            add_box("window_glow_arch", sx * 0.44, 0.08, sh * 0.48, (0, -sy * 0.5, 0.08), mat=m_g)
        else:
            add_box("wall_main", sx, sy, sh, (0, 0, 0), mat=m_w)
            add_box("accent_parapet", sx * 1.04, sy * 1.04, 0.10, (0, 0, sh), mat=m_a)
            add_box("window_glow_win", sx * 0.76, 0.06, sh * 0.22, (0, -sy * 0.5, sh * 0.28), mat=m_g)
        export_glb(os.path.join(b_dir, f"{bname}.glb")); names.append(bname)
    return names

# ---------------------------------------------------------------------------
# MAIN ERA PIPELINE
# ---------------------------------------------------------------------------

ERAS = {
    "pravek_ua": {
        "rock": (0.48, 0.46, 0.42, 1.0),
        "rock_alt": (0.38, 0.36, 0.33, 1.0),
        "grass": (0.36, 0.48, 0.20, 1.0),
        "shrub": (0.26, 0.38, 0.16, 1.0),
        "reed": (0.44, 0.50, 0.24, 1.0),
        "flower": (0.86, 0.74, 0.30, 1.0),
        "trunk": (0.36, 0.26, 0.17, 1.0),
        "trees": [
            ("tree_birch_steppe", lambda: build_birch((0.86, 0.83, 0.78, 1.0), (0.44, 0.58, 0.22, 1.0), 1)),
            ("tree_scots_pine", lambda: build_scots_pine((0.46, 0.28, 0.16, 1.0), (0.18, 0.34, 0.17, 1.0), 2)),
            ("tree_spruce_taiga", lambda: build_spruce((0.30, 0.22, 0.14, 1.0), (0.14, 0.28, 0.15, 1.0), tiers=5, h=2.65, r_base=0.66)),
            ("tree_pedunculate_oak", lambda: build_broad_oak((0.34, 0.24, 0.15, 1.0), (0.28, 0.46, 0.18, 1.0), 4)),
            ("tree_willow_river", lambda: build_weeping_willow((0.36, 0.28, 0.18, 1.0), (0.36, 0.52, 0.24, 1.0), 5)),
        ],
    },
    "antika": {
        "rock": (0.76, 0.60, 0.38, 1.0),
        "rock_alt": (0.62, 0.44, 0.26, 1.0),
        "grass": (0.56, 0.58, 0.22, 1.0),
        "shrub": (0.48, 0.46, 0.24, 1.0),
        "reed": (0.36, 0.52, 0.20, 1.0),
        "flower": (0.86, 0.66, 0.26, 1.0),
        "trunk": (0.46, 0.34, 0.20, 1.0),
        "trees": [
            ("tree_date_palm", lambda: build_date_palm((0.48, 0.34, 0.20, 1.0), (0.28, 0.50, 0.18, 1.0), height=2.55, fronds=10, lean=0.38)),
            ("tree_doum_palm", lambda: build_date_palm((0.42, 0.30, 0.18, 1.0), (0.34, 0.48, 0.22, 1.0), height=2.25, fronds=9, lean=0.32, doubled=True)),
            ("tree_umbrella_acacia", lambda: build_umbrella_acacia((0.38, 0.28, 0.18, 1.0), (0.34, 0.44, 0.18, 1.0), 12)),
            ("tree_nile_sycamore", lambda: build_broad_oak((0.44, 0.33, 0.20, 1.0), (0.32, 0.48, 0.20, 1.0), 14)),
            ("tree_tamarisk_desert", lambda: build_tamarisk((0.44, 0.32, 0.20, 1.0), (0.44, 0.50, 0.28, 1.0), 15)),
        ],
    },
    "rim": {
        "rock": (0.78, 0.74, 0.66, 1.0),
        "rock_alt": (0.64, 0.58, 0.50, 1.0),
        "grass": (0.42, 0.50, 0.24, 1.0),
        "shrub": (0.32, 0.44, 0.24, 1.0),
        "reed": (0.44, 0.50, 0.26, 1.0),
        "flower": (0.82, 0.28, 0.24, 1.0),
        "trunk": (0.40, 0.32, 0.24, 1.0),
        "trees": [
            ("tree_olive_gnarled", lambda: build_gnarled_olive((0.44, 0.38, 0.30, 1.0), (0.44, 0.52, 0.38, 1.0), 21)),
            ("tree_italian_cypress", lambda: build_italian_cypress((0.34, 0.26, 0.18, 1.0), (0.16, 0.30, 0.16, 1.0))),
            ("tree_stone_pine", lambda: build_stone_pine((0.48, 0.30, 0.18, 1.0), (0.20, 0.38, 0.18, 1.0), 23)),
            ("tree_sweet_bay_laurel", lambda: build_broad_oak((0.38, 0.30, 0.22, 1.0), (0.24, 0.42, 0.20, 1.0), 24)),
            ("tree_grape_pergola", lambda: build_grape_pergola((0.44, 0.30, 0.18, 1.0), (0.30, 0.48, 0.18, 1.0), (0.36, 0.14, 0.38, 1.0))),
        ],
    },
    "stredovek": {
        "rock": (0.50, 0.48, 0.44, 1.0),
        "rock_alt": (0.36, 0.35, 0.33, 1.0),
        "grass": (0.28, 0.44, 0.19, 1.0),
        "shrub": (0.22, 0.36, 0.16, 1.0),
        "reed": (0.36, 0.44, 0.22, 1.0),
        "flower": (0.88, 0.78, 0.32, 1.0),
        "trunk": (0.32, 0.22, 0.14, 1.0),
        "trees": [
            ("tree_bohemia_oak", lambda: build_broad_oak((0.32, 0.22, 0.14, 1.0), (0.22, 0.42, 0.16, 1.0), 31)),
            ("tree_norway_spruce", lambda: build_spruce((0.28, 0.20, 0.13, 1.0), (0.14, 0.28, 0.14, 1.0), tiers=6, h=2.75, r_base=0.64)),
            ("tree_linden_lime", lambda: build_birch((0.38, 0.30, 0.20, 1.0), (0.32, 0.50, 0.20, 1.0), 33)),
            ("tree_beech_woodland", lambda: build_scots_pine((0.44, 0.40, 0.34, 1.0), (0.36, 0.46, 0.18, 1.0), 34)),
            ("tree_apple_orchard", lambda: build_gnarled_olive((0.36, 0.26, 0.17, 1.0), (0.30, 0.48, 0.18, 1.0), 35)),
        ],
    },
    "objavy": {
        "rock": (0.42, 0.40, 0.38, 1.0),
        "rock_alt": (0.58, 0.52, 0.44, 1.0),
        "grass": (0.32, 0.52, 0.22, 1.0),
        "shrub": (0.22, 0.44, 0.20, 1.0),
        "reed": (0.40, 0.54, 0.24, 1.0),
        "flower": (0.94, 0.38, 0.28, 1.0),
        "trunk": (0.42, 0.30, 0.18, 1.0),
        "trees": [
            ("tree_coconut_palm", lambda: build_date_palm((0.46, 0.34, 0.22, 1.0), (0.24, 0.54, 0.20, 1.0), height=2.6, fronds=9, lean=0.58)),
            ("tree_royal_palm", lambda: build_date_palm((0.68, 0.64, 0.58, 1.0), (0.22, 0.50, 0.18, 1.0), height=2.9, fronds=11, lean=0.14)),
            ("tree_mangrove_stilt", lambda: build_mangrove((0.38, 0.28, 0.18, 1.0), (0.20, 0.42, 0.20, 1.0), 41)),
            ("tree_sea_grape", lambda: build_tamarisk((0.42, 0.32, 0.22, 1.0), (0.28, 0.48, 0.24, 1.0), 42)),
            ("tree_banyan_coastal", lambda: build_broad_oak((0.40, 0.32, 0.22, 1.0), (0.18, 0.42, 0.18, 1.0), 43)),
        ],
    },
    "prohibicia": {
        "rock": (0.38, 0.38, 0.40, 1.0),
        "rock_alt": (0.52, 0.50, 0.48, 1.0),
        "grass": (0.28, 0.38, 0.20, 1.0),
        "shrub": (0.22, 0.32, 0.18, 1.0),
        "reed": (0.38, 0.40, 0.24, 1.0),
        "flower": (0.86, 0.68, 0.26, 1.0),
        "trunk": (0.28, 0.24, 0.20, 1.0),
        "trees": [
            ("tree_street_elm", lambda: build_trimmed_urban_tree((0.28, 0.24, 0.20, 1.0), (0.24, 0.38, 0.18, 1.0), "elm")),
            ("tree_park_maple", lambda: build_trimmed_urban_tree((0.30, 0.24, 0.18, 1.0), (0.48, 0.34, 0.16, 1.0), "maple")),
            ("tree_lakeshore_cottonwood", lambda: build_birch((0.38, 0.34, 0.28, 1.0), (0.32, 0.42, 0.20, 1.0), 53)),
            ("tree_ornamental_locust", lambda: build_umbrella_acacia((0.28, 0.24, 0.20, 1.0), (0.26, 0.36, 0.18, 1.0), 54)),
            ("tree_trimmed_hedge", lambda: build_trimmed_urban_tree((0.26, 0.22, 0.18, 1.0), (0.20, 0.34, 0.18, 1.0), "hedge")),
        ],
    },
}

def main():
    seed_i = 100
    for era_id, cfg in ERAS.items():
        era_dir = os.path.join(OUT_BASE, era_id, "environment")
        t_dir = os.path.join(era_dir, "trees")
        b_dir = os.path.join(era_dir, "buildings")
        os.makedirs(t_dir, exist_ok=True)
        os.makedirs(b_dir, exist_ok=True)

        tree_paths = []
        for tname, builder in cfg["trees"]:
            clear_scene()
            builder()
            export_glb(os.path.join(t_dir, f"{tname}.glb"))
            tree_paths.append(f"res://assets/campaigns/{era_id}/environment/trees/{tname}.glb")

        rock_names = generate_rocks(era_dir, cfg, seed_i)
        rock_paths = [f"res://assets/campaigns/{era_id}/environment/rocks/{rn}.glb" for rn in rock_names]
        veg_names = generate_vegetation(era_dir, cfg, seed_i + 50, era_id)
        veg_paths = [f"res://assets/campaigns/{era_id}/environment/vegetation/{vn}.glb" for vn in veg_names]

        bldg_paths = []
        if era_id == "pravek_ua":
            bldg_paths = [f"res://assets/campaigns/{era_id}/environment/buildings/{bn}.glb" for bn in generate_pravek_buildings(b_dir)]
        elif era_id == "stredovek":
            bldg_paths = [f"res://assets/campaigns/{era_id}/environment/buildings/{bn}.glb" for bn in generate_stredovek_buildings(b_dir)]
        elif era_id == "objavy":
            bldg_paths = [f"res://assets/campaigns/{era_id}/environment/buildings/{bn}.glb" for bn in generate_objavy_buildings(b_dir)]
        elif era_id == "prohibicia":
            bldg_paths = [f"res://assets/campaigns/{era_id}/environment/buildings/{bn}.glb" for bn in generate_prohibicia_buildings(b_dir)]
        elif era_id == "antika":
            for f in sorted(os.listdir(EXISTING_EGYPT_DIR)):
                if f.endswith(".glb"):
                    bldg_paths.append(f"res://assets/models/env_kits/egypt/{f}")
        elif era_id == "rim":
            for f in sorted(os.listdir(EXISTING_ROME_DIR)):
                if f.endswith(".glb"):
                    bldg_paths.append(f"res://assets/models/env_kits/rome/{f}")

        manifest = {
            "era_id": era_id,
            "trees": tree_paths,
            "buildings": bldg_paths,
            "rocks": rock_paths,
            "vegetation": veg_paths,
            "ground": {},
        }
        with open(os.path.join(era_dir, "manifest.json"), "w", encoding="utf-8") as mf:
            json.dump(manifest, mf, indent=2)
        print(f"ERA_PACK_READY {era_id}: trees={len(tree_paths)} buildings={len(bldg_paths)} rocks={len(rock_paths)} vegetation={len(veg_paths)}")
        seed_i += 100

if __name__ == "__main__":
    main()
