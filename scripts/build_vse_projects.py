import bpy
import os
import json

# ==============================================================================
# BLENDER 5.3 VIDEO SEQUENCE EDITOR (VSE) EDITABLE TIMELINE GENERATOR
# Builds reopenable .blend VSE editing projects for both Video 01 and Video 02
# referencing the clean intermediate source clips and mastered audio tracks.
# ==============================================================================

PROD_ROOT = r"D:\LIALO_PROMO_PRODUCTION"
V1_DIR = os.path.join(PROD_ROOT, "01_video01_phonk")
V2_DIR = os.path.join(PROD_ROOT, "02_video02_spotlight")


def build_vse_blend(out_blend, total_frames, clips, audio_path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.resolution_x = 1080
    scene.render.resolution_y = 1920
    scene.render.resolution_percentage = 100
    scene.render.fps = 30
    scene.frame_start = 1
    scene.frame_end = total_frames
    scene.sequence_editor_create()
    se = scene.sequence_editor

    # Blender 5.x uses se.strips (fallback se.sequences)
    strips = se.strips if hasattr(se, "strips") else se.sequences

    # Add audio strip on channel 1
    strips.new_sound(
        name=os.path.basename(audio_path),
        filepath=audio_path,
        channel=1,
        frame_start=1,
    )

    # Add video clips sequentially on channel 2
    for c in clips:
        st = strips.new_movie(
            name=c["id"],
            filepath=c["mp4"],
            channel=2,
            frame_start=c["timeline_start"] + 1,
        )
        # Trim strip end to match exact timeline slot
        desired_end = c["timeline_start"] + 1 + c["timeline_frames"]
        if hasattr(st, "frame_final_end"):
            st.frame_final_end = desired_end

    # H.264 MP4 output preset preconfigured inside the .blend (Blender 5.3 compatible)
    if hasattr(scene.render.image_settings, "media_type"):
        scene.render.image_settings.media_type = 'VIDEO'
    else:
        scene.render.image_settings.file_format = 'FFMPEG'
    scene.render.ffmpeg.format = 'MPEG4'
    scene.render.ffmpeg.codec = 'H264'
    scene.render.ffmpeg.audio_codec = 'AAC'
    scene.render.ffmpeg.audio_bitrate = 256

    bpy.ops.wm.save_as_mainfile(filepath=out_blend)
    print(f"[VSE_BLEND] Saved editable VSE timeline -> {out_blend} ({len(clips)} video strips + 1 audio strip)")


def main():
    # Video 01 VSE Timeline
    m1_path = os.path.join(V1_DIR, "project", "01_phonk_timeline_manifest.json")
    with open(m1_path, "r", encoding="utf-8") as f:
        m1 = json.load(f)
    inter1 = os.path.join(V1_DIR, "project", "source_clips_mp4")
    v1_clips = [
        {
            "id": c["id"],
            "mp4": os.path.join(inter1, f"{c['id']}.mp4"),
            "timeline_start": c["timeline_start"],
            "timeline_frames": c["timeline_frames"],
        }
        for c in m1["clips"]
    ]
    build_vse_blend(
        os.path.join(V1_DIR, "project", "01_LIALO_PHONK_EDIT_VSE.blend"),
        m1["total_frames"], v1_clips, m1["audio"]
    )

    # Video 02 VSE Timeline
    v2_clips = [{
        "id": "02_blender_3d_master_pass",
        "mp4": os.path.join(V2_DIR, "project", "source_clips_mp4", "02_blender_3d_master_pass.mp4"),
        "timeline_start": 0,
        "timeline_frames": 540,
    }]
    build_vse_blend(
        os.path.join(V2_DIR, "project", "02_LIALO_SPOTLIGHT_EDIT_VSE.blend"),
        540, v2_clips, os.path.join(V2_DIR, "audio", "02_spotlight_master.wav")
    )


if __name__ == "__main__":
    main()
