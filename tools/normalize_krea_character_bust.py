#!/usr/bin/env python3
"""Unified Blender 5.3 Krea-3D Character Bust Normalizer for LIALO Milestone 2.

Unifies build_prehistoric_opponents.py and blender_normalize_roman_bust.py into a single
deterministic CLI tool matching the Prehistoric Ukraine visual quality benchmark:
  - Origin centered X/Y, bottom-center grounded (min Z = 0)
  - Height normalized to --height (default 0.88m, bosses 0.92-0.96m)
  - UV-delimited decimation down to --max-tris (default 18000) preserving baked texture islands
  - Embedded PBR textures downscaled cleanly to --max-tex (default 1024px)
  - Material roughness clamped >= 0.74, metallic <= 0.22 (matte candlelight woodcut/gouache read)
  - Canonical BattleTable3D rig hierarchy: TorsoPivot -> HeadPivot, ArmLPivot, ArmRPivot
  - Exports GLB (export_yup=True, export_materials="EXPORT")
  - Renders 640x640 front-3/4 Workbench preview PNG for immediate visual inspection

Usage:
  blender --background --python tools/normalize_krea_character_bust.py -- \
    --in raw.glb --out assets/models/opponents/char_id.glb --preview prev.png \
    [--height 0.88] [--max-tris 18000] [--max-tex 1024] [--rot-z 0]
"""
from __future__ import annotations

import argparse
import json
import math
import os
import sys

import bpy
from mathutils import Euler, Vector


def parse_args() -> argparse.Namespace:
    argv = sys.argv
    if "--" in argv:
        argv = argv[argv.index("--") + 1:]
    else:
        argv = []
    ap = argparse.ArgumentParser(description="Normalize Krea-3D GLB bust to LIALO benchmark.")
    ap.add_argument("--in", dest="in_glb", required=True, help="Input raw GLB path")
    ap.add_argument("--out", dest="out_glb", required=True, help="Output normalized GLB path")
    ap.add_argument("--preview", dest="preview_png", required=True, help="Output 640x640 preview PNG path")
    ap.add_argument("--height", type=float, default=0.88, help="Target bust height in meters")
    ap.add_argument("--max-tris", type=int, default=18000, help="Target max polygon/triangle count")
    ap.add_argument("--max-tex", type=int, default=1024, help="Max embedded texture dimension")
    ap.add_argument("--rot-z", type=float, default=0.0, help="Optional Z rotation in degrees (face Blender -Y -> Godot +Z)")
    ap.add_argument("--keep-largest-island", action="store_true", help="Drop disconnected floating debris / mini-bases")
    ap.add_argument("--crop-z-frac", type=float, default=0.0, help="Optional fraction of height to clip off bottom (0.0-0.45)")
    ap.add_argument("--meta", dest="meta_json", default="", help="Optional JSON metrics output path")
    return ap.parse_args(argv)


def get_bbox(objs):
    pts = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
    bmin = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    bmax = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return bmin, bmax


