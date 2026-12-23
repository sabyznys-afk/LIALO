#!/usr/bin/env python3
"""Build cohesive matte woodcut stylized Egyptian Pharaoh bust (`opp_antika.glb`)
from the local $0 sculpted asset `art_src/krea_samples/ramesses_rodin_v25_fast.glb`.

Zero paid API credits used. Executes locally in Blender 5.3:
  - Harmonizes embedded diffuse/ORM/normal maps (1024x1024) to match prv_steppe_scout.glb's
    matte hand-inked PBR roughness/metallic response (eliminates plastic gloss).
  - Adds a sculpted matte linen lower-torso band & carved limestone bust plinth matching
    prv_steppe_scout.glb's grounded table bust silhouette.
  - Wraps cleanly under LIALO's required pivot contract (TorsoPivot, HeadPivot,
    ArmLPivot, ArmRPivot, EyeL, EyeR facing Godot +Z) for CharacterPresenter.
  - Exports to assets/models/opponents/opp_antika.glb.
"""
from __future__ import annotations

import math
import os
import tempfile
import bpy
import bmesh
from mathutils import Vector

ROOT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
SRC_GLB = os.path.join(ROOT_DIR, "art_src", "krea_samples", "ramesses_rodin_v25_fast.glb")
OUT_GLB = os.path.join(ROOT_DIR, "assets", "models", "opponents", "opp_antika.glb")

TARGET_HEIGHT = 0.90  # matches prv_steppe_scout.glb (0.88m)
TEX_SIZE = 1024


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def compute_bounds(objs):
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


def harmonize_textures_with_numpy() -> None:
    """Resize embedded textures to 1024x1024 and enforce matte woodcut PBR response."""
    import numpy as np

    for img in bpy.data.images:
        name_l = img.name.lower()
        if img.size[0] <= 0 or img.size[1] <= 0:
            continue
        if img.size[0] != TEX_SIZE or img.size[1] != TEX_SIZE:
            img.scale(TEX_SIZE, TEX_SIZE)

        if "orm" in name_l and "norm" not in name_l:
            # Blender pixels are flat RGBA float32 in [0..1]: R=AO, G=Roughness, B=Metallic
            arr = np.empty(TEX_SIZE * TEX_SIZE * 4, dtype=np.float32)
            img.pixels.foreach_get(arr)
            px = arr.reshape((TEX_SIZE, TEX_SIZE, 4))
            # Strengthen AO slightly for carved woodcut ink depth
            px[:, :, 0] = np.clip(px[:, :, 0] ** 1.18, 0.22, 1.0)
            # Clamp roughness high so skin/nemes/bronze read matte like prv_steppe_scout.glb
            px[:, :, 1] = np.clip(0.68 + px[:, :, 1] * 0.28, 0.72, 0.96)
            # Clamp metallic low so bronze/gold stays antique satin (zero plastic/chrome glare)
            px[:, :, 2] = np.clip(px[:, :, 2] * 0.28, 0.0, 0.26)
            img.pixels.foreach_set(px.ravel())
            img.pack()
            print(f"[P8-29] Harmonized ORM '{img.name}': rough=[0.72..0.96], metal=[0.0..0.26]")
        elif "diffuse" in name_l or "albedo" in name_l or "base" in name_l:
            arr = np.empty(TEX_SIZE * TEX_SIZE * 4, dtype=np.float32)
            img.pixels.foreach_get(arr)
            px = arr.reshape((TEX_SIZE, TEX_SIZE, 4))
            # Subtle warm woodcut tone balance matching LIALO candlelit palette
            lum = px[:, :, 0] * 0.299 + px[:, :, 1] * 0.587 + px[:, :, 2] * 0.114
            # Mildly lift very dark beard/crevice blacks so ink silhouette remains legible
            lift = np.where(lum < 0.09, 0.035, 0.0)
            px[:, :, 0] = np.clip(px[:, :, 0] * 1.04 + lift, 0.0, 0.94)
            px[:, :, 1] = np.clip(px[:, :, 1] * 1.00 + lift * 0.9, 0.0, 0.90)
            px[:, :, 2] = np.clip(px[:, :, 2] * 0.93 + lift * 0.75, 0.0, 0.84)
            img.pixels.foreach_set(px.ravel())
            img.pack()
            print(f"[P8-29] Harmonized diffuse '{img.name}' -> {TEX_SIZE}x{TEX_SIZE}")
        else:
            img.pack()
            print(f"[P8-29] Resized '{img.name}' -> {TEX_SIZE}x{TEX_SIZE}")


