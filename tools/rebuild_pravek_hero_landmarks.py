#!/usr/bin/env python3
"""Focused Blender 5.3 rebuild of hero landmarks & 3D grass clusters for LIALO Player Feedback Overhaul:
  1. assets/campaigns/pravek_ua/environment/buildings/prv_hearth_circle_shrine.glb
     -> Iconic Cracked Mammoth-Tusk Clearing (stone hearth + warm embers + twin cracked giant tusks + subtle 2027 shard)
  2. assets/campaigns/pravek_ua/environment/buildings/prv_river_timber_bridge.glb
     -> Sturdy arched prehistoric timber river bridge (deep stone abutments, braced trestle piers, log stringers, 16 planks, lashed railings, bone entrance posts)
  3. assets/campaigns/{pravek_ua,antika,rim}/environment/vegetation/veg_grass_tuft.glb
     -> Lush 18-blade multi-tier curved 3D grass cluster with subtle root-to-tip height & color variation
"""
from __future__ import annotations

import math
import os
import random
import bpy
import bmesh
from mathutils import Matrix, Vector

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name, color, roughness=0.9, metallic=0.0, emission=None, emission_strength=0.0, tex_path=None):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = color
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if emission is not None and emission_strength > 0.0:
        bsdf.inputs["Emission Color"].default_value = emission
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    if tex_path and os.path.exists(tex_path):
        img = bpy.data.images.load(tex_path)
        tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
        tex.image = img
        mat.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    return mat


def box_uv(obj, scale=0.6):
    mesh = obj.data
    bm = bmesh.new()
    bm.from_mesh(mesh)
    uv = bm.loops.layers.uv.verify()
    for f in bm.faces:
        n = f.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for loop in f.loops:
            co = loop.vert.co
            if az >= ax and az >= ay:
                loop[uv].uv = (co.x * scale, co.y * scale)
            elif ax >= ay:
                loop[uv].uv = (co.y * scale, co.z * scale)
            else:
                loop[uv].uv = (co.x * scale, co.z * scale)
    bm.to_mesh(mesh)
    bm.free()


def finish_mesh(bm, name, mat, loc=(0, 0, 0), rot=(0, 0, 0), uv_scale=0.6):
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.location = loc
    obj.rotation_euler = rot
    if mat:
        obj.data.materials.append(mat)
    box_uv(obj, uv_scale)
    return obj


def add_cyl(name, r1, r2, h, loc, rot=(0, 0, 0), segs=8, mat=None, center=False):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=h)
    if not center:
        bmesh.ops.translate(bm, verts=bm.verts, vec=(0, 0, h * 0.5))
    return finish_mesh(bm, name, mat, loc, rot)


def add_box(name, sx, sy, sz, loc, rot=(0, 0, 0), mat=None, center=False, uv_scale=0.75):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=(sx, sy, sz), verts=bm.verts)
    if not center:
        bmesh.ops.translate(bm, verts=bm.verts, vec=(0, 0, sz * 0.5))
    return finish_mesh(bm, name, mat, loc, rot, uv_scale=uv_scale)


def add_rock(name, rx, ry, rz, loc, seed=1, subdiv=2, jitter=0.22, mat=None):
    rng = random.Random(seed)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=1.0)
    for v in bm.verts:
        k = 1.0 + rng.uniform(-jitter, jitter)
        v.co.x *= rx * k
        v.co.y *= ry * k
        v.co.z *= rz * (k * 0.88 if v.co.z < 0 else k)
    return finish_mesh(bm, name, mat, loc)


def add_curved_tusk(name, base_pt, pts, radii, segs=10, mat=None):
    bm = bmesh.new()
    rings = []
    for i, (pt, rad) in enumerate(zip(pts, radii)):
        p = Vector(pt)
        if i == 0:
            tang = (Vector(pts[1]) - p).normalized()
        elif i == len(pts) - 1:
            tang = (p - Vector(pts[i - 1])).normalized()
        else:
            tang = (Vector(pts[i + 1]) - Vector(pts[i - 1])).normalized()
        up = Vector((0, 0, 1)) if abs(tang.z) < 0.92 else Vector((1, 0, 0))
        side = tang.cross(up).normalized()
        bino = side.cross(tang).normalized()
        ring = []
        for s in range(segs):
            a = s * math.tau / segs
            v = bm.verts.new(p + (side * math.cos(a) + bino * math.sin(a)) * rad)
            ring.append(v)
        rings.append(ring)
    for i in range(len(rings) - 1):
        r0, r1 = rings[i], rings[i + 1]
        for s in range(segs):
            ns = (s + 1) % segs
            bm.faces.new((r0[s], r0[ns], r1[ns], r1[s]))
    bm.faces.new(rings[0][::-1])
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return finish_mesh(bm, name, mat, base_pt, uv_scale=1.2)


