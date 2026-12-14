import os
import json
import subprocess
import urllib.parse
import xml.etree.ElementTree as ET

# ==============================================================================
# INDEPENDENT FINAL EXPORT & EDITABLE PROJECT VERIFICATION SUITE (RULE 5)
# ==============================================================================

PROD_ROOT = r"D:\LIALO_PROMO_PRODUCTION"
EXPORTS = [
    ("Video 01", os.path.join(PROD_ROOT, "exports", "01_LIALO_PHONK_GAMEPLAY_EDIT.mp4"), 18.0, 23.0),
    ("Video 02", os.path.join(PROD_ROOT, "exports", "02_LIALO_SPOTLIGHT_3D_CINEMATIC.mp4"), 15.0, 20.0),
]
QA_DIR = os.path.join(PROD_ROOT, "qa_verification")
os.makedirs(QA_DIR, exist_ok=True)


def verify_mp4(label, path, min_dur, max_dur):
    print(f"\n=== VERIFYING {label}: {os.path.basename(path)} ===")
    assert os.path.exists(path), f"MISSING EXPORT: {path}"
    size_mb = os.path.getsize(path) / (1024 * 1024)
    raw = subprocess.check_output([
        "ffprobe", "-v", "error", "-show_format", "-show_streams", "-of", "json", path
    ], text=True)
    info = json.loads(raw)
    v_stream = next(s for s in info["streams"] if s["codec_type"] == "video")
    a_stream = next(s for s in info["streams"] if s["codec_type"] == "audio")
    dur = float(info["format"]["duration"])
    w, h = int(v_stream["width"]), int(v_stream["height"])
    fps_parts = v_stream["r_frame_rate"].split("/")
    fps = float(fps_parts[0]) / float(fps_parts[1])
    v_codec = v_stream["codec_name"]
    pix_fmt = v_stream["pix_fmt"]
    dar = v_stream.get("display_aspect_ratio", f"{w}:{h}")
    a_codec = a_stream["codec_name"]
    a_sr = int(a_stream["sample_rate"])
    a_ch = int(a_stream["channels"])

    # Loudness & peak check
    eb = subprocess.run(
        ["ffmpeg", "-i", path, "-af", "ebur128=peak=true", "-f", "null", "-"],
        capture_output=True, text=True
    )
    i_lufs = [l.strip() for l in eb.stderr.splitlines() if l.strip().startswith("I:")][-1]
    peak_db = [l.strip() for l in eb.stderr.splitlines() if l.strip().startswith("Peak:")][-1]

    print(f"  File size : {size_mb:.2f} MB")
    print(f"  Video     : {w}x{h} (DAR {dar}), {fps:.2f} FPS, {v_codec} ({pix_fmt}), duration={dur:.2f}s (target {min_dur}-{max_dur}s)")
    print(f"  Audio     : {a_codec}, {a_sr} Hz, {a_ch} ch | {i_lufs} | {peak_db}")

    assert (w, h) == (1080, 1920), f"Bad resolution: {w}x{h}"
    assert fps >= 30.0, f"FPS below 30: {fps}"
    assert v_codec == "h264", f"Not H.264: {v_codec}"
    assert min_dur <= dur <= max_dur, f"Duration {dur:.2f}s outside [{min_dur}, {max_dur}]"
    assert a_codec == "aac" and a_ch == 2, f"Bad audio: {a_codec}/{a_ch}"

    # Extract full-timeline 5x4 contact sheet (20 frames beginning-to-end) + 0-2.5s hook sheet (10 frames)
    tag = "v01" if "01_" in os.path.basename(path) else "v02"
    full_sheet = os.path.join(QA_DIR, f"{tag}_full_20f_contact.png")
    hook_sheet = os.path.join(QA_DIR, f"{tag}_hook_2500ms_contact.png")
    subprocess.check_call([
        "ffmpeg", "-y", "-v", "error", "-i", path,
        "-vf", f"fps=20/{dur:.3f},scale=270:480,tile=5x4", "-frames:v", "1", full_sheet
    ])
    subprocess.check_call([
        "ffmpeg", "-y", "-v", "error", "-i", path, "-t", "2.6",
        "-vf", "fps=4,scale=270:480,tile=5x2", "-frames:v", "1", hook_sheet
    ])
    print(f"  QA Sheets : {full_sheet} & {hook_sheet}")
    return True


def verify_fcpxml(path):
    assert os.path.exists(path), f"Missing FCPXML: {path}"
    tree = ET.parse(path)
    root = tree.getroot()
    assert root.tag == "fcpxml", f"Invalid FCPXML root: {root.tag}"
    reps = root.findall(".//media-rep")
    assert len(reps) >= 2, f"FCPXML has too few media reps: {len(reps)}"
    for r in reps:
        src = r.attrib["src"]
        local_p = urllib.parse.unquote(src.replace("file:///", ""))
        assert os.path.exists(local_p), f"Broken FCPXML dependency: {local_p}"
    print(f"[FCPXML OK] {os.path.basename(path)} -> {len(reps)} verified media dependencies")


def verify_blends():
    blends = [
        os.path.join(PROD_ROOT, "01_video01_phonk", "project", "01_lialo_phonk_3d_inserts.blend"),
        os.path.join(PROD_ROOT, "01_video01_phonk", "project", "01_LIALO_PHONK_EDIT_VSE.blend"),
        os.path.join(PROD_ROOT, "02_video02_spotlight", "blender", "02_lialo_spotlight_cinematic.blend"),
        os.path.join(PROD_ROOT, "02_video02_spotlight", "project", "02_LIALO_SPOTLIGHT_EDIT_VSE.blend"),
    ]
    blender_exe = r"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe"
    check_expr = (
        "import bpy, os, sys; "
        "sc = bpy.context.scene; "
        "imgs = [i.name for i in bpy.data.images if i.name != 'Render Result']; "
        "packed = sum(1 for i in bpy.data.images if i.packed_file is not None); "
        "se = sc.sequence_editor; "
        "n_strips = len(se.strips if hasattr(se, 'strips') else se.sequences) if se else 0; "
        "print(f'REOPEN_OK file={os.path.basename(bpy.data.filepath)} res={sc.render.resolution_x}x{sc.render.resolution_y}@{sc.render.fps} frames={sc.frame_start}-{sc.frame_end} objs={len(bpy.data.objects)} imgs={len(imgs)} packed={packed} vse_strips={n_strips}')"
    )
    for b in blends:
        assert os.path.exists(b), f"Missing .blend: {b}"
        out = subprocess.check_output([blender_exe, "-b", b, "--python-expr", check_expr], text=True, stderr=subprocess.STDOUT)
        ok_lines = [l for l in out.splitlines() if "REOPEN_OK" in l]
        assert ok_lines, f"Failed to reopen {b}:\n{out[-500:]}"
        print(f"  {ok_lines[0]}")


if __name__ == "__main__":
    for label, path, mn, mx in EXPORTS:
        verify_mp4(label, path, mn, mx)
    print("\n=== VERIFYING EDITABLE PROJECTS (FCPXML + BLENDER .BLEND) ===")
    verify_fcpxml(os.path.join(PROD_ROOT, "01_video01_phonk", "project", "01_LIALO_PHONK_GAMEPLAY_EDIT.fcpxml"))
    verify_fcpxml(os.path.join(PROD_ROOT, "02_video02_spotlight", "project", "02_LIALO_SPOTLIGHT_3D_CINEMATIC.fcpxml"))
    verify_blends()
    print("\nALL AUTOMATED TECHNICAL VERIFICATIONS PASSED!")
