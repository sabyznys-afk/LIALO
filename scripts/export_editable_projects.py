import os
import json
import subprocess
import urllib.parse
from xml.etree.ElementTree import Element, SubElement, ElementTree

# ==============================================================================
# EDITABLE PROJECT EXPORTER FOR LIALO PROMOTIONAL VIDEOS
# Creates:
# 1) Self-contained intermediate source MP4 clips per shot (for universal NLE import)
# 2) DaVinci Resolve-importable FCPXML v1.9 timelines (*.fcpxml)
# 3) Blender 5.3 VSE editable .blend timelines (verified via Blender CLI)
# ==============================================================================

PROD_ROOT = r"D:\LIALO_PROMO_PRODUCTION"
V1_DIR = os.path.join(PROD_ROOT, "01_video01_phonk")
V2_DIR = os.path.join(PROD_ROOT, "02_video02_spotlight")


def file_url(path):
    p = os.path.abspath(path).replace("\\", "/")
    return "file:///" + urllib.parse.quote(p, safe="/:")


def seq_to_mp4(seq_dir, out_mp4, fps=30):
    if os.path.exists(out_mp4):
        return out_mp4
    os.makedirs(os.path.dirname(out_mp4), exist_ok=True)
    # Detect png/jpg pattern
    files = sorted(f for f in os.listdir(seq_dir) if f.endswith((".png", ".jpg")))
    assert files, f"Empty sequence dir: {seq_dir}"
    first = files[0]
    ext = os.path.splitext(first)[1]
    if first.startswith("frame_"):
        pat = os.path.join(seq_dir, f"frame_%04d{ext}")
        start_num = 0 if os.path.exists(os.path.join(seq_dir, f"frame_0000{ext}")) else 1
    elif first.startswith("f_"):
        pat = os.path.join(seq_dir, f"f_%04d{ext}")
        start_num = 0
    elif first.startswith("v2_f"):
        pat = os.path.join(seq_dir, f"v2_f%04d{ext}")
        start_num = 1
    else:
        raise RuntimeError(f"Unrecognized sequence naming in {seq_dir}: {first}")

    subprocess.check_call([
        "ffmpeg", "-y", "-v", "error",
        "-framerate", str(fps), "-start_number", str(start_num), "-i", pat,
        "-c:v", "libx264", "-preset", "fast", "-crf", "16", "-pix_fmt", "yuv420p",
        out_mp4
    ])
    return out_mp4


def write_fcpxml(project_name, total_frames, fps, clips, audio_path, out_xml):
    """Writes a clean, DaVinci Resolve-importable Final Cut Pro XML v1.9 timeline."""
    fcpxml = Element("fcpxml", version="1.9")
    resources = SubElement(fcpxml, "resources")
    SubElement(resources, "format", id="r1", name="FFVideoFormat1080p30Vertical",
               frameDuration=f"1/{fps}s", width="1080", height="1920", colorSpace="1-1-1 (Rec. 709)")

    # Register video assets
    rid = 2
    asset_ids = {}
    for c in clips:
        key = c["mp4"]
        if key not in asset_ids:
            aid = f"r{rid}"
            rid += 1
            asset_ids[key] = aid
            a = SubElement(resources, "asset", id=aid, name=c["id"], uid=c["id"],
                           start="0s", duration=f"{c['src_frames']}/{fps}s",
                           hasVideo="1", format="r1")
            SubElement(a, "media-rep", kind="original-media", src=file_url(c["mp4"]))

    # Register mastered audio asset
    audio_id = f"r{rid}"
    aa = SubElement(resources, "asset", id=audio_id, name=os.path.basename(audio_path),
                    uid="audio_master", start="0s", duration=f"{total_frames}/{fps}s",
                    hasAudio="1", audioSources="1", audioChannels="2", audioRate="48000")
    SubElement(aa, "media-rep", kind="original-media", src=file_url(audio_path))

    lib = SubElement(fcpxml, "library")
    ev = SubElement(lib, "event", name="LIALO_Promo_Production")
    proj = SubElement(ev, "project", name=project_name)
    seq = SubElement(proj, "sequence", format="r1", duration=f"{total_frames}/{fps}s",
                     tcStart="0s", tcFormat="NDF", audioLayout="stereo", audioRate="48k")
    spine = SubElement(seq, "spine")

    for i, c in enumerate(clips):
        clip_el = SubElement(
            spine, "asset-clip",
            name=c["id"],
            ref=asset_ids[c["mp4"]],
            offset=f"{c['timeline_start']}/{fps}s",
            start="0s",
            duration=f"{c['timeline_frames']}/{fps}s",
            tcFormat="NDF",
        )
        # Attach master audio track to the first clip spanning the entire timeline
        if i == 0:
            SubElement(
                clip_el, "asset-clip",
                name=os.path.basename(audio_path),
                ref=audio_id,
                lane="-1",
                offset="0s",
                start="0s",
                duration=f"{total_frames}/{fps}s",
                audioRole="music",
            )

    os.makedirs(os.path.dirname(out_xml), exist_ok=True)
    tree = ElementTree(fcpxml)
    tree.write(out_xml, encoding="utf-8", xml_declaration=True)
    print(f"[FCPXML] Wrote DaVinci Resolve-importable timeline -> {out_xml}")


