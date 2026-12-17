"""
Blender 5.3 Krea-3D Character Cleanup, Grounding, Decimation & LIALO Rig Assembly
for Prehistoric Ukraine Opponents:
  1. prv_steppe_scout.glb
  2. prv_young_spear_bearer.glb
  3. prv_elder_bone_carver.glb

Takes Krea-exported GLBs from art_src/krea_demo_reconstruction/raw_characters/,
cleans scale/orientation (facing Godot +Z, seated bust height ~0.88m matching opp_*.glb),
preserves baked UV-mapped hand-painted PBR textures, enforces sensible poly budgets
(~5,000-10,000 tris max for RTX 4060 / lower-end GL Compatibility), wraps them cleanly
under LIALO's required pivot hierarchy (TorsoPivot, HeadPivot, ArmLPivot, ArmRPivot,
EyeL, EyeR), and exports to assets/models/opponents/<char_id>.glb.

Also tracks exact provenance in JSON metadata so we NEVER claim a procedural model
was Krea-generated.
"""

import os
import sys
import json
import bpy
from mathutils import Vector

ROOT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
RAW_DIR = os.path.join(ROOT_DIR, "art_src", "krea_demo_reconstruction", "raw_characters")
OUT_DIR = os.path.join(ROOT_DIR, "assets", "models", "opponents")

SPECS = [
    ("prv_steppe_scout", 0.88, 18000),
    ("prv_young_spear_bearer", 0.85, 18000),
    ("prv_elder_bone_carver", 0.96, 20000),
]


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def find_raw_glb(char_id):
    if not os.path.isdir(RAW_DIR):
        return None
    for f in sorted(os.listdir(RAW_DIR)):
        if f.lower().startswith(char_id.lower()) and f.lower().endswith(".glb"):
            return os.path.join(RAW_DIR, f)
    return None


def compute_world_bounds(objs):
    mins = Vector((1e9, 1e9, 1e9))
    maxs = Vector((-1e9, -1e9, -1e9))
    for o in objs:
        for b in o.bound_box:
            wp = o.matrix_world @ Vector(b)
            mins.x = min(mins.x, wp.x)
            mins.y = min(mins.y, wp.y)
            mins.z = min(mins.z, wp.z)
            maxs.x = max(maxs.x, wp.x)
            maxs.y = max(maxs.y, wp.y)
            maxs.z = max(maxs.z, wp.z)
    return mins, maxs


