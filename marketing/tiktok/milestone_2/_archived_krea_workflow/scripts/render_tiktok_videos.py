import json
import math
import os
import subprocess
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = r"D:\downpour-godot-wt-expansion"
MK = os.path.join(ROOT, "marketing", "tiktok", "milestone_2")
KREA = os.path.join(MK, "krea_assets")
CLIPS = os.path.join(MK, "gameplay_clips")
PROJECTS = os.path.join(MK, "projects")
STEMS = os.path.join(MK, "audio_stems")
THUMBS = os.path.join(MK, "thumbnails")
QC = os.path.join(MK, "qc")
GAME_AUDIO = os.path.join(ROOT, "assets", "audio")
FONT_DISPLAY = os.path.join(ROOT, "assets", "fonts", "LialoDisplay.ttf")
FONT_BODY = os.path.join(ROOT, "assets", "fonts", "LialoBody.ttf")
TITLE_LOGO = os.path.join(ROOT, "assets", "lobby", "title_lialo.png")

W, H = 1080, 1920
FPS = 30
SR = 48000

for d in (STEMS, THUMBS, QC):
    os.makedirs(d, exist_ok=True)


def load_font(path: str, size: int) -> ImageFont.FreeTypeFont:
    try:
        return ImageFont.truetype(path, size)
    except Exception:
        return ImageFont.load_default()


def cover_resize(im: Image.Image, target_w: int, target_h: int) -> Image.Image:
    iw, ih = im.size
    scale = max(target_w / iw, target_h / ih)
    nw, nh = int(round(iw * scale)), int(round(ih * scale))
    resized = im.resize((nw, nh), Image.Resampling.LANCZOS)
    x0 = (nw - target_w) // 2
    y0 = (nh - target_h) // 2
    return resized.crop((x0, y0, x0 + target_w, y0 + target_h))


def make_vignette(w: int, h: int, strength: float = 0.58) -> np.ndarray:
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    nx = (xx - w * 0.5) / (w * 0.55)
    ny = (yy - h * 0.5) / (h * 0.58)
    dist = np.sqrt(nx * nx + ny * ny)
    v = 1.0 - np.clip((dist - 0.35) / 0.95, 0.0, 1.0) ** 1.7 * strength
    return v[:, :, None]


VIGNETTE = make_vignette(W, H, 0.56)


