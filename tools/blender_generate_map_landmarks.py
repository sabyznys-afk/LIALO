#!/usr/bin/env python3
"""Blender 5.3.0 headless generator for all 5 Sculpted 3D Campaign Map Landmarks (Wave E4.1):
  - assets/models/map/landmark_antika.glb     (Great Pyramid + Sphinx + Pylon + Obelisks + Palms)
  - assets/models/map/landmark_rim.glb        (3-Story Tiered Colosseum + Cavea + Triumphal Portico)
  - assets/models/map/landmark_stredovek.glb  (Gothic Karlstejn Castle Keep + Towers + Barbican)
  - assets/models/map/landmark_objavy.glb     (Pirate Cliff Bastion + Lighthouse + 3-Masted Galleon)
  - assets/models/map/landmark_prohibicia.glb (1929 Art-Deco Skyscraper + Speakeasy Marquee + Water Tower)

All objects face camera at -Y in Blender (which glTF export_yup=True maps to +Z in Godot).
"""

import math
import pathlib
import sys

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "assets" / "models" / "map"


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    return bpy.context.scene


def make_mat(name: str, rgba: tuple, roughness: float = 0.78, metallic: float = 0.0, emission: tuple = None):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (rgba[0], rgba[1], rgba[2], 1.0)
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
        if emission is not None and "Emission Color" in bsdf.inputs:
            bsdf.inputs["Emission Color"].default_value = (emission[0], emission[1], emission[2], 1.0)
            if "Emission Strength" in bsdf.inputs:
                bsdf.inputs["Emission Strength"].default_value = 1.6
    return m


def get_mats() -> dict:
    return {
        "sandstone": make_mat("Sandstone", (0.86, 0.72, 0.44), 0.86),
        "sand_dark": make_mat("SandstoneDark", (0.68, 0.54, 0.34), 0.88),
        "gold": make_mat("Gold", (0.96, 0.78, 0.26), 0.32, 0.85),
        "marble": make_mat("Marble", (0.90, 0.86, 0.78), 0.72),
        "marble_warm": make_mat("MarbleWarm", (0.82, 0.76, 0.64), 0.78),
        "stone": make_mat("Stone", (0.62, 0.58, 0.52), 0.86),
        "stone_dark": make_mat("StoneDark", (0.36, 0.33, 0.30), 0.90),
        "roof": make_mat("Roof", (0.58, 0.20, 0.16), 0.78),
        "roof_slate": make_mat("RoofSlate", (0.28, 0.32, 0.36), 0.78),
        "wood": make_mat("Wood", (0.44, 0.28, 0.16), 0.82),
        "sail": make_mat("Sail", (0.90, 0.85, 0.74), 0.85),
        "iron": make_mat("Iron", (0.20, 0.22, 0.25), 0.55, 0.7),
        "banner": make_mat("Banner", (0.78, 0.18, 0.16), 0.85),
        "brick": make_mat("Brick", (0.44, 0.20, 0.18), 0.86),
        "deco_stone": make_mat("StoneDeco", (0.72, 0.65, 0.55), 0.78),
        "water": make_mat("Water", (0.14, 0.36, 0.42), 0.25),
        "palm_trunk": make_mat("PalmTrunk", (0.48, 0.32, 0.18), 0.88),
        "palm_leaf": make_mat("PalmLeaf", (0.30, 0.46, 0.24), 0.80),
        "glow": make_mat("WindowGlow", (1.0, 0.82, 0.38), 0.4, emission=(1.0, 0.78, 0.32)),
    }


def _finish_bm(bm: bmesh.types.BMesh, name: str, mat, parent, loc=(0, 0, 0), rot_deg=(0, 0, 0), bevel_w: float = 0.0):
    if bevel_w > 0.0 and len(bm.edges) > 0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel_w, segments=1, affect="EDGES", clamp_overlap=True)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    for p in mesh.polygons:
        p.use_smooth = True
    obj = bpy.data.objects.new(name, mesh)
    obj.data.materials.append(mat)
    obj.parent = parent
    obj.location = loc
    obj.rotation_euler = Euler((math.radians(rot_deg[0]), math.radians(rot_deg[1]), math.radians(rot_deg[2])), "XYZ")
    bpy.context.scene.collection.objects.link(obj)
    return obj


def add_box(parent, name: str, size: tuple, mat, loc=(0, 0, 0), rot_deg=(0, 0, 0), bevel_w: float = 0.0):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector(size), verts=list(bm.verts))
    return _finish_bm(bm, name, mat, parent, loc=loc, rot_deg=rot_deg, bevel_w=bevel_w)


def add_frustum(parent, name: str, r_bot: float, r_top: float, h: float, segs: int, mat, loc=(0, 0, 0), rot_deg=(0, 0, 0), bevel_w: float = 0.0):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r_bot, radius2=max(0.002, r_top), depth=h)
    return _finish_bm(bm, name, mat, parent, loc=(loc[0], loc[1], loc[2] + h * 0.5), rot_deg=rot_deg, bevel_w=bevel_w)


def add_ellipsoid(parent, name: str, radii: tuple, mat, loc=(0, 0, 0), rot_deg=(0, 0, 0), u_segs=16, v_segs=12):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=u_segs, v_segments=v_segs, radius=1.0)
    bmesh.ops.scale(bm, vec=Vector(radii), verts=list(bm.verts))
    return _finish_bm(bm, name, mat, parent, loc=loc, rot_deg=rot_deg)


