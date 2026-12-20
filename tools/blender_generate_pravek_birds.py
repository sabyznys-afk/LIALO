#!/usr/bin/env python3
"""Generate 2 distinct stylized low-poly ambient 3D birds for Prehistoric Ukraine (0 CU, Blender 5.3).
Exports clean GLBs with separate WingL and WingR child objects pivoted at shoulder sockets
so CampaignAmbientWildlife.step() animates natural wing flapping in Godot 4.7.2:
  - D:/downpour-godot/assets/models/wildlife/prv_steppe_hawk.glb
  - D:/downpour-godot/assets/models/wildlife/prv_woodland_bird.glb
Also renders quick preview PNGs into artifacts scratch for visual inspection.
"""
from __future__ import annotations

import math
import os
import bpy
import bmesh
from mathutils import Vector, Euler

OUT_DIR = r"D:\downpour-godot\assets\models\wildlife"
PREVIEW_DIR = r"C:\Users\arnos\.gemini\antigravity\brain\e3dfb270-f68e-4a1b-aeca-9d44247783f1\scratch\bird_previews"
os.makedirs(OUT_DIR, exist_ok=True)
os.makedirs(PREVIEW_DIR, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name: str, rgba: tuple[float, float, float, float], roughness: float = 0.88):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    mat.diffuse_color = rgba
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = rgba
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = 0.0
    return mat


def create_mesh_obj(name: str, verts: list, faces: list, mat, parent=None, location=(0, 0, 0)):
    mesh = bpy.data.meshes.new(name + "_Mesh")
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    # Clean flat/slightly faceted stylized low-poly look with outward normals
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    for p in mesh.polygons:
        p.use_smooth = False
    obj = bpy.data.objects.new(name, mesh)
    obj.data.materials.append(mat)
    bpy.context.collection.objects.link(obj)
    obj.location = location
    if parent is not None:
        obj.parent = parent
    return obj


def build_ring_tube(rings: list[list[tuple[float, float, float]]], cap_start=True, cap_end=True):
    """Build closed quad tube from list of cross-section rings (same vertex count per ring)."""
    verts = []
    faces = []
    n = len(rings[0])
    for r in rings:
        verts.extend(r)
    for ri in range(len(rings) - 1):
        a0 = ri * n
        b0 = (ri + 1) * n
        for k in range(n):
            kn = (k + 1) % n
            faces.append((a0 + k, a0 + kn, b0 + kn, b0 + k))
    if cap_start:
        c = tuple(sum(p[i] for p in rings[0]) / n for i in range(3))
        ci = len(verts)
        verts.append(c)
        for k in range(n):
            kn = (k + 1) % n
            faces.append((ci, kn, k))
    if cap_end:
        last = rings[-1]
        c = tuple(sum(p[i] for p in last) / n for i in range(3))
        ci = len(verts)
        verts.append(c)
        base = (len(rings) - 1) * n
        for k in range(n):
            kn = (k + 1) % n
            faces.append((ci, base + k, base + kn))
    return verts, faces


def oval_ring(y: float, z_off: float, rx: float, rz: float, segs: int = 8):
    pts = []
    for k in range(segs):
        a = k * (2.0 * math.pi / segs)
        pts.append((math.cos(a) * rx, y, z_off + math.sin(a) * rz))
    return pts


def build_wing(name: str, side: float, spans: list[tuple[float, float, float, float, float]], mat_main, mat_tip, parent):
    """Build stylized cambered tapered feathered wing extending along X * side.
    spans: list of (x_abs, y_lead, y_trail, z_mid, thickness)
    Pivot is cleanly at shoulder (0, 0, 0) relative to WingL/WingR parent!
    """
    pivot = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(pivot)
    pivot.parent = parent
    pivot.location = (0.045 * side, 0.04, 0.025)

    def make_section(x_abs, yl, yt, zm, th):
        x = x_abs * side
        ym = yl * 0.62 + yt * 0.38
        return [
            (x, yl, zm + th * 0.15),       # leading edge
            (x, ym, zm + th * 0.68),       # upper camber
            (x, yt, zm - th * 0.05),       # trailing edge
            (x, ym, zm - th * 0.32),       # lower camber
        ]

    # Inner wing + outer feathered primary section
    split = max(2, len(spans) - 2)
    inner_rings = [make_section(*s) for s in spans[:split + 1]]
    v_in, f_in = build_ring_tube(inner_rings, cap_start=True, cap_end=True)
    create_mesh_obj(name + "_Inner", v_in, f_in, mat_main, parent=pivot)

    outer_rings = [make_section(*s) for s in spans[split:]]
    v_out, f_out = build_ring_tube(outer_rings, cap_start=True, cap_end=True)
    create_mesh_obj(name + "_Primaries", v_out, f_out, mat_tip, parent=pivot)

    # Distinct splayed primary feather tips overlapping seamlessly into wingtip (no floating gaps!)
    tip_x, tip_yl, tip_yt, tip_z, tip_th = spans[-1]
    for fi in range(3):
        t = fi / 2.0
        fy0 = tip_yl * (1.0 - t) + tip_yt * t
        flen = (0.145 - fi * 0.028) if tip_x > 0.45 else (0.095 - fi * 0.022)
        fx_base = (tip_x - 0.05) * side
        fx_end = (tip_x + flen) * side
        fy_end = fy0 - 0.02 - fi * 0.045
        fw = 0.032 if tip_x > 0.45 else 0.024
        fv = [
            (fx_base, fy0 + fw, tip_z + 0.008),
            (fx_base, fy0 - fw, tip_z - 0.004),
            (fx_end, fy_end - fw * 0.25, tip_z + 0.003),
            (fx_end, fy_end + fw * 0.25, tip_z + 0.012),
            (fx_base, fy0, tip_z - 0.012),
        ]
        ff = [(0, 1, 2, 3), (0, 4, 1), (1, 4, 2), (2, 4, 3), (3, 4, 0)]
        create_mesh_obj(f"{name}_Feather_{fi}", fv, ff, mat_tip, parent=pivot)

    return pivot


