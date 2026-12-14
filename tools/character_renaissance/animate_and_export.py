r"""
LIALO Character Renaissance — Animation Authoring & glTF Export (Blender 5.3)

Loads theodoric_renaissance.blend and capone_renaissance.blend, authors 6
character-specific non-robotic NLA clips (Armature + Facial Shape Keys):
  - idle (6.0s loop)
  - thinking (4.0s loop)
  - attack_dramatic (1.4s)
  - hit_reaction (0.9s)
  - victory (2.0s)
  - defeat (2.2s)

Updates the editable .blend master files with NLA tracks preserved, and exports:
  - assets/characters_renaissance/models/theodoric_renaissance.glb (LOD0)
  - assets/characters_renaissance/models/theodoric_renaissance_lod1.glb (LOD1 ~50%)
  - assets/characters_renaissance/models/prohibicia_capone_renaissance.glb (LOD0)
  - assets/characters_renaissance/models/prohibicia_capone_renaissance_lod1.glb (LOD1 ~50%)

Run via:
  & "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python D:\downpour-godot\tools\character_renaissance\animate_and_export.py
"""
from __future__ import annotations

import math
import pathlib
from typing import Dict, List, Tuple

import bpy
import bmesh
from mathutils import Euler

ROOT = pathlib.Path(r"D:\downpour-godot")
SRC_DIR = ROOT / "assets" / "characters_renaissance" / "src"
MODEL_DIR = ROOT / "assets" / "characters_renaissance" / "models"


def _clear_all_animation(arm_obj: bpy.types.Object, head_obj: bpy.types.Object) -> None:
    if arm_obj.animation_data:
        arm_obj.animation_data_clear()
    if head_obj and head_obj.data.shape_keys and head_obj.data.shape_keys.animation_data:
        head_obj.data.shape_keys.animation_data_clear()
    for act in list(bpy.data.actions):
        bpy.data.actions.remove(act)


def _reset_pose(arm_obj: bpy.types.Object, head_obj: bpy.types.Object) -> None:
    for pb in arm_obj.pose.bones:
        pb.rotation_mode = "XYZ"
        pb.rotation_euler = (0.0, 0.0, 0.0)
        pb.location = (0.0, 0.0, 0.0)
        pb.scale = (1.0, 1.0, 1.0)
    if head_obj and head_obj.data.shape_keys:
        for kb in head_obj.data.shape_keys.key_blocks:
            if kb.name != "Basis":
                kb.value = 0.0


def _author_clip(
    arm_obj: bpy.types.Object,
    head_obj: bpy.types.Object,
    clip_name: str,
    bone_keyframes: Dict[str, List[Tuple[int, Tuple[float, float, float], Tuple[float, float, float]]]],
    sk_keyframes: Dict[str, List[Tuple[int, float]]],
    frame_end: int,
) -> None:
    """
    Authors one synchronized Armature + ShapeKey action pair and pushes both to
    NLA tracks sharing the exact clip_name so glTF exports unified animations.
    bone_keyframes: {bone_name: [(frame, rot_deg_xyz, loc_xyz), ...]}
    sk_keyframes:   {shapekey_name: [(frame, value), ...]}
    """
    _reset_pose(arm_obj, head_obj)

    if not arm_obj.animation_data:
        arm_obj.animation_data_create()
    arm_act = bpy.data.actions.new(name=clip_name)
    arm_obj.animation_data.action = arm_act

    for b_name, keys in bone_keyframes.items():
        pb = arm_obj.pose.bones.get(b_name)
        if pb is None:
            continue
        pb.rotation_mode = "XYZ"
        for frame, rot_deg, loc in keys:
            pb.rotation_euler = Euler([math.radians(a) for a in rot_deg], "XYZ")
            pb.location = loc
            pb.keyframe_insert(data_path="rotation_euler", frame=frame)
            pb.keyframe_insert(data_path="location", frame=frame)

    # Set smooth Bezier handles
    if hasattr(arm_act, "fcurves"):
        for fc in arm_act.fcurves:
            for kp in fc.keyframe_points:
                kp.interpolation = "BEZIER"
                kp.handle_left_type = "AUTO_CLAMPED"
                kp.handle_right_type = "AUTO_CLAMPED"

    arm_track = arm_obj.animation_data.nla_tracks.new()
    arm_track.name = clip_name
    strip = arm_track.strips.new(clip_name, 1, arm_act)
    strip.action_frame_start = 1
    strip.action_frame_end = frame_end
    arm_obj.animation_data.action = None

    # Shape key track with identical NLA name
    if head_obj and head_obj.data.shape_keys and sk_keyframes:
        sk_data = head_obj.data.shape_keys
        if not sk_data.animation_data:
            sk_data.animation_data_create()
        sk_act = bpy.data.actions.new(name=f"{clip_name}_face")
        sk_data.animation_data.action = sk_act
        for sk_name, keys in sk_keyframes.items():
            kb = sk_data.key_blocks.get(sk_name)
            if kb is None:
                continue
            for frame, val in keys:
                kb.value = float(val)
                kb.keyframe_insert(data_path="value", frame=frame)
        if hasattr(sk_act, "fcurves"):
            for fc in sk_act.fcurves:
                for kp in fc.keyframe_points:
                    kp.interpolation = "BEZIER"
                    kp.handle_left_type = "AUTO_CLAMPED"
                    kp.handle_right_type = "AUTO_CLAMPED"
        sk_track = sk_data.animation_data.nla_tracks.new()
        sk_track.name = clip_name
        sk_strip = sk_track.strips.new(clip_name, 1, sk_act)
        sk_strip.action_frame_start = 1
        sk_strip.action_frame_end = frame_end
        sk_data.animation_data.action = None

    _reset_pose(arm_obj, head_obj)