def add_tube(parent, name: str, pts: list, rads: list, mat, segs: int = 10, cap: bool = True):
    bm = bmesh.new()
    rings = []
    prev_n = None
    n_pts = len(pts)
    for i, p_raw in enumerate(pts):
        p = Vector(p_raw)
        if i == 0:
            tan = (Vector(pts[1]) - p).normalized()
        elif i == n_pts - 1:
            tan = (p - Vector(pts[i - 1])).normalized()
        else:
            tan = (Vector(pts[i + 1]) - Vector(pts[i - 1])).normalized()
        if tan.length < 1e-6:
            tan = Vector((0, 0, 1))
        if prev_n is None:
            ref = Vector((0, 0, 1)) if abs(tan.z) < 0.9 else Vector((1, 0, 0))
            n_dir = ref.cross(tan).normalized()
        else:
            n_dir = (prev_n - tan * prev_n.dot(tan))
            if n_dir.length < 1e-6:
                n_dir = Vector((1, 0, 0))
            n_dir.normalize()
        b_dir = tan.cross(n_dir).normalized()
        prev_n = n_dir
        r = rads[i]
        ring = []
        for si in range(segs):
            a = (si / segs) * math.tau
            v_pos = p + (n_dir * math.cos(a) + b_dir * math.sin(a)) * r
            ring.append(bm.verts.new(v_pos))
        rings.append(ring)
    for i in range(n_pts - 1):
        for si in range(segs):
            sn = (si + 1) % segs
            bm.faces.new([rings[i][si], rings[i][sn], rings[i + 1][sn], rings[i + 1][si]])
    if cap:
        bm.faces.new(list(reversed(rings[0])))
        bm.faces.new(rings[-1])
    return _finish_bm(bm, name, mat, parent)


# ==============================================================================
# 1. ANCIENT EGYPT & GREECE — Great Pyramid, Sphinx, Pylon, Obelisks, Palms
# ==============================================================================