def make_matte_material(name: str, rgba, roughness: float = 0.88, metallic: float = 0.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = rgba
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
        if "Specular IOR Level" in bsdf.inputs:
            bsdf.inputs["Specular IOR Level"].default_value = 0.18
    return mat


def create_bust_plinth_and_linen(base_z: float, width: float, depth: float):
    """Add carved matte limestone plinth + pleated linen collar skirt base matching prv_steppe_scout."""
    created = []
    mat_stone = make_matte_material("AntikaLimestonePlinth", (0.24, 0.20, 0.16, 1.0), roughness=0.94, metallic=0.0)
    mat_bronze = make_matte_material("AntikaAntiqueBronzeBand", (0.36, 0.27, 0.14, 1.0), roughness=0.68, metallic=0.32)
    mat_linen = make_matte_material("AntikaMatteLinen", (0.56, 0.49, 0.37, 1.0), roughness=0.92, metallic=0.0)

    # 1. Carved chamfered limestone plinth at bottom (z: 0 .. 0.11)
    bm_p = bmesh.new()
    segs = 10
    r_x = width * 0.33
    r_y = depth * 0.36
    rings = [
        (0.0, 1.05),
        (0.025, 1.08),
        (0.085, 0.96),
        (0.115, 0.86),
    ]
    ring_verts = []
    for rz, sc in rings:
        rv = []
        for i in range(segs):
            ang = (float(i) / float(segs)) * math.tau
            vx = math.cos(ang) * r_x * sc
            vy = math.sin(ang) * r_y * sc
            rv.append(bm_p.verts.new((vx, vy, base_z + rz)))
        ring_verts.append(rv)
    for ri in range(len(ring_verts) - 1):
        a = ring_verts[ri]
        b = ring_verts[ri + 1]
        for i in range(segs):
            i1 = (i + 1) % segs
            bm_p.faces.new((a[i], a[i1], b[i1], b[i]))
    bm_p.faces.new(list(reversed(ring_verts[0])))
    bm_p.faces.new(ring_verts[-1])
    bmesh.ops.recalc_face_normals(bm_p, faces=bm_p.faces)
    mp = bpy.data.meshes.new("AntikaPlinthMesh")
    bm_p.to_mesh(mp)
    bm_p.free()
    op = bpy.data.objects.new("AntikaStonePlinth", mp)
    op.data.materials.append(mat_stone)
    bpy.context.collection.objects.link(op)
    created.append(op)

    # 2. Antique bronze sash collar band bridging plinth to Pharaoh chest (z: 0.105 .. 0.155)
    bm_b = bmesh.new()
    b_rings = [
        (0.105, 0.84),
        (0.155, 0.88),
    ]
    br_verts = []
    for rz, sc in b_rings:
        rv = []
        for i in range(segs * 2):
            ang = (float(i) / float(segs * 2)) * math.tau
            rv.append(bm_b.verts.new((math.cos(ang) * r_x * sc, math.sin(ang) * r_y * sc, base_z + rz)))
        br_verts.append(rv)
    for i in range(segs * 2):
        i1 = (i + 1) % (segs * 2)
        bm_b.faces.new((br_verts[0][i], br_verts[0][i1], br_verts[1][i1], br_verts[1][i]))
    bmesh.ops.recalc_face_normals(bm_b, faces=bm_b.faces)
    mb = bpy.data.meshes.new("AntikaBronzeBeltMesh")
    bm_b.to_mesh(mb)
    bm_b.free()
    ob = bpy.data.objects.new("AntikaBronzeBelt", mb)
    ob.data.materials.append(mat_bronze)
    bpy.context.collection.objects.link(ob)
    created.append(ob)

    # 3. Pleated matte cream-linen waistwrap tucking smoothly under chest cuirass (z: 0.145 .. 0.255)
    bm_l = bmesh.new()
    l_segs = 28
    l_rings = [
        (0.145, 0.86, 0.025),
        (0.200, 0.91, 0.020),
        (0.260, 0.88, 0.008),
    ]
    lr_verts = []
    for rz, sc, pleat in l_rings:
        rv = []
        for i in range(l_segs):
            ang = (float(i) / float(l_segs)) * math.tau
            flute = 1.0 + math.sin(ang * 14.0) * pleat
            rv.append(bm_l.verts.new((math.cos(ang) * r_x * sc * flute, math.sin(ang) * r_y * sc * flute, base_z + rz)))
        lr_verts.append(rv)
    for ri in range(len(lr_verts) - 1):
        a = lr_verts[ri]
        b = lr_verts[ri + 1]
        for i in range(l_segs):
            i1 = (i + 1) % l_segs
            bm_l.faces.new((a[i], a[i1], b[i1], b[i]))
    bmesh.ops.recalc_face_normals(bm_l, faces=bm_l.faces)
    ml = bpy.data.meshes.new("AntikaLinenMesh")
    bm_l.to_mesh(ml)
    bm_l.free()
    ol = bpy.data.objects.new("AntikaLinenSkirt", ml)
    ol.data.materials.append(mat_linen)
    for poly in ol.data.polygons:
        poly.use_smooth = True
    bpy.context.collection.objects.link(ol)
    created.append(ol)
    return created


def main() -> None:
    if not os.path.exists(SRC_GLB):
        raise FileNotFoundError(f"Missing local source GLB: {SRC_GLB}")

    clear_scene()
    bpy.ops.import_scene.gltf(filepath=SRC_GLB)
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    if not meshes:
        raise RuntimeError("No meshes imported from source GLB")

    bpy.ops.object.select_all(action="DESELECT")
    for m in meshes:
        m.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    # Harmonize embedded PBR textures before export
    harmonize_textures_with_numpy()

    # Clamp BSDF specular level gently for candlelit woodcut parity with prv_steppe_scout.glb
    for mat in bpy.data.materials:
        if mat.use_nodes and mat.node_tree:
            bsdf = mat.node_tree.nodes.get("Principled BSDF")
            if bsdf and "Specular IOR Level" in bsdf.inputs:
                bsdf.inputs["Specular IOR Level"].default_value = 0.22

    # Position & scale bust cleanly above sculpted plinth (bust covers z=0.19 .. 0.90)
    mins, maxs = compute_bounds(meshes)
    cur_h = max(0.001, maxs.z - mins.z)
    bust_target_h = 0.72
    scale_f = bust_target_h / cur_h
    cx = (mins.x + maxs.x) * 0.5
    cy = (mins.y + maxs.y) * 0.5
    cz = mins.z
    bust_lift = TARGET_HEIGHT - bust_target_h  # 0.18m plinth + linen waist section

    for m in meshes:
        m.location.x = (m.location.x - cx) * scale_f
        m.location.y = (m.location.y - cy) * scale_f
        m.location.z = (m.location.z - cz) * scale_f + bust_lift
        m.scale = (m.scale.x * scale_f, m.scale.y * scale_f, m.scale.z * scale_f)
        m.name = "AntikaPharaohBust"
    bpy.ops.object.select_all(action="DESELECT")
    for m in meshes:
        m.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    # Add solid limestone plinth, antique bronze belt & pleated matte linen waistwrap
    mins2, maxs2 = compute_bounds(meshes)
    width = maxs2.x - mins2.x
    depth = maxs2.y - mins2.y
    base_parts = create_bust_plinth_and_linen(0.0, width, depth)

    # Wrap cleanly in LIALO's required pivot hierarchy (matching prv_steppe_scout.glb + CharacterPresenter)
    # In Blender Z-up exporting to glTF Y-up: Blender -Y -> Godot +Z (toward player camera!)
    torso_piv = bpy.data.objects.new("TorsoPivot", None)
    bpy.context.collection.objects.link(torso_piv)

    head_piv = bpy.data.objects.new("HeadPivot", None)
    head_piv.location = (0.0, 0.0, 0.56)
    head_piv.parent = torso_piv
    bpy.context.collection.objects.link(head_piv)

    arm_l = bpy.data.objects.new("ArmLPivot", None)
    arm_l.location = (-0.25, 0.0, 0.43)
    arm_l.parent = torso_piv
    bpy.context.collection.objects.link(arm_l)

    arm_r = bpy.data.objects.new("ArmRPivot", None)
    arm_r.location = (0.25, 0.0, 0.43)
    arm_r.parent = torso_piv
    bpy.context.collection.objects.link(arm_r)

    # Subtle eye locator anchors under HeadPivot (tiny non-obstructive empties matching Godot +Z check)
    eye_l = bpy.data.objects.new("EyeL", None)
    eye_l.location = (-0.042, -0.105, 0.03)
    eye_l.parent = head_piv
    bpy.context.collection.objects.link(eye_l)

    eye_r = bpy.data.objects.new("EyeR", None)
    eye_r.location = (0.042, -0.105, 0.03)
    eye_r.parent = head_piv
    bpy.context.collection.objects.link(eye_r)

    for obj in meshes + base_parts:
        obj.parent = torso_piv

    # Select all & export GLB (binary with embedded 1024x1024 textures)
    os.makedirs(os.path.dirname(OUT_GLB), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=OUT_GLB,
        export_format="GLB",
        export_apply=True,
        export_yup=True,
        export_materials="EXPORT",
        export_image_format="AUTO",
        export_texcoords=True,
        export_normals=True,
    )
    print(f"[P8-29] EXPORTED {OUT_GLB} ({os.path.getsize(OUT_GLB):,} bytes)")


if __name__ == "__main__":
    main()