def main() -> None:
    args = parse_args()
    in_glb = os.path.abspath(args.in_glb)
    out_glb = os.path.abspath(args.out_glb)
    preview_png = os.path.abspath(args.preview_png)

    os.makedirs(os.path.dirname(out_glb), exist_ok=True)
    os.makedirs(os.path.dirname(preview_png), exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=in_glb)

    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    if not meshes:
        raise SystemExit(f"ERROR: No mesh objects found in {in_glb}")

    bpy.context.view_layer.update()

    # Optional orientation rotation, scale, and bottom-center grounding via temp root
    tmp_root = bpy.data.objects.new("NormalizeRoot", None)
    bpy.context.collection.objects.link(tmp_root)
    for o in list(bpy.data.objects):
        if o != tmp_root and o.parent is None:
            o.parent = tmp_root

    if abs(args.rot_z) > 0.01:
        tmp_root.rotation_euler = Euler((0.0, 0.0, math.radians(args.rot_z)), "XYZ")
        bpy.context.view_layer.update()

    # Optional: strip disconnected floating debris / base slabs (keeps largest vertex-count island)
    if args.keep_largest_island:
        import bmesh
        for m in meshes:
            bm = bmesh.new()
            bm.from_mesh(m.data)
            bm.verts.ensure_lookup_table()
            visited = set()
            islands = []
            for v in bm.verts:
                if v.index in visited:
                    continue
                comp = []
                stack = [v]
                visited.add(v.index)
                while stack:
                    cur = stack.pop()
                    comp.append(cur)
                    for e in cur.link_edges:
                        o = e.other_vert(cur)
                        if o.index not in visited:
                            visited.add(o.index)
                            stack.append(o)
                islands.append(comp)
            if len(islands) > 1:
                islands.sort(key=len, reverse=True)
                keep_set = set(v.index for v in islands[0])
                drop_verts = [v for v in bm.verts if v.index not in keep_set]
                bmesh.ops.delete(bm, geom=drop_verts, context="VERTS")
                bm.to_mesh(m.data)
                m.data.update()
            bm.free()
        bpy.context.view_layer.update()

    # Optional: clip bottom fraction (e.g., unwanted pedestal or floating tray)
    if args.crop_z_frac > 0.001:
        import bmesh
        cmin, cmax = get_bbox(meshes)
        z_cut = cmin.z + (cmax.z - cmin.z) * args.crop_z_frac
        for m in meshes:
            inv_mw = m.matrix_world.inverted()
            bm = bmesh.new()
            bm.from_mesh(m.data)
            drop_v = [v for v in bm.verts if (m.matrix_world @ v.co).z < z_cut]
            if drop_v:
                bmesh.ops.delete(bm, geom=drop_v, context="VERTS")
                bm.to_mesh(m.data)
                m.data.update()
            bm.free()
        bpy.context.view_layer.update()

    bmin, bmax = get_bbox(meshes)
    cur_h = max(0.001, bmax.z - bmin.z)
    sc = args.height / cur_h
    tmp_root.scale = (sc, sc, sc)
    bpy.context.view_layer.update()

    bmin2, bmax2 = get_bbox(meshes)
    cx = (bmin2.x + bmax2.x) * 0.5
    cy = (bmin2.y + bmax2.y) * 0.5
    tmp_root.location = (-cx, -cy, -bmin2.z)
    bpy.context.view_layer.update()

    # Canonical BattleTable3D rig hierarchy matching prv_steppe_scout.glb
    torso = bpy.data.objects.new("TorsoPivot", None)
    bpy.context.collection.objects.link(torso)
    torso.location = (0.0, 0.0, 0.0)

    head = bpy.data.objects.new("HeadPivot", None)
    bpy.context.collection.objects.link(head)
    head.parent = torso
    head.location = (0.0, 0.0, args.height * 0.64)

    arm_l = bpy.data.objects.new("ArmLPivot", None)
    bpy.context.collection.objects.link(arm_l)
    arm_l.parent = torso
    arm_l.location = (-0.24, 0.0, args.height * 0.50)

    arm_r = bpy.data.objects.new("ArmRPivot", None)
    bpy.context.collection.objects.link(arm_r)
    arm_r.parent = torso
    arm_r.location = (0.24, 0.0, args.height * 0.50)

    raw_tris = sum(len(m.data.polygons) for m in meshes)
    for m in meshes:
        mw = m.matrix_world.copy()
        m.parent = torso
        m.matrix_world = mw

    bpy.data.objects.remove(tmp_root, do_unlink=True)
    bpy.context.view_layer.update()

    # Apply transforms cleanly before decimation
    bpy.ops.object.select_all(action="DESELECT")
    for m in meshes:
        m.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    # UV-delimited decimation down to --max-tris
    total_tris = sum(len(m.data.polygons) for m in meshes)
    if total_tris > args.max_tris * 1.15:
        ratio = max(0.012, float(args.max_tris) / float(total_tris))
        for m in meshes:
            if len(m.data.polygons) <= 250:
                continue
            mod = m.modifiers.new(name="BudgetDecimateUV", type="DECIMATE")
            mod.decimate_type = "COLLAPSE"
            mod.delimit = {"UV"}
            mod.ratio = ratio
            mod.use_collapse_triangulate = True
            bpy.context.view_layer.objects.active = m
            bpy.ops.object.modifier_apply(modifier=mod.name)
            cur_tris = len(m.data.polygons)
            if cur_tris > args.max_tris * 1.30:
                mod2 = m.modifiers.new(name="BudgetDecimatePass2", type="DECIMATE")
                mod2.decimate_type = "COLLAPSE"
                mod2.ratio = max(0.04, float(args.max_tris) / float(cur_tris))
                mod2.use_collapse_triangulate = True
                bpy.context.view_layer.objects.active = m
                bpy.ops.object.modifier_apply(modifier=mod2.name)

    # Clamp oversized embedded PBR textures
    tex_info = []
    for img in bpy.data.images:
        w, h = img.size[0], img.size[1]
        if w > args.max_tex or h > args.max_tex:
            st = float(args.max_tex) / float(max(w, h))
            nw = max(64, int(round(w * st)))
            nh = max(64, int(round(h * st)))
            img.scale(nw, nh)
            img.pack()
            tex_info.append(f"{img.name}:{w}x{h}->{nw}x{nh}")
        elif w > 0 and h > 0:
            tex_info.append(f"{img.name}:{w}x{h}")

    # Enforce smooth shading & clear split normals so decimated organic busts never show faceted flat triangles
    bpy.ops.object.select_all(action="DESELECT")
    for m in meshes:
        if m.data and hasattr(m.data, "polygons"):
            m.select_set(True)
            bpy.context.view_layer.objects.active = m
            try:
                bpy.ops.mesh.customdata_custom_splitnormals_clear()
            except Exception:
                pass
            m.data.polygons.foreach_set("use_smooth", [True] * len(m.data.polygons))
            m.data.update()

    # Enforce matte woodcut/gouache candlelight PBR bounds
    for mat in bpy.data.materials:
        if mat.node_tree:
            bsdf = mat.node_tree.nodes.get("Principled BSDF")
            if bsdf:
                if not bsdf.inputs["Roughness"].is_linked:
                    bsdf.inputs["Roughness"].default_value = max(0.74, float(bsdf.inputs["Roughness"].default_value))
                if not bsdf.inputs["Metallic"].is_linked:
                    bsdf.inputs["Metallic"].default_value = min(0.22, float(bsdf.inputs["Metallic"].default_value))

    # Export GLB with canonical hierarchy
    bpy.ops.object.select_all(action="DESELECT")
    for obj in [torso, head, arm_l, arm_r] + meshes:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = torso
    bpy.ops.export_scene.gltf(
        filepath=out_glb,
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_apply=False,
        export_materials="EXPORT",
    )

    # Render front-3/4 verification preview (Blender -Y faces Godot +Z)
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
    direction = Vector((0.0, 0.0, args.height * 0.50)) - cam.location
    cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam

    scene.render.filepath = preview_png
    bpy.ops.render.render(write_still=True)

    bmin_f, bmax_f = get_bbox(meshes)
    final_tris = sum(len(m.data.polygons) for m in meshes)
    size_kb = round(os.path.getsize(out_glb) / 1024.0, 1)
    report = {
        "in_glb": in_glb,
        "out_glb": out_glb,
        "preview_png": preview_png,
        "rot_z_deg": args.rot_z,
        "height_target": args.height,
        "raw_tris": raw_tris,
        "final_tris": final_tris,
        "mesh_count": len(meshes),
        "size_kb": size_kb,
        "textures": tex_info,
        "bbox_min": [round(v, 3) for v in bmin_f],
        "bbox_max": [round(v, 3) for v in bmax_f],
    }
    print("NORMALIZE_OK " + json.dumps(report))
    if args.meta_json:
        with open(args.meta_json, "w", encoding="utf-8") as f:
            json.dump(report, f, indent=2)


if __name__ == "__main__":
    main()