def build_landmark_antika(M: dict):
    root = bpy.data.objects.new("LandmarkAntikaRoot", None)
    bpy.context.scene.collection.objects.link(root)

    # Terraced sandstone desert courtyard floor
    add_frustum(root, "DesertCourtyard_Sandstone", 1.62, 1.56, 0.14, 16, M["sand_dark"], loc=(0, 0, 0), bevel_w=0.015)

    # Great Pyramid (back-left, stepped masonry courses + gold capstone pyramidion)
    px, py = -0.24, 0.24
    courses = 9
    base_half = 0.86
    total_h = 1.68
    for ci in range(courses):
        t0 = ci / courses
        size_xy = base_half * 2.0 * (1.0 - t0 * 0.84)
        ch = (total_h * 0.82) / courses
        cz = 0.14 + ci * ch + ch * 0.5
        mat_use = M["sandstone"] if ci % 2 == 0 else M["sand_dark"]
        add_box(root, f"GreatPyramidCourse_{ci}_Sandstone", (size_xy, size_xy, ch * 1.04), mat_use, loc=(px, py, cz), bevel_w=0.012)
    # Gilded Pyramidion Capstone crowning the Great Pyramid
    add_frustum(root, "GreatPyramidCapstone_Gold", 0.24, 0.008, 0.34, 4, M["gold"], loc=(px, py, 0.14 + total_h * 0.82), rot_deg=(0, 0, 45))
    # Recessed south pyramid entrance portal + lintel
    add_box(root, "PyramidPortalFrame_Sandstone", (0.34, 0.18, 0.34), M["sandstone"], loc=(px, py - 0.78, 0.31), bevel_w=0.01)
    add_box(root, "PyramidPortalDoor_Iron", (0.18, 0.12, 0.24), M["iron"], loc=(px, py - 0.83, 0.26))

    # Secondary Queen's Pyramid (back-right)
    qx, qy = 0.82, 0.44
    for ci in range(5):
        t0 = ci / 5.0
        sw = 0.74 * (1.0 - t0 * 0.80)
        ch = 0.14
        add_box(root, f"QueenPyramidCourse_{ci}_Sandstone", (sw, sw, ch), M["sandstone"], loc=(qx, qy, 0.14 + ci * ch + ch * 0.5), bevel_w=0.008)
    add_frustum(root, "QueenPyramidCap_Gold", 0.12, 0.006, 0.18, 4, M["gold"], loc=(qx, qy, 0.84), rot_deg=(0, 0, 45))

    # Temple Pylon Entrance Gate (front-left)
    for tx in (-0.98, -0.58):
        add_frustum(root, f"PylonTower_{tx:.1f}_Sandstone", 0.18, 0.13, 0.62, 4, M["sandstone"], loc=(tx, -0.78, 0.14), rot_deg=(0, 0, 45), bevel_w=0.008)
        add_box(root, f"PylonCornice_{tx:.1f}_Gold", (0.24, 0.24, 0.05), M["gold"], loc=(tx, -0.78, 0.77))
    add_box(root, "PylonLintel_Sandstone", (0.58, 0.16, 0.12), M["sand_dark"], loc=(-0.78, -0.78, 0.60), bevel_w=0.008)

    # Twin Gold-Capped Obelisks framing front causeway
    for ox, oy in ((-0.26, -0.96), (0.34, -0.96)):
        add_box(root, f"ObeliskPlinth_{ox:.1f}_Sandstone", (0.19, 0.19, 0.12), M["sand_dark"], loc=(ox, oy, 0.20), bevel_w=0.008)
        add_frustum(root, f"ObeliskShaft_{ox:.1f}_Sandstone", 0.085, 0.052, 0.78, 4, M["sandstone"], loc=(ox, oy, 0.26), rot_deg=(0, 0, 45), bevel_w=0.005)
        add_frustum(root, f"ObeliskTip_{ox:.1f}_Gold", 0.054, 0.004, 0.14, 4, M["gold"], loc=(ox, oy, 1.04), rot_deg=(0, 0, 45))

    # Sculpted Reclining Great Sphinx (front-right, facing camera -Y!)
    sx, sy = 0.80, -0.56
    # Sandstone base plinth
    add_box(root, "SphinxBase_Sandstone", (0.48, 0.82, 0.10), M["sand_dark"], loc=(sx, sy, 0.19), bevel_w=0.01)
    # Crouched feline body & rear haunches
    add_ellipsoid(root, "SphinxBody_Sandstone", (0.18, 0.34, 0.16), M["sandstone"], loc=(sx, sy + 0.06, 0.36))
    add_ellipsoid(root, "SphinxHaunchL_Sandstone", (0.10, 0.15, 0.14), M["sand_dark"], loc=(sx - 0.13, sy + 0.22, 0.34))
    add_ellipsoid(root, "SphinxHaunchR_Sandstone", (0.10, 0.15, 0.14), M["sand_dark"], loc=(sx + 0.13, sy + 0.22, 0.34))
    # Outstretched twin front paws facing -Y
    for px_off in (-0.11, 0.11):
        add_box(root, f"SphinxPaw_{px_off:.2f}_Sandstone", (0.085, 0.30, 0.075), M["sandstone"], loc=(sx + px_off, sy - 0.24, 0.275), bevel_w=0.015)
    # Nemes headdress hood + sculpted Pharaoh head + beard + gold brow band
    add_ellipsoid(root, "SphinxHead_Sandstone", (0.10, 0.11, 0.12), M["sandstone"], loc=(sx, sy - 0.14, 0.56))
    add_frustum(root, "SphinxNemesHood_Gold", 0.18, 0.13, 0.24, 4, M["gold"], loc=(sx, sy - 0.10, 0.44), rot_deg=(0, 0, 45), bevel_w=0.012)
    add_box(root, "SphinxBeard_Gold", (0.045, 0.045, 0.11), M["gold"], loc=(sx, sy - 0.23, 0.45), rot_deg=(12, 0, 0), bevel_w=0.006)
    add_box(root, "SphinxChestStele_Gold", (0.10, 0.03, 0.13), M["gold"], loc=(sx, sy - 0.37, 0.30), bevel_w=0.005)

    # 3 Sculpted Oasis Date Palms
    for pid, (tx, ty, lean_x, h_palm) in enumerate([(-1.12, 0.24, -0.14, 0.96), (1.16, 0.04, 0.12, 0.84), (-0.70, -1.08, -0.08, 0.76)]):
        pts = [
            (tx, ty, 0.14),
            (tx + lean_x * 0.4, ty - 0.05, 0.14 + h_palm * 0.45),
            (tx + lean_x, ty - 0.10, 0.14 + h_palm),
        ]
        add_tube(root, f"PalmTrunk_{pid}_PalmTrunk", pts, [0.055, 0.042, 0.030], M["palm_trunk"], segs=8)
        top_pt = pts[-1]
        for fi in range(7):
            ang = (fi / 7.0) * math.tau + pid * 0.5
            ca, sa = math.cos(ang), math.sin(ang)
            f_pts = [
                top_pt,
                (top_pt[0] + ca * 0.16, top_pt[1] + sa * 0.16, top_pt[2] + 0.10),
                (top_pt[0] + ca * 0.32, top_pt[1] + sa * 0.32, top_pt[2] - 0.04),
            ]
            add_tube(root, f"PalmLeaf_{pid}_{fi}_PalmLeaf", f_pts, [0.022, 0.042, 0.006], M["palm_leaf"], segs=4)

    return root


# ==============================================================================
# 2. ROMAN EMPIRE — 3-Story Tiered Colosseum with Broken Wall & Arena Cavea
# ==============================================================================