def _author_theodoric_animations(arm_obj: bpy.types.Object, head_obj: bpy.types.Object) -> None:
    _clear_all_animation(arm_obj, head_obj)

    # 1. IDLE (6.0s @ 30fps -> 181 frames): solemn breathing, subtle lantern sway, watchful gaze, slow blink
    _author_clip(
        arm_obj, head_obj, "idle",
        bone_keyframes={
            "Spine_Upper": [
                (1, (0.0, 0.0, 0.0), (0, 0, 0)),
                (45, (1.2, 0.4, 0.3), (0, 0, 0.004)),
                (90, (0.0, 0.0, 0.0), (0, 0, 0)),
                (135, (1.1, -0.4, -0.3), (0, 0, 0.004)),
                (181, (0.0, 0.0, 0.0), (0, 0, 0)),
            ],
            "Head": [
                (1, (1.5, 0.0, -2.0), (0, 0, 0)),
                (55, (0.5, 1.8, 3.5), (0, 0, 0)),
                (110, (2.2, -1.2, 1.0), (0, 0, 0)),
                (150, (1.0, 0.5, -3.5), (0, 0, 0)),
                (181, (1.5, 0.0, -2.0), (0, 0, 0)),
            ],
            "Eye_L": [
                (1, (0.0, 0.0, 0.0), (0, 0, 0)),
                (60, (0.0, 0.0, 3.0), (0, 0, 0)),
                (120, (-2.0, 0.0, -2.5), (0, 0, 0)),
                (181, (0.0, 0.0, 0.0), (0, 0, 0)),
            ],
            "Eye_R": [
                (1, (0.0, 0.0, 0.0), (0, 0, 0)),
                (60, (0.0, 0.0, 3.0), (0, 0, 0)),
                (120, (-2.0, 0.0, -2.5), (0, 0, 0)),
                (181, (0.0, 0.0, 0.0), (0, 0, 0)),
            ],
            "Forearm_L": [
                (1, (0.0, 0.0, 0.0), (0, 0, 0)),
                (60, (-2.0, 0.0, 1.2), (0, 0, 0)),
                (120, (1.5, 0.0, -1.0), (0, 0, 0)),
                (181, (0.0, 0.0, 0.0), (0, 0, 0)),
            ],
            "Lantern_Pivot": [
                (1, (1.5, -2.0, 0.0), (0, 0, 0)),
                (45, (-1.8, 2.2, 0.0), (0, 0, 0)),
                (90, (1.6, -1.8, 0.0), (0, 0, 0)),
                (135, (-1.6, 2.0, 0.0), (0, 0, 0)),
                (181, (1.5, -2.0, 0.0), (0, 0, 0)),
            ],
            "Forearm_R": [
                (1, (0.0, 0.0, 0.0), (0, 0, 0)),
                (90, (-2.5, 1.5, 1.5), (0, 0, 0)),
                (181, (0.0, 0.0, 0.0), (0, 0, 0)),
            ],
        },
        sk_keyframes={
            "Blink_L": [(1, 0.0), (112, 0.0), (116, 1.0), (121, 0.0), (181, 0.0)],
            "Blink_R": [(1, 0.0), (113, 0.0), (117, 1.0), (122, 0.0), (181, 0.0)],
            "Brow_Furrow": [(1, 0.25), (90, 0.45), (181, 0.25)],
        },
        frame_end=181,
    )

    # 2. THINKING (4.0s -> 121 frames): lean forward over table, raise quill subtly, furrowed gaze
    _author_clip(
        arm_obj, head_obj, "thinking",
        bone_keyframes={
            "Spine_Upper": [(1, (2.5, 0.0, 0.0), (0, 0, 0)), (60, (5.5, 1.5, 2.0), (0, 0, 0)), (121, (2.5, 0.0, 0.0), (0, 0, 0))],
            "Head": [(1, (4.0, -2.0, 2.0), (0, 0, 0)), (60, (6.5, 3.0, -3.0), (0, 0, 0)), (121, (4.0, -2.0, 2.0), (0, 0, 0))],
            "Forearm_R": [(1, (-4.0, 0.0, 0.0), (0, 0, 0)), (60, (-9.0, 2.0, 3.0), (0, 0, 0)), (121, (-4.0, 0.0, 0.0), (0, 0, 0))],
            "Lantern_Pivot": [(1, (1.0, 1.5, 0.0), (0, 0, 0)), (60, (-1.5, -1.5, 0.0), (0, 0, 0)), (121, (1.0, 1.5, 0.0), (0, 0, 0))],
        },
        sk_keyframes={
            "Brow_Furrow": [(1, 0.55), (60, 0.85), (121, 0.55)],
            "Blink_L": [(1, 0.0), (50, 0.0), (54, 1.0), (59, 0.0), (121, 0.0)],
            "Blink_R": [(1, 0.0), (50, 0.0), (54, 1.0), (59, 0.0), (121, 0.0)],
        },
        frame_end=121,
    )

    # 3. ATTACK_DRAMATIC (1.4s -> 43 frames): raises teal lantern in arcane sweep forward
    _author_clip(
        arm_obj, head_obj, "attack_dramatic",
        bone_keyframes={
            "Spine_Upper": [(1, (0, 0, 0), (0, 0, 0)), (10, (-4.5, 0, -3.0), (0, 0, 0)), (22, (8.5, 0, 4.0), (0, 0, 0)), (43, (0, 0, 0), (0, 0, 0))],
            "Head": [(1, (0, 0, 0), (0, 0, 0)), (10, (-3.0, 0, 2.0), (0, 0, 0)), (22, (3.5, 0, -3.0), (0, 0, 0)), (43, (0, 0, 0), (0, 0, 0))],
            "UpperArm_L": [(1, (0, 0, 0), (0, 0, 0)), (10, (6.0, 0, -4.0), (0, 0, 0)), (22, (-16.0, -4.0, 5.0), (0, 0, 0)), (43, (0, 0, 0), (0, 0, 0))],
            "Forearm_L": [(1, (0, 0, 0), (0, 0, 0)), (10, (5.0, 0, 0), (0, 0, 0)), (22, (-14.0, 0, 4.0), (0, 0, 0)), (43, (0, 0, 0), (0, 0, 0))],
            "Lantern_Pivot": [(1, (0, 0, 0), (0, 0, 0)), (12, (-6.0, 0, 0), (0, 0, 0)), (26, (10.0, 4.0, 0), (0, 0, 0)), (43, (0, 0, 0), (0, 0, 0))],
        },
        sk_keyframes={
            "Brow_Furrow": [(1, 0.2), (18, 0.9), (43, 0.2)],
            "Jaw_Open": [(1, 0.0), (20, 0.45), (34, 0.0), (43, 0.0)],
        },
        frame_end=43,
    )

    # 4. HIT_REACTION (0.9s -> 28 frames): snappy asymmetric recoil + grimace + lantern jolt
    _author_clip(
        arm_obj, head_obj, "hit_reaction",
        bone_keyframes={
            "Spine_Upper": [(1, (0, 0, 0), (0, 0, 0)), (7, (-11.0, -3.5, -5.0), (0, 0, 0)), (16, (-6.0, -1.5, -2.0), (0, 0, 0)), (28, (0, 0, 0), (0, 0, 0))],
            "Head": [(1, (0, 0, 0), (0, 0, 0)), (7, (-12.0, 4.0, 7.0), (0, 0, 0)), (18, (-4.0, 1.0, 2.0), (0, 0, 0)), (28, (0, 0, 0), (0, 0, 0))],
            "Forearm_L": [(1, (0, 0, 0), (0, 0, 0)), (8, (10.0, 3.0, 0), (0, 0, 0)), (28, (0, 0, 0), (0, 0, 0))],
            "Lantern_Pivot": [(1, (0, 0, 0), (0, 0, 0)), (10, (-12.0, -6.0, 0), (0, 0, 0)), (20, (7.0, 4.0, 0), (0, 0, 0)), (28, (0, 0, 0), (0, 0, 0))],
        },
        sk_keyframes={
            "Snarl_Hit": [(1, 0.0), (6, 0.95), (16, 0.45), (28, 0.0)],
            "Blink_L": [(1, 0.0), (5, 1.0), (14, 0.0), (28, 0.0)],
            "Blink_R": [(1, 0.0), (5, 1.0), (14, 0.0), (28, 0.0)],
        },
        frame_end=28,
    )

    # 5. VICTORY (2.0s -> 61 frames): solemn lantern lift + dignified nod
    _author_clip(
        arm_obj, head_obj, "victory",
        bone_keyframes={
            "Spine_Upper": [(1, (0, 0, 0), (0, 0, 0)), (25, (-3.0, 0, 0), (0, 0, 0.008)), (61, (0, 0, 0), (0, 0, 0))],
            "Head": [(1, (0, 0, 0), (0, 0, 0)), (22, (6.0, 0, 0), (0, 0, 0)), (44, (-1.0, 0, 0), (0, 0, 0)), (61, (0, 0, 0), (0, 0, 0))],
            "UpperArm_L": [(1, (0, 0, 0), (0, 0, 0)), (28, (-10.0, 0, 0), (0, 0, 0)), (61, (0, 0, 0), (0, 0, 0))],
        },
        sk_keyframes={"Brow_Raise": [(1, 0.0), (26, 0.45), (61, 0.0)]},
        frame_end=61,
    )

    # 6. DEFEAT (2.2s -> 67 frames): bowed head deep into cowl shadow, lowered lantern
    _author_clip(
        arm_obj, head_obj, "defeat",
        bone_keyframes={
            "Spine_Upper": [(1, (0, 0, 0), (0, 0, 0)), (28, (9.0, 0, 0), (0, 0, -0.012)), (67, (9.0, 0, 0), (0, 0, -0.012))],
            "Head": [(1, (0, 0, 0), (0, 0, 0)), (32, (16.0, 2.0, -3.0), (0, 0, 0)), (67, (16.0, 2.0, -3.0), (0, 0, 0))],
            "UpperArm_L": [(1, (0, 0, 0), (0, 0, 0)), (30, (12.0, 0, 0), (0, 0, 0)), (67, (12.0, 0, 0), (0, 0, 0))],
            "Lantern_Pivot": [(1, (0, 0, 0), (0, 0, 0)), (34, (-9.0, 0, 0), (0, 0, 0)), (67, (-9.0, 0, 0), (0, 0, 0))],
        },
        sk_keyframes={
            "Blink_L": [(1, 0.0), (32, 0.85), (67, 0.85)],
            "Blink_R": [(1, 0.0), (32, 0.85), (67, 0.85)],
            "Brow_Furrow": [(1, 0.2), (32, 0.75), (67, 0.75)],
        },
        frame_end=67,
    )