def export_glb(path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=path,
        export_format="GLB",
        export_apply=True,
        export_texcoords=True,
        export_normals=True,
        export_materials="EXPORT",
    )
    print(f"Exported {path} ({os.path.getsize(path)} bytes)")


def build_cracked_tusk_clearing():
    clear_scene()
    timber_tex = os.path.join(ROOT, "assets", "textures", "props", "pravek_bridge_timber_albedo.png")
    m_stone_d = make_mat("stone_dark", (0.14, 0.13, 0.11, 1.0), 0.96)
    m_stone_l = make_mat("stone_pale", (0.24, 0.22, 0.18, 1.0), 0.94)
    m_earth = make_mat("earth_pad", (0.16, 0.13, 0.09, 1.0), 0.98)
    m_ash = make_mat("ash_bed", (0.09, 0.08, 0.08, 1.0), 0.99)
    m_ivory = make_mat("ivory_tusk", (0.58, 0.51, 0.37, 1.0), 0.80)
    m_bone = make_mat("bone_dark", (0.39, 0.34, 0.25, 1.0), 0.86)
    m_wood = make_mat("wood_log", (0.34, 0.23, 0.14, 1.0), 0.92, tex_path=timber_tex)
    m_ember = make_mat("window_glow_ember", (0.98, 0.48, 0.14, 1.0), 0.45, emission=(1.0, 0.46, 0.12, 1.0), emission_strength=2.1)
    m_shard = make_mat("chrono_shard_cyan", (0.42, 0.90, 1.0, 1.0), 0.20, metallic=0.2, emission=(0.38, 0.88, 1.0, 1.0), emission_strength=2.6)

    # Compact grounded earth clearing pad
    add_cyl("earth_pad", 1.52, 1.44, 0.08, (0, 0, -0.02), segs=18, mat=m_earth)
    # Stone hearth ring + ash + glowing embers + charred logs
    add_cyl("ash_bed", 0.54, 0.44, 0.07, (0, 0, 0.04), segs=12, mat=m_ash)
    for i in range(11):
        a = i * math.tau / 11.0
        add_rock(f"hearth_stone_{i}", 0.14 + (i % 2) * 0.03, 0.11, 0.09, (math.cos(a) * 0.54, math.sin(a) * 0.54, 0.09), seed=40 + i, subdiv=1, mat=m_stone_d if i % 2 == 0 else m_stone_l)
    for i in range(3):
        a = i * math.tau / 3.0 + 0.3
        add_cyl(f"wood_fire_{i}", 0.038, 0.030, 0.46, (math.cos(a) * 0.06, math.sin(a) * 0.06, 0.12), rot=(1.32, 0.0, a), segs=6, mat=m_wood, center=True)
    add_rock("window_glow_core", 0.16, 0.14, 0.11, (0, 0, 0.11), seed=99, subdiv=1, jitter=0.25, mat=m_ember)

    # Twin giant CRACKED arching mammoth tusks framing the hearth — unmistakable silhouette!
    tusk_l_pts = [(-1.02, 0.18, 0.04), (-0.98, 0.08, 0.48), (-0.78, -0.02, 1.00), (-0.42, -0.06, 1.38), (-0.12, -0.05, 1.54)]
    tusk_l_rad = [0.13, 0.115, 0.095, 0.068, 0.038]
    add_curved_tusk("ivory_tusk_left", (0, 0, 0), tusk_l_pts, tusk_l_rad, segs=10, mat=m_ivory)

    # Right tusk fractured in two: tall stump + tilted fallen tip resting on stone cairn!
    tusk_r_base = [(1.02, -0.14, 0.04), (0.98, -0.06, 0.46), (0.76, 0.02, 0.94), (0.58, 0.04, 1.12)]
    tusk_r_rad = [0.13, 0.112, 0.088, 0.072]
    add_curved_tusk("ivory_tusk_right_stump", (0, 0, 0), tusk_r_base, tusk_r_rad, segs=10, mat=m_ivory)

    tusk_r_tip = [(0.52, 0.24, 0.09), (0.38, 0.46, 0.14), (0.20, 0.68, 0.11), (0.04, 0.80, 0.06)]
    tusk_r_tip_rad = [0.068, 0.054, 0.038, 0.018]
    add_curved_tusk("ivory_tusk_right_fallen", (0, 0, 0), tusk_r_tip, tusk_r_tip_rad, segs=8, mat=m_bone)

    # Subtle glowing 2027 Chrono-Shard wedged into the cracked right tusk fracture!
    add_cyl("chrono_shard_main", 0.065, 0.008, 0.26, (0.56, 0.06, 1.12), rot=(0.35, -0.52, 0.2), segs=5, mat=m_shard, center=True)
    add_cyl("chrono_shard_side", 0.032, 0.006, 0.14, (0.61, 0.02, 1.07), rot=(-0.4, 0.35, 0.8), segs=5, mat=m_shard, center=True)

    # Grounded perimeter standing stones (kept low & spaced so tusks dominate silhouette!)
    for i, (ang, h) in enumerate([(0.72, 0.68), (2.42, 0.56), (3.92, 0.72), (5.52, 0.60)]):
        px, py = math.cos(ang) * 1.18, math.sin(ang) * 1.18
        add_box(f"stone_marker_{i}", 0.22, 0.13, h, (px, py, 0.0), rot=(0.06, -0.05, ang + 0.4), mat=m_stone_d if i % 2 == 0 else m_stone_l)
        add_rock(f"cairn_{i}", 0.16, 0.14, 0.09, (px + math.cos(ang + 1.1) * 0.18, py + math.sin(ang + 1.1) * 0.18, 0.05), seed=70 + i, subdiv=1, mat=m_stone_l)

    out_path = os.path.join(ROOT, "assets", "campaigns", "pravek_ua", "environment", "buildings", "prv_hearth_circle_shrine.glb")
    export_glb(out_path)