def build_landmark_rim(M: dict):
    root = bpy.data.objects.new("LandmarkRimRoot", None)
    bpy.context.scene.collection.objects.link(root)

    rx, ry = 1.38, 1.16
    n_bays = 20

    # Travertine marble ellipse podium & recessed sunken golden sand arena floor
    add_frustum(root, "ColosseumPodium_Marble", 1.56, 1.52, 0.12, 24, M["marble_warm"], loc=(0, 0, 0), bevel_w=0.015)
    add_ellipsoid(root, "ColosseumArenaSand_Sandstone", (0.82, 0.64, 0.06), M["sandstone"], loc=(0, 0, 0.14))
    # Hypogeum arena cross walls
    add_box(root, "ArenaWallA_StoneDark", (1.10, 0.06, 0.07), M["stone_dark"], loc=(0, 0, 0.17))
    add_box(root, "ArenaWallB_StoneDark", (0.06, 0.72, 0.07), M["stone_dark"], loc=(0, 0, 0.17))

    # Tiered Interior Marble Cavea Seating Bowls (front cutaway reveals concentric marble steps!)
    for step_i in range(4):
        sr_x = 0.86 + step_i * 0.12
        sr_y = 0.68 + step_i * 0.105
        z_bot = 0.14 + step_i * 0.16
        # Build elliptical ring of seating blocks around perimeter
        for bi in range(n_bays):
            ang = ((bi + 0.5) / n_bays) * math.tau
            bx = math.cos(ang) * sr_x
            by = math.sin(ang) * sr_y
            yaw = math.degrees(ang) + 90.0
            mat_c = M["marble"] if step_i % 2 == 0 else M["marble_warm"]
            add_box(root, f"CaveaStep_{step_i}_{bi}_Marble", (0.34, 0.14, 0.16), mat_c, loc=(bx, by, z_bot + 0.08), rot_deg=(0, 0, yaw), bevel_w=0.008)

    # Outer 3-Story + 4th Attic Travertine Arcade Facade (20 bays; south front cutaway after story 2!)
    for bi in range(n_bays):
        ang = ((bi + 0.5) / n_bays) * math.tau
        sin_a = math.sin(ang)  # -1 = south (-Y facing camera!), +1 = north (+Y back!)
        # Iconic Roman Colosseum broken facade: 4 stories on back/sides, 2 stories open on front!
        max_stories = 4 if sin_a > -0.15 else 2
        if abs(sin_a + 0.15) < 0.22:
            max_stories = 3

        # Pier stands on bay boundary
        ang_pier = (bi / n_bays) * math.tau
        px = math.cos(ang_pier) * rx
        py = math.sin(ang_pier) * ry
        yaw_p = math.degrees(ang_pier) + 90.0
        pier_h = max_stories * 0.36 + (0.14 if max_stories == 4 else 0.0)
        add_box(root, f"ColosseumPier_{bi}_Marble", (0.15, 0.20, pier_h), M["marble"], loc=(px, py, 0.12 + pier_h * 0.5), rot_deg=(0, 0, yaw_p), bevel_w=0.012)

        # Horizontal cornice ring + recessed dark arch bays per story
        bx = math.cos(ang) * rx
        by = math.sin(ang) * ry
        yaw_b = math.degrees(ang) + 90.0
        bay_w = 0.32
        for st_i in range(max_stories):
            sz = 0.12 + st_i * 0.36
            # Dark recessed arch void behind lintel
            add_box(root, f"ArchShadow_{bi}_{st_i}_Iron", (bay_w * 0.68, 0.11, 0.26), M["iron"], loc=(bx * 0.96, by * 0.96, sz + 0.14), rot_deg=(0, 0, yaw_b))
            # Carved stone arch crown / spandrel lintel above arch opening
            add_box(root, f"StoryCornice_{bi}_{st_i}_Marble", (bay_w * 1.15, 0.22, 0.095), M["marble_warm"], loc=(bx, by, sz + 0.32), rot_deg=(0, 0, yaw_b), bevel_w=0.01)

        # 4th Attic Story bronze velarium masts + imperial crimson banners!
        if max_stories == 4:
            mx = math.cos(ang) * (rx + 0.03)
            my = math.sin(ang) * (ry + 0.03)
            add_frustum(root, f"VelariumMast_{bi}_Gold", 0.022, 0.015, 0.42, 6, M["gold"], loc=(mx, my, 1.50))
            if bi % 3 == 0:
                add_box(root, f"ColosseumBanner_{bi}_Banner", (0.16, 0.03, 0.42), M["banner"], loc=(bx * 0.98, by * 0.98, 1.18), rot_deg=(0, 0, yaw_b))

    # Mini Triumphal Entrance Portico + Golden Roman Eagle facing South (-Y)
    add_box(root, "TriumphPillarL_Marble", (0.16, 0.18, 0.52), M["marble"], loc=(-0.22, -1.32, 0.38), bevel_w=0.01)
    add_box(root, "TriumphPillarR_Marble", (0.16, 0.18, 0.52), M["marble"], loc=(0.22, -1.32, 0.38), bevel_w=0.01)
    add_box(root, "TriumphAttic_Marble", (0.64, 0.24, 0.16), M["marble_warm"], loc=(0.0, -1.32, 0.68), bevel_w=0.012)
    add_ellipsoid(root, "TriumphEagle_Gold", (0.11, 0.06, 0.11), M["gold"], loc=(0.0, -1.32, 0.84))

    return root


# ==============================================================================
# 3. MEDIEVAL BOHEMIA — Gothic Karlstejn Castle Keep, Curtain Wall & Towers
# ==============================================================================

