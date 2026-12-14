import os
import glob
import math
import json
import shutil
import subprocess
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageEnhance, ImageFilter

# ==============================================================================
# LIALO — VIDEO 01: "PHONK GAMEPLAY EDIT" ASSEMBLER & COMPOSITOR
# - 1080x1920 (9:16), 30 FPS, 20.50s (615 frames)
# - 100% Authentic LIALO Gameplay (Godot 4.7.2) + Original Blender 5.3 3D Inserts
# - Zero AI-generated video/visuals
# - Beat-synchronized cuts (142 BPM grid), velocity speed ramps, controlled
#   impact zooms/flashes, mobile-safe kinetic typography (LialoDisplay.ttf)
# ==============================================================================

W, H, FPS = 1080, 1920, 30
TOTAL_FRAMES = 615  # 20.50 seconds

V1_DIR = r"D:\LIALO_PROMO_PRODUCTION\01_video01_phonk"
RAW_GODOT = os.path.join(V1_DIR, "footage", "raw_godot")
BLENDER_INSERTS = os.path.join(V1_DIR, "footage", "blender_3d_inserts")
AUDIO_MASTER = os.path.join(V1_DIR, "audio", "01_phonk_master.wav")
FONT_PATH = r"D:\downpour-godot\assets\fonts\LialoDisplay.ttf"
OUT_MP4 = r"D:\LIALO_PROMO_PRODUCTION\exports\01_LIALO_PHONK_GAMEPLAY_EDIT.mp4"
TIMELINE_JSON = os.path.join(V1_DIR, "project", "01_phonk_timeline_manifest.json")

# Ensure authentic 1080x1920 Godot 2.5D boss portrait captures are copied into isolated footage folder
BOSS_SRC_BASE = r"D:\downpour-godot\social_output\final\raw_godot_3d"
for bdir in ["v1_boss_ramesses", "v1_boss_caesar", "v1_boss_charles", "v1_boss_bonny", "v1_boss_capone"]:
    src_d = os.path.join(BOSS_SRC_BASE, bdir)
    dst_d = os.path.join(RAW_GODOT, bdir)
    if os.path.exists(src_d) and not os.path.exists(dst_d):
        shutil.copytree(src_d, dst_d)


def load_seq(folder):
    files = sorted(glob.glob(os.path.join(folder, "*.png")) + glob.glob(os.path.join(folder, "*.jpg")))
    assert len(files) > 0, f"No frames found in {folder}"
    return files


def velocity_map(u, mode="ramp_punch"):
    """Maps normalized clip progress u in [0,1] to non-linear velocity curve."""
    u = max(0.0, min(1.0, u))
    if mode == "linear":
        return u
    elif mode == "ramp_punch":
        # Fast burst in (0..0.25), slow-mo hero stretch (0.25..0.75), fast whip out (0.75..1.0)
        return 0.5 + 0.5 * math.sin((u - 0.5) * math.pi) * 0.45 + (u - 0.5) * 0.55
    elif mode == "fast_slow":
        # Explosive entrance decelerating into dramatic slow-mo hold
        return 1.0 - (1.0 - u) ** 2.2
    elif mode == "slow_fast":
        # Build tension then accelerate out into the next beat cut
        return u ** 1.85
    return u