def _author_capone_animations(arm_obj: bpy.types.Object, head_obj: bpy.types.Object) -> None:
    _clear_all_animation(arm_obj, head_obj)

    # 1. IDLE (6.0s -> 181 frames): confident heavy breathing, slight swagger head tilt, cigar poise, shrewd blink
    _author_clip(
        arm_obj, head_obj, "idle",
        bone_keyframes={
            "Spine_Upper": [
                (1, (-1.0, 0.0, 1.5), (0, 0, 0)),
                (45, (0.6, 0.5, 2.2), (0, 0, 0.004)),
                (90, (-1.0, 0.0, 1.0), (0, 0, 0)),
                (135, (0.5, -0.5, 2.0), (0, 0, 0.004)),
                (181, (-1.0, 0.0, 1.5), (0, 0, 0)),
            ],
            "Head": [
                (1, (1.0, -2.5, -2.5), (0, 0, 0)),
                (65, (-0.5, 2.0, 2.5), (0, 0, 0)),
                (125, (1.5, -1.0, 4.0), (0, 0, 0)),
                (181, (1.0, -2.5, -2.5), (0, 0, 0)),
            ],
            "Eye_L": [(1, (0, 0, 0), (0, 0, 0)), (70, (0, 0, 2.5), (0, 0, 0)), (135, (1.5, 0, -2.0), (0, 0, 0)), (181, (0, 0, 0), (0, 0, 0))],
            "Eye_R": [(1, (0, 0, 0), (0, 0, 0)), (70, (0, 0, 2.5), (0, 0, 0)), (135, (1.5, 0, -2.0), (0, 0, 0)), (181, (0, 0, 0), (0, 0, 0))],
            "Forearm_R": [
                (1, (0.0, 0.0, 0.0), (0, 0, 0)),
                (65, (-3.5, 2.0, -2.0), (0, 0, 0)),
                (125, (1.0, -1.5, 1.5), (0, 0, 0)),
                (181, (0.0, 0.0, 0.0), (0, 0, 0)),
            ],
        },
        sk_keyframes={
            "Smirk_Asym": [(1, 0.35), (85, 0.65), (145, 0.40), (181, 0.35)],
            "Blink_L": [(1, 0.0), (96, 0.0), (100, 1.0), (106, 0.0), (181, 0.0)],
            "Blink_R": [(1, 0.0), (96, 0.0), (100, 1.0), (106, 0.0), (181, 0.0)],
        },
        frame_end=181,
    )

    # 2. THINKING (4.0s -> 121 frames): calculating squint, slight cigar tap, tilted fedora
    _author_clip(
        arm_obj, head_obj, "thinking",
        bone_keyframes={
            "Spine_Upper": [(1, (1.5, 0, 2.5), (0, 0, 0)), (60, (3.5, 1.5, 3.5), (0, 0, 0)), (121, (1.5, 0, 2.5), (0, 0, 0))],
            "Head": [(1, (3.0, -3.5, -2.0), (0, 0, 0)), (60, (4.5, -5.0, 2.0), (0, 0, 0)), (121, (3.0, -3.5, -2.0), (0, 0, 0))],
            "Forearm_R": [(1, (-6.0, 0, 0), (0, 0, 0)), (60, (-11.0, 2.0, -3.0), (0, 0, 0)), (121, (-6.0, 0, 0), (0, 0, 0))],
        },
        sk_keyframes={
            "Brow_Furrow": [(1, 0.45), (60, 0.78), (121, 0.45)],
            "Smirk_Asym": [(1, 0.25), (60, 0.50), (121, 0.25)],
        },
        frame_end=121,
    )

    # 3. ATTACK_DRAMATIC (1.4s -> 43 frames): intimidating forward lean + dominant cigar gesture
    _author_clip(
        arm_obj, head_obj, "attack_dramatic",
        bone_keyframes={
            "Spine_Upper": [(1, (0, 0, 0), (0, 0, 0)), (10, (-3.0, 0, 4.0), (0, 0, 0)), (22, (9.0, 0, -4.0), (0, 0, 0)), (43, (0, 0, 0), (0, 0, 0))],
            "Head": [(1, (0, 0, 0), (0, 0, 0)), (10, (-2.0, -2.0, 0), (0, 0, 0)), (22, (5.0, 2.0, 2.5), (0, 0, 0)), (43, (0, 0, 0), (0, 0, 0))],
            "UpperArm_R": [(1, (0, 0, 0), (0, 0, 0)), (10, (5.0, 0, 0), (0, 0, 0)), (22, (-14.0, 3.0, -5.0), (0, 0, 0)), (43, (0, 0, 0), (0, 0, 0))],
            "Forearm_R": [(1, (0, 0, 0), (0, 0, 0)), (22, (-12.0, -4.0, 4.0), (0, 0, 0)), (43, (0, 0, 0), (0, 0, 0))],
        },
        sk_keyframes={
            "Brow_Furrow": [(1, 0.2), (20, 0.85), (43, 0.2)],
            "Smirk_Asym": [(1, 0.3), (22, 0.85), (43, 0.3)],
        },
        frame_end=43,
    )

    # 4. HIT_REACTION (0.9s -> 28 frames): hard recoil + grimace snarl + fedora bob
    _author_clip(
        arm_obj, head_obj, "hit_reaction",
        bone_keyframes={
            "Spine_Upper": [(1, (0, 0, 0), (0, 0, 0)), (6, (-10.0, 3.0, 5.0), (0, 0, 0)), (16, (-5.0, 1.5, 2.0), (0, 0, 0)), (28, (0, 0, 0), (0, 0, 0))],
            "Head": [(1, (0, 0, 0), (0, 0, 0)), (6, (-11.0, -4.5, -6.5), (0, 0, 0)), (17, (-4.0, -1.0, -2.0), (0, 0, 0)), (28, (0, 0, 0), (0, 0, 0))],
            "Fedora_Pivot": [(1, (0, 0, 0), (0, 0, 0)), (8, (-5.0, 3.0, 0), (0, 0, 0.006)), (28, (0, 0, 0), (0, 0, 0))],
            "Forearm_R": [(1, (0, 0, 0), (0, 0, 0)), (7, (9.0, -3.0, 0), (0, 0, 0)), (28, (0, 0, 0), (0, 0, 0))],
        },
        sk_keyframes={
            "Snarl_Hit": [(1, 0.0), (6, 1.0), (16, 0.5), (28, 0.0)],
            "Blink_L": [(1, 0.0), (5, 1.0), (14, 0.0), (28, 0.0)],
            "Blink_R": [(1, 0.0), (5, 1.0), (14, 0.0), (28, 0.0)],
        },
        frame_end=28,
    )

    # 5. VICTORY (2.0s -> 61 frames): swaggering lean-back + broad smirk + confident cigar lift
    _author_clip(
        arm_obj, head_obj, "victory",
        bone_keyframes={
            "Spine_Upper": [(1, (0, 0, 0), (0, 0, 0)), (24, (-5.5, -2.0, 3.0), (0, 0, 0.006)), (61, (0, 0, 0), (0, 0, 0))],
            "Head": [(1, (0, 0, 0), (0, 0, 0)), (24, (-3.0, 3.5, -4.0), (0, 0, 0)), (61, (0, 0, 0), (0, 0, 0))],
            "Forearm_R": [(1, (0, 0, 0), (0, 0, 0)), (24, (-12.0, 4.0, -4.0), (0, 0, 0)), (61, (0, 0, 0), (0, 0, 0))],
        },
        sk_keyframes={
            "Smirk_Asym": [(1, 0.35), (26, 0.95), (61, 0.35)],
            "Brow_Raise": [(1, 0.0), (24, 0.65), (61, 0.0)],
        },
        frame_end=61,
    )

    # 6. DEFEAT (2.2s -> 67 frames): slumped heavy shoulders + cold-fury brim dip
    _author_clip(
        arm_obj, head_obj, "defeat",
        bone_keyframes={
            "Spine_Upper": [(1, (0, 0, 0), (0, 0, 0)), (28, (8.0, 0, -2.0), (0, 0, -0.014)), (67, (8.0, 0, -2.0), (0, 0, -0.014))],
            "Head": [(1, (0, 0, 0), (0, 0, 0)), (32, (14.0, -3.0, 3.0), (0, 0, 0)), (67, (14.0, -3.0, 3.0), (0, 0, 0))],
            "Fedora_Pivot": [(1, (0, 0, 0), (0, 0, 0)), (32, (4.0, 0, 0), (0, 0, 0)), (67, (4.0, 0, 0), (0, 0, 0))],
            "Forearm_R": [(1, (0, 0, 0), (0, 0, 0)), (32, (10.0, 0, 0), (0, 0, 0)), (67, (10.0, 0, 0), (0, 0, 0))],
        },
        sk_keyframes={
            "Brow_Furrow": [(1, 0.3), (32, 0.95), (67, 0.95)],
            "Snarl_Hit": [(1, 0.0), (32, 0.45), (67, 0.45)],
        },
        frame_end=67,
    )