def build_landmark_stredovek(M: dict):
    root = bpy.data.objects.new("LandmarkStredovekRoot", None)
    bpy.context.scene.collection.objects.link(root)

    # Terraced Rocky Hilltop Crag
    add_frustum(root, "CastleCragBase_StoneDark", 1.60, 1.44, 0.36, 12, M["stone_dark"], loc=(0, 0, 0), bevel_w=0.025)
    add_frustum(root, "CastleCragUpper_Stone", 1.32, 1.16, 0.28, 10, M["stone"], loc=(0, 0, 0.34), bevel_w=0.02)

    # Outer Crenelated Curtain Wall & Battlement Merlons
    curtain_segs = [
        (0.0, 0.92, 1.85, 0.18, 0.0),    # North back wall
        (-0.92, 0.0, 0.18, 1.85, 0.0),   # West wall
        (0.92, 0.0, 0.18, 1.85, 0.0),    # East wall
        (-0.56, -0.92, 0.72, 0.18, 0.0), # Front-left wall
        (0.56, -0.92, 0.72, 0.18, 0.0),  # Front-right wall
    ]
    for idx, (wx, wy, sx, sy, rz) in enumerate(curtain_segs):
        add_box(root, f"CurtainWall_{idx}_Stone", (sx, sy, 0.56), M["stone"], loc=(wx, wy, 0.62), rot_deg=(0, 0, rz), bevel_w=0.012)
        # Carved battlements along wall tops
        steps = 4 if sx > 1.0 or sy > 1.0 else 2
        for mi in range(steps):
            frac = (mi + 0.5) / steps - 0.5
            mx = wx + (frac * (sx - 0.18) if sx > sy else 0.0)
            my = wy + (frac * (sy - 0.18) if sy > sx else 0.0)
            add_box(root, f"Merlon_{idx}_{mi}_Stone", (0.14, 0.14, 0.14), M["stone_dark"], loc=(mx, my, 0.96), bevel_w=0.008)

    # 4 Flanking Corner Cylindrical Watchtowers with Conical Slate/Crimson Roofs
    for idx, (tx, ty, h_t, mat_roof) in enumerate([
        (-0.92, -0.90, 0.95, M["roof"]),
        (0.92, -0.90, 0.95, M["roof"]),
        (-0.94, 0.90, 1.18, M["roof_slate"]),
        (0.94, 0.90, 1.18, M["roof_slate"]),
    ]):
        add_frustum(root, f"CornerTower_{idx}_Stone", 0.25, 0.22, h_t, 12, M["stone"], loc=(tx, ty, 0.36), bevel_w=0.01)
        add_frustum(root, f"CornerTowerCorbel_{idx}_Wood", 0.26, 0.24, 0.09, 12, M["wood"], loc=(tx, ty, 0.36 + h_t))
        add_frustum(root, f"CornerRoof_{idx}_Roof", 0.30, 0.01, 0.46, 12, mat_roof, loc=(tx, ty, 0.44 + h_t))
        add_frustum(root, f"CornerFinial_{idx}_Gold", 0.025, 0.004, 0.18, 6, M["gold"], loc=(tx, ty, 0.89 + h_t))

    # Front Barbican Gatehouse (-Y facing camera) with pointed timber gate & iron portcullis
    add_box(root, "BarbicanGatehouse_Stone", (0.56, 0.38, 0.88), M["stone"], loc=(0.0, -0.94, 0.80), bevel_w=0.015)
    add_box(root, "BarbicanRoof_Roof", (0.62, 0.44, 0.32), M["roof"], loc=(0.0, -0.94, 1.38), bevel_w=0.02)
    add_box(root, "BarbicanGateWood_Wood", (0.26, 0.08, 0.42), M["wood"], loc=(0.0, -1.11, 0.56))
    add_box(root, "BarbicanPortcullis_Iron", (0.28, 0.05, 0.18), M["iron"], loc=(0.0, -1.13, 0.72))

    # Imperial Gothic Palace Wing (mid-tier right)
    add_box(root, "ImperialPalace_Stone", (0.98, 0.62, 0.88), M["stone"], loc=(0.24, -0.06, 0.98), bevel_w=0.015)
    add_box(root, "PalaceRoofPitch_Roof", (1.06, 0.68, 0.46), M["roof_slate"], loc=(0.24, -0.06, 1.62), bevel_w=0.04)
    for wx_off in (-0.12, 0.22, 0.54):
        add_box(root, f"PalaceWin_{wx_off:.2f}_WindowGlow", (0.10, 0.04, 0.24), M["glow"], loc=(wx_off, -0.38, 1.04))

    # Towering Karlstejn Great Keep (Velka vez — back-left, rising to ~2.95)
    kx, ky = -0.26, 0.28
    add_box(root, "GreatKeepBase_Stone", (0.82, 0.78, 1.56), M["stone"], loc=(kx, ky, 1.38), bevel_w=0.02)
    # Corner stone buttresses on Great Keep
    for bx_s in (-1, 1):
        for by_s in (-1, 1):
            add_box(root, f"KeepButtress_{bx_s}_{by_s}_StoneDark", (0.16, 0.16, 1.48), M["stone_dark"], loc=(kx + bx_s * 0.40, ky + by_s * 0.38, 1.34), bevel_w=0.01)
    # Overhanging timber defensive hoardings / gallery + glowing lancet windows
    add_box(root, "KeepHoarding_Wood", (0.92, 0.88, 0.20), M["wood"], loc=(kx, ky, 2.22), bevel_w=0.012)
    for lx in (-0.42, -0.10):
        add_box(root, f"KeepLancetF_{lx:.2f}_WindowGlow", (0.09, 0.05, 0.30), M["glow"], loc=(lx, ky - 0.40, 1.78))
    # Steep hipped Gothic Keep Roof + Gold Ridge Crest + Two Royal Banners
    add_frustum(root, "KeepHipRoof_Roof", 0.68, 0.08, 0.76, 4, M["roof"], loc=(kx, ky, 2.32), rot_deg=(0, 0, 45), bevel_w=0.015)
    add_box(root, "KeepGoldCrest_Gold", (0.14, 0.14, 0.16), M["gold"], loc=(kx, ky, 3.08), rot_deg=(0, 0, 45))
    for rx_b, ry_b in ((kx - 0.36, ky - 0.36), (0.92, -0.90)):
        add_frustum(root, f"FlagPole_{rx_b:.1f}_Iron", 0.018, 0.015, 0.62, 6, M["iron"], loc=(rx_b, ry_b, 1.85 if rx_b < 0 else 1.45))
        add_box(root, f"RoyalBanner_{rx_b:.1f}_Banner", (0.28, 0.025, 0.16), M["banner"], loc=(rx_b + 0.14, ry_b, (2.36 if rx_b < 0 else 1.96)))

    return root


# ==============================================================================
# 4. AGE OF SAIL — Cliffside Pirate Bastion, Lighthouse & 3-Masted Galleon
# ==============================================================================