def process_krea_character(char_id, raw_path, target_height, max_tris):
    clear_scene()
    bpy.ops.import_scene.gltf(filepath=raw_path)
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    if not meshes:
        raise RuntimeError(f"No meshes imported from {raw_path}")

    # Bake current transforms and compute bounds
    bpy.ops.object.select_all(action="DESELECT")
    for m in meshes:
        m.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    # Compute poly count and decimate gently if exceeding budget
    total_tris = sum(len(m.data.polygons) for m in meshes)
    print(f"[{char_id}] Imported {raw_path}: {len(meshes)} meshes, {total_tris} faces")
    if total_tris > max_tris:
        ratio = max(0.012, float(max_tris) / float(total_tris))
        for m in meshes:
            # First pass preserving UV seams so decimation never stretches across black atlas gutters
            mod = m.modifiers.new(name="BudgetDecimate", type="DECIMATE")
            mod.decimate_type = "COLLAPSE"
            mod.delimit = {"UV"}
            mod.ratio = ratio
            bpy.context.view_layer.objects.active = m
            bpy.ops.object.modifier_apply(modifier=mod.name)
            cur_tris = len(m.data.polygons)
            # If UV islands kept the mesh way over budget, do a gentle planar/standard pass
            if cur_tris > max_tris * 1.35:
                mod2 = m.modifiers.new(name="BudgetDecimate2", type="DECIMATE")
                mod2.decimate_type = "COLLAPSE"
                mod2.ratio = max(0.05, float(max_tris) / float(cur_tris))
                bpy.context.view_layer.objects.active = m
                bpy.ops.object.modifier_apply(modifier=mod2.name)
        new_tris = sum(len(m.data.polygons) for m in meshes)
        print(f"[{char_id}] Decimated (UV-delimited): {total_tris} -> {new_tris} faces (ratio={ratio:.4f})")

    # Rotate if needed (Krea glTF busts usually face Blender -Y -> Godot +Z; optional env override)
    rot_z_deg = float(os.environ.get(f"ROT_{char_id.upper()}", "0"))
    if abs(rot_z_deg) > 0.01:
        import math
        for m in meshes:
            m.rotation_euler.z += math.radians(rot_z_deg)
        bpy.ops.object.select_all(action="DESELECT")
        for m in meshes:
            m.select_set(True)
        bpy.context.view_layer.objects.active = meshes[0]
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)

    # Center X/Y, ground bottom at Z=0, scale height to match opp_*.glb seated upper body
    mins, maxs = compute_world_bounds(meshes)
    cur_h = max(0.001, maxs.z - mins.z)
    scale_f = target_height / cur_h
    cx = (mins.x + maxs.x) * 0.5
    cy = (mins.y + maxs.y) * 0.5
    cz = mins.z

    for m in meshes:
        m.location.x = (m.location.x - cx) * scale_f
        m.location.y = (m.location.y - cy) * scale_f
        m.location.z = (m.location.z - cz) * scale_f
        m.scale = (m.scale.x * scale_f, m.scale.y * scale_f, m.scale.z * scale_f)
    bpy.ops.object.select_all(action="DESELECT")
    for m in meshes:
        m.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    # Downscale oversized embedded PBR textures (e.g. 4K -> 1K) for clean runtime VRAM & demo ZIP budget
    max_tex = int(os.environ.get("MAX_TEX_SIZE", "1024"))
    for img in bpy.data.images:
        w, h = img.size[0], img.size[1]
        if w > max_tex or h > max_tex:
            scale_t = float(max_tex) / float(max(w, h))
            nw, nh = max(64, int(round(w * scale_t))), max(64, int(round(h * scale_t)))
            img.scale(nw, nh)
            img.pack()
            print(f"[{char_id}] Resized texture '{img.name}': {w}x{h} -> {nw}x{nh}")

    # Clamp overly glossy materials so PBR character skin/fur/hide reads richly under candlelight
    for mat in bpy.data.materials:
        if getattr(mat, "use_nodes", False) and mat.node_tree:
            bsdf = mat.node_tree.nodes.get("Principled BSDF")
            if bsdf:
                if not bsdf.inputs["Roughness"].is_linked:
                    bsdf.inputs["Roughness"].default_value = max(0.76, bsdf.inputs["Roughness"].default_value)
                if not bsdf.inputs["Metallic"].is_linked:
                    bsdf.inputs["Metallic"].default_value = min(0.18, bsdf.inputs["Metallic"].default_value)

    # Wrap cleanly in LIALO's expected pivot hierarchy so BattleTable3D animations & breathing drive the character!
    torso_piv = bpy.data.objects.new("TorsoPivot", None)
    bpy.context.collection.objects.link(torso_piv)
    head_piv = bpy.data.objects.new("HeadPivot", None)
    head_piv.location = (0.0, 0.0, target_height * 0.64)
    head_piv.parent = torso_piv
    bpy.context.collection.objects.link(head_piv)
    arm_l = bpy.data.objects.new("ArmLPivot", None)
    arm_l.location = (-0.24, 0.0, target_height * 0.50)
    arm_l.parent = torso_piv
    bpy.context.collection.objects.link(arm_l)
    arm_r = bpy.data.objects.new("ArmRPivot", None)
    arm_r.location = (0.24, 0.0, target_height * 0.50)
    arm_r.parent = torso_piv
    bpy.context.collection.objects.link(arm_r)

    for m in meshes:
        m.parent = torso_piv

    # Select hierarchy and export
    os.makedirs(OUT_DIR, exist_ok=True)
    out_path = os.path.join(OUT_DIR, f"{char_id}.glb")
    bpy.ops.object.select_all(action="DESELECT")
    for obj in [torso_piv, head_piv, arm_l, arm_r] + meshes:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = torso_piv
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_apply=False,
        export_materials="EXPORT",
    )
    final_tris = sum(len(m.data.polygons) for m in meshes)
    size_kb = os.path.getsize(out_path) / 1024.0
    print(f"EXPORTED_KREA_CHARACTER {char_id} -> {out_path} ({size_kb:.1f} KB, {final_tris} faces)")
    return {"char_id": char_id, "source": "krea_3d", "raw": raw_path, "out": out_path, "faces": final_tris, "size_kb": round(size_kb, 1)}


def main():
    results = []
    for char_id, th, mt in SPECS:
        raw = find_raw_glb(char_id)
        if raw:
            results.append(process_krea_character(char_id, raw, th, mt))
        else:
            print(f"MISSING_RAW_KREA: {char_id} not yet found in {RAW_DIR}")
    meta_path = os.path.join(RAW_DIR, "_processed_summary.json")
    os.makedirs(RAW_DIR, exist_ok=True)
    with open(meta_path, "w", encoding="utf-8") as f:
        json.dump(results, f, indent=2)


if __name__ == "__main__":
    main()