def build_steppe_hawk():
    """Broad-winged Ukrainian steppe hawk/eagle (~1.38 m wingspan)."""
    clear_scene()
    root = bpy.data.objects.new("SteppeHawk", None)
    bpy.context.collection.objects.link(root)

    # In Blender +Y is forward; glTF export maps Blender +Y -> Godot -Z (facing forward smoothly).
    # We'll export with export_yup=True and orient bird along +Z in Godot via rotation.
    m_body = make_mat("Hawk_Umber", (0.24, 0.16, 0.10, 1.0), 0.88)
    m_chest = make_mat("Hawk_Ochre", (0.50, 0.37, 0.22, 1.0), 0.86)
    m_tip = make_mat("Hawk_DarkTip", (0.11, 0.08, 0.06, 1.0), 0.90)
    m_beak = make_mat("Hawk_BeakGold", (0.78, 0.58, 0.16, 1.0), 0.55)

    # Sleek raptor torso & head (facing +Y in Blender -> -Z in Godot; we'll verify facing!)
    rings = [
        oval_ring(-0.26, 0.01, 0.032, 0.028, 8),   # tail root
        oval_ring(-0.14, 0.00, 0.068, 0.056, 8),   # rear belly
        oval_ring(0.02, 0.01, 0.095, 0.078, 8),    # broad chest
        oval_ring(0.16, 0.03, 0.076, 0.062, 8),    # shoulders/neck
        oval_ring(0.26, 0.05, 0.054, 0.050, 8),    # head
        oval_ring(0.32, 0.045, 0.036, 0.032, 8),   # forehead
    ]
    vb, fb = build_ring_tube(rings, True, True)
    create_mesh_obj("HawkBody", vb, fb, m_body, parent=root)

    # Lighter cream-ochre chest keel for readable silhouette contrast
    crings = [
        oval_ring(-0.08, -0.022, 0.052, 0.036, 6),
        oval_ring(0.05, -0.028, 0.072, 0.044, 6),
        oval_ring(0.17, -0.008, 0.046, 0.032, 6),
    ]
    vc, fc = build_ring_tube(crings, True, True)
    create_mesh_obj("HawkChest", vc, fc, m_chest, parent=root)

    # Hooked raptor beak
    bverts = [
        (-0.020, 0.31, 0.058), (0.020, 0.31, 0.058), (0.020, 0.31, 0.032), (-0.020, 0.31, 0.032),
        (0.0, 0.385, 0.038), (0.0, 0.402, 0.018),
    ]
    bfaces = [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4), (4, 2, 5), (4, 5, 3), (2, 3, 5)]
    create_mesh_obj("HawkBeak", bverts, bfaces, m_beak, parent=root)

    # Broad fanned raptor tail
    tverts = [
        (-0.038, -0.24, 0.016), (0.038, -0.24, 0.016), (0.034, -0.24, -0.004), (-0.034, -0.24, -0.004),
        (-0.145, -0.45, 0.022), (0.145, -0.45, 0.022), (0.132, -0.45, 0.008), (-0.132, -0.45, 0.008),
        (0.0, -0.485, 0.026), (0.0, -0.485, 0.012),
    ]
    tfaces = [
        (0, 1, 5, 8), (0, 8, 4), (3, 9, 6, 2), (3, 7, 9),
        (0, 4, 7, 3), (1, 2, 6, 5), (4, 8, 9, 7), (8, 5, 6, 9),
    ]
    create_mesh_obj("HawkTail", tverts, tfaces, m_chest, parent=root)

    # Broad soaring steppe hawk wings (swept & tapered, wingspan ~1.40 m with splayed primaries)
    hawk_spans = [
        (0.00, 0.14, -0.08, 0.01, 0.042),
        (0.18, 0.16, -0.10, 0.03, 0.036),
        (0.38, 0.12, -0.14, 0.045, 0.026),
        (0.56, 0.04, -0.15, 0.055, 0.016),
    ]
    build_wing("WingL", -1.0, hawk_spans, m_body, m_tip, root)
    build_wing("WingR", 1.0, hawk_spans, m_body, m_tip, root)

    out_path = os.path.join(OUT_DIR, "prv_steppe_hawk.glb")
    bpy.ops.export_scene.gltf(filepath=out_path, export_format="GLB", export_yup=True)
    render_preview("prv_steppe_hawk.png")
    print(f"EXPORTED {out_path}")