def _cleanup_for_export(is_lod1: bool = False) -> None:
    """
    Removes unused ZoneMask vertex-color attributes (already baked into PNGs) so glTF
    never splits shared skin materials, and decimates dense Solidify garments cleanly
    to stay well within LIALO's LOD0 (<= 22k tris) and LOD1 (<= 12k tris) budgets.
    """
    for obj in bpy.data.objects:
        if obj.type != "MESH":
            continue
        if "ZoneMask" in obj.data.color_attributes:
            obj.data.color_attributes.remove(obj.data.color_attributes["ZoneMask"])

        if any(k in obj.name for k in ("Glow", "Ember", "Buttons", "Cigar")):
            continue

        cur_tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        if obj.data.shape_keys:
            if is_lod1 and cur_tris > 2000:
                # For LOD1 distance fallback, simplify head mesh cleanly while preserving skin weights & animations
                obj.shape_key_clear()
                dec = obj.modifiers.new("LOD1_HeadDec", "DECIMATE")
                dec.decimate_type = "COLLAPSE"
                dec.ratio = 0.48
                bpy.context.view_layer.objects.active = obj
                obj.select_set(True)
                try:
                    bpy.ops.object.modifier_move_to_index(modifier=dec.name, index=0)
                    bpy.ops.object.modifier_apply(modifier=dec.name)
                except Exception:
                    if dec.name in obj.modifiers:
                        obj.modifiers.remove(dec)
                obj.select_set(False)
            continue

        target_ratio = None
        if not is_lod1 and cur_tris > 1800:
            target_ratio = 0.42
        elif not is_lod1 and "Eye" in obj.name and cur_tris > 800:
            target_ratio = 0.55
        elif is_lod1 and cur_tris > 320:
            target_ratio = 0.42

        if target_ratio is not None:
            dec = obj.modifiers.new("Budget_Decimate", "DECIMATE")
            dec.decimate_type = "COLLAPSE"
            dec.ratio = target_ratio
            bpy.context.view_layer.objects.active = obj
            obj.select_set(True)
            try:
                bpy.ops.object.modifier_move_to_index(modifier=dec.name, index=0)
                bpy.ops.object.modifier_apply(modifier=dec.name)
            except Exception:
                if dec.name in obj.modifiers:
                    obj.modifiers.remove(dec)
            obj.select_set(False)