def build_prehistoric_river_bridge():
    clear_scene()
    timber_tex = os.path.join(ROOT, "assets", "textures", "props", "pravek_bridge_timber_albedo.png")
    m_wood_dark = make_mat("wood_trestle", (0.18, 0.12, 0.07, 1.0), 0.94, tex_path=timber_tex)
    m_plank = make_mat("wood_plank", (0.32, 0.21, 0.12, 1.0), 0.92, tex_path=timber_tex)
    m_rope = make_mat("rope_lashing", (0.38, 0.31, 0.19, 1.0), 0.97)
    m_stone_a = make_mat("stone_abut_a", (0.17, 0.15, 0.13, 1.0), 0.96)
    m_stone_b = make_mat("stone_abut_b", (0.26, 0.23, 0.19, 1.0), 0.95)
    m_bone = make_mat("ivory_post", (0.54, 0.48, 0.35, 1.0), 0.82)

    span = 5.4
    half = span * 0.5
    width = 1.48

    def arch_z(x):
        t = max(-1.0, min(1.0, x / half))
        return 0.16 + 0.34 * (1.0 - t * t)

    # 1. Deep river-boulder stone abutments anchored solidly into BOTH riverbanks!
    rng = random.Random(301)
    for side in (-1.0, 1.0):
        ax = side * (half - 0.12)
        add_box(f"stone_base_{int(side)}", 1.15, width + 0.52, 1.15, (ax + side * 0.22, 0.0, -0.82), mat=m_stone_a)
        for bi in range(9):
            bx = ax + side * rng.uniform(-0.28, 0.55)
            by = rng.uniform(-width * 0.68, width * 0.68)
            bz = rng.uniform(-0.18, 0.22)
            add_rock(f"abut_rock_{int(side)}_{bi}", rng.uniform(0.24, 0.38), rng.uniform(0.22, 0.34), rng.uniform(0.18, 0.28), (bx, by, bz), seed=500 + bi + (0 if side < 0 else 20), subdiv=1, mat=m_stone_b if bi % 2 == 0 else m_stone_a)

    # 2. Twin braced timber trestle piers anchored deep into the riverbed!
    for pi, px in enumerate((-1.25, 1.25)):
        pz_top = arch_z(px) - 0.04
        for py in (-width * 0.44, 0.0, width * 0.44):
            add_cyl(f"wood_pier_{pi}_{py:.1f}", 0.10, 0.085, pz_top + 1.05, (px, py, -1.05), segs=7, mat=m_wood_dark)
        # Pier cap beam & X-bracing
        add_box(f"wood_cap_{pi}", 0.20, width + 0.24, 0.14, (px, 0.0, pz_top - 0.10), mat=m_wood_dark)
        add_cyl(f"wood_brace_a_{pi}", 0.048, 0.048, 1.25, (px, 0.0, -0.18), rot=(0.82, 0.0, 0.0), segs=6, mat=m_wood_dark, center=True)
        add_cyl(f"wood_brace_b_{pi}", 0.048, 0.048, 1.25, (px, 0.0, -0.18), rot=(-0.82, 0.0, 0.0), segs=6, mat=m_wood_dark, center=True)
        # Rope lashing collars
        for py in (-width * 0.44, width * 0.44):
            add_cyl(f"rope_pier_{pi}_{py:.1f}", 0.115, 0.115, 0.12, (px, py, pz_top - 0.14), segs=8, mat=m_rope)

    # 3. Three curved segmented heavy log stringers spanning abutment to abutment!
    segs_s = 10
    for sy in (-width * 0.42, 0.0, width * 0.42):
        for si in range(segs_s):
            x0 = -half + (span * si) / segs_s
            x1 = -half + (span * (si + 1)) / segs_s
            z0 = arch_z(x0) - 0.07
            z1 = arch_z(x1) - 0.07
            mx, mz = (x0 + x1) * 0.5, (z0 + z1) * 0.5
            dx, dz = x1 - x0, z1 - z0
            seg_len = math.sqrt(dx * dx + dz * dz) + 0.08
            pitch = -math.atan2(dz, dx)
            add_cyl(f"wood_str_{sy:.1f}_{si}", 0.085, 0.082, seg_len, (mx, sy, mz), rot=(0.0, math.pi * 0.5 + pitch, 0.0), segs=7, mat=m_wood_dark, center=True)

    # 4. 16 slightly varied hand-hewn transverse deck planks with crisp dark gaps!
    n_planks = 16
    for i in range(n_planks):
        u = (i + 0.5) / n_planks
        x = -half + 0.18 + u * (span - 0.36)
        z = arch_z(x) + 0.02
        dz = arch_z(x + 0.1) - arch_z(x - 0.1)
        slope = -math.atan2(dz, 0.2)
        pw = width + rng.uniform(-0.08, 0.09)
        yaw = rng.uniform(-0.03, 0.03)
        add_box(f"wood_plank_{i}", 0.24, pw, 0.068, (x, 0.0, z), rot=(0.0, slope, yaw), mat=m_plank, center=True, uv_scale=0.85)

    # 5. Lashed timber handrails + diagonal braces + bone-tipped entrance posts!
    post_xs = [-half + 0.20, -1.25, 0.0, 1.25, half - 0.20]
    for side_y in (-1.0, 1.0):
        ry = side_y * (width * 0.48)
        for pi, px in enumerate(post_xs):
            pz = arch_z(px)
            is_end = (pi == 0 or pi == len(post_xs) - 1)
            ph = 0.88 if is_end else 0.72
            add_cyl(f"wood_post_{int(side_y)}_{pi}", 0.062 if is_end else 0.050, 0.048 if is_end else 0.040, ph, (px, ry, pz - 0.06), segs=6, mat=m_wood_dark)
            add_cyl(f"rope_post_{int(side_y)}_{pi}", 0.072 if is_end else 0.058, 0.072 if is_end else 0.058, 0.08, (px, ry, pz + ph - 0.18), segs=7, mat=m_rope)
            if is_end:
                # Weathered tusk-horn entrance finial
                add_curved_tusk(f"ivory_finial_{int(side_y)}_{pi}", (px, ry, pz + ph - 0.10),
                    [(0, 0, 0), (0.04 * (-1.0 if px < 0 else 1.0), 0.04 * side_y, 0.22), (0.10 * (-1.0 if px < 0 else 1.0), 0.09 * side_y, 0.40)],
                    [0.045, 0.032, 0.012], segs=7, mat=m_bone)
        for pi in range(len(post_xs) - 1):
            x0, x1 = post_xs[pi], post_xs[pi + 1]
            z0, z1 = arch_z(x0) + 0.54, arch_z(x1) + 0.54
            mx, mz = (x0 + x1) * 0.5, (z0 + z1) * 0.5
            dx, dz = x1 - x0, z1 - z0
            rlen = math.sqrt(dx * dx + dz * dz) + 0.06
            pitch = -math.atan2(dz, dx)
            add_cyl(f"wood_rail_hi_{int(side_y)}_{pi}", 0.038, 0.036, rlen, (mx, ry, mz), rot=(0.0, math.pi * 0.5 + pitch, 0.0), segs=6, mat=m_wood_dark, center=True)
            add_cyl(f"wood_rail_lo_{int(side_y)}_{pi}", 0.026, 0.026, rlen, (mx, ry, mz - 0.26), rot=(0.0, math.pi * 0.5 + pitch, 0.0), segs=5, mat=m_plank, center=True)

    out_path = os.path.join(ROOT, "assets", "campaigns", "pravek_ua", "environment", "buildings", "prv_river_timber_bridge.glb")
    export_glb(out_path)