def build_landmark_objavy(M: dict):
    root = bpy.data.objects.new("LandmarkObjavyRoot", None)
    bpy.context.scene.collection.objects.link(root)

    # Sculpted Deep-Teal Harbor Bay Water Sheet filling right & front
    add_frustum(root, "CoveBayWater_Water", 1.62, 1.60, 0.08, 24, M["water"], loc=(0, 0, 0))

    # Rugged Rocky Headland in Back-Left (-X, +Y) supporting Star Bastion & Lighthouse
    add_frustum(root, "CliffHeadlandA_StoneDark", 0.96, 0.82, 0.48, 10, M["stone_dark"], loc=(-0.56, 0.42, 0.06), bevel_w=0.02)
    add_frustum(root, "CliffHeadlandB_StoneDark", 0.72, 0.58, 0.38, 9, M["stone_dark"], loc=(-0.82, -0.20, 0.06), bevel_w=0.02)

    # Coastal Pirate Star-Bastion Fort on Cliff
    add_box(root, "PirateBastionKeep_Stone", (0.98, 0.88, 0.52), M["stone"], loc=(-0.58, 0.38, 0.78), rot_deg=(0, 0, 14), bevel_w=0.015)
    for mx_i in range(4):
        add_box(root, f"BastionMerlon_{mx_i}_Stone", (0.14, 0.14, 0.14), M["stone_dark"], loc=(-0.94 + mx_i * 0.24, -0.02, 1.09), bevel_w=0.008)
    # 4 Iron Cannons protruding toward the bay!
    for ci, (cx, cy) in enumerate(((-0.22, -0.04), (-0.48, -0.10), (-0.06, 0.24), (-0.06, 0.52))):
        ang_c = -90.0 if ci < 2 else 0.0
        add_frustum(root, f"BastionCannon_{ci}_Iron", 0.036, 0.026, 0.26, 8, M["iron"], loc=(cx, cy, 0.92), rot_deg=(90, 0, ang_c))

    # Tall Whitewashed Coastal Lighthouse with Glowing Amber Beacon
    lx, ly = -0.84, 0.68
    add_frustum(root, "LighthouseTower_Marble", 0.24, 0.16, 1.24, 14, M["marble"], loc=(lx, ly, 0.96), bevel_w=0.01)
    add_frustum(root, "LighthouseGallery_Iron", 0.23, 0.23, 0.08, 14, M["iron"], loc=(lx, ly, 2.18))
    add_frustum(root, "LighthouseBeacon_WindowGlow", 0.15, 0.15, 0.24, 12, M["glow"], loc=(lx, ly, 2.26))
    add_frustum(root, "LighthouseCap_Roof", 0.22, 0.01, 0.26, 14, M["roof"], loc=(lx, ly, 2.50))

    # Timber Harbor Dock Jetty & Rum Barrels extending into cove
    add_box(root, "HarborPierDeck_Wood", (0.72, 0.28, 0.06), M["wood"], loc=(-0.38, -0.44, 0.26), rot_deg=(0, 0, -18), bevel_w=0.008)
    for pi in ((-0.65, -0.35), (-0.42, -0.42), (-0.18, -0.49)):
        add_frustum(root, f"PierPiling_{pi[0]:.1f}_Wood", 0.045, 0.040, 0.28, 8, M["wood"], loc=(pi[0], pi[1], 0.02))
    add_frustum(root, "PierBarrelA_Wood", 0.065, 0.065, 0.13, 10, M["wood"], loc=(-0.22, -0.48, 0.29))
    add_frustum(root, "PierBarrelB_Wood", 0.060, 0.060, 0.12, 10, M["wood"], loc=(-0.32, -0.40, 0.29))

    # HERO 3-MASTED PIRATE GALLEON ANCHORED IN BAY (front-right, angled 32 deg toward camera!)
    ship = bpy.data.objects.new("PirateGalleonGroup", None)
    bpy.context.scene.collection.objects.link(ship)
    ship.parent = root
    ship.location = (0.58, -0.26, 0.10)
    ship.rotation_euler = Euler((0, 0, math.radians(-32.0)), "XYZ")

    # Curved Wood Ship Hull + Raised Stern Castle + Deck Planks + Bowsprit
    add_ellipsoid(ship, "GalleonHullMain_Wood", (0.28, 0.72, 0.20), M["wood"], loc=(0, 0, 0.18), u_segs=20, v_segs=12)
    add_box(ship, "GalleonDeck_Wood", (0.44, 1.05, 0.06), M["wood"], loc=(0, 0.02, 0.34), bevel_w=0.015)
    add_box(ship, "GalleonSternCastle_Wood", (0.40, 0.34, 0.28), M["wood"], loc=(0, 0.44, 0.46), bevel_w=0.015)
    add_box(ship, "GalleonSternWindows_WindowGlow", (0.28, 0.04, 0.12), M["glow"], loc=(0, 0.62, 0.48))
    add_box(ship, "GalleonSternLantern_Gold", (0.06, 0.06, 0.09), M["gold"], loc=(0, 0.62, 0.64))
    add_frustum(ship, "GalleonBowsprit_Wood", 0.032, 0.014, 0.62, 8, M["wood"], loc=(0, -0.68, 0.42), rot_deg=(72, 0, 0))

    # 3 Masts, Yards, 6 Billowing Curved Canvas Sails & Corsair Banners
    for mid, (my, mh, sw_scale) in enumerate(((-0.34, 0.98, 0.85), (0.04, 1.24, 1.05), (0.40, 0.88, 0.75))):
        add_frustum(ship, f"GalleonMast_{mid}_Wood", 0.032, 0.018, mh, 8, M["wood"], loc=(0, my, 0.36))
        # Main Lower Sail + Upper Topsail (billowing forward along -Y!)
        for s_idx, (sz_off, sh, sw) in enumerate(((mh * 0.38, 0.38, 0.48 * sw_scale), (mh * 0.72, 0.28, 0.36 * sw_scale))):
            # Yard spar
            add_frustum(ship, f"GalleonYard_{mid}_{s_idx}_Wood", 0.016, 0.014, sw * 1.12, 6, M["wood"], loc=(0, my - 0.03, 0.36 + sz_off + sh * 0.48), rot_deg=(0, 90, 0))
            # Curved billowing canvas sail
            sail_pts = [
                (-sw * 0.5, my - 0.05, 0.36 + sz_off),
                (0.0, my - 0.14, 0.36 + sz_off),
                (sw * 0.5, my - 0.05, 0.36 + sz_off),
            ]
            # Tall curved sail ribbon made cleanly via thin box segments angled forward
            add_box(ship, f"GalleonSail_{mid}_{s_idx}L_Sail", (sw * 0.52, 0.03, sh), M["sail"], loc=(-sw * 0.24, my - 0.08, 0.36 + sz_off), rot_deg=(10, 0, -14), bevel_w=0.008)
            add_box(ship, f"GalleonSail_{mid}_{s_idx}R_Sail", (sw * 0.52, 0.03, sh), M["sail"], loc=(sw * 0.24, my - 0.08, 0.36 + sz_off), rot_deg=(10, 0, 14), bevel_w=0.008)
        # Corsair Crimson/Black Flag at Masthead
        add_box(ship, f"GalleonPennant_{mid}_Banner", (0.22, 0.02, 0.12), M["banner"], loc=(0.11, my, 0.36 + mh - 0.04))

    return root