def build_woodland_bird():
    """Agile prehistoric woodland bird/jay (~0.80 m wingspan, sleek body, forked tail)."""
    clear_scene()
    root = bpy.data.objects.new("WoodlandBird", None)
    bpy.context.collection.objects.link(root)

    m_slate = make_mat("WoodBird_Slate", (0.16, 0.18, 0.22, 1.0), 0.86)
    m_russet = make_mat("WoodBird_Russet", (0.48, 0.27, 0.15, 1.0), 0.85)
    m_ivory = make_mat("WoodBird_WingBar", (0.76, 0.72, 0.62, 1.0), 0.84)
    m_beak = make_mat("WoodBird_Beak", (0.22, 0.20, 0.18, 1.0), 0.62)

    # Slimmer, agile body with distinct crest
    rings = [
        oval_ring(-0.18, 0.01, 0.022, 0.020, 8),
        oval_ring(-0.08, 0.00, 0.046, 0.042, 8),
        oval_ring(0.03, 0.01, 0.056, 0.052, 8),
        oval_ring(0.12, 0.03, 0.042, 0.040, 8),
        oval_ring(0.19, 0.055, 0.036, 0.036, 8),
        oval_ring(0.235, 0.05, 0.022, 0.022, 8),
    ]
    vb, fb = build_ring_tube(rings, True, True)
    create_mesh_obj("WoodBirdBody", vb, fb, m_slate, parent=root)

    # Russet woodland breast
    brings = [
        oval_ring(-0.04, -0.018, 0.036, 0.028, 6),
        oval_ring(0.06, -0.022, 0.044, 0.032, 6),
        oval_ring(0.13, -0.004, 0.030, 0.022, 6),
    ]
    vbr, fbr = build_ring_tube(brings, True, True)
    create_mesh_obj("WoodBirdBreast", vbr, fbr, m_russet, parent=root)

    # Sharp slender beak
    bverts = [
        (-0.012, 0.225, 0.058), (0.012, 0.225, 0.058), (0.012, 0.225, 0.042), (-0.012, 0.225, 0.042),
        (0.0, 0.305, 0.048),
    ]
    bfaces = [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)]
    create_mesh_obj("WoodBirdBeak", bverts, bfaces, m_beak, parent=root)

    # Long forked woodland tail (completely different silhouette from broad hawk fan!)
    tverts = [
        (-0.022, -0.17, 0.016), (0.022, -0.17, 0.016), (0.018, -0.17, 0.002), (-0.018, -0.17, 0.002),
        (-0.075, -0.40, 0.020), (-0.024, -0.35, 0.018),
        (0.0, -0.28, 0.016),
        (0.024, -0.35, 0.018), (0.075, -0.40, 0.020),
        (-0.068, -0.40, 0.008), (0.068, -0.40, 0.008), (0.0, -0.28, 0.004),
    ]
    tfaces = [
        (0, 6, 5, 4), (0, 1, 6), (1, 8, 7, 6),
        (3, 9, 11), (3, 11, 2), (2, 11, 10),
        (0, 4, 9, 3), (1, 2, 10, 8),
        (4, 5, 6, 11, 9), (6, 7, 8, 10, 11),
    ]
    create_mesh_obj("WoodBirdTail", tverts, tfaces, m_slate, parent=root)

    # Compact swept woodland wings with pale ivory wing-bar contrast
    bird_spans = [
        (0.00, 0.08, -0.05, 0.01, 0.028),
        (0.11, 0.10, -0.07, 0.025, 0.024),
        (0.24, 0.06, -0.10, 0.035, 0.018),
        (0.35, 0.00, -0.12, 0.025, 0.012),
    ]
    build_wing("WingL", -1.0, bird_spans, m_slate, m_ivory, root)
    build_wing("WingR", 1.0, bird_spans, m_slate, m_ivory, root)

    out_path = os.path.join(OUT_DIR, "prv_woodland_bird.glb")
    bpy.ops.export_scene.gltf(filepath=out_path, export_format="GLB", export_yup=True)
    render_preview("prv_woodland_bird.png")
    print(f"EXPORTED {out_path}")


def render_preview(filename: str):
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.render.resolution_x = 640
    scene.render.resolution_y = 480
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.world = bpy.data.worlds.new("PrevWorld")
    scene.world.color = (0.86, 0.82, 0.74)

    cam_data = bpy.data.cameras.new("Cam")
    cam = bpy.data.objects.new("Cam", cam_data)
    bpy.context.collection.objects.link(cam)
    cam.location = (0.95, -0.85, 0.90)
    direction = Vector((0.0, -0.04, 0.0)) - cam.location
    cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam

    scene.render.filepath = os.path.join(PREVIEW_DIR, filename)
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    build_steppe_hawk()
    build_woodland_bird()
    print("DONE_PRAVEK_BIRDS")
