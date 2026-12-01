import argparse
import json
import math
import os
import subprocess
from pathlib import Path
from typing import Dict, List, Optional, Tuple

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

W, H = 1080, 1920
FPS = 30

ROOT = Path("d:/downpour-godot")
RAW_DIR = ROOT / "social_output" / "raw_frames"
OUT_DIR = ROOT / "social_output" / "tiktok"
AUDIO_DIR = ROOT / "assets" / "audio"
FONT_DISPLAY_PATH = str(ROOT / "assets" / "fonts" / "LialoDisplay.ttf")
FONT_BODY_PATH = str(ROOT / "assets" / "fonts" / "LialoBody.ttf")
FONT_SANS_PATH = "C:/Windows/Fonts/segoeuib.ttf"
LOGO_PATH = ROOT / "assets" / "ui" / "lialo_logo_miniature.png"
FFMPEG = "C:/Users/arnos/scoop/shims/ffmpeg.exe"

OUT_DIR.mkdir(parents=True, exist_ok=True)


def _font(path: str, size: int) -> ImageFont.FreeTypeFont:
    try:
        return ImageFont.truetype(path, size)
    except Exception:
        return ImageFont.truetype("C:/Windows/Fonts/arialbd.ttf", size)


F_SANS_BIG = _font(FONT_SANS_PATH, 54)
F_SANS_MED = _font(FONT_SANS_PATH, 42)
F_SANS_SM = _font(FONT_SANS_PATH, 32)
F_DISP_XL = _font(FONT_DISPLAY_PATH, 86)
F_DISP_LG = _font(FONT_DISPLAY_PATH, 60)
F_DISP_MD = _font(FONT_DISPLAY_PATH, 42)
F_BODY_MD = _font(FONT_BODY_PATH, 34)


def _make_vignette(w: int, h: int) -> np.ndarray:
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    nx = (xx / w - 0.5) * 2.0
    ny = (yy / h - 0.5) * 2.0
    dist = np.sqrt(nx * nx * 0.85 + ny * ny * 1.05)
    vig = 1.0 - np.clip((dist - 0.52) / 0.82, 0.0, 1.0) ** 1.75 * 0.52
    return vig[:, :, None]


VIGNETTE = _make_vignette(W, H)

# Pre-build crisp end-card logo asset
def _load_logo(px: int = 330) -> Image.Image:
    im = Image.open(LOGO_PATH).convert("RGBA")
    return im.resize((px, px), Image.Resampling.LANCZOS)


LOGO_IMG = _load_logo(330)
LOGO_SM = _load_logo(130)


def load_clip_frames(clip_dir: str) -> List[np.ndarray]:
    d = RAW_DIR / clip_dir
    files = sorted(d.glob("frame_*.jpg"))
    if not files:
        raise RuntimeError(f"Missing frames in {d}")
    frames: List[np.ndarray] = []
    for p in files:
        # Store as PIL-upscalable RGB arrays at source 720x1280 for fast transform
        im = Image.open(p).convert("RGB")
        frames.append(np.asarray(im, dtype=np.uint8))
    return frames


def sample_frame(
    frames: List[np.ndarray],
    u: float,
    zoom: float = 1.0,
    shake_xy: Tuple[float, float] = (0.0, 0.0),
    shift_xy: Tuple[float, float] = (0.0, 0.0),
    chroma_px: int = 0,
    flash_amt: float = 0.0,
) -> np.ndarray:
    n = len(frames)
    idx = min(n - 1, max(0, int(round(u * (n - 1)))))
    src = Image.fromarray(frames[idx])
    # Scale to cover 1080x1920 * zoom (minimum 1.04 so shake never reveals edges)
    eff_z = max(1.03, zoom)
    tw = int(round(W * eff_z))
    th = int(round(H * eff_z))
    scaled = src.resize((tw, th), Image.Resampling.BILINEAR)

    cx = (tw - W) * 0.5 - shake_xy[0] - shift_xy[0]
    cy = (th - H) * 0.5 - shake_xy[1] - shift_xy[1]
    x0 = int(round(max(0.0, min(float(tw - W), cx))))
    y0 = int(round(max(0.0, min(float(th - H), cy))))
    cropped = scaled.crop((x0, y0, x0 + W, y0 + H))
    arr = np.asarray(cropped, dtype=np.float32)

    if chroma_px > 0:
        cp = chroma_px
        out = arr.copy()
        out[:, cp:, 0] = arr[:, :-cp, 0]
        out[:, :-cp, 2] = arr[:, cp:, 2]
        arr = out

    # Vignette + optional impact flash (clean crisp compression for mobile TikTok)
    arr *= VIGNETTE
    if flash_amt > 0.001:
        arr = arr + np.array([255.0, 232.0, 175.0], dtype=np.float32) * (flash_amt * 0.36)

    arr = np.clip(arr, 0.0, 255.0).astype(np.uint8)
    return arr


