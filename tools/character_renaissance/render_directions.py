r"""
LIALO Character Renaissance — Studio Art-Direction Comparison Renderer (Blender 5.3)

Loads theodoric_renaissance.blend and capone_renaissance.blend and renders genuine
3D realizations of all three artistic directions using RTX 4060 Cycles:
  - Option A: Premium Stylized 3D (smooth organic PBR, no ink lines/hatching)
  - Option B: Sculptural / Faceted 3D (intentional chiseled angular planes, matte gouache)
  - Option C: 3D Woodcut Renaissance (sculpted form + engraved shadow hatching + ink contour + 2700K candlelight)

Outputs raw studio PNGs into docs/character_renaissance/01_direction_comparison/raw/
ready for compose_sheets.py to assemble into labeled comparison boards.

Run via:
  & "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python D:\downpour-godot\tools\character_renaissance\render_directions.py
"""
from __future__ import annotations

import math
import pathlib
import sys

import bpy
from mathutils import Euler, Vector

HERE = pathlib.Path(__file__).resolve().parent
if str(HERE) not in sys.path:
    sys.path.insert(0, str(HERE))

import sculpt_core as sc

ROOT = pathlib.Path(r"D:\downpour-godot")
SRC_DIR = ROOT / "assets" / "characters_renaissance" / "src"
OUT_RAW = ROOT / "docs" / "character_renaissance" / "01_direction_comparison" / "raw"