# ==============================================================================
# 5. 1929 PROHIBITION CHICAGO — Art-Deco Skyscraper, Speakeasy & Water Tower
# ==============================================================================

def build_landmark_prohibicia(M: dict):
    root = bpy.data.objects.new("LandmarkProhibiciaRoot", None)
    bpy.context.scene.collection.objects.link(root)

    # Cobblestone / Asphalt City Corner Block Base fitted cleanly to stone map plinth
    add_box(root, "CityCornerBlock_StoneDark", (2.24, 2.08, 0.14), M["stone_dark"], loc=(0, 0, 0.07), bevel_w=0.015)

    # Stepped 1929 Art-Deco Chicago Skyscraper (center-back, rising to z=3.05)
    sx, sy = 0.16, 0.20
    # Tier 1 Base Hall (z=0.14..1.20)
    add_box(root, "DecoSkyTier1_StoneDeco", (1.20, 1.04, 1.06), M["deco_stone"], loc=(sx, sy, 0.67), bevel_w=0.015)
    # Tier 2 Setback Tower (z=1.20..2.06)
    add_box(root, "DecoSkyTier2_StoneDeco", (0.86, 0.76, 0.86), M["deco_stone"], loc=(sx, sy, 1.63), bevel_w=0.015)
    # Tier 3 Narrow Crown Tower (z=2.06..2.62)
    add_box(root, "DecoSkyTier3_StoneDeco", (0.54, 0.50, 0.56), M["deco_stone"], loc=(sx, sy, 2.34), bevel_w=0.012)
    # Gilded Art-Deco Stepped Crown & Spire
    add_box(root, "DecoCrownStepA_Gold", (0.40, 0.38, 0.16), M["gold"], loc=(sx, sy, 2.70), bevel_w=0.01)
    add_box(root, "DecoCrownLantern_WindowGlow", (0.26, 0.26, 0.16), M["glow"], loc=(sx, sy, 2.86))
    add_frustum(root, "DecoRadioSpire_Gold", 0.042, 0.005, 0.36, 8, M["gold"], loc=(sx, sy, 2.94))

    # Vertical Fluted Art-Deco Pilasters & Proud Glowing Amber Window Strips on ALL 3 Tiers
    for px_off in (-0.42, -0.14, 0.14, 0.42):
        add_box(root, f"DecoPilasterT1_{px_off:.2f}_Stone", (0.08, 1.10, 1.06), M["stone_dark"], loc=(sx + px_off, sy, 0.67), bevel_w=0.006)
    for wx_off in (-0.28, 0.0, 0.28):
        add_box(root, f"DecoWinStripF1_{wx_off:.2f}_WindowGlow", (0.10, 0.05, 0.80), M["glow"], loc=(sx + wx_off, sy - 0.535, 0.72))
        add_box(root, f"DecoWinStripB1_{wx_off:.2f}_WindowGlow", (0.10, 0.05, 0.80), M["glow"], loc=(sx + wx_off, sy + 0.535, 0.72))
    for wy_off in (-0.26, 0.0, 0.26):
        add_box(root, f"DecoWinStripR1_{wy_off:.2f}_WindowGlow", (0.05, 0.10, 0.80), M["glow"], loc=(sx + 0.615, sy + wy_off, 0.72))
    for wx_off in (-0.22, 0.0, 0.22):
        add_box(root, f"DecoWinStripF2_{wx_off:.2f}_WindowGlow", (0.09, 0.05, 0.68), M["glow"], loc=(sx + wx_off, sy - 0.395, 1.64))
        add_box(root, f"DecoWinStripE2_{wx_off:.2f}_WindowGlow", (0.05, 0.09, 0.68), M["glow"], loc=(sx + 0.445, sy + wx_off, 1.64))
        add_box(root, f"DecoWinStripS2_{wx_off:.2f}_WindowGlow", (0.05, 0.09, 0.68), M["glow"], loc=(sx - 0.445, sy + wx_off, 1.64))
    for wx_off in (-0.12, 0.12):
        add_box(root, f"DecoWinStripF3_{wx_off:.2f}_WindowGlow", (0.08, 0.05, 0.40), M["glow"], loc=(sx + wx_off, sy - 0.265, 2.34))
        add_box(root, f"DecoWinStripE3_{wx_off:.2f}_WindowGlow", (0.05, 0.08, 0.40), M["glow"], loc=(sx + 0.285, sy + wx_off, 2.34))

    # 1929 Red-Brick Jazz Speakeasy Storefront (front-left corner facing -Y!)
    bx, by = -0.48, -0.50
    add_box(root, "SpeakeasyBrickHall_Brick", (0.94, 0.70, 0.80), M["brick"], loc=(bx, by, 0.54), bevel_w=0.012)
    add_box(root, "SpeakeasyCornice_StoneDark", (1.00, 0.76, 0.08), M["stone_dark"], loc=(bx, by, 0.96), bevel_w=0.01)
    # Ornate Illuminated Gold Marquee Canopy protruding toward street
    add_box(root, "SpeakeasyMarqueeFrame_Gold", (0.64, 0.32, 0.14), M["gold"], loc=(bx, by - 0.46, 0.60), bevel_w=0.01)
    add_box(root, "SpeakeasyMarqueeGlowF_WindowGlow", (0.56, 0.04, 0.08), M["glow"], loc=(bx, by - 0.63, 0.60))
    add_box(root, "SpeakeasyMarqueeGlowR_WindowGlow", (0.04, 0.24, 0.08), M["glow"], loc=(bx + 0.33, by - 0.46, 0.60))
    add_box(root, "SpeakeasyDoors_Wood", (0.28, 0.06, 0.36), M["wood"], loc=(bx, by - 0.37, 0.32))
    for sw_x in (-0.30, 0.30):
        add_box(root, f"SpeakeasyWin_{sw_x:.2f}_WindowGlow", (0.14, 0.05, 0.22), M["glow"], loc=(bx + sw_x, by - 0.365, 0.74))

    # Exterior Wrought-Iron Fire Escape on Speakeasy West Wall
    for fy in (0.46, 0.76):
        add_box(root, f"FireEscapeBalcony_{fy:.2f}_Iron", (0.18, 0.42, 0.04), M["iron"], loc=(bx - 0.52, by, fy))
    add_box(root, "FireEscapeStair_Iron", (0.08, 0.40, 0.03), M["iron"], loc=(bx - 0.52, by, 0.61), rot_deg=(42, 0, 0))

    # Iconic Wooden Chicago Rooftop Water Tower perched on Setback Terrace
    wx, wy = -0.32, 0.14
    for lx_off, ly_off in ((-0.09, -0.09), (0.09, -0.09), (-0.09, 0.09), (0.09, 0.09)):
        add_frustum(root, f"WaterTowerLeg_{lx_off:.1f}_{ly_off:.1f}_Iron", 0.016, 0.014, 0.24, 6, M["iron"], loc=(wx + lx_off, wy + ly_off, 1.20))
    add_frustum(root, "WaterTowerTank_Wood", 0.15, 0.15, 0.26, 12, M["wood"], loc=(wx, wy, 1.42), bevel_w=0.008)
    add_frustum(root, "WaterTowerRoof_RoofSlate", 0.18, 0.006, 0.15, 12, M["roof_slate"], loc=(wx, wy, 1.68))

    # Two Vintage Streetlamps along front curb
    for sl_x in (-0.92, 0.66):
        add_frustum(root, f"StreetLampPost_{sl_x:.1f}_Iron", 0.022, 0.016, 0.52, 8, M["iron"], loc=(sl_x, -0.92, 0.14))
        add_ellipsoid(root, f"StreetLampGlobe_{sl_x:.1f}_WindowGlow", (0.045, 0.045, 0.055), M["glow"], loc=(sl_x, -0.92, 0.68))

    return root


def export_landmark(root, filepath: pathlib.Path):
    bpy.ops.object.select_all(action="DESELECT")
    root.select_set(True)
    for ch in root.children_recursive:
        ch.select_set(True)
    bpy.context.view_layer.objects.active = root
    filepath.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(filepath),
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_yup=True,
        export_normals=True,
        export_materials="EXPORT",
    )
    sz_kb = filepath.stat().st_size / 1024.0 if filepath.exists() else 0.0
    print(f"[MAP_LANDMARK_EXPORTED] {filepath.name} ({sz_kb:.1f} KB, parts={len(list(root.children_recursive))})")


def main():
    builders = [
        ("landmark_antika.glb", build_landmark_antika),
        ("landmark_rim.glb", build_landmark_rim),
        ("landmark_stredovek.glb", build_landmark_stredovek),
        ("landmark_objavy.glb", build_landmark_objavy),
        ("landmark_prohibicia.glb", build_landmark_prohibicia),
    ]
    for fname, fn in builders:
        reset_scene()
        M = get_mats()
        root = fn(M)
        export_landmark(root, OUT_DIR / fname)
    print("[E4_BLENDER_LANDMARKS_ALL_DONE]")


if __name__ == "__main__":
    main()