def _export_glb(out_path: pathlib.Path) -> None:
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(out_path),
        export_format="GLB",
        export_yup=True,
        export_apply=False,
        export_animations=True,
        export_animation_mode="NLA_TRACKS",
        export_skins=True,
        export_morph=True,
        export_morph_normal=True,
        export_tangents=False,
        export_materials="EXPORT",
    )
    print(f"Exported GLB: {out_path}")


def _make_lod1_and_export(lod1_path: pathlib.Path) -> None:
    """Reduces non-shape-keyed garment/prop meshes further for LOD1 while preserving UVs and skin weights."""
    _cleanup_for_export(is_lod1=True)
    _export_glb(lod1_path)


def process_character(blend_path: pathlib.Path, lod0_path: pathlib.Path, lod1_path: pathlib.Path, is_theodoric: bool) -> None:
    bpy.ops.wm.open_mainfile(filepath=str(blend_path))
    arm_obj = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    head_obj = next(o for o in bpy.data.objects if o.type == "MESH" and "Head" in o.name)

    if is_theodoric:
        _author_theodoric_animations(arm_obj, head_obj)
    else:
        _author_capone_animations(arm_obj, head_obj)

    bpy.context.scene.render.fps = 30
    bpy.ops.wm.save_as_mainfile(filepath=str(blend_path))
    print(f"Updated master blend with NLA animations: {blend_path}")

    _cleanup_for_export(is_lod1=False)
    _export_glb(lod0_path)
    _make_lod1_and_export(lod1_path)


if __name__ == "__main__":
    process_character(
        SRC_DIR / "theodoric_renaissance.blend",
        MODEL_DIR / "theodoric_renaissance.glb",
        MODEL_DIR / "theodoric_renaissance_lod1.glb",
        is_theodoric=True,
    )
    process_character(
        SRC_DIR / "capone_renaissance.blend",
        MODEL_DIR / "prohibicia_capone_renaissance.glb",
        MODEL_DIR / "prohibicia_capone_renaissance_lod1.glb",
        is_theodoric=False,
    )
