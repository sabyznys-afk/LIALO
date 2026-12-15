"""Build 10x detailed multi-lobe sculpted 3D cumulus cloud GLBs for LIALO Globe."""
import math
import os
import random
import bpy
import bmesh
from mathutils import Vector, noise

OUT_DIR = r"D:\downpour-godot-wt-globe\assets\models\env_kits"

CLOUD_SPECS = [
    ("cloud_01.glb", 101, 24, 1.85, 0.95, 1.35),  # Towering cumulus bank
    ("cloud_02.glb", 202, 28, 2.25, 0.82, 1.55),  # Broad anvil cumulus shelf
    ("cloud_04.glb", 404, 22, 1.65, 1.05, 1.20),  # Sculpted twin-turret cumulus
    ("cloud_06.glb", 606, 30, 2.50, 0.74, 1.70),  # Sweeping storm-veil cloud bank
]


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def build_cumulus_mesh(name: str, seed: int, lobe_count: int, span_x: float, height_y: float, span_z: float):
    rng = random.Random(seed)
    bm = bmesh.new()

    # Create base apron + mid billows + upper turrets
    lobes = []
    # 1) Broad flat-ish base skirt lobes
    base_n = max(8, lobe_count // 2)
    for i in range(base_n):
        ang = (i / base_n) * math.tau + rng.uniform(-0.25, 0.25)
        rad_x = rng.uniform(0.18, 0.48) * span_x
        rad_z = rng.uniform(0.18, 0.48) * span_z
        cx = math.cos(ang) * rad_x
        cz = math.sin(ang) * rad_z
        cy = rng.uniform(0.05, 0.22) * height_y
        r = rng.uniform(0.24, 0.38) * min(span_x, span_z)
        lobes.append((Vector((cx, cy, cz)), Vector((r * rng.uniform(1.05, 1.35), r * rng.uniform(0.55, 0.78), r * rng.uniform(1.0, 1.3)))))

    # 2) Mid-level billowing puffs
    mid_n = max(6, lobe_count // 3)
    for i in range(mid_n):
        ang = (i / mid_n) * math.tau + rng.uniform(-0.4, 0.4)
        cx = math.cos(ang) * rng.uniform(0.08, 0.30) * span_x
        cz = math.sin(ang) * rng.uniform(0.08, 0.30) * span_z
        cy = rng.uniform(0.25, 0.55) * height_y
        r = rng.uniform(0.22, 0.34) * min(span_x, span_z)
        lobes.append((Vector((cx, cy, cz)), Vector((r * rng.uniform(0.95, 1.2), r * rng.uniform(0.75, 1.05), r * rng.uniform(0.95, 1.2)))))

    # 3) Upper sunlit cumulus crown turrets
    top_n = max(4, lobe_count - base_n - mid_n)
    for i in range(top_n):
        cx = rng.uniform(-0.18, 0.18) * span_x
        cz = rng.uniform(-0.18, 0.18) * span_z
        cy = rng.uniform(0.52, 0.85) * height_y
        r = rng.uniform(0.16, 0.28) * min(span_x, span_z)
        lobes.append((Vector((cx, cy, cz)), Vector((r, r * rng.uniform(0.85, 1.15), r))))

    for idx, (center, scale_v) in enumerate(lobes):
        sub_bm = bmesh.new()
        bmesh.ops.create_icosphere(sub_bm, subdivisions=2, radius=1.0)
        offset = Vector((seed * 0.37 + idx * 3.1, idx * 1.7, seed * 0.19))
        for v in sub_bm.verts:
            p = v.co.copy()
            # Multi-octave organic billow displacement
            n1 = noise.noise(p * 1.65 + offset)
            n2 = noise.noise(p * 3.40 + offset * 1.7) * 0.42
            disp = 1.0 + (n1 + n2) * 0.24
            p *= disp
            p.x *= scale_v.x
            p.y *= scale_v.y
            p.z *= scale_v.z
            p += center
            # Flatten underside into authentic cumulus condensation base
            if p.y < 0.0:
                p.y *= 0.16
            v.co = p

        # Merge sub_bm into master bm
        mesh_tmp = bpy.data.meshes.new(f"tmp_{idx}")
        sub_bm.to_mesh(mesh_tmp)
        sub_bm.free()
        bm.from_mesh(mesh_tmp)
        bpy.data.meshes.remove(mesh_tmp)

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

    # Height-graded vertex colors for soft parchment-cream cumulus shading
    color_layer = bm.loops.layers.color.new("Col")
    min_y = min((v.co.y for v in bm.verts), default=0.0)
    max_y = max((v.co.y for v in bm.verts), default=1.0)
    span_y = max(0.05, max_y - min_y)
    for f in bm.faces:
        f.smooth = True
        for loop in f.loops:
            h_t = max(0.0, min(1.0, (loop.vert.co.y - min_y) / span_y))
            ao = 0.78 + 0.22 * h_t
            loop[color_layer] = (0.99 * ao, 0.97 * ao, 0.92 * ao, 1.0)

    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    for filename, seed, lobes, sx, hy, sz in CLOUD_SPECS:
        clear_scene()
        obj = build_cumulus_mesh(filename.replace(".glb", ""), seed, lobes, sx, hy, sz)
        mat = bpy.data.materials.new("CumulusMat")
        mat.use_nodes = True
        bsdf = mat.node_tree.nodes.get("Principled BSDF")
        if bsdf:
            bsdf.inputs["Base Color"].default_value = (0.98, 0.96, 0.91, 1.0)
            bsdf.inputs["Roughness"].default_value = 0.94
        obj.data.materials.append(mat)

        out_path = os.path.join(OUT_DIR, filename)
        bpy.ops.export_scene.gltf(
            filepath=out_path,
            export_format="GLB",
            use_selection=False,
            export_normals=True,
            export_materials="EXPORT",
            export_vertex_color="MATERIAL",
        )
        print(f"Exported {out_path} (verts={len(obj.data.vertices)}, polys={len(obj.data.polygons)})")


if __name__ == "__main__":
    main()