def make_vertical_gameplay_frame(src_jpg: Image.Image, frame_idx: int, total: int, badge_rgba: Image.Image | None = None, cached_bg: np.ndarray | None = None) -> Image.Image:
    """Wrap 16:9 authentic OpenGL gameplay inside a rich blurred candlelit 9:16 walnut frame."""
    if cached_bg is None:
        bg = cover_resize(src_jpg, W // 4, H // 4).filter(ImageFilter.GaussianBlur(radius=6)).resize((W, H), Image.Resampling.BILINEAR)
        bg_arr = (np.asarray(bg, dtype=np.float32) * 0.36).clip(0, 255).astype(np.uint8)
    else:
        bg_arr = cached_bg
    canvas = Image.fromarray(bg_arr, "RGB")

    t = frame_idx / max(1, total - 1)
    fg_w = int(1020 * (1.0 + 0.03 * t))
    fg_h = int(fg_w * 9 / 16)
    fg = src_jpg.resize((fg_w, fg_h), Image.Resampling.BILINEAR)
    cx = (fg_w - 1020) // 2
    cy = (fg_h - 574) // 2
    fg = fg.crop((cx, cy, cx + 1020, cy + 574))

    x0 = (W - 1020) // 2
    y0 = 640
    draw = ImageDraw.Draw(canvas)
    draw.rectangle([x0 - 12, y0 - 12, x0 + 1032, y0 + 586], fill=(22, 15, 10), outline=(214, 168, 76), width=4)
    draw.rectangle([x0 - 5, y0 - 5, x0 + 1025, y0 + 579], outline=(110, 80, 32), width=2)
    canvas.paste(fg, (x0, y0))
    if badge_rgba is not None:
        canvas.paste(badge_rgba, (0, 0), badge_rgba)
    return canvas


def build_badge_rgba(badge: str) -> Image.Image | None:
    if not badge:
        return None
    ov = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(ov)
    bf = load_font(FONT_BODY, 28)
    tw = draw.textlength(badge, font=bf)
    bx = W // 2 - int(tw // 2) - 22
    by = 640 - 66
    draw.rounded_rectangle([bx, by, bx + int(tw) + 44, by + 46], radius=10, fill=(22, 15, 10, 240), outline=(214, 168, 76, 255), width=2)
    draw.text((bx + 22, by + 7), badge, font=bf, fill=(246, 224, 150, 255))
    return ov


def build_caption_layer(text: str, y: int, font_path: str, size: int, color=(248, 232, 184), sub: str = "") -> Image.Image | None:
    if not text:
        return None
    overlay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(overlay)
    f = load_font(font_path, size)
    lines = text.split("\n")
    cur_y = y
    for ln in lines:
        bbox = d.textbbox((0, 0), ln, font=f)
        tw = bbox[2] - bbox[0]
        lh = bbox[3] - bbox[1] + 18
        tx = (W - tw) // 2
        d.text((tx + 4, cur_y + 5), ln, font=f, fill=(10, 7, 4, 235), stroke_width=6, stroke_fill=(10, 7, 4, 215))
        d.text((tx, cur_y), ln, font=f, fill=(color[0], color[1], color[2], 255), stroke_width=2, stroke_fill=(18, 12, 6, 255))
        cur_y += lh
    if sub:
        sf = load_font(FONT_BODY, max(28, size // 2 - 2))
        bbox = d.textbbox((0, 0), sub, font=sf)
        tw = bbox[2] - bbox[0]
        tx = (W - tw) // 2
        d.text((tx + 2, cur_y + 16), sub, font=sf, fill=(10, 7, 4, 230), stroke_width=4, stroke_fill=(10, 7, 4, 205))
        d.text((tx, cur_y + 14), sub, font=sf, fill=(214, 168, 76, 255))
    return overlay


def paste_layer_alpha(img: Image.Image, layer: Image.Image | None, alpha: float) -> Image.Image:
    if layer is None or alpha <= 0.02:
        return img
    if alpha >= 0.98:
        img.paste(layer, (0, 0), layer)
        return img
    r, g, b, a = layer.split()
    a = a.point(lambda p: int(p * alpha))
    img.paste(layer, (0, 0), a)
    return img


def draw_centered_caption(img: Image.Image, text: str, y: int, font_path: str, size: int, color=(248, 232, 184), sub: str = "", alpha: float = 1.0) -> Image.Image:
    if alpha <= 0.01 or not text:
        return img
    overlay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(overlay)
    f = load_font(font_path, size)
    lines = text.split("\n")
    cur_y = y
    a = int(max(0, min(255, alpha * 255)))
    for ln in lines:
        bbox = d.textbbox((0, 0), ln, font=f)
        tw = bbox[2] - bbox[0]
        lh = bbox[3] - bbox[1] + 18
        tx = (W - tw) // 2
        # Soft dark readability plate behind text (works muted on bright frames)
        d.text((tx + 4, cur_y + 5), ln, font=f, fill=(10, 7, 4, int(a * 0.92)), stroke_width=6, stroke_fill=(10, 7, 4, int(a * 0.85)))
        d.text((tx, cur_y), ln, font=f, fill=(color[0], color[1], color[2], a), stroke_width=2, stroke_fill=(18, 12, 6, a))
        cur_y += lh
    if sub:
        sf = load_font(FONT_BODY, max(28, size // 2 - 2))
        bbox = d.textbbox((0, 0), sub, font=sf)
        tw = bbox[2] - bbox[0]
        tx = (W - tw) // 2
        d.text((tx + 2, cur_y + 16), sub, font=sf, fill=(10, 7, 4, int(a * 0.9)), stroke_width=4, stroke_fill=(10, 7, 4, int(a * 0.8)))
        d.text((tx, cur_y + 14), sub, font=sf, fill=(214, 168, 76, a))
    return Image.alpha_composite(img.convert("RGBA"), overlay).convert("RGB")


_END_LOGO_CACHE: Image.Image | None = None
_END_CAP_CACHE: dict[tuple[str, str], tuple[Image.Image | None, Image.Image | None]] = {}


def draw_end_card_fast(end_base: Image.Image, tagline: str, cta: str, t_norm: float) -> Image.Image:
    global _END_LOGO_CACHE
    canvas = end_base.copy()
    ease = 1.0 - (1.0 - min(1.0, t_norm * 2.2)) ** 3
    if os.path.exists(TITLE_LOGO):
        if _END_LOGO_CACHE is None:
            _END_LOGO_CACHE = Image.open(TITLE_LOGO).convert("RGBA")
        scale = 0.88 + 0.12 * ease
        lw = int(940 * scale)
        lh = int(_END_LOGO_CACHE.height * (lw / _END_LOGO_CACHE.width))
        logo_r = _END_LOGO_CACHE.resize((lw, lh), Image.Resampling.BILINEAR)
        a_mul = min(1.0, t_norm * 2.8)
        if a_mul < 0.98:
            r, g, b, a = logo_r.split()
            a = a.point(lambda p: int(p * a_mul))
            canvas.paste(logo_r, ((W - lw) // 2, 690 - lh // 2), a)
        else:
            canvas.paste(logo_r, ((W - lw) // 2, 690 - lh // 2), logo_r)
    key = (tagline, cta)
    if key not in _END_CAP_CACHE:
        _END_CAP_CACHE[key] = (
            build_caption_layer(tagline, 940, FONT_DISPLAY, 54, (248, 232, 184)),
            build_caption_layer(cta, 1140, FONT_BODY, 36, (214, 168, 76), sub="FUJIRA STUDIOS  •  13 HISTORICAL ERAS"),
        )
    c1, c2 = _END_CAP_CACHE[key]
    canvas = paste_layer_alpha(canvas, c1, min(1.0, max(0.0, t_norm * 5.0)))
    canvas = paste_layer_alpha(canvas, c2, min(1.0, max(0.0, (t_norm - 0.06) * 5.0)))
    return canvas


def draw_end_card(base_im: Image.Image, tagline: str, cta: str, t_norm: float) -> Image.Image:
    base = cover_resize(base_im, W, H).filter(ImageFilter.GaussianBlur(radius=14))
    arr = (np.asarray(base, dtype=np.float32) * 0.28).clip(0, 255).astype(np.uint8)
    canvas = Image.fromarray(arr, "RGB").convert("RGBA")
    ease = 1.0 - (1.0 - min(1.0, t_norm * 2.2)) ** 3
    if os.path.exists(TITLE_LOGO):
        logo = Image.open(TITLE_LOGO).convert("RGBA")
        scale = 0.88 + 0.12 * ease
        lw = int(940 * scale)
        lh = int(logo.height * (lw / logo.width))
        logo_r = logo.resize((lw, lh), Image.Resampling.LANCZOS)
        # Apply alpha fade-in
        r, g, b, a = logo_r.split()
        a = a.point(lambda p: int(p * min(1.0, t_norm * 2.8)))
        logo_r = Image.merge("RGBA", (r, g, b, a))
        canvas.alpha_composite(logo_r, ((W - lw) // 2, 690 - lh // 2))
    out = canvas.convert("RGB")
    out = draw_centered_caption(out, tagline, 940, FONT_DISPLAY, 54, (248, 232, 184), alpha=min(1.0, max(0.0, (t_norm - 0.15) * 3.0)))
    out = draw_centered_caption(out, cta, 1140, FONT_BODY, 36, (214, 168, 76), sub="FUJIRA STUDIOS  •  13 HISTORICAL ERAS", alpha=min(1.0, max(0.0, (t_norm - 0.28) * 3.0)))
    return out


def render_ken_burns(im: Image.Image, t: float, z0: float, z1: float, px0: float, py0: float, px1: float, py1: float, punch: float = 0.0) -> Image.Image:
    # Smooth cubic ease-in-out
    et = t * t * (3.0 - 2.0 * t)
    z = z0 + (z1 - z0) * et + punch
    px = px0 + (px1 - px0) * et
    py = py0 + (py1 - py0) * et
    iw, ih = im.size
    base_scale = max(W / iw, H / ih)
    scale = base_scale * z
    crop_w = W / scale
    crop_h = H / scale
    cx = iw * (0.5 + px)
    cy = ih * (0.5 + py)
    x0 = max(0.0, min(iw - crop_w, cx - crop_w * 0.5))
    y0 = max(0.0, min(ih - crop_h, cy - crop_h * 0.5))
    cropped = im.crop((x0, y0, x0 + crop_w, y0 + crop_h)).resize((W, H), Image.Resampling.BILINEAR)
    return cropped


def decode_audio_stereo(path: str, start: float = 0.0, dur: float | None = None) -> np.ndarray:
    cmd = ["ffmpeg", "-v", "error"]
    if start > 0:
        cmd += ["-ss", f"{start:.3f}"]
    cmd += ["-i", path]
    if dur is not None:
        cmd += ["-t", f"{dur:.3f}"]
    cmd += ["-ac", "2", "-ar", str(SR), "-f", "f32le", "-"]
    raw = subprocess.check_output(cmd)
    arr = np.frombuffer(raw, dtype=np.float32)
    return arr.reshape(-1, 2)


def synth_riser(dur_sec: float = 1.6, gain: float = 0.24) -> np.ndarray:
    n = int(dur_sec * SR)
    t = np.linspace(0.0, 1.0, n, dtype=np.float32)
    rng = np.random.default_rng(42)
    noise = rng.standard_normal(n).astype(np.float32)
    # Sweep sine + filtered noise upward
    phase = 2.0 * np.pi * np.cumsum(90.0 + 780.0 * (t ** 2.1)) / SR
    tone = np.sin(phase) * 0.45 + np.tanh(noise * 1.4) * 0.35
    env = (t ** 2.4) * np.minimum(1.0, (1.0 - t) * 40.0)
    sig = tone * env * gain
    return np.stack([sig, sig * 0.96], axis=1)


def synth_sub_drop(dur_sec: float = 1.15, gain: float = 0.55) -> np.ndarray:
    n = int(dur_sec * SR)
    t = np.linspace(0.0, dur_sec, n, dtype=np.float32)
    freq = 92.0 * np.exp(-t * 2.5) + 27.0
    phase = 2.0 * np.pi * np.cumsum(freq) / SR
    env = np.exp(-t * 3.1) * np.minimum(1.0, t * 220.0)
    sig = np.tanh(np.sin(phase) * 1.6) * env * gain
    return np.stack([sig, sig], axis=1)


def mix_at(buf: np.ndarray, clip: np.ndarray, t_sec: float, gain: float = 1.0) -> None:
    i0 = int(t_sec * SR)
    if i0 >= len(buf) or i0 < 0:
        return
    i1 = min(len(buf), i0 + len(clip))
    buf[i0:i1] += clip[: i1 - i0] * gain


def write_wav_pcm16(path: str, data: np.ndarray) -> None:
    pcm = np.clip(data, -0.99, 0.99)
    pcm16 = (pcm * 32767.0).astype(np.int16)
    proc = subprocess.Popen(
        ["ffmpeg", "-y", "-v", "error", "-f", "s16le", "-ar", str(SR), "-ac", "2", "-i", "-", path],
        stdin=subprocess.PIPE,
    )
    proc.communicate(input=pcm16.tobytes())


def load_clip_frames(clip_name: str) -> list[str]:
    d = os.path.join(CLIPS, f"raw_{clip_name}")
    if not os.path.isdir(d):
        return []
    return [os.path.join(d, f) for f in sorted(os.listdir(d)) if f.endswith(".jpg")]


def build_video_specs(beats: dict[str, dict]) -> list[dict]:
    v1b = beats["01"]
    v2b = beats["02"]
    v3b = beats["03"]
    v4b = beats["04"]
    v5b = beats["05"]

    return [
        {
            "id": "01",
            "slug": "01_history_is_your_playing_field",
            "beat": v1b,
            "dur": 21.5,
            "hook_text": "HISTORY ISN'T WRITTEN.\nIT'S PLAYED.",
            "tagline": "HISTORY ISN'T WRITTEN.\nIT'S PLAYED.",
            "cta": "13 ERAS • ONE LIVING TABLE",
            "thumb_bg": "v01_hook_hand_card.png",
            "thumb_title": "HISTORY IS\nYOUR TABLE",
            "thumb_sub": "LIALO • 13 ERAS",
            "segments": [
                {"kind": "krea", "file": "v01_hook_hand_card.png", "dur": 2.4, "cap": "HISTORY ISN'T WRITTEN.", "sub": "", "z": [1.02, 1.18], "p": [0.0, 0.0, 0.0, -0.02], "flash": True},
                {"kind": "krea", "file": "v01_viking_longship.png", "dur": 2.3, "cap": "IT'S PLAYED.", "sub": "NORDIC FJORDS", "z": [1.14, 1.03], "p": [-0.03, 0.0, 0.03, -0.01]},
                {"kind": "krea", "file": "v01_roman_arena.png", "dur": 2.4, "cap": "ACROSS EMPIRES", "sub": "ANCIENT ROME", "z": [1.04, 1.17], "p": [0.0, 0.03, 0.0, -0.02]},
                # Drop lands right ~7.13s!
                {"kind": "game", "clip": "globe_spin", "dur": 2.6, "badge": "REAL IN-GAME 3D GLOBE", "cap": "13 HISTORICAL ERAS", "sub": "ONE WORLD"},
                {"kind": "krea", "file": "v01_samurai_temple_rain.png", "dur": 2.3, "cap": "EVERY DUEL", "sub": "EDO JAPAN", "z": [1.02, 1.16], "p": [0.02, 0.02, -0.02, -0.02], "flash": True},
                {"kind": "game", "clip": "living_table_morph", "dur": 3.4, "badge": "REAL IN-GAME LIVING TABLE", "cap": "ONE LIVING TABLE", "sub": "REAL-TIME TRANSITIONS"},
                {"kind": "game", "clip": "card_battle", "dur": 2.8, "badge": "REAL IN-GAME DUEL", "cap": "ROGUELIKE PRSI", "sub": "COMBO • RELICS • BETRAYAL"},
                {"kind": "end", "file": "v04_living_table_macro.png", "dur": 3.3},
            ],
            "sfx": [
                (0.08, "sfx_card_slam.mp3", 0.85),
                (0.15, "sfx_comic_whoosh.mp3", 0.45),
                (2.40, "sfx_comic_whoosh.mp3", 0.55),
                (4.70, "sfx_anim_sword_unsheathe.mp3", 0.60),
                (v1b["drop_sec"] - 1.5, "__RISER__", 0.75),
                (v1b["drop_sec"], "__DROP__", 1.0),
                (v1b["drop_sec"], "sfx_anim_combo_slam.mp3", 0.85),
                (9.70, "sfx_comic_shing.mp3", 0.65),
                (12.0, "sfx_comic_seal_crack.mp3", 0.75),
                (15.4, "sfx_card_ace_strike.mp3", 0.75),
                (18.2, "sfx_bankai_ignite.mp3", 0.60),
            ],
        },
        {
            "id": "02",
            "slug": "02_13_eras_one_table",
            "beat": v2b,
            "dur": 23.4,
            "tagline": "13 ERAS.\nDIFFERENT WORLDS.\nONE TABLE.",
            "cta": "CHOOSE YOUR ERA",
            "thumb_bg": "v02_inca_andes_sun.png",
            "thumb_title": "13 ERAS\nONE TABLE",
            "thumb_sub": "EGYPT • ROME • VIKINGS • 2027",
            "segments": [
                {"kind": "krea", "file": "v02_prehistoric_mammoth_hearth.png", "dur": 2.0, "cap": "PREHISTORIC UKRAINE", "sub": "MAMMOTH HEARTH", "z": [1.03, 1.15], "p": [0.0, 0.0, 0.0, -0.02], "flash": True},
                {"kind": "krea", "file": "v02_egypt_obelisk_dusk.png", "dur": 1.8, "cap": "ANCIENT EGYPT", "sub": "SUN & OBELISKS", "z": [1.14, 1.04], "p": [0.02, 0.0, -0.02, 0.0]},
                {"kind": "krea", "file": "v01_roman_arena.png", "dur": 1.6, "cap": "ROMAN EMPIRE", "sub": "IRON & MARBLE", "z": [1.04, 1.16], "p": [0.0, 0.02, 0.0, -0.02]},
                # Drop lands right ~5.39s!
                {"kind": "game", "clip": "region_maps", "dur": 4.2, "badge": "REAL IN-GAME 3D CAMPAIGN MAPS", "cap": "EXPLORE EVERY ERA", "sub": "PREHISTORIC • EGYPT • ROME • VIKINGS"},
                {"kind": "krea", "file": "v01_viking_longship.png", "dur": 1.5, "cap": "VIKING FJORDS", "sub": "RUNES & ICE", "z": [1.04, 1.18], "p": [-0.03, 0.0, 0.02, 0.0], "flash": True},
                {"kind": "krea", "file": "v02_inca_andes_sun.png", "dur": 1.7, "cap": "INCA EMPIRE", "sub": "SOLAR TERRACES", "z": [1.16, 1.03], "p": [0.0, 0.03, 0.0, -0.02]},
                {"kind": "krea", "file": "v01_samurai_temple_rain.png", "dur": 1.6, "cap": "SAMURAI JAPAN", "sub": "BLADE & RAIN", "z": [1.03, 1.15], "p": [0.02, 0.02, -0.02, 0.0]},
                {"kind": "krea", "file": "v02_england_industrial_fog.png", "dur": 1.7, "cap": "INDUSTRIAL ENGLAND", "sub": "STEAM & BRASS", "z": [1.15, 1.04], "p": [0.0, 0.0, 0.0, -0.03]},
                {"kind": "krea", "file": "v02_usa_2027_observatory.png", "dur": 1.7, "cap": "USA 2027", "sub": "THE OBSERVATORY", "z": [1.02, 1.17], "p": [0.0, 0.02, 0.0, -0.03]},
                {"kind": "game", "clip": "living_table_morph", "dur": 2.4, "badge": "REAL IN-GAME TABLE", "cap": "ONE TABLE", "sub": "13 IDENTITIES"},
                {"kind": "end", "file": "v02_egypt_obelisk_dusk.png", "dur": 3.2},
            ],
            "sfx": [
                (0.05, "sfx_comic_wooden_slam.mp3", 0.8),
                (2.0, "sfx_comic_whoosh.mp3", 0.6),
                (3.8, "sfx_comic_whoosh.mp3", 0.6),
                (v2b["drop_sec"] - 1.3, "__RISER__", 0.72),
                (v2b["drop_sec"], "__DROP__", 1.0),
                (v2b["drop_sec"], "sfx_power_storm_impact.mp3", 0.75),
                (9.6, "sfx_comic_shing.mp3", 0.6),
                (11.1, "sfx_comic_whoosh.mp3", 0.55),
                (12.8, "sfx_anim_sword_slash.mp3", 0.62),
                (14.4, "sfx_power_chronos_shift.mp3", 0.65),
                (16.1, "sfx_power_chronos_impact.mp3", 0.72),
                (17.8, "sfx_card_slam.mp3", 0.80),
                (20.2, "sfx_comic_seal_crack.mp3", 0.72),
            ],
        },
        {
            "id": "03",
            "slug": "03_meet_your_opponent",
            "beat": v3b,
            "dur": 20.6,
            "tagline": "EVERY ERA HAS\nITS LEGENDS.\nEVERY LEGEND, A CHALLENGER.",
            "cta": "15 BESPOKE 3D OPPONENTS",
            "thumb_bg": "v03_challenger_backdrop.png",
            "thumb_title": "MEET YOUR\nOPPONENT",
            "thumb_sub": "15 BESPOKE 3D BUSTS",
            "segments": [
                {"kind": "krea", "file": "v03_challenger_backdrop.png", "dur": 2.1, "cap": "EVERY ERA", "sub": "HAS ITS LEGENDS", "z": [1.02, 1.15], "p": [0.0, 0.0, 0.0, -0.02], "flash": True},
                {"kind": "krea", "file": "v02_prehistoric_mammoth_hearth.png", "dur": 1.6, "cap": "OUTPLAY", "sub": "ANCIENT ELDERS", "z": [1.14, 1.05], "p": [0.02, 0.0, -0.02, 0.0]},
                {"kind": "krea", "file": "v01_roman_arena.png", "dur": 1.6, "cap": "OUTSMART", "sub": "IMPERIAL RULERS", "z": [1.05, 1.18], "p": [-0.02, 0.02, 0.02, -0.02]},
                {"kind": "krea", "file": "v02_england_industrial_fog.png", "dur": 1.8, "cap": "SURVIVE", "sub": "MASTERMINDS", "z": [1.16, 1.04], "p": [0.0, 0.02, 0.0, -0.02]},
                # Drop lands right ~7.13s -> real 3D opponent busts!
                {"kind": "game", "clip": "opponents_3d", "dur": 7.2, "badge": "REAL IN-GAME 3D OPPONENTS", "cap": "FACE THE CHALLENGERS", "sub": "PRAVEK • EGYPT • VIKINGS • PACIFIC • ENGLAND • 1945"},
                {"kind": "game", "clip": "card_battle", "dur": 3.1, "badge": "REAL IN-GAME DUEL", "cap": "EVERY HAND MATTERS", "sub": "BLUFF • COUNTER • STRIKE"},
                {"kind": "end", "file": "v03_challenger_backdrop.png", "dur": 3.2},
            ],
            "sfx": [
                (0.10, "sfx_anim_sword_unsheathe.mp3", 0.72),
                (2.1, "sfx_comic_whoosh.mp3", 0.62),
                (3.7, "sfx_anim_parry_clang.mp3", 0.72),
                (5.3, "sfx_comic_whoosh.mp3", 0.65),
                (v3b["drop_sec"] - 1.4, "__RISER__", 0.78),
                (v3b["drop_sec"], "__DROP__", 1.0),
                (v3b["drop_sec"], "sfx_anim_combo_slam.mp3", 0.85),
                (9.6, "sfx_card_slam.mp3", 0.68),
                (12.0, "sfx_card_ace_strike.mp3", 0.72),
                (14.3, "sfx_bankai_ignite.mp3", 0.65),
                (17.4, "sfx_comic_wooden_slam.mp3", 0.78),
            ],
        },
        {
            "id": "04",
            "slug": "04_the_table_remembers",
            "beat": v4b,
            "dur": 21.6,
            "tagline": "THE WORLD CHANGES.\nTHE TABLE\nREMEMBERS.",
            "cta": "LIVING TABLE 2.0",
            "thumb_bg": "v04_living_table_macro.png",
            "thumb_title": "THE TABLE\nREMEMBERS",
            "thumb_sub": "54 PROPS • 13 ANCHORS",
            "segments": [
                {"kind": "krea", "file": "v04_living_table_macro.png", "dur": 3.2, "cap": "THE WORLD CHANGES.", "sub": "54 CAMPAIGN PROPS", "z": [1.02, 1.18], "p": [0.0, 0.02, 0.0, -0.02], "flash": True},
                {"kind": "krea", "file": "v01_hook_hand_card.png", "dur": 2.2, "cap": "EVERY SEAL.", "sub": "EVERY RELIC.", "z": [1.14, 1.03], "p": [0.0, -0.02, 0.0, 0.02]},
                {"kind": "krea", "file": "v02_usa_2027_observatory.png", "dur": 2.1, "cap": "EVERY ERA.", "sub": "LEAVE ITS MARK", "z": [1.04, 1.16], "p": [0.0, 0.02, 0.0, -0.02]},
                # Drop lands right ~7.50s -> real timed non-instant Living Table morph!
                {"kind": "game", "clip": "living_table_morph", "dur": 7.6, "badge": "REAL TIMED LIVING TABLE 2.0", "cap": "THE TABLE REMEMBERS.", "sub": "ROME → VIKINGS → SAMURAI → 2027"},
                {"kind": "krea", "file": "v04_living_table_macro.png", "dur": 3.2, "cap": "13 WAGER ANCHORS", "sub": "SMOOTH MATERIAL CROSSFADES", "z": [1.18, 1.04], "p": [0.02, 0.0, -0.02, 0.0], "flash": True},
                {"kind": "end", "file": "v04_living_table_macro.png", "dur": 3.3},
            ],
            "sfx": [
                (0.15, "sfx_comic_ink_brush.mp3", 0.72),
                (3.2, "sfx_card_slam.mp3", 0.75),
                (5.4, "sfx_power_chronos_shift.mp3", 0.65),
                (v4b["drop_sec"] - 1.5, "__RISER__", 0.80),
                (v4b["drop_sec"], "__DROP__", 1.0),
                (v4b["drop_sec"], "sfx_comic_seal_crack.mp3", 0.85),
                (9.6, "sfx_power_chronos_impact.mp3", 0.70),
                (11.6, "sfx_anim_sword_unsheathe.mp3", 0.65),
                (13.9, "sfx_power_storm_impact.mp3", 0.72),
                (15.1, "sfx_comic_shing.mp3", 0.65),
                (18.3, "sfx_relic_soul_bell.mp3", 0.70),
            ],
        },
        {
            "id": "05",
            "slug": "05_one_more_round",
            "beat": v5b,
            "dur": 21.6,
            "tagline": "ONE MORE MATCH.\nONE MORE DECISION.\nONE MORE RUN.",
            "cta": "LIALO — OUT IN EARLY DEV",
            "thumb_bg": "v05_tense_match_duel.png",
            "thumb_title": "ONE MORE\nROUND",
            "thumb_sub": "HIGH-STAKES PRSI",
            "segments": [
                {"kind": "krea", "file": "v05_tense_match_duel.png", "dur": 3.0, "cap": "ONE MORE MATCH.", "sub": "THE CANDLE BURNS LOW", "z": [1.02, 1.15], "p": [0.0, 0.0, 0.02, -0.02], "flash": True},
                {"kind": "krea", "file": "v01_hook_hand_card.png", "dur": 2.3, "cap": "ONE MORE DECISION.", "sub": "BET EVERYTHING", "z": [1.16, 1.03], "p": [0.0, 0.02, 0.0, -0.01]},
                {"kind": "krea", "file": "v03_challenger_backdrop.png", "dur": 2.1, "cap": "ONE BAD DRAW...", "sub": "CHANGES HISTORY", "z": [1.03, 1.16], "p": [0.0, 0.0, 0.0, -0.02]},
                # Drop lands right ~7.43s!
                {"kind": "game", "clip": "card_battle", "dur": 4.8, "badge": "REAL IN-GAME DUEL", "cap": "STRIKE THE COMBO", "sub": "IGNIS • RELICS • BLOOD OATH"},
                {"kind": "game", "clip": "opponents_3d", "dur": 3.3, "badge": "REAL IN-GAME OPPONENTS", "cap": "NO SECOND CHANCES", "sub": "BREAK THEIR SEAL"},
                {"kind": "krea", "file": "v05_tense_match_duel.png", "dur": 2.9, "cap": "ONE MORE RUN.", "sub": "", "z": [1.16, 1.02], "p": [-0.02, 0.0, 0.0, 0.0], "flash": True},
                {"kind": "end", "file": "v05_tense_match_duel.png", "dur": 3.2},
            ],
            "sfx": [
                (0.08, "sfx_card_shuffle.wav", 0.72),
                (3.0, "sfx_card_slam.mp3", 0.85),
                (5.3, "sfx_overcharge_warn.mp3", 0.58),
                (v5b["drop_sec"] - 1.5, "__RISER__", 0.80),
                (v5b["drop_sec"], "__DROP__", 1.0),
                (v5b["drop_sec"], "sfx_anim_combo_slam.mp3", 0.88),
                (9.6, "sfx_card_ace_strike.mp3", 0.72),
                (12.2, "sfx_anim_sword_cleave.mp3", 0.75),
                (15.5, "sfx_card_slam.mp3", 0.80),
                (18.4, "sfx_bankai_ignite.mp3", 0.65),
            ],
        },
    ]


def build_audio(spec: dict) -> tuple[str, str]:
    vid = spec["id"]
    dur = spec["dur"]
    beat = spec["beat"]
    n_samples = int(dur * SR)

    # Music bed (trimmed to exact segment_start_sec, smooth fade-in 0.25s + fade-out 1.4s)
    music = decode_audio_stereo(beat["audio_path"], start=beat["segment_start_sec"], dur=dur)
    if len(music) < n_samples:
        pad = np.zeros((n_samples - len(music), 2), dtype=np.float32)
        music = np.vstack([music, pad])
    else:
        music = music[:n_samples].copy()

    fade_in = int(0.22 * SR)
    fade_out = int(1.35 * SR)
    music[:fade_in] *= np.linspace(0.0, 1.0, fade_in, dtype=np.float32)[:, None]
    music[-fade_out:] *= np.linspace(1.0, 0.0, fade_out, dtype=np.float32)[:, None]

    # SFX-only clean stem for TikTok CML swap-in
    sfx_buf = np.zeros((n_samples, 2), dtype=np.float32)
    riser = synth_riser(1.55, 0.26)
    drop = synth_sub_drop(1.20, 0.58)
    for t_s, name, gain in spec["sfx"]:
        if name == "__RISER__":
            mix_at(sfx_buf, riser, max(0.0, t_s), gain)
        elif name == "__DROP__":
            mix_at(sfx_buf, drop, max(0.0, t_s), gain)
        else:
            p = os.path.join(GAME_AUDIO, name)
            if os.path.exists(p):
                c = decode_audio_stereo(p)
                mix_at(sfx_buf, c[: int(2.6 * SR)], max(0.0, t_s), gain)

    sfx_wav = os.path.join(STEMS, f"{vid}_tiktok_cml_sfx_slot.wav")
    write_wav_pcm16(sfx_wav, sfx_buf)

    # Embedded mix (music ducked lightly under big SFX hits)
    mix = music * 0.78 + sfx_buf * 0.82
    raw_mix = os.path.join(STEMS, f"_{vid}_mix_raw.wav")
    norm_mix = os.path.join(STEMS, f"_{vid}_mix_lufs.wav")
    write_wav_pcm16(raw_mix, mix)

    # EBU R128 loudnorm to -14 LUFS / -1.5 dBTP (leaves headroom so AAC stays <= -1.0 dBTP)
    subprocess.check_call([
        "ffmpeg", "-y", "-v", "error", "-i", raw_mix,
        "-af", "loudnorm=I=-14:TP=-1.5:LRA=11",
        "-ar", str(SR), "-ac", "2", norm_mix
    ])
    os.remove(raw_mix)
    return norm_mix, sfx_wav


def render_thumbnail(spec: dict) -> str:
    im = Image.open(os.path.join(KREA, spec["thumb_bg"])).convert("RGB")
    im = cover_resize(im, W, H)
    arr = np.asarray(im, dtype=np.float32) * VIGNETTE * 0.88
    im = Image.fromarray(arr.clip(0, 255).astype(np.uint8), "RGB")
    if os.path.exists(TITLE_LOGO):
        logo = Image.open(TITLE_LOGO).convert("RGBA")
        lw = 700
        lh = int(logo.height * (lw / logo.width))
        im_rgba = im.convert("RGBA")
        im_rgba.alpha_composite(logo.resize((lw, lh), Image.Resampling.LANCZOS), ((W - lw) // 2, 190))
        im = im_rgba.convert("RGB")
    im = draw_centered_caption(im, spec["thumb_title"], 1210, FONT_DISPLAY, 92, (250, 232, 178), sub=spec["thumb_sub"])
    out = os.path.join(THUMBS, f"{spec['id']}_thumb.png")
    im.save(out)
    return out


def render_video(spec: dict) -> str:
    vid = spec["id"]
    slug = spec["slug"]
    out_mp4 = os.path.join(MK, f"{slug}.mp4")

    # Save editable timeline.json
    pdir = os.path.join(PROJECTS, f"video_{vid}")
    os.makedirs(pdir, exist_ok=True)
    with open(os.path.join(pdir, "timeline.json"), "w", encoding="utf-8") as f:
        json.dump(spec, f, indent=2)

    norm_wav, _ = build_audio(spec)
    render_thumbnail(spec)

    # Preload images & clip frame paths
    krea_cache: dict[str, Image.Image] = {}
    clip_cache: dict[str, list[str]] = {}
    for seg in spec["segments"]:
        if seg["kind"] in ("krea", "end"):
            fn = seg["file"]
            if fn not in krea_cache:
                krea_cache[fn] = cover_resize(Image.open(os.path.join(KREA, fn)).convert("RGB"), 1350, 2400)
        elif seg["kind"] == "game":
            cn = seg["clip"]
            if cn not in clip_cache:
                clip_cache[cn] = load_clip_frames(cn)
                if not clip_cache[cn]:
                    print(f"WARN: clip {cn} missing frames; will fallback to krea macro", flush=True)

    drop_t = spec["beat"]["drop_sec"]
    accents = spec["beat"]["strong_accents_sec"]

    cmd = [
        "ffmpeg", "-y", "-v", "error",
        "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
        "-i", norm_wav,
        "-c:v", "libx264", "-preset", "veryfast", "-crf", "19", "-pix_fmt", "yuv420p",
        "-movflags", "+faststart",
        "-c:a", "aac", "-b:a", "192k", "-ar", str(SR),
        "-shortest",
        out_mp4,
    ]
    proc = subprocess.Popen(cmd, stdin=subprocess.PIPE)
    assert proc.stdin is not None

    global_f = 0
    for seg in spec["segments"]:
        seg_frames = max(1, int(round(seg["dur"] * FPS)))
        kind = seg["kind"]
        cap_layer = None
        badge_layer = None
        last_src_path = ""
        cached_src = None
        cached_bg = None
        end_base = None
        if kind == "krea":
            cap_layer = build_caption_layer(seg["cap"], 1245, FONT_DISPLAY, 68, (250, 232, 182), sub=seg.get("sub", ""))
        elif kind == "game":
            cap_layer = build_caption_layer(seg["cap"], 1300, FONT_DISPLAY, 62, (250, 232, 182), sub=seg.get("sub", ""))
            badge_layer = build_badge_rgba(seg.get("badge", ""))
        elif kind == "end":
            end_base = cover_resize(krea_cache[seg["file"]], W // 3, H // 3).filter(ImageFilter.GaussianBlur(radius=5)).resize((W, H), Image.Resampling.BILINEAR)
            end_base = Image.fromarray((np.asarray(end_base, dtype=np.float32) * 0.28).clip(0, 255).astype(np.uint8), "RGB")

        for i in range(seg_frames):
            t_local = i / max(1, seg_frames - 1)
            t_global = global_f / FPS

            punch = 0.0
            if abs(t_global - drop_t) < 0.22:
                punch = 0.065 * math.exp(-abs(t_global - drop_t) * 14.0)
            else:
                for ac in accents:
                    if 0.0 <= (t_global - ac) < 0.16:
                        punch = max(punch, 0.025 * math.exp(-(t_global - ac) * 20.0))

            if kind == "krea":
                im = krea_cache[seg["file"]]
                z0, z1 = seg["z"]
                px0, py0, px1, py1 = seg["p"]
                frame = render_ken_burns(im, t_local, z0, z1, px0, py0, px1, py1, punch=punch)
                arr = np.asarray(frame, dtype=np.float32) * VIGNETTE
                if seg.get("flash") and i < 6:
                    fl = (1.0 - i / 6.0) ** 2 * 0.42
                    arr = arr + np.array([255.0, 210.0, 120.0], dtype=np.float32) * fl
                if abs(t_global - drop_t) < 0.10:
                    fl = (1.0 - abs(t_global - drop_t) / 0.10) * 0.35
                    arr = arr + np.array([255.0, 218.0, 132.0], dtype=np.float32) * fl
                frame = Image.fromarray(arr.clip(0, 255).astype(np.uint8), "RGB")
                alpha = min(1.0, i / 5.0) * min(1.0, (seg_frames - 1 - i) / 5.0 + 0.3)
                frame = paste_layer_alpha(frame, cap_layer, alpha)
            elif kind == "game":
                flist = clip_cache.get(seg["clip"], [])
                if flist:
                    idx = min(len(flist) - 1, int(t_local * (len(flist) - 1)))
                    sp_path = flist[idx]
                    if sp_path != last_src_path:
                        last_src_path = sp_path
                        cached_src = Image.open(sp_path).convert("RGB")
                        # Update blurred ambient backdrop every 5th frame for speed
                        if cached_bg is None or (i % 5 == 0):
                            bg = cover_resize(cached_src, W // 4, H // 4).filter(ImageFilter.GaussianBlur(radius=6)).resize((W, H), Image.Resampling.BILINEAR)
                            cached_bg = (np.asarray(bg, dtype=np.float32) * 0.36).clip(0, 255).astype(np.uint8)
                else:
                    cached_src = krea_cache["v04_living_table_macro.png"]
                frame = make_vertical_gameplay_frame(cached_src, i, seg_frames, badge_rgba=badge_layer, cached_bg=cached_bg)
                arr = np.asarray(frame, dtype=np.float32) * VIGNETTE
                if abs(t_global - drop_t) < 0.10:
                    fl = (1.0 - abs(t_global - drop_t) / 0.10) * 0.30
                    arr = arr + np.array([255.0, 218.0, 132.0], dtype=np.float32) * fl
                frame = Image.fromarray(arr.clip(0, 255).astype(np.uint8), "RGB")
                alpha = min(1.0, i / 5.0)
                frame = paste_layer_alpha(frame, cap_layer, alpha)
            else:
                frame = draw_end_card_fast(end_base, spec["tagline"], spec["cta"], t_local)

            proc.stdin.write(frame.tobytes())
            global_f += 1

    proc.stdin.close()
    rc = proc.wait()
    if rc != 0:
        raise RuntimeError(f"ffmpeg failed for {slug}: rc={rc}")
    os.remove(norm_wav)

    # Extract 6-frame contact sheet for mandatory visual QC
    sheet_path = os.path.join(QC, f"{vid}_contact.png")
    tw, th = 270, 480
    sheet = Image.new("RGB", (tw * 3, th * 2), (12, 9, 6))
    for si in range(6):
        ts = min(spec["dur"] - 0.3, (si + 0.3) * spec["dur"] / 6.0)
        tmp_png = os.path.join(QC, f"_tmp_{vid}_{si}.png")
        subprocess.check_call(["ffmpeg", "-y", "-v", "error", "-ss", f"{ts:.2f}", "-i", out_mp4, "-vframes", "1", tmp_png])
        fr = Image.open(tmp_png).convert("RGB").resize((tw, th), Image.Resampling.LANCZOS)
        sheet.paste(fr, ((si % 3) * tw, (si // 3) * th))
        os.remove(tmp_png)
    sheet.save(sheet_path)
    print(f"RENDERED: {out_mp4} ({os.path.getsize(out_mp4)/1e6:.2f} MB) | contact={sheet_path}", flush=True)
    return out_mp4


def main() -> None:
    with open(os.path.join(PROJECTS, "all_beats_summary.json"), "r", encoding="utf-8") as f:
        beats = {row["id"]: row for row in json.load(f)}
    specs = build_video_specs(beats)
    for sp in specs:
        render_video(sp)


if __name__ == "__main__":
    main()