def apply_impact_transform(img_rgb, zoom=1.0, dx=0.0, dy=0.0, flash=0.0, chroma_px=0, vignette=0.22):
    """Applies crisp camera zoom-punch, micro-shake, warm gold flash, micro-chromatic edge, and subtle vignette."""
    arr = np.asarray(img_rgb, dtype=np.float32)

    # Zoom & shake crop via high-quality Pillow Lanczos
    if abs(zoom - 1.0) > 0.001 or abs(dx) > 0.5 or abs(dy) > 0.5:
        zw = max(16, int(round(W / zoom)))
        zh = max(16, int(round(H / zoom)))
        cx = W * 0.5 + dx
        cy = H * 0.5 + dy
        x0 = max(0, min(W - zw, int(round(cx - zw * 0.5))))
        y0 = max(0, min(H - zh, int(round(cy - zh * 0.5))))
        crop = img_rgb.crop((x0, y0, x0 + zw, y0 + zh)).resize((W, H), Image.Resampling.BILINEAR)
        arr = np.asarray(crop, dtype=np.float32)

    # Controlled micro-chromatic impact pulse (strictly 1-4px on beat-drop impact frames)
    if chroma_px >= 1:
        shifted = arr.copy()
        shifted[:, chroma_px:, 0] = arr[:, :-chroma_px, 0]
        shifted[:, :-chroma_px, 2] = arr[:, chroma_px:, 2]
        arr = shifted

    # Warm gold/ivory impact flash (never harsh clipping)
    if flash > 0.005:
        tint = np.array([255.0, 240.0, 200.0], dtype=np.float32)
        arr = arr * (1.0 - flash) + tint * flash

    # Subtle rich contrast boost + vignette
    if vignette > 0.01:
        arr *= _VIGNETTE_MASK

    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB")


# Precompute subtle warm theatrical vignette mask once
_yy, _xx = np.mgrid[0:H, 0:W].astype(np.float32)
_nx = (_xx - W * 0.5) / (W * 0.55)
_ny = (_yy - H * 0.5) / (H * 0.55)
_rad = np.sqrt(_nx * _nx + _ny * _ny)
_VIGNETTE_MASK = np.clip(1.0 - 0.30 * np.maximum(0.0, _rad - 0.55) ** 1.8, 0.58, 1.0)[:, :, None]


def draw_centered_text(draw, text, y_center, font_size, fill=(252, 240, 210), stroke_fill=(16, 10, 6), stroke_w=7, alpha=1.0):
    if alpha <= 0.02:
        return
    font = ImageFont.truetype(FONT_PATH, font_size)
    bbox = draw.textbbox((0, 0), text, font=font, stroke_width=stroke_w)
    tw = bbox[2] - bbox[0]
    th = bbox[3] - bbox[1]
    x = (W - tw) // 2
    y = int(round(y_center - th * 0.5))
    # Soft drop shadow + crisp ink outline for 100% mobile readability
    f_col = (fill[0], fill[1], fill[2], int(255 * alpha))
    s_col = (stroke_fill[0], stroke_fill[1], stroke_fill[2], int(245 * alpha))
    draw.text((x + 4, y + 6), text, font=font, fill=(0, 0, 0, int(175 * alpha)), stroke_width=stroke_w, stroke_fill=(0, 0, 0, int(175 * alpha)))
    draw.text((x, y), text, font=font, fill=f_col, stroke_width=stroke_w, stroke_fill=s_col)


