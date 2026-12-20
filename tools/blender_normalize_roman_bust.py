#!/usr/bin/env python3
"""Normalize Krea-generated Roman opponent GLB busts to match prv_steppe_scout.glb:
- Origin at bottom-center of waist cut (min Z = 0, centered X/Y)
- Height normalized to 0.88 units (matching prv_steppe_scout.glb exactly)
- Clean TorsoPivot / HeadPivot / ArmLPivot / ArmRPivot hierarchy for BattleTable3D animations
- Preserves embedded PBR textures verbatim
- Renders quick front + 3/4 preview PNGs into scratch for visual inspection.

Usage:
  blender --background --python blender_normalize_roman_bust.py -- <in_glb> <out_glb> <preview_png> [rotate_z_deg]
"""
from __future__ import annotations

import math
import os
import sys
import bpy
from mathutils import Vector, Euler

argv = sys.argv
if "--" in argv:
    args = argv[argv.index("--") + 1:]
else:
    args = []

if len(args) < 3:
    raise SystemExit("Usage: blender --background --python blender_normalize_roman_bust.py -- <in_glb> <out_glb> <preview_png> [rotate_z_deg]")

in_glb, out_glb, preview_png = args[0], args[1], args[2]
rot_z_deg = float(args[3]) if len(args) >= 4 else 0.0
TARGET_HEIGHT = 0.88

os.makedirs(os.path.dirname(os.path.abspath(out_glb)), exist_ok=True)
os.makedirs(os.path.dirname(os.path.abspath(preview_png)), exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=in_glb)

meshes = [o for o in bpy.data.objects if o.type == "MESH"]
if not meshes:
    raise SystemExit(f"ERROR: No mesh objects found in {in_glb}")

# Compute combined world bbox
bpy.context.view_layer.update()
def get_bbox(objs):
    pts = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
    bmin = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    bmax = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return bmin, bmax

# Create temporary transform root to apply optional yaw + uniform scale + bottom-center grounding
tmp_root = bpy.data.objects.new("NormalizeRoot", None)
bpy.context.collection.objects.link(tmp_root)
for o in list(bpy.data.objects):
    if o != tmp_root and o.parent is None:
        o.parent = tmp_root

if abs(rot_z_deg) > 0.01:
    tmp_root.rotation_euler = Euler((0.0, 0.0, math.radians(rot_z_deg)), "XYZ")
    bpy.context.view_layer.update()

bmin, bmax = get_bbox(meshes)
size = bmax - bmin
h = max(0.001, size.z)
sc = TARGET_HEIGHT / h
tmp_root.scale = (sc, sc, sc)
bpy.context.view_layer.update()

bmin2, bmax2 = get_bbox(meshes)
cx = (bmin2.x + bmax2.x) * 0.5
cy = (bmin2.y + bmax2.y) * 0.5
tmp_root.location = (-cx, -cy, -bmin2.z)
bpy.context.view_layer.update()

# Build canonical BattleTable3D rig hierarchy matching prv_steppe_scout.glb
torso = bpy.data.objects.new("TorsoPivot", None)
bpy.context.collection.objects.link(torso)
torso.location = (0.0, 0.0, 0.0)

head = bpy.data.objects.new("HeadPivot", None)
bpy.context.collection.objects.link(head)
head.parent = torso
head.location = (0.0, 0.0, 0.563)

arm_l = bpy.data.objects.new("ArmLPivot", None)
bpy.context.collection.objects.link(arm_l)
arm_l.parent = torso
arm_l.location = (-0.24, 0.0, 0.44)

arm_r = bpy.data.objects.new("ArmRPivot", None)
bpy.context.collection.objects.link(arm_r)
arm_r.parent = torso
arm_r.location = (0.24, 0.0, 0.44)

# Bake world transform onto meshes, decimate heavy TRELLIS meshes to ~18k polys matching prv_steppe_scout.glb, and reparent under TorsoPivot
TARGET_POLYS = 18000
total_polys = sum(len(m.data.polygons) for m in meshes)
for m in meshes:
    mw = m.matrix_world.copy()
    m.parent = torso
    m.matrix_world = mw
    mp = len(m.data.polygons)
    if total_polys > TARGET_POLYS * 1.35 and mp > 500:
        ratio = max(0.015, min(1.0, (TARGET_POLYS * (mp / max(1, total_polys))) / mp))
        mod = m.modifiers.new(name="GameBudgetDecimate", type="DECIMATE")
        mod.decimate_type = "COLLAPSE"
        mod.ratio = ratio
        mod.use_collapse_triangulate = True
        bpy.ops.object.select_all(action="DESELECT")
        m.select_set(True)
        bpy.context.view_layer.objects.active = m
        bpy.ops.object.modifier_apply(modifier=mod.name)

# Remove old empty root
bpy.data.objects.remove(tmp_root, do_unlink=True)
bpy.context.view_layer.update()

bmin_f, bmax_f = get_bbox(meshes)
print(f"NORMALIZED {os.path.basename(out_glb)} BBOX_MIN={tuple(round(v, 3) for v in bmin_f)} BBOX_MAX={tuple(round(v, 3) for v in bmax_f)}")
print(f"POLY_COUNT={sum(len(m.data.polygons) for m in meshes)} VERTS={sum(len(m.data.vertices) for m in meshes)}")

# Export GLB preserving embedded PBR materials/textures
bpy.ops.export_scene.gltf(
    filepath=out_glb,
    export_format="GLB",
    export_yup=True,
    export_materials="EXPORT",
)
print(f"EXPORTED {out_glb}")

# Render front-3/4 verification preview (Blender -Y is front facing +Z in Godot)
scene = bpy.context.scene
scene.render.engine = "BLENDER_WORKBENCH"
scene.render.resolution_x = 640
scene.render.resolution_y = 640
scene.display.shading.light = "STUDIO"
scene.display.shading.color_type = "TEXTURE"
scene.world = bpy.data.worlds.new("PrevWorld")
scene.world.color = (0.86, 0.82, 0.74)

cam_data = bpy.data.cameras.new("Cam")
cam = bpy.data.objects.new("Cam", cam_data)
bpy.context.collection.objects.link(cam)
cam.location = (0.52, -1.62, 0.56)
direction = Vector((0.0, 0.0, 0.44)) - cam.location
cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
scene.camera = cam

scene.render.filepath = preview_png
bpy.ops.render.render(write_still=True)
print(f"PREVIEW {preview_png}")