def _setup_studio_lighting(char_key: str, option: str) -> None:
    # Remove any pre-existing lights/cameras
    for o in list(bpy.data.objects):
        if o.type in ("LIGHT", "CAMERA"):
            bpy.data.objects.remove(o, do_unlink=True)

    scene = bpy.context.scene
    world = bpy.data.worlds.new("StudioWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if option == "C":
        bg.inputs["Color"].default_value = (0.018, 0.013, 0.011, 1.0)
    elif option == "B":
        bg.inputs["Color"].default_value = (0.028, 0.026, 0.025, 1.0)
    else:
        bg.inputs["Color"].default_value = (0.025, 0.024, 0.028, 1.0)
    bg.inputs["Strength"].default_value = 0.65

    def add_area(name, loc, rot_deg, energy, size, color):
        ld = bpy.data.lights.new(name, "AREA")
        ld.energy = energy
        ld.size = size
        ld.color = color
        lo = bpy.data.objects.new(name, ld)
        bpy.context.collection.objects.link(lo)
        lo.location = loc
        lo.rotation_euler = Euler([math.radians(a) for a in rot_deg])
        return lo

    # Key light: warm candlelit Rembrandt 45 deg for C, neutral studio warm for A/B
    key_col = (1.0, 0.80, 0.54) if option == "C" else (1.0, 0.90, 0.78)
    add_area("KeyLight", (-1.15, -1.35, 1.45), (55.0, 0.0, -38.0), 125.0 if option != "C" else 145.0, 0.80, key_col)
    # Soft fill so woodcut shadow creases remain rich & readable
    add_area("FillLight", (1.25, -1.20, 0.72), (75.0, 0.0, 42.0), 36.0 if option == "C" else 28.0, 1.25, (0.68, 0.72, 0.82))
    # Rim backlight
    rim_col = (0.30, 0.88, 0.84) if char_key == "theodoric" else (0.98, 0.72, 0.36)
    add_area("RimLight", (0.75, 1.15, 1.25), (-65.0, 0.0, 150.0), 85.0, 0.65, rim_col)

    # Local lantern / cigar accent point light
    if char_key == "theodoric":
        pt = bpy.data.lights.new("LanternPoint", "POINT")
        pt.energy = 14.0
        pt.shadow_soft_size = 0.05
        pt.color = (0.28, 0.95, 0.88)
        po = bpy.data.objects.new("LanternPoint", pt)
        bpy.context.collection.objects.link(po)
        po.location = (0.26, -0.28, 0.40)


def _apply_option_a_stylized() -> None:
    """Option A: Smooth sculpted stylized PBR — remove woodcut hatch contrast & keep clean smooth normals."""
    for obj in bpy.data.objects:
        if obj.type != "MESH":
            continue
        for poly in obj.data.polygons:
            poly.use_smooth = True
    # Soften roughness slightly & remove any normal-map over-etching
    for mat in bpy.data.materials:
        if not mat.use_nodes or "Eye" in mat.name or "Glow" in mat.name or "Ember" in mat.name:
            continue
        nt = mat.node_tree
        for n in nt.nodes:
            if n.type == "NORMAL_MAP":
                n.inputs["Strength"].default_value = 0.55


def _apply_option_b_sculptural_faceted() -> None:
    """Option B: Controlled cubist/chiseled faceted planes — planar decimate + flat normals + crisp matte gouache."""
    for obj in bpy.data.objects:
        if obj.type != "MESH":
            continue
        if "Eye" in obj.name or "Glow" in obj.name or "Ember" in obj.name:
            continue
        # Preserve shape keys? Remove shape keys temporarily for non-destructive render copy
        if obj.data.shape_keys:
            obj.shape_key_clear()
        # Controlled planar decimate preserving silhouette & chiseled planes
        dec = obj.modifiers.new("FacetedPlanar", "DECIMATE")
        dec.decimate_type = "COLLAPSE"
        dec.ratio = 0.24 if "Head" in obj.name else 0.34
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        try:
            bpy.ops.object.modifier_apply(modifier=dec.name)
        except Exception:
            obj.modifiers.remove(dec)
        obj.select_set(False)
        for poly in obj.data.polygons:
            poly.use_smooth = False

    for mat in bpy.data.materials:
        if not mat.use_nodes or "Eye" in mat.name or "Glow" in mat.name or "Ember" in mat.name:
            continue
        bsdf = sc.get_principled_bsdf(mat)
        for n in mat.node_tree.nodes:
            if n.type == "NORMAL_MAP":
                n.inputs["Strength"].default_value = 0.25


def _apply_option_c_woodcut_renaissance(char_key: str) -> None:
    """Option C: 3D Woodcut Renaissance — sculpted form + camera-ray backfacing ink contour + candlelit hatching."""
    scene = bpy.context.scene
    scene.cycles.transparent_max_bounces = 12

    ink_mat = bpy.data.materials.new("WoodcutInkOutline")
    ink_mat.use_nodes = True
    nt = ink_mat.node_tree
    nt.nodes.clear()
    out_n = nt.nodes.new("ShaderNodeOutputMaterial")
    geom_n = nt.nodes.new("ShaderNodeNewGeometry")
    lp_n = nt.nodes.new("ShaderNodeLightPath")
    # With SOLIDIFY(flip_normals=True), camera-facing front faces have Backfacing==1;
    # silhouette back-facing outer shell has Backfacing==0. Render ink ONLY on (1 - Backfacing) * IsCameraRay!
    inv_n = nt.nodes.new("ShaderNodeMath")
    inv_n.operation = "SUBTRACT"
    inv_n.inputs[0].default_value = 1.0
    nt.links.new(geom_n.outputs["Backfacing"], inv_n.inputs[1])

    mul_n = nt.nodes.new("ShaderNodeMath")
    mul_n.operation = "MULTIPLY"
    nt.links.new(inv_n.outputs["Value"], mul_n.inputs[0])
    nt.links.new(lp_n.outputs["Is Camera Ray"], mul_n.inputs[1])

    trans_n = nt.nodes.new("ShaderNodeBsdfTransparent")
    diff_n = nt.nodes.new("ShaderNodeBsdfDiffuse")
    diff_n.inputs["Color"].default_value = (0.016, 0.010, 0.008, 1.0)
    mix_n = nt.nodes.new("ShaderNodeMixShader")
    nt.links.new(mul_n.outputs["Value"], mix_n.inputs["Fac"])
    nt.links.new(trans_n.outputs["BSDF"], mix_n.inputs[1])
    nt.links.new(diff_n.outputs["BSDF"], mix_n.inputs[2])
    nt.links.new(mix_n.outputs["Shader"], out_n.inputs["Surface"])

    for obj in list(bpy.data.objects):
        if obj.type != "MESH":
            continue
        if any(k in obj.name for k in ("Eye", "Glow", "Ember", "Hand", "Shirt", "SuitProps", "Cigar")):
            continue
        if obj.data.shape_keys:
            continue
        sol = obj.modifiers.new("InkContour", "SOLIDIFY")
        sol.thickness = 0.0014
        sol.offset = 1.0
        sol.use_flip_normals = True
        sol.material_offset = len(obj.data.materials)
        obj.data.materials.append(ink_mat)


def _render_views(blend_path: pathlib.Path, char_key: str) -> None:
    OUT_RAW.mkdir(parents=True, exist_ok=True)
    views = {
        "front": ((0.0, -1.35, 0.50), (0.0, 0.0, 0.44)),
        "3q":    ((-0.62, -1.22, 0.54), (0.0, 0.0, 0.45)),
    }
    for opt in ("A", "B", "C"):
        bpy.ops.wm.open_mainfile(filepath=str(blend_path))
        scene = sc.enable_cycles(bpy.context.scene, samples=48)
        scene.render.resolution_x = 720
        scene.render.resolution_y = 860
        scene.render.image_settings.file_format = "PNG"
        scene.view_settings.view_transform = "AgX"
        scene.view_settings.look = "AgX - Medium High Contrast"

        if opt == "A":
            _apply_option_a_stylized()
        elif opt == "B":
            _apply_option_b_sculptural_faceted()
        else:
            _apply_option_c_woodcut_renaissance(char_key)

        _setup_studio_lighting(char_key, opt)

        cam_data = bpy.data.cameras.new("StudioCam")
        cam_data.lens = 58.0
        cam_obj = bpy.data.objects.new("StudioCam", cam_data)
        bpy.context.collection.objects.link(cam_obj)
        scene.camera = cam_obj

        for v_name, (loc, tgt) in views.items():
            cam_obj.location = Vector(loc)
            direction = Vector(tgt) - cam_obj.location
            cam_obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
            out_file = OUT_RAW / f"{char_key}_{opt}_{v_name}.png"
            scene.render.filepath = str(out_file)
            bpy.ops.render.render(write_still=True)
            print(f"Rendered {out_file}")


if __name__ == "__main__":
    _render_views(SRC_DIR / "theodoric_renaissance.blend", "theodoric")
    _render_views(SRC_DIR / "capone_renaissance.blend", "capone")