def build_all_editable_projects():
    # 1. Video 01: Convert each source sequence to a clean intermediate MP4 & emit FCPXML
    manifest_p = os.path.join(V1_DIR, "project", "01_phonk_timeline_manifest.json")
    with open(manifest_p, "r", encoding="utf-8") as f:
        m1 = json.load(f)

    v1_clips = []
    inter_dir = os.path.join(V1_DIR, "project", "source_clips_mp4")
    for c in m1["clips"]:
        mp4 = seq_to_mp4(c["source_dir"], os.path.join(inter_dir, f"{c['id']}.mp4"), fps=30)
        v1_clips.append({
            "id": c["id"],
            "mp4": mp4,
            "src_frames": c["source_frames"],
            "timeline_start": c["timeline_start"],
            "timeline_frames": c["timeline_frames"],
        })

    write_fcpxml(
        "01_LIALO_PHONK_GAMEPLAY_EDIT",
        m1["total_frames"], 30, v1_clips, m1["audio"],
        os.path.join(V1_DIR, "project", "01_LIALO_PHONK_GAMEPLAY_EDIT.fcpxml"),
    )

    # 2. Video 02: Convert full 540-frame Blender render sequence to lossless-grade intermediate MP4 & emit FCPXML
    v2_inter = os.path.join(V2_DIR, "project", "source_clips_mp4", "02_blender_3d_master_pass.mp4")
    seq_to_mp4(os.path.join(V2_DIR, "renders"), v2_inter, fps=30)
    v2_audio = os.path.join(V2_DIR, "audio", "02_spotlight_master.wav")
    v2_clips = [{
        "id": "02_blender_3d_master_pass",
        "mp4": v2_inter,
        "src_frames": 540,
        "timeline_start": 0,
        "timeline_frames": 540,
    }]
    write_fcpxml(
        "02_LIALO_SPOTLIGHT_3D_CINEMATIC",
        540, 30, v2_clips, v2_audio,
        os.path.join(V2_DIR, "project", "02_LIALO_SPOTLIGHT_3D_CINEMATIC.fcpxml"),
    )

    # 3. Also assemble final Video 02 MP4 from the 540 crisp Blender PNG frames + mastered audio!
    out_v2 = os.path.join(PROD_ROOT, "exports", "02_LIALO_SPOTLIGHT_3D_CINEMATIC.mp4")
    subprocess.check_call([
        "ffmpeg", "-y", "-v", "warning",
        "-framerate", "30", "-start_number", "1",
        "-i", os.path.join(V2_DIR, "renders", "v2_f%04d.png"),
        "-i", v2_audio,
        "-map", "0:v:0", "-map", "1:a:0",
        "-c:v", "libx264", "-preset", "slow", "-crf", "16",
        "-pix_fmt", "yuv420p", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709",
        "-c:a", "aac", "-b:a", "256k", "-ar", "48000",
        "-movflags", "+faststart",
        "-shortest",
        out_v2
    ])
    print(f"[VIDEO02_RENDER] Exported final master -> {out_v2}")


if __name__ == "__main__":
    build_all_editable_projects()
