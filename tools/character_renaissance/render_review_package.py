r"""
LIALO Character Renaissance — Studio Review Package Renderer (Blender 5.3)

Renders for both Theodoric and Al Capone (using Option C Woodcut Renaissance):
  - Multi-view studio portraits: front, 3q, side, back, closeup (face close-up)
  - Wireframe studio overlay render
  - 36-frame 360-degree turntable sequence
  - Idle animation sequence (24 frames @ 12 fps across 2.0s sample)
  - Reaction sequence (attack_dramatic + hit_reaction keyframes)

Run via:
  & "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python D:\downpour-godot\tools\character_renaissance\render_review_package.py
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
import render_directions as rd

ROOT = pathlib.Path(r"D:\downpour-godot")
SRC_DIR = ROOT / "assets" / "characters_renaissance" / "src"
DOCS_DIR = ROOT / "docs" / "character_renaissance"
RAW_SHEET = DOCS_DIR / "02_character_sheets" / "raw"
RAW_TURN = DOCS_DIR / "04_turntables_and_animations" / "raw"


def _set_camera(cam_obj: bpy.types.Object, loc: Vector, target: Vector, lens: float = 58.0) -> None:
    cam_obj.data.lens = lens
    cam_obj.location = loc
    direction = target - loc
    cam_obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()


def _activate_nla_track(arm_obj: bpy.types.Object, head_obj: bpy.types.Object, track_name: str, frame: int) -> None:
    if arm_obj.animation_data:
        for tr in arm_obj.animation_data.nla_tracks:
            tr.mute = (tr.name != track_name)
    if head_obj and head_obj.data.shape_keys and head_obj.data.shape_keys.animation_data:
        for tr in head_obj.data.shape_keys.animation_data.nla_tracks:
            tr.mute = (tr.name != track_name)
    bpy.context.scene.frame_set(frame)


def render_character_package(blend_path: pathlib.Path, char_key: str) -> None:
    RAW_SHEET.mkdir(parents=True, exist_ok=True)
    RAW_TURN.mkdir(parents=True, exist_ok=True)

    bpy.ops.wm.open_mainfile(filepath=str(blend_path))
    scene = sc.enable_cycles(bpy.context.scene, samples=42)
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"

    rd._apply_option_c_woodcut_renaissance(char_key)
    rd._setup_studio_lighting(char_key, "C")

    arm_obj = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    head_obj = next(o for o in bpy.data.objects if o.type == "MESH" and "Head" in o.name)

    cam_data = bpy.data.cameras.new("ReviewCam")
    cam_obj = bpy.data.objects.new("ReviewCam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    scene.camera = cam_obj

    # Rest pose for orthographic/studio character sheets
    _activate_nla_track(arm_obj, head_obj, "idle", 1)

    # 1. Multi-view character sheet frames (Front, 3/4, Side, Back, Face Close-up)
    scene.render.resolution_x = 760
    scene.render.resolution_y = 900
    multiviews = {
        "front":   (Vector((0.0, -1.35, 0.48)),   Vector((0.0, 0.0, 0.44)), 58.0),
        "3q":      (Vector((-0.68, -1.18, 0.52)), Vector((0.0, 0.0, 0.44)), 58.0),
        "side":    (Vector((-1.32, -0.08, 0.48)), Vector((0.0, 0.0, 0.45)), 58.0),
        "back":    (Vector((0.18, 1.32, 0.52)),   Vector((0.0, 0.0, 0.45)), 58.0),
        "closeup": (Vector((-0.18, -0.62, 0.65)), Vector((0.0, -0.02, 0.62)), 82.0),
    }
    for v_name, (loc, tgt, lens) in multiviews.items():
        _set_camera(cam_obj, loc, tgt, lens)
        out_f = RAW_SHEET / f"{char_key}_{v_name}.png"
        scene.render.filepath = str(out_f)
        bpy.ops.render.render(write_still=True)

    # 2. Wireframe view (EEVEE workbench-style clay + wireframe modifier)
    scene.cycles.samples = 24
    wire_mat = sc.make_pbr_material("WireInkMat", (0.04, 0.03, 0.02), roughness=0.9)
    clay_mat = sc.make_pbr_material("ClayNeutralMat", (0.76, 0.70, 0.60), roughness=0.72)
    for o in bpy.data.objects:
        if o.type != "MESH":
            continue
        for mod in list(o.modifiers):
            if mod.name == "InkContour":
                o.modifiers.remove(mod)
        o.data.materials.clear()
        o.data.materials.append(clay_mat)
        o.data.materials.append(wire_mat)
        wm = o.modifiers.new("WireOverlay", "WIREFRAME")
        wm.thickness = 0.0014
        wm.use_replace = False
        wm.material_offset = 1
    _set_camera(cam_obj, Vector((-0.68, -1.18, 0.52)), Vector((0.0, 0.0, 0.44)), 58.0)
    scene.render.filepath = str(RAW_SHEET / f"{char_key}_wireframe.png")
    bpy.ops.render.render(write_still=True)

    # Reload clean Option C scene for turntables & animation frames
    bpy.ops.wm.open_mainfile(filepath=str(blend_path))
    scene = sc.enable_cycles(bpy.context.scene, samples=16)
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"
    rd._apply_option_c_woodcut_renaissance(char_key)
    rd._setup_studio_lighting(char_key, "C")
    arm_obj = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    head_obj = next(o for o in bpy.data.objects if o.type == "MESH" and "Head" in o.name)
    cam_data = bpy.data.cameras.new("AnimCam")
    cam_obj = bpy.data.objects.new("AnimCam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    scene.camera = cam_obj

    def _render_if_missing(out_file: pathlib.Path) -> None:
        if out_file.exists() and out_file.stat().st_size > 1024:
            return
        scene.render.filepath = str(out_file)
        bpy.ops.render.render(write_still=True)

    # 3. 36-frame 360-degree Turntable
    scene.render.resolution_x = 480
    scene.render.resolution_y = 560
    _activate_nla_track(arm_obj, head_obj, "idle", 1)
    turn_dir = RAW_TURN / f"{char_key}_turn"
    turn_dir.mkdir(parents=True, exist_ok=True)
    rad = 1.38
    for i in range(36):
        out_f = turn_dir / f"frame_{i:03d}.png"
        if out_f.exists():
            continue
        ang = (i / 36.0) * (math.pi * 2.0) - math.pi * 0.5
        loc = Vector((rad * math.cos(ang), rad * math.sin(ang), 0.52))
        _set_camera(cam_obj, loc, Vector((0.0, 0.0, 0.44)), 58.0)
        _render_if_missing(out_f)

    # 4. Idle Animation Sequence (24 frames sampling the 6s idle loop including blink!)
    _set_camera(cam_obj, Vector((-0.45, -1.24, 0.52)), Vector((0.0, 0.0, 0.45)), 60.0)
    idle_dir = RAW_TURN / f"{char_key}_idle"
    idle_dir.mkdir(parents=True, exist_ok=True)
    for idx in range(24):
        out_f = idle_dir / f"frame_{idx:03d}.png"
        if out_f.exists():
            continue
        fr = 1 + idx * 7
        _activate_nla_track(arm_obj, head_obj, "idle", fr)
        _render_if_missing(out_f)

    # 5. Reaction Animation Sequence (attack_dramatic + hit_reaction + victory)
    react_dir = RAW_TURN / f"{char_key}_react"
    react_dir.mkdir(parents=True, exist_ok=True)
    seq = (
        [("attack_dramatic", fr) for fr in range(1, 43, 4)]
        + [("hit_reaction", fr) for fr in range(1, 28, 3)]
        + [("victory", fr) for fr in range(1, 61, 8)]
    )
    for idx, (tr_name, fr) in enumerate(seq):
        out_f = react_dir / f"frame_{idx:03d}.png"
        if out_f.exists():
            continue
        _activate_nla_track(arm_obj, head_obj, tr_name, fr)
        _render_if_missing(out_f)

    # Also render key poses for anim strips (idle, thinking, attack_peak, hit_peak, victory, defeat)
    strip_dir = RAW_TURN / f"{char_key}_strip"
    strip_dir.mkdir(parents=True, exist_ok=True)
    poses = [
        ("idle", 1, "IDLE"),
        ("thinking", 60, "THINKING"),
        ("attack_dramatic", 22, "ATTACK"),
        ("hit_reaction", 6, "HIT RECOIL"),
        ("victory", 24, "VICTORY"),
        ("defeat", 55, "DEFEAT"),
    ]
    for idx, (tr_name, fr, _) in enumerate(poses):
        out_f = strip_dir / f"pose_{idx}_{tr_name}.png"
        if out_f.exists():
            continue
        _activate_nla_track(arm_obj, head_obj, tr_name, fr)
        _render_if_missing(out_f)

    print(f"Finished studio review renders for {char_key}")


if __name__ == "__main__":
    arg = sys.argv[-1].lower()
    if arg == "theodoric":
        render_character_package(SRC_DIR / "theodoric_renaissance.blend", "theodoric")
    elif arg == "capone":
        render_character_package(SRC_DIR / "capone_renaissance.blend", "capone")
    else:
        render_character_package(SRC_DIR / "theodoric_renaissance.blend", "theodoric")
        render_character_package(SRC_DIR / "capone_renaissance.blend", "capone")