def _wrap_text(draw: ImageDraw.ImageDraw, text: str, font: ImageFont.FreeTypeFont, max_w: int) -> List[str]:
    words = text.split(" ")
    lines: List[str] = []
    cur = ""
    for w in words:
        cand = (cur + " " + w).strip()
        bbox = draw.textbbox((0, 0), cand, font=font)
        if (bbox[2] - bbox[0]) <= max_w or not cur:
            cur = cand
        else:
            lines.append(cur)
            cur = w
    if cur:
        lines.append(cur)
    return lines


def draw_tiktok_pill(
    canvas: Image.Image,
    text: str,
    center_x: int,
    center_y: int,
    font: ImageFont.FreeTypeFont = F_SANS_BIG,
    style: str = "white_pill",
    pop_t: float = 1.0,
    max_w: int = 820,
) -> None:
    """TikTok-native punchy creator caption pill inside safe zones."""
    draw = ImageDraw.Draw(canvas, "RGBA")
    lines = _wrap_text(draw, text, font, max_w)
    line_heights: List[int] = []
    line_widths: List[int] = []
    for ln in lines:
        bb = draw.textbbox((0, 0), ln, font=font)
        line_widths.append(bb[2] - bb[0])
        line_heights.append((bb[3] - bb[1]) + 14)

    box_w = max(line_widths) + 56
    box_h = sum(line_heights) + 32
    alpha = int(round(255.0 * min(1.0, pop_t * 3.5)))
    if alpha <= 4:
        return

    # Subtle spring scale
    sc = 1.0
    if pop_t < 0.16:
        p = pop_t / 0.16
        sc = 0.88 + 0.16 * math.sin(p * math.pi * 0.72)

    tmp = Image.new("RGBA", (box_w + 24, box_h + 24), (0, 0, 0, 0))
    td = ImageDraw.Draw(tmp, "RGBA")
    rx0, ry0 = 12, 12
    rx1, ry1 = 12 + box_w, 12 + box_h

    if style == "white_pill":
        td.rounded_rectangle((rx0 + 4, ry0 + 6, rx1 + 4, ry1 + 6), radius=24, fill=(8, 6, 10, int(135 * alpha / 255)))
        td.rounded_rectangle((rx0, ry0, rx1, ry1), radius=24, fill=(250, 246, 238, alpha))
        txt_col = (18, 14, 16, alpha)
    elif style == "gold_dark":
        td.rounded_rectangle((rx0 + 4, ry0 + 6, rx1 + 4, ry1 + 6), radius=22, fill=(0, 0, 0, int(160 * alpha / 255)))
        td.rounded_rectangle((rx0, ry0, rx1, ry1), radius=22, fill=(18, 13, 10, int(232 * alpha / 255)), outline=(242, 196, 84, alpha), width=4)
        txt_col = (255, 224, 118, alpha)
    elif style == "crimson_dark":
        td.rounded_rectangle((rx0 + 4, ry0 + 6, rx1 + 4, ry1 + 6), radius=22, fill=(0, 0, 0, int(170 * alpha / 255)))
        td.rounded_rectangle((rx0, ry0, rx1, ry1), radius=22, fill=(46, 10, 14, int(238 * alpha / 255)), outline=(244, 78, 72, alpha), width=4)
        txt_col = (255, 240, 226, alpha)
    else:
        td.rounded_rectangle((rx0 + 4, ry0 + 6, rx1 + 4, ry1 + 6), radius=22, fill=(0, 0, 0, int(155 * alpha / 255)))
        td.rounded_rectangle((rx0, ry0, rx1, ry1), radius=22, fill=(14, 16, 22, int(228 * alpha / 255)), outline=(120, 210, 232, alpha), width=3)
        txt_col = (242, 248, 255, alpha)

    yy = ry0 + 14
    for li, ln in enumerate(lines):
        lw = line_widths[li]
        tx = rx0 + (box_w - lw) // 2
        td.text((tx, yy), ln, font=font, fill=txt_col)
        yy += line_heights[li]

    if abs(sc - 1.0) > 0.004:
        nw = max(4, int(round(tmp.width * sc)))
        nh = max(4, int(round(tmp.height * sc)))
        tmp = tmp.resize((nw, nh), Image.Resampling.BILINEAR)

    canvas.alpha_composite(tmp, (center_x - tmp.width // 2, center_y - tmp.height // 2))


def draw_lialo_title_banner(
    canvas: Image.Image,
    title: str,
    subtitle: str,
    center_y: int = 1275,
    accent: Tuple[int, int, int] = (255, 208, 92),
    pop_t: float = 1.0,
) -> None:
    """Crisp LialoDisplay engraved title banner safely above TikTok bottom UI."""
    alpha = int(round(255.0 * min(1.0, pop_t * 4.5)))
    if alpha <= 4:
        return
    draw = ImageDraw.Draw(canvas, "RGBA")
    cx = W // 2 - 35  # Slight left shift keeps far away from right-edge TikTok icons

    # Subtle dark gradient backing band for readability
    band_h = 165
    overlay = Image.new("RGBA", (W, band_h), (0, 0, 0, 0))
    od = ImageDraw.Draw(overlay, "RGBA")
    for y in range(band_h):
        dist = abs(y - band_h * 0.5) / (band_h * 0.5)
        a = int(round((1.0 - dist * dist) * 165.0 * (alpha / 255.0)))
        od.line([(0, y), (W, y)], fill=(10, 8, 7, a))
    canvas.alpha_composite(overlay, (0, center_y - band_h // 2))

    # Decorative engraved gold rule
    slide_off = int(round((1.0 - min(1.0, pop_t / 0.18)) ** 2 * 36.0))
    t_col = (accent[0], accent[1], accent[2], alpha)
    out_col = (14, 9, 6, alpha)
    draw.text((cx, center_y - 26 + slide_off), title, font=F_DISP_LG, fill=t_col, anchor="mm", stroke_width=6, stroke_fill=out_col)

    bb = draw.textbbox((0, 0), title, font=F_DISP_LG)
    half_line = max(140, min(330, (bb[2] - bb[0]) // 2 + 24))
    ry = center_y + 12 + slide_off
    draw.line([(cx - half_line, ry), (cx + half_line, ry)], fill=(accent[0], accent[1], accent[2], int(alpha * 0.78)), width=3)

    if subtitle:
        draw.text(
            (cx, center_y + 42 + slide_off),
            subtitle,
            font=F_SANS_SM,
            fill=(242, 236, 224, alpha),
            anchor="mm",
            stroke_width=4,
            stroke_fill=out_col,
        )


def draw_end_card_frame(
    bg_arr: np.ndarray,
    u_local: float,
    question: str,
    tagline: str,
) -> np.ndarray:
    """Clean, cohesive dark woodcut End Card with miniature Ouroboros logo (NO Steam Wishlist!)."""
    # Dim background deeply
    dark = (bg_arr.astype(np.float32) * 0.24).astype(np.uint8)
    canvas = Image.fromarray(dark, "RGB").convert("RGBA")
    draw = ImageDraw.Draw(canvas, "RGBA")

    fade_in = min(1.0, u_local * 5.0)
    alpha = int(round(255.0 * fade_in))
    pulse = 1.0 + 0.03 * math.sin(u_local * math.pi * 4.0)
    cx = W // 2

    # Warm glow behind Ouroboros emblem
    glow_sz = int(round(440 * pulse))
    glow = Image.new("RGBA", (glow_sz, glow_sz), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow, "RGBA")
    gd.ellipse((10, 10, glow_sz - 10, glow_sz - 10), fill=(215, 148, 42, int(75 * fade_in)))
    glow = glow.filter(ImageFilter.GaussianBlur(42))
    canvas.alpha_composite(glow, (cx - glow_sz // 2, 575 - glow_sz // 2))

    # Emblem with subtle bounce entrance
    logo_sc = 0.86 + 0.14 * min(1.0, u_local * 4.0)
    lsz = int(round(320 * logo_sc * (0.98 + 0.02 * pulse)))
    logo_r = LOGO_IMG.resize((lsz, lsz), Image.Resampling.BILINEAR)
    canvas.alpha_composite(logo_r, (cx - lsz // 2, 575 - lsz // 2))

    draw.text(
        (cx, 835),
        "LIALO",
        font=F_DISP_XL,
        fill=(255, 220, 118, alpha),
        anchor="mm",
        stroke_width=8,
        stroke_fill=(14, 9, 6, alpha),
    )
    draw.text(
        (cx, 912),
        tagline,
        font=F_SANS_SM,
        fill=(228, 218, 198, alpha),
        anchor="mm",
        stroke_width=4,
        stroke_fill=(10, 8, 7, alpha),
    )

    draw_tiktok_pill(
        canvas,
        question,
        center_x=cx,
        center_y=1110,
        font=F_SANS_BIG,
        style="gold_dark",
        pop_t=min(1.0, max(0.0, (u_local - 0.08) * 3.2)),
        max_w=780,
    )
    draw_tiktok_pill(
        canvas,
        "Follow the indie devlog",
        center_x=cx,
        center_y=1270,
        font=F_SANS_MED,
        style="white_pill",
        pop_t=min(1.0, max(0.0, (u_local - 0.18) * 3.2)),
        max_w=740,
    )
    return np.asarray(canvas.convert("RGB"), dtype=np.uint8)


def _impact_envelope(t: float, hits: List[float], dur: float = 0.34) -> Tuple[float, Tuple[float, float], int, float]:
    """Returns (zoom_kick, (shake_x, shake_y), chroma_px, flash_amt) for any beat hits near time t."""
    zk = 0.0
    sx, sy = 0.0, 0.0
    chr_px = 0
    fl = 0.0
    for h_t in hits:
        dt = t - h_t
        if 0.0 <= dt < dur:
            env = math.exp(-dt * 11.5)
            zk += 0.075 * env
            sx += math.sin(dt * 95.0) * 16.0 * env
            sy += math.cos(dt * 122.0) * 14.0 * env
            if dt < 0.11:
                chr_px = max(chr_px, int(round(6.0 * (1.0 - dt / 0.11))))
            if dt < 0.08:
                fl = max(fl, 1.0 - dt / 0.08)
    return zk, (sx, sy), chr_px, fl


def render_video_stream(
    out_path: Path,
    total_sec: float,
    frame_fn,
    bgm_file: str,
    bgm_vol: float,
    sfx_events: List[Tuple[float, str, float]],
) -> None:
    """Pipes 1080x1920 RGB frames into ffmpeg alongside multi-track BGM + SFX audio."""
    total_frames = int(round(total_sec * FPS))
    tmp_video = out_path.with_suffix(".silent.mp4")

    cmd_vid = [
        FFMPEG,
        "-y",
        "-f",
        "rawvideo",
        "-vcodec",
        "rawvideo",
        "-pix_fmt",
        "rgb24",
        "-s",
        f"{W}x{H}",
        "-r",
        str(FPS),
        "-i",
        "-",
        "-an",
        "-c:v",
        "libx264",
        "-preset",
        "fast",
        "-crf",
        "20",
        "-maxrate",
        "12M",
        "-bufsize",
        "24M",
        "-pix_fmt",
        "yuv420p",
        str(tmp_video),
    ]
    proc = subprocess.Popen(cmd_vid, stdin=subprocess.PIPE, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
    assert proc.stdin is not None
    try:
        for fi in range(total_frames):
            t = fi / float(FPS)
            rgb = frame_fn(fi, t)
            proc.stdin.write(rgb.tobytes())
        proc.stdin.close()
    finally:
        err = proc.stderr.read().decode("utf-8", errors="replace") if proc.stderr else ""
        rc = proc.wait()
        if rc != 0:
            raise RuntimeError(f"ffmpeg video encode failed ({rc}): {err}")

    # Build multi-track audio mix (BGM + timed J-cut SFX events)
    valid_sfx: List[Tuple[float, Path, float]] = []
    for st, fname, gain in sfx_events:
        p = AUDIO_DIR / fname
        if p.exists() and st < total_sec - 0.15:
            valid_sfx.append((max(0.0, st), p, gain))

    inputs = ["-i", str(tmp_video), "-stream_loop", "-1", "-i", str(AUDIO_DIR / bgm_file)]
    for _, p, _ in valid_sfx:
        inputs.extend(["-i", str(p)])

    fade_out_t = max(0.2, total_sec - 1.1)
    filter_parts = [
        f"[1:a]aformat=sample_rates=48000:channel_layouts=stereo,volume={bgm_vol:.3f},afade=t=in:st=0:d=0.35,afade=t=out:st={fade_out_t:.2f}:d=1.05,atrim=0:{total_sec:.3f}[bgm]"
    ]
    mix_labels = ["[bgm]"]
    for idx, (st, _, gain) in enumerate(valid_sfx):
        in_i = idx + 2
        ms = int(round(st * 1000.0))
        lbl = f"[sx{idx}]"
        filter_parts.append(
            f"[{in_i}:a]aformat=sample_rates=48000:channel_layouts=stereo,volume={gain:.3f},adelay={ms}|{ms},atrim=0:{total_sec:.3f}{lbl}"
        )
        mix_labels.append(lbl)

    amix_in = "".join(mix_labels)
    filter_parts.append(
        f"{amix_in}amix=inputs={len(mix_labels)}:duration=first:dropout_transition=0:normalize=0,alimiter=limit=0.94[aout]"
    )
    filter_complex = ";".join(filter_parts)

    cmd_mux = [
        FFMPEG,
        "-y",
        *inputs,
        "-filter_complex",
        filter_complex,
        "-map",
        "0:v",
        "-map",
        "[aout]",
        "-c:v",
        "copy",
        "-c:a",
        "aac",
        "-b:a",
        "192k",
        "-ar",
        "48000",
        "-movflags",
        "+faststart",
        "-shortest",
        str(out_path),
    ]
    res = subprocess.run(cmd_mux, capture_output=True, text=True)
    if res.returncode != 0:
        raise RuntimeError(f"ffmpeg audio mux failed ({res.returncode}): {res.stderr}")
    if tmp_video.exists():
        tmp_video.unlink()
    print(f"OK built {out_path.name} ({out_path.stat().st_size // 1024} KB)")


# ==============================================================================
# VIDEO 1: "3D POWER CARDS" (~17.0s)
# ==============================================================================
def build_video_1() -> None:
    clips = {
        "hook": load_clip_frames("lobby_02_maelstrom"),
        "vampire": load_clip_frames("pwr_vampire"),
        "mirror": load_clip_frames("pwr_mirror"),
        "hex": load_clip_frames("pwr_hex"),
        "storm": load_clip_frames("pwr_storm"),
        "plague": load_clip_frames("pwr_plague"),
        "jester": load_clip_frames("pwr_jester"),
    }
    hits = [2.40, 3.85, 5.60, 6.95, 8.80, 10.15, 11.80, 12.70, 13.60, 14.50]

    def frame_fn(fi: int, t: float) -> np.ndarray:
        zk, shk, chr_px, fl = _impact_envelope(t, hits)
        if t < 2.40:
            u = t / 2.40
            # Fast whip nudge out in last 0.12s
            slide = (-pow((t - 2.28) / 0.12, 2) * 140.0) if t > 2.28 else 0.0
            arr = sample_frame(clips["hook"], u, zoom=1.05 + 0.07 * u + zk, shake_xy=shk, shift_xy=(slide, 0.0), chroma_px=chr_px, flash_amt=fl)
            c = Image.fromarray(arr).convert("RGBA")
            draw_tiktok_pill(
                c,
                "POV: You turn a 100-year-old European card game into a 3D dark roguelike",
                center_x=W // 2 - 20,
                center_y=360,
                font=F_SANS_MED,
                style="white_pill",
                pop_t=min(1.0, t / 0.45),
                max_w=820,
            )
            return np.asarray(c.convert("RGB"), dtype=np.uint8)

        if t < 5.60:
            u = (t - 2.40) / 3.20
            slide = (pow(1.0 - (t - 2.40) / 0.12, 2) * 140.0) if t < 2.52 else 0.0
            arr = sample_frame(clips["vampire"], u, zoom=1.04 + 0.08 * u + zk, shake_xy=shk, shift_xy=(slide, 0.0), chroma_px=chr_px, flash_amt=fl)
            c = Image.fromarray(arr).convert("RGBA")
            draw_lialo_title_banner(c, "VAMPIRE LEECH", "Drains 15 Points from your Rival", center_y=1290, accent=(255, 82, 92), pop_t=t - 2.40)
            if t > 3.55:
                draw_tiktok_pill(c, "Every Power Card transforms the tavern", center_x=W // 2 - 20, center_y=330, font=F_SANS_SM, style="crimson_dark", pop_t=t - 3.55, max_w=780)
            return np.asarray(c.convert("RGB"), dtype=np.uint8)

        if t < 8.80:
            u = (t - 5.60) / 3.20
            arr = sample_frame(clips["mirror"], u, zoom=1.04 + 0.07 * u + zk, shake_xy=shk, chroma_px=chr_px, flash_amt=fl)
            c = Image.fromarray(arr).convert("RGBA")
            draw_lialo_title_banner(c, "MIRROR GATE", "Bounces Strikes Back in Glass Shards", center_y=1290, accent=(162, 212, 255), pop_t=t - 5.60)
            return np.asarray(c.convert("RGB"), dtype=np.uint8)

        if t < 11.80:
            u = (t - 8.80) / 3.00
            arr = sample_frame(clips["hex"], u, zoom=1.05 + 0.08 * u + zk, shake_xy=shk, chroma_px=chr_px, flash_amt=fl)
            c = Image.fromarray(arr).convert("RGBA")
            draw_lialo_title_banner(c, "SHADOW HEX", "Unlocks the Cursed Grimoire", center_y=1290, accent=(202, 128, 255), pop_t=t - 8.80)
            return np.asarray(c.convert("RGB"), dtype=np.uint8)

        if t < 14.50:
            sub = t - 11.80
            if sub < 0.90:
                u = sub / 0.90
                arr = sample_frame(clips["storm"], u, zoom=1.07 + 0.08 * u + zk, shake_xy=shk, chroma_px=chr_px, flash_amt=fl)
                c = Image.fromarray(arr).convert("RGBA")
                draw_lialo_title_banner(c, "THUNDER STRIKE", "", center_y=1305, accent=(92, 224, 255), pop_t=sub)
            elif sub < 1.80:
                u = (sub - 0.90) / 0.90
                arr = sample_frame(clips["plague"], u, zoom=1.07 + 0.08 * u + zk, shake_xy=shk, chroma_px=chr_px, flash_amt=fl)
                c = Image.fromarray(arr).convert("RGBA")
                draw_lialo_title_banner(c, "FROST BLIGHT", "", center_y=1305, accent=(130, 238, 255), pop_t=sub - 0.90)
            else:
                u = (sub - 1.80) / 0.90
                arr = sample_frame(clips["jester"], u, zoom=1.07 + 0.08 * u + zk, shake_xy=shk, chroma_px=chr_px, flash_amt=fl)
                c = Image.fromarray(arr).convert("RGBA")
                draw_lialo_title_banner(c, "TAVERN JESTER", "", center_y=1305, accent=(250, 118, 224), pop_t=sub - 1.80)
            return np.asarray(c.convert("RGB"), dtype=np.uint8)

        u_end = (t - 14.50) / 2.50
        arr = sample_frame(clips["vampire"], 0.85, zoom=1.05, shake_xy=(0.0, 0.0))
        return draw_end_card_frame(arr, u_end, "Which card goes hardest?", "3D Woodcut Roguelike Deckbuilder")

    sfx = [
        (0.05, "sfx_card_deal.mp3", 0.9),
        (2.30, "sfx_bankai_ignite.mp3", 0.95),
        (2.42, "sfx_power_vampire_master.mp3", 1.15),
        (5.52, "sfx_comic_shing.mp3", 0.9),
        (5.62, "sfx_power_mirror_impact.mp3", 1.15),
        (8.72, "sfx_comic_wooden_slam.mp3", 0.95),
        (8.84, "sfx_power_hex_impact.mp3", 1.15),
        (11.74, "sfx_power_storm_impact.mp3", 1.10),
        (12.64, "sfx_power_plague_impact.mp3", 1.10),
        (13.54, "sfx_power_jester_impact.mp3", 1.10),
        (14.50, "sfx_win.mp3", 0.80),
    ]
    render_video_stream(OUT_DIR / "01_lialo_3d_power_cards.mp4", 17.0, frame_fn, "bgm_battle_epic.mp3", 0.42, sfx)


# ==============================================================================
# VIDEO 2: "HISTORICAL BOSSES TO AL CAPONE" (~16.5s)
# ==============================================================================
def build_video_2() -> None:
    clips = {
        "theodoric": load_clip_frames("boss_theodoric"),
        "m_antika": load_clip_frames("map_antika"),
        "b_ramesses": load_clip_frames("boss_ramesses"),
        "m_rim": load_clip_frames("map_rim"),
        "b_caesar": load_clip_frames("boss_caesar"),
        "m_stredovek": load_clip_frames("map_stredovek"),
        "b_charles": load_clip_frames("boss_charles"),
        "m_objavy": load_clip_frames("map_objavy"),
        "b_anne": load_clip_frames("boss_anne"),
        "m_prohib": load_clip_frames("map_prohibicia"),
        "b_capone": load_clip_frames("boss_capone"),
    }
    # Timeline segments: (start, end, kind, clip_key, title, sub, accent)
    acts = [
        (2.50, 3.05, "map", "m_antika", "ACT I · ANCIENT EGYPT", "", (245, 190, 68)),
        (3.05, 4.70, "boss", "b_ramesses", "PHARAOH RAMESSES II", "Act I · Sands of Antiquity", (255, 206, 78)),
        (4.70, 5.25, "map", "m_rim", "ACT II · ROME", "", (238, 118, 86)),
        (5.25, 6.90, "boss", "b_caesar", "JULIUS CAESAR", "Act II · The Bloodied Forum", (255, 116, 86)),
        (6.90, 7.45, "map", "m_stredovek", "ACT III · BOHEMIA", "", (148, 212, 176)),
        (7.45, 9.10, "boss", "b_charles", "KING CHARLES IV", "Act III · Gothic Karlstejn", (255, 200, 82)),
        (9.10, 9.65, "map", "m_objavy", "ACT IV · HIGH SEAS", "", (78, 198, 240)),
        (9.65, 11.30, "boss", "b_anne", "ANNE BONNY", "Act IV · Pirate Bastion", (248, 128, 92)),
        (11.30, 11.90, "map", "m_prohib", "ACT V · CHICAGO 1929", "", (202, 130, 255)),
        (11.90, 14.10, "boss", "b_capone", "AL CAPONE", "Act V · Final Boss of the Tavern", (255, 178, 84)),
    ]
    hits = [3.05, 5.25, 7.45, 9.65, 11.90, 12.60]

    def frame_fn(fi: int, t: float) -> np.ndarray:
        zk, shk, chr_px, fl = _impact_envelope(t, hits)
        if t < 2.50:
            u = t / 2.50
            arr = sample_frame(clips["theodoric"], u, zoom=1.04 + 0.08 * u + zk, shake_xy=shk, chroma_px=chr_px, flash_amt=fl)
            c = Image.fromarray(arr).convert("RGBA")
            draw_tiktok_pill(c, "Imagine walking into a haunted tavern...", center_x=W // 2 - 20, center_y=340, font=F_SANS_MED, style="white_pill", pop_t=min(1.0, t / 0.4), max_w=820)
            if t > 1.25:
                draw_tiktok_pill(c, "...and THESE are your opponents", center_x=W // 2 - 20, center_y=470, font=F_SANS_MED, style="crimson_dark", pop_t=t - 1.25, max_w=780)
            draw_lialo_title_banner(c, "MAGISTER THEODORIC", "Your Cryptic Tavern Guide", center_y=1295, accent=(92, 230, 248), pop_t=t)
            return np.asarray(c.convert("RGB"), dtype=np.uint8)

        for s_t, e_t, kind, ckey, ttl, sub, acc in acts:
            if s_t <= t < e_t:
                local = t - s_t
                dur = e_t - s_t
                u = local / dur
                slide = (pow(1.0 - local / 0.11, 2) * 110.0) if (kind == "boss" and local < 0.11) else 0.0
                z_base = 1.07 + 0.07 * u if kind == "map" else 1.04 + 0.06 * u
                arr = sample_frame(clips[ckey], u, zoom=z_base + zk, shake_xy=shk, shift_xy=(0.0, slide), chroma_px=chr_px, flash_amt=fl)
                c = Image.fromarray(arr).convert("RGBA")
                if ckey == "b_capone":
                    draw_tiktok_pill(c, "Act V: You literally fight AL CAPONE", center_x=W // 2 - 20, center_y=340, font=F_SANS_MED, style="gold_dark", pop_t=local, max_w=800)
                elif kind == "map":
                    draw_tiktok_pill(c, ttl, center_x=W // 2 - 20, center_y=335, font=F_SANS_SM, style="gold_dark", pop_t=local, max_w=760)
                if kind == "boss":
                    draw_lialo_title_banner(c, ttl, sub, center_y=1295, accent=acc, pop_t=local)
                return np.asarray(c.convert("RGB"), dtype=np.uint8)

        u_end = (t - 14.10) / 2.40
        arr = sample_frame(clips["b_capone"], 0.88, zoom=1.06)
        return draw_end_card_frame(arr, u_end, "Who are you losing to first?", "5 Historical Eras · 15 Hand-Inked 3D Rivals")

    sfx = [
        (0.06, "sfx_relic_soul_bell.mp3", 0.90),
        (2.44, "sfx_comic_whoosh.mp3", 0.85),
        (3.02, "sfx_card_slam.mp3", 0.95),
        (4.65, "sfx_comic_whoosh.mp3", 0.85),
        (5.22, "sfx_anim_sword_cleave.mp3", 0.95),
        (6.85, "sfx_comic_whoosh.mp3", 0.85),
        (7.42, "sfx_card_slam.mp3", 0.95),
        (9.05, "sfx_comic_whoosh.mp3", 0.85),
        (9.62, "sfx_anim_sword_slash.mp3", 0.95),
        (11.24, "sfx_comic_seal_crack.mp3", 0.95),
        (11.86, "sfx_bankai_ignite.mp3", 1.15),
        (12.20, "sfx_comic_wooden_slam.mp3", 1.05),
        (14.10, "sfx_win.mp3", 0.78),
    ]
    render_video_stream(OUT_DIR / "02_lialo_historical_bosses_capone.mp4", 16.5, frame_fn, "bgm_battle_intense.mp3", 0.42, sfx)


# ==============================================================================
# VIDEO 3: "109 SECRET LOBBY ANIMATIONS" (~15.5s)
# ==============================================================================
def build_video_3() -> None:
    meta_path = RAW_DIR / "lobby_meta.json"
    lobby_meta: Dict = {}
    if meta_path.exists():
        lobby_meta = json.loads(meta_path.read_text(encoding="utf-8"))

    clips = {
        "l1": load_clip_frames("lobby_01_rose"),
        "l2": load_clip_frames("lobby_02_maelstrom"),
        "l3": load_clip_frames("lobby_03_helix"),
        "l4": load_clip_frames("lobby_04_clockwork"),
        "l5": load_clip_frames("lobby_05_ouroboros"),
        "l6": load_clip_frames("lobby_06_mirror"),
    }

    def _badge(key: str, fallback: str) -> str:
        m = lobby_meta.get(key, {})
        if m:
            return f"#{int(m.get('num', 1))}/{int(m.get('total', 109))}  •  {m.get('name_en', fallback)}"
        return fallback

    cuts = [
        (3.20, 4.90, "l2", _badge("lobby_02_maelstrom", "#42/109 • Storm Maelstrom")),
        (4.90, 6.50, "l3", _badge("lobby_03_helix", "#29/109 • Twin DNA Helix")),
        (6.50, 8.20, "l4", _badge("lobby_04_clockwork", "#34/109 • Prague Clockwork")),
        (8.20, 10.00, "l5", _badge("lobby_05_ouroboros", "#62/109 • Ouroboros Loop")),
        (10.00, 12.10, "l6", _badge("lobby_06_mirror", "#67/109 • Mirror Shatter Gate")),
        (12.10, 13.10, "l1", _badge("lobby_01_rose", "#38/109 • Cathedral Rose")),
    ]
    hits = [2.25, 3.20, 4.90, 6.50, 8.20, 10.00, 12.10]

    def frame_fn(fi: int, t: float) -> np.ndarray:
        zk, shk, chr_px, fl = _impact_envelope(t, hits)
        if t < 3.20:
            u = t / 3.20
            arr = sample_frame(clips["l1"], u, zoom=1.04 + 0.09 * u + zk, shake_xy=shk, chroma_px=chr_px, flash_amt=fl)
            c = Image.fromarray(arr).convert("RGBA")
            draw_tiktok_pill(
                c,
                "Was coding 109 rotating card animations just for the main menu necessary?",
                center_x=W // 2 - 20,
                center_y=345,
                font=F_SANS_MED,
                style="white_pill",
                pop_t=min(1.0, t / 0.40),
                max_w=820,
            )
            if t >= 1.50 and t < 2.25:
                draw_tiktok_pill(c, "No.", center_x=W // 2 - 20, center_y=520, font=F_SANS_BIG, style="crimson_dark", pop_t=t - 1.50, max_w=400)
            elif t >= 2.25:
                draw_tiktok_pill(c, "Did I do it anyway? YES.", center_x=W // 2 - 20, center_y=520, font=F_SANS_BIG, style="gold_dark", pop_t=t - 2.25, max_w=780)
            draw_tiktok_pill(c, _badge("lobby_01_rose", "#38/109 • Cathedral Rose"), center_x=W // 2 - 35, center_y=1355, font=F_SANS_SM, style="gold_dark", pop_t=t, max_w=760)
            return np.asarray(c.convert("RGB"), dtype=np.uint8)

        for s_t, e_t, ckey, badge in cuts:
            if s_t <= t < e_t:
                local = t - s_t
                u = local / (e_t - s_t)
                slide = ((1.0 - min(1.0, local / 0.10)) ** 2) * (-95.0 if (int(s_t) % 2 == 0) else 95.0)
                arr = sample_frame(clips[ckey], u, zoom=1.05 + 0.06 * u + zk, shake_xy=shk, shift_xy=(slide, 0.0), chroma_px=chr_px, flash_amt=fl)
                c = Image.fromarray(arr).convert("RGBA")
                draw_tiktok_pill(c, "109 Live Main Menu Choreographies", center_x=W // 2 - 20, center_y=310, font=F_SANS_SM, style="dark_cyan", pop_t=min(1.0, t - 3.20), max_w=760)
                draw_tiktok_pill(c, badge, center_x=W // 2 - 35, center_y=1355, font=F_SANS_SM, style="gold_dark", pop_t=local, max_w=760)
                return np.asarray(c.convert("RGB"), dtype=np.uint8)

        u_end = (t - 13.10) / 2.40
        arr = sample_frame(clips["l5"], 0.72, zoom=1.05)
        return draw_end_card_frame(arr, u_end, "What should animation #110 be?", "LIALO · Over-Engineered Indie Tavern")

    sfx = [
        (0.08, "sfx_card_shuffle.wav", 0.90),
        (2.22, "sfx_anim_combo_slam.mp3", 1.05),
        (3.16, "sfx_card_deal.mp3", 0.95),
        (4.86, "sfx_card_throw_whoosh.wav", 0.90),
        (6.46, "sfx_btn_card_tick.mp3", 0.95),
        (8.16, "sfx_card_slam.mp3", 0.95),
        (9.96, "sfx_comic_shing.mp3", 0.85),
        (12.06, "sfx_card_shuffle.wav", 0.85),
        (13.10, "sfx_win.mp3", 0.75),
    ]
    render_video_stream(OUT_DIR / "03_lialo_109_lobby_animations.mp4", 15.5, frame_fn, "bgm_lobby_znelka.mp3", 0.44, sfx)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--only", type=int, default=0, help="Render only video 1, 2, or 3 (0 = all)")
    args = parser.parse_args()
    if args.only in (0, 1):
        build_video_1()
    if args.only in (0, 2):
        build_video_2()
    if args.only in (0, 3):
        build_video_3()
    print("TIKTOK BUILD COMPLETE IN", OUT_DIR)