def build_lush_grass_tuft(era_id, color_base, color_tip, seed):
    clear_scene()
    m_base = make_mat("foliage_grass_inner", color_base, 0.84)
    m_tip = make_mat("foliage_grass_tip", color_tip, 0.80)
    rng = random.Random(seed)
    bm_inner = bmesh.new()
    bm_outer = bmesh.new()

    def add_blade(bm, ox, oy, ang, width, height, bend):
        ca, sa = math.cos(ang), math.sin(ang)
        segs = 3
        prev_l = prev_r = None
        for s in range(segs + 1):
            t = s / segs
            w = width * (1.0 - t * 0.88)
            r = bend * t * t
            z = height * t
            cx = ox + ca * r
            cy = oy + sa * r
            px = -sa * w
            py = ca * w
            if s < segs:
                vl = bm.verts.new((cx + px, cy + py, z))
                vr = bm.verts.new((cx - px, cy - py, z))
                if prev_l is not None:
                    bm.faces.new((prev_l, prev_r, vr, vl))
                prev_l, prev_r = vl, vr
            else:
                vt = bm.verts.new((cx, cy, z))
                bm.faces.new((prev_l, prev_r, vt))

    for bi in range(18):
        ang = bi * math.tau / 18.0 + rng.uniform(-0.18, 0.18)
        inner = bi < 8
        rad = rng.uniform(0.02, 0.08) if inner else rng.uniform(0.10, 0.24)
        ox, oy = math.cos(ang) * rad, math.sin(ang) * rad
        w = rng.uniform(0.048, 0.072) if inner else rng.uniform(0.040, 0.062)
        h = rng.uniform(0.46, 0.72) if inner else rng.uniform(0.30, 0.56)
        bend = rng.uniform(0.10, 0.22) if inner else rng.uniform(0.20, 0.36)
        add_blade(bm_inner if inner else bm_outer, ox, oy, ang, w, h, bend)

    bmesh.ops.recalc_face_normals(bm_inner, faces=bm_inner.faces)
    bmesh.ops.recalc_face_normals(bm_outer, faces=bm_outer.faces)
    finish_mesh(bm_inner, "foliage_grass_inner", m_base, uv_scale=1.6)
    finish_mesh(bm_outer, "foliage_grass_outer", m_tip, uv_scale=1.6)
    out_path = os.path.join(ROOT, "assets", "campaigns", era_id, "environment", "vegetation", "veg_grass_tuft.glb")
    export_glb(out_path)


if __name__ == "__main__":
    build_cracked_tusk_clearing()
    build_prehistoric_river_bridge()
    build_lush_grass_tuft("pravek_ua", (0.28, 0.38, 0.15, 1.0), (0.48, 0.52, 0.22, 1.0), 1101)
    build_lush_grass_tuft("antika", (0.34, 0.44, 0.16, 1.0), (0.56, 0.58, 0.24, 1.0), 2201)
    build_lush_grass_tuft("rim", (0.26, 0.41, 0.14, 1.0), (0.46, 0.56, 0.21, 1.0), 3301)
    print("DONE rebuilding hero landmarks & lush 3D grass tufts.")