def build_video01():
    # Define beat-synced shot list (total = 615 frames = 20.50s @ 30 FPS)
    # Every cut aligns directly to 142 BPM Phonk beat grid anchored at 1.90s (frame 57)!
    shots = [
        # 0.00s - 1.90s (57f): OPENING HOOK — Blender 3D CERVEN_7 Card Slam onto dark walnut
        {"id": "hook_card",       "dir": os.path.join(BLENDER_INSERTS, "hook_card"), "frames": 57, "vel": "linear",     "impact": False, "range": (0.0, 0.98), "tag": None},
        # 1.90s - 3.59s (51f): BEAT DROP #1 — Live Godot 3D Battle Table (Al Capone 1929 Chicago)
        {"id": "battle_capone",   "dir": os.path.join(RAW_GODOT, "battle_capone"),   "frames": 51, "vel": "fast_slow",  "impact": True,  "range": (0.05, 0.95), "tag": None, "flash_word": None},
        # 3.59s - 4.85s (38f): POWER VFX #1 — SPEC_STORM Lightning Blade (exact peak VFX window 0.04..0.48!)
        {"id": "pwr_storm",       "dir": os.path.join(RAW_GODOT, "pwr_storm"),       "frames": 38, "vel": "ramp_punch", "impact": True,  "range": (0.04, 0.48), "tag": "STORM BLADE", "flash_word": "POWER"},
        # 4.85s - 6.12s (38f): POWER VFX #2 — SPEC_HEX Chained Grimoire (exact peak VFX window 0.04..0.52!)
        {"id": "pwr_hex",         "dir": os.path.join(RAW_GODOT, "pwr_hex"),         "frames": 38, "vel": "ramp_punch", "impact": True,  "range": (0.04, 0.52), "tag": "CURSED HEX"},
        # 6.12s - 6.97s (25f): POWER VFX #3 — SPEC_VAMPIRE Blood Chalice (exact peak VFX window 0.08..0.52!)
        {"id": "pwr_vampire",     "dir": os.path.join(RAW_GODOT, "pwr_vampire"),     "frames": 25, "vel": "fast_slow",  "impact": True,  "range": (0.08, 0.52), "tag": "BLOOD CHALICE"},
        # 6.97s - 7.82s (26f): POWER VFX #4 — SPEC_ERA_RA Solar Eye (exact peak VFX window 0.04..0.52!)
        {"id": "pwr_era_ra",      "dir": os.path.join(RAW_GODOT, "pwr_era_ra"),      "frames": 26, "vel": "fast_slow",  "impact": True,  "range": (0.04, 0.52), "tag": "EYE OF RA"},
        # 7.82s - 9.09s (38f): LIVE GAMEPLAY + RELICS — Ancient Egypt (Ramesses Battle Table)
        {"id": "battle_ramesses", "dir": os.path.join(RAW_GODOT, "battle_ramesses"), "frames": 38, "vel": "ramp_punch", "impact": True,  "range": (0.08, 0.95), "tag": "ANCIENT EGYPT", "flash_word": "RELICS"},
        # 9.09s - 10.35s (38f): LIVE GAMEPLAY — Medieval Bohemia (Charles IV Battle Table)
        {"id": "battle_charles",  "dir": os.path.join(RAW_GODOT, "battle_charles"),  "frames": 38, "vel": "ramp_punch", "impact": True,  "range": (0.08, 0.95), "tag": "KINGDOM OF BOHEMIA"},
        # 10.35s - 11.20s (25f): CARD VORTEX — Real Godot Lobby Maelstrom accelerating into Boss Gauntlet
        {"id": "lobby_maelstrom", "dir": os.path.join(RAW_GODOT, "lobby_maelstrom"), "frames": 25, "vel": "slow_fast",  "impact": True,  "range": (0.05, 0.95), "tag": None},
        # 11.20s - 15.85s: 5-BOSS BEAT-SYNCED GAUNTLET (Exact 2-beat impact cuts!)
        {"id": "boss_ramesses",   "dir": os.path.join(RAW_GODOT, "v1_boss_ramesses"),"frames": 26, "vel": "fast_slow",  "impact": True,  "range": (0.05, 0.95), "tag": "PHARAOH RAMESSES"},
        {"id": "boss_caesar",     "dir": os.path.join(RAW_GODOT, "v1_boss_caesar"),  "frames": 25, "vel": "fast_slow",  "impact": True,  "range": (0.05, 0.95), "tag": "JULIUS CAESAR"},
        {"id": "boss_charles",    "dir": os.path.join(RAW_GODOT, "v1_boss_charles"), "frames": 26, "vel": "fast_slow",  "impact": True,  "range": (0.05, 0.95), "tag": "KING CHARLES IV"},
        {"id": "boss_bonny",      "dir": os.path.join(RAW_GODOT, "v1_boss_bonny"),   "frames": 25, "vel": "fast_slow",  "impact": True,  "range": (0.05, 0.95), "tag": "ANNE BONNY"},
        {"id": "boss_capone",     "dir": os.path.join(RAW_GODOT, "v1_boss_capone"),  "frames": 38, "vel": "fast_slow",  "impact": True,  "range": (0.05, 0.95), "tag": "AL CAPONE • 1929"},
        # 15.85s - 17.55s: CLIMAX 3-CUT CRESCENDO (51 frames)
        {"id": "battle_bonny",    "dir": os.path.join(RAW_GODOT, "battle_bonny"),    "frames": 17, "vel": "fast_slow",  "impact": True,  "range": (0.15, 0.85), "tag": None},
        {"id": "pwr_era_tommy",   "dir": os.path.join(RAW_GODOT, "pwr_era_tommy"),   "frames": 17, "vel": "fast_slow",  "impact": True,  "range": (0.04, 0.50), "tag": None},
        {"id": "battle_caesar",   "dir": os.path.join(RAW_GODOT, "battle_caesar"),   "frames": 17, "vel": "slow_fast",  "impact": True,  "range": (0.15, 0.90), "tag": None},
        # 17.55s - 20.50s (88f): PREMIUM BLENDER 3D LIALO LOGO FINALE + STEAM CTA
        {"id": "logo_outro",      "dir": os.path.join(BLENDER_INSERTS, "logo_outro"),"frames": 88, "vel": "linear",     "impact": True,  "range": (0.0, 0.98), "tag": None, "no_shake": True},
    ]

    total = sum(s["frames"] for s in shots)
    assert total == TOTAL_FRAMES, f"Frame mismatch: {total} != {TOTAL_FRAMES}"

    # Verify all source sequences exist & save timeline manifest (used by FCPXML & Kdenlive exporters!)
    manifest = {"fps": FPS, "width": W, "height": H, "total_frames": TOTAL_FRAMES, "audio": AUDIO_MASTER, "clips": []}
    cur = 0
    for s in shots:
        s["files"] = load_seq(s["dir"])
        manifest["clips"].append({
            "id": s["id"],
            "source_dir": s["dir"],
            "source_frames": len(s["files"]),
            "timeline_start": cur,
            "timeline_frames": s["frames"],
            "start_sec": round(cur / FPS, 3),
            "dur_sec": round(s["frames"] / FPS, 3),
            "velocity_mode": s["vel"],
            "tag": s.get("tag"),
        })
        cur += s["frames"]

    with open(TIMELINE_JSON, "w", encoding="utf-8") as jf:
        json.dump(manifest, jf, indent=2)

    # Stream raw RGB24 frames directly into FFmpeg H.264 encoder with mastered audio!
    os.makedirs(os.path.dirname(OUT_MP4), exist_ok=True)
    cmd = [
        "ffmpeg", "-y", "-v", "warning",
        "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
        "-i", AUDIO_MASTER,
        "-map", "0:v:0", "-map", "1:a:0",
        "-c:v", "libx264", "-preset", "slow", "-crf", "16", "-aspect", "9:16",
        "-pix_fmt", "yuv420p", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709",
        "-af", "volume=-1.4dB,alimiter=limit=0.87:attack=2:release=40",
        "-c:a", "aac", "-b:a", "256k", "-ar", "48000",
        "-movflags", "+faststart",
        "-shortest",
        OUT_MP4
    ]
    proc = subprocess.Popen(cmd, stdin=subprocess.PIPE)

    # Cache last loaded image path to avoid redundant disk reads on held frames
    cache = {"path": None, "img": None}

    def get_img(path):
        if cache["path"] != path:
            im = Image.open(path).convert("RGB")
            if im.size != (W, H):
                im = im.resize((W, H), Image.Resampling.LANCZOS)
            cache["path"] = path
            cache["img"] = im
        return cache["img"]

    global_f = 0
    for s_idx, s in enumerate(shots):
        n = s["frames"]
        files = s["files"]
        r0, r1 = s["range"]
        for lf in range(n):
            u = lf / max(1, n - 1)
            v = velocity_map(u, s["vel"])
            src_u = r0 + (r1 - r0) * v
            src_i = min(len(files) - 1, max(0, int(round(src_u * (len(files) - 1)))))
            im = get_img(files[src_i])

            # Controlled impact physics on beat-synced cuts
            zoom = 1.0
            dx = 0.0
            dy = 0.0
            flash = 0.0
            chroma = 0

            if s["impact"]:
                if lf < 7 and not s.get("no_shake"):
                    decay = math.exp(-lf * 0.55)
                    zoom = 1.0 + 0.13 * decay
                    dx = math.sin(lf * 2.7 + s_idx) * 14.0 * decay
                    dy = math.cos(lf * 3.1 + s_idx) * 10.0 * decay
                if lf < 4:
                    flash = (0.42 if s["id"] in ("battle_capone", "boss_capone", "logo_outro") else 0.24) * math.exp(-lf * 0.95)
                if lf < 3 and not s.get("no_shake"):
                    chroma = max(1, int(round(4 * math.exp(-lf * 0.8))))
                # Subtle continuous push-in drift on boss portraits for alive motion
                if s["id"].startswith("boss_"):
                    zoom += 0.06 * u
            elif s["id"] == "hook_card":
                # Micro-recoil at card table slam (frame 10!)
                if 10 <= lf <= 15:
                    d = math.exp(-(lf - 10) * 0.7)
                    zoom = 1.0 + 0.06 * d
                    dy = 12.0 * d
                # Final 2 frames dip to black right before the 1.90s Phonk beat drop!
                if lf >= n - 2:
                    im = ImageEnhance.Brightness(im).enhance(0.15 if lf == n - 2 else 0.0)

            frame_im = apply_impact_transform(
                im, zoom=zoom, dx=dx, dy=dy, flash=flash, chroma_px=chroma,
                vignette=(0.0 if s["id"] == "logo_outro" else 0.22)
            )

            # Mobile-safe crisp typography overlays (RGBA composite)
            need_text = (s["id"] == "hook_card" and 4 <= lf <= 54) or bool(s.get("tag")) or (bool(s.get("flash_word")) and lf < 10)
            if need_text:
                overlay_rgba = Image.new("RGBA", (W, H), (0, 0, 0, 0))
                dr = ImageDraw.Draw(overlay_rgba)

                # OPENING HOOK TEXT (0.15s - 1.80s): "YOU THOUGHT THIS WAS JUST PRŠÍ?"
                if s["id"] == "hook_card" and 4 <= lf <= 54:
                    a_in = min(1.0, (lf - 4) / 4.0)
                    a_out = min(1.0, (54 - lf) / 4.0)
                    alpha = min(a_in, a_out)
                    draw_centered_text(dr, "YOU THOUGHT", 225, 74, fill=(248, 236, 208), alpha=alpha)
                    draw_centered_text(dr, "THIS WAS", 312, 74, fill=(248, 236, 208), alpha=alpha)
                    if lf >= 9:
                        a2 = min(1.0, (lf - 9) / 3.0) * a_out
                        draw_centered_text(dr, "JUST PRŠÍ?", 422, 112, fill=(255, 208, 86), stroke_w=10, alpha=a2)

                # Kinetic single-word beat punch (Ref 2 inspired!)
                if s.get("flash_word") and 1 <= lf <= 10:
                    a_fw = min(1.0, (11 - lf) / 5.0)
                    draw_centered_text(dr, s["flash_word"], 930, 128, fill=(255, 224, 128), stroke_w=10, alpha=a_fw * 0.92)

                # Clean mobile-safe lower-third authentic LIALO card/era/boss tag (above TikTok/Reels bottom HUD!)
                if s.get("tag") and 2 <= lf <= n - 2:
                    a_tg = min(1.0, (lf - 1) / 3.0) * min(1.0, (n - 1 - lf) / 3.0)
                    y_tag = 1445 if s["id"].startswith("boss_") else 1480
                    sz_tag = 62 if s["id"].startswith("boss_") else 52
                    col_tag = (255, 214, 102) if s["id"].startswith("boss_") else (246, 232, 198)
                    draw_centered_text(dr, s["tag"], y_tag, sz_tag, fill=col_tag, stroke_w=7, alpha=a_tg)

                frame_im = Image.alpha_composite(frame_im.convert("RGBA"), overlay_rgba).convert("RGB")

            proc.stdin.write(frame_im.tobytes())
            global_f += 1

    proc.stdin.close()
    rc = proc.wait()
    assert rc == 0, f"FFmpeg encoding failed with code {rc}"
    print(f"[VIDEO01_RENDER] Exported {OUT_MP4} ({global_f} frames = {global_f/FPS:.2f}s)")


if __name__ == "__main__":
    build_video01()
