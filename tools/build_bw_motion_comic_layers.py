"""Deterministic Black & White Motion-Comic Layer & Animation Pipeline for LIALO.

Processes raw 16:9 illustrations from assets/story/source/<SCENE_ID>/ into strict
grayscale (R == G == B) layered PNG assets (1600x900) under assets/story/comics/<SCENE_ID>/,
and generates seamless transparent looping monochrome animation overlay frames under
assets/story/animations/<anim_id>/frame_XX.png.

Enforces the LIALO Chapter 1 B&W visual rule:
  - Pure black ink & white/off-white paper grayscale (zero sepia, zero chroma).
  - Crisp woodcut contrast preservation.
  - Lightweight 16:9 plates (1600x900) ready for GL Compatibility (OpenGL 3.3).
"""

from __future__ import annotations

import argparse
import json
import math
from pathlib import Path
from typing import Any

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

TARGET_W = 1600
TARGET_H = 900
DEFAULT_ROOT = Path(__file__).resolve().parent.parent


def enforce_bw_grayscale(img: Image.Image, contrast: float = 1.08, grain_std: float = 2.0, seed: int = 1357) -> Image.Image:
    """Convert any image to strict grayscale RGB where R == G == B with subtle rag-paper grain."""
    arr = np.asarray(img.convert("RGB"), dtype=np.float32)
    luma = 0.299 * arr[:, :, 0] + 0.587 * arr[:, :, 1] + 0.114 * arr[:, :, 2]
    # Gentle S-curve keeping deep ink black and rag paper highlights crisp
    norm = np.clip(luma / 255.0, 0.0, 1.0)
    curved = np.clip((norm - 0.5) * contrast + 0.5, 0.0, 1.0)
    # Protect deep ink (<0.07) and bright paper (>0.93)
    rng = np.random.default_rng(seed)
    grain = rng.normal(0.0, grain_std / 255.0, size=curved.shape).astype(np.float32)
    mid_mask = np.clip(4.0 * curved * (1.0 - curved), 0.0, 1.0)
    g = np.clip((curved + grain * mid_mask) * 255.0, 0.0, 255.0).astype(np.uint8)
    rgb = np.stack([g, g, g], axis=-1)
    return Image.fromarray(rgb, mode="RGB")


def trim_white_border(img: Image.Image, thresh: float = 232.0, max_frac: float = 0.06) -> Image.Image:
    """Auto-trim thin pure-white outer paper margins/borders so plates render edge-to-edge."""
    arr = np.asarray(img.convert("L"), dtype=np.float32)
    h, w = arr.shape
    max_y = max(4, int(h * max_frac))
    max_x = max(4, int(w * max_frac))
    top = 0
    while top < max_y and float(np.mean(arr[top, :])) > thresh:
        top += 1
    bot = h
    while bot > h - max_y and float(np.mean(arr[bot - 1, :])) > thresh:
        bot -= 1
    left = 0
    while left < max_x and float(np.mean(arr[top:bot, left])) > thresh:
        left += 1
    right = w
    while right > w - max_x and float(np.mean(arr[top:bot, right - 1])) > thresh:
        right -= 1
    if top > 0 or left > 0 or bot < h or right < w:
        # Shave 4 extra px inside rounded corner borders when detected
        pad = 6
        y0 = min(h // 4, top + pad if top > 0 else 0)
        y1 = max(h * 3 // 4, bot - pad if bot < h else h)
        x0 = min(w // 4, left + pad if left > 0 else 0)
        x1 = max(w * 3 // 4, right - pad if right < w else w)
        return img.crop((x0, y0, x1, y1))
    return img


def fit_16_9(img: Image.Image, w: int = TARGET_W, h: int = TARGET_H) -> Image.Image:
    """Auto-trim outer white margins, then center-crop and resize cleanly to target 16:9."""
    src = trim_white_border(img.convert("RGB"))
    sw, sh = src.size
    tr = w / h
    sr = sw / sh
    if sr > tr:
        nw = int(round(sh * tr))
        left = (sw - nw) // 2
        src = src.crop((left, 0, left + nw, sh))
    elif sr < tr:
        nh = int(round(sw / tr))
        top = (sh - nh) // 2
        src = src.crop((0, top, sw, top + nh))
    if src.size != (w, h):
        src = src.resize((w, h), Image.Resampling.LANCZOS)
    return src


def build_bw_emissive(bw_rgb: Image.Image, threshold: float = 0.72) -> Image.Image:
    """Extract pure white-ink highlights as a soft additive grayscale emissive mask."""
    g = np.asarray(bw_rgb.convert("L"), dtype=np.float32) / 255.0
    mask = np.clip((g - threshold) / max(0.05, 1.0 - threshold), 0.0, 1.0)
    mask = (mask ** 1.6) * 0.85
    u = np.clip(mask * 255.0, 0.0, 255.0).astype(np.uint8)
    em = Image.fromarray(np.stack([u, u, u], axis=-1), mode="RGB")
    return em.filter(ImageFilter.GaussianBlur(radius=3.0))


def build_l1_parallax_mid(bw_rgb: Image.Image, mode: str = "center") -> Image.Image:
    """Create a subtle transparent midground cutout using soft feathered focus ellipse so L1 sways gently."""
    w, h = bw_rgb.size
    luma = np.asarray(bw_rgb.convert("L"), dtype=np.float32) / 255.0
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    nx = xx / max(1.0, float(w - 1))
    ny = yy / max(1.0, float(h - 1))

    if mode == "none":
        return Image.fromarray(np.zeros((h, w, 4), dtype=np.uint8), mode="RGBA")

    cx = 0.50
    cy = 0.56
    rx = 0.34 if mode == "portrait" else 0.42
    ry = 0.46 if mode == "portrait" else 0.42
    d = ((nx - cx) / rx) ** 2 + ((ny - cy) / ry) ** 2
    focus = np.clip(1.0 - (d - 0.35) / 0.65, 0.0, 1.0)
    # Keep dark ink contours & mid-contrast subject detail strong, feather outer edges softly
    edge_y = np.clip(ny / 0.14, 0.0, 1.0)
    alpha = focus * edge_y * np.clip(0.35 + (1.0 - np.abs(luma - 0.45) * 1.4), 0.18, 0.85)
    alpha_u8 = np.clip(alpha * 255.0, 0.0, 255.0).astype(np.uint8)
    g_u8 = np.asarray(bw_rgb.convert("L"), dtype=np.uint8)
    rgba = np.stack([g_u8, g_u8, g_u8, alpha_u8], axis=-1)
    return Image.fromarray(rgba, mode="RGBA")


def build_l2_fx_layer(w: int, h: int, fx_kind: str, seed: int = 42) -> Image.Image:
    """Create transparent grayscale monochrome atmospheric FX overlay (no scratches or color)."""
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    rng = np.random.default_rng(seed)

    if fx_kind in ("temporal_particles", "temporal_motes"):
        for _ in range(90):
            x = float(rng.uniform(0.05, 0.95) * w)
            y = float(rng.uniform(0.05, 0.95) * h)
            r = float(rng.uniform(1.5, 4.8))
            a = int(rng.integers(55, 195))
            v = int(rng.integers(220, 255))
            draw.ellipse([x - r, y - r, x + r, y + r], fill=(v, v, v, a))
            if rng.random() > 0.72:
                arm = r * 2.6
                draw.line([(x - arm, y), (x + arm, y)], fill=(v, v, v, a // 2), width=1)
                draw.line([(x, y - arm), (x, y + arm)], fill=(v, v, v, a // 2), width=1)
    elif fx_kind in ("aurora", "aurora_veil"):
        for band in range(3):
            y_base = h * (0.14 + band * 0.07)
            pts = []
            for i in range(0, w + 40, 40):
                t = i / max(1.0, float(w))
                y = y_base + math.sin(t * math.pi * 3.0 + band * 1.4) * 32.0
                pts.append((i, y))
            draw.line(pts, fill=(245, 245, 245, 58 - band * 12), width=26 - band * 5)
        img = img.filter(ImageFilter.GaussianBlur(radius=12.0))
    elif fx_kind in ("snow",):
        for _ in range(130):
            x = float(rng.uniform(0, w))
            y = float(rng.uniform(0, h))
            r = float(rng.uniform(1.0, 3.6))
            a = int(rng.integers(60, 185))
            draw.ellipse([x - r, y - r, x + r, y + r], fill=(242, 242, 242, a))
    elif fx_kind in ("bw_smoke", "smoke"):
        for _ in range(28):
            cx = float(rng.uniform(0.08, 0.92) * w)
            cy = float(rng.uniform(0.18, 0.85) * h)
            rx = float(rng.uniform(45, 130))
            ry = float(rng.uniform(24, 68))
            v = int(rng.integers(190, 238))
            a = int(rng.integers(16, 40))
            draw.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=(v, v, v, a))
        img = img.filter(ImageFilter.GaussianBlur(radius=22.0))
    elif fx_kind in ("bw_sand", "sand"):
        for _ in range(42):
            y = float(rng.uniform(0.15, 0.95) * h)
            x0 = float(rng.uniform(-0.1, 0.85) * w)
            ln = float(rng.uniform(90, 280))
            a = int(rng.integers(24, 68))
            v = int(rng.integers(205, 240))
            draw.line([(x0, y), (x0 + ln, y - ln * 0.04)], fill=(v, v, v, a), width=int(rng.integers(1, 3)))
        img = img.filter(ImageFilter.GaussianBlur(radius=2.0))
    elif fx_kind in ("bw_sparks", "sparks"):
        for _ in range(70):
            x = float(rng.uniform(0.05, 0.95) * w)
            y = float(rng.uniform(0.15, 0.98) * h)
            r = float(rng.uniform(1.2, 3.2))
            a = int(rng.integers(70, 210))
            draw.ellipse([x - r, y - r, x + r, y + r], fill=(250, 250, 250, a))
    else:  # rain / default subtle atmospheric mist
        for _ in range(95):
            x = float(rng.uniform(0, w))
            y = float(rng.uniform(0, h))
            a = int(rng.integers(45, 115))
            draw.line([(x, y), (x - 8, y + 26)], fill=(230, 230, 230, a), width=1)
    return img


def build_l3_fg_vignette(w: int, h: int, strength: float = 0.42) -> Image.Image:
    """Create clean grayscale ink corner vignette framing layer (transparent center)."""
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    nx = (xx / max(1.0, float(w - 1))) * 2.0 - 1.0
    ny = (yy / max(1.0, float(h - 1))) * 2.0 - 1.0
    dist = np.sqrt((nx * 0.95) ** 2 + (ny * 1.02) ** 2)
    vig = np.clip((dist - 0.72) / 0.62, 0.0, 1.0) ** 1.7 * strength
    alpha = np.clip(vig * 255.0, 0.0, 255.0).astype(np.uint8)
    ink = np.full((h, w), 12, dtype=np.uint8)
    return Image.fromarray(np.stack([ink, ink, ink, alpha], axis=-1), mode="RGBA")


def check_is_monochrome(img_path: Path, max_chroma: float = 1.5) -> tuple[bool, float]:
    """Verify image has negligible RGB channel divergence (strict grayscale)."""
    arr = np.asarray(Image.open(img_path).convert("RGB"), dtype=np.float32)
    diff = np.maximum(np.abs(arr[:, :, 0] - arr[:, :, 1]), np.abs(arr[:, :, 1] - arr[:, :, 2]))
    mean_d = float(np.mean(diff))
    return (mean_d <= max_chroma, mean_d)


def process_panel(
    src_path: Path,
    out_dir: Path,
    panel_num: int,
    fx_kind: str = "temporal_particles",
    l1_mode: str = "center",
    contrast: float = 1.08,
    seed: int = 1357,
) -> dict[str, Any]:
    """Process one source image into full B&W 16:9 layered panel set."""
    out_dir.mkdir(parents=True, exist_ok=True)
    raw = Image.open(src_path)
    fitted = fit_16_9(raw, TARGET_W, TARGET_H)
    l0 = enforce_bw_grayscale(fitted, contrast=contrast, grain_std=2.0, seed=seed)
    l1 = build_l1_parallax_mid(l0, mode=l1_mode)
    l2 = build_l2_fx_layer(TARGET_W, TARGET_H, fx_kind, seed=seed + panel_num * 31)
    l3 = build_l3_fg_vignette(TARGET_W, TARGET_H, strength=0.40)
    em = build_bw_emissive(l0, threshold=0.72)

    # Composite preview = L0 + L2 + L3 (L1 matches L0 tones so preview matches runtime appearance)
    comp = l0.convert("RGBA")
    comp = Image.alpha_composite(comp, l2)
    comp = Image.alpha_composite(comp, l3)
    comp_rgb = enforce_bw_grayscale(comp.convert("RGB"), contrast=1.0, grain_std=0.0, seed=seed)

    prefix = f"p{panel_num}"
    p_l0 = out_dir / f"{prefix}_L0_bg.png"
    p_l1 = out_dir / f"{prefix}_L1_mid.png"
    p_l2 = out_dir / f"{prefix}_L2_fx.png"
    p_l3 = out_dir / f"{prefix}_L3_fg.png"
    p_em = out_dir / f"{prefix}_emissive.png"
    p_comp = out_dir / f"{prefix}_composite.png"

    l0.save(p_l0, optimize=True)
    l1.save(p_l1, optimize=True)
    l2.save(p_l2, optimize=True)
    l3.save(p_l3, optimize=True)
    em.save(p_em, optimize=True)
    comp_rgb.save(p_comp, optimize=True)

    return {
        "panel": panel_num,
        "source": str(src_path),
        "L0_bg": str(p_l0),
        "L1_mid": str(p_l1),
        "L2_fx": str(p_l2),
        "L3_fg": str(p_l3),
        "emissive": str(p_em),
        "composite": str(p_comp),
        "size": [TARGET_W, TARGET_H],
    }


def _save_anim_frames(out_dir: Path, frames: list[Image.Image]) -> None:
    out_dir.mkdir(parents=True, exist_ok=True)
    for old in out_dir.glob("frame_*.png"):
        old.unlink()
    for i, fr in enumerate(frames):
        fr.save(out_dir / f"frame_{i:02d}.png", optimize=True)


def _gen_fire_flicker() -> list[Image.Image]:
    w, h, n = 256, 256, 8
    frames = []
    for i in range(n):
        t = (i / n) * math.tau
        img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        cx = w * 0.5
        by = h * 0.88
        for layer, (rad, fh, val, alp) in enumerate([
            (58, 128, 220, 120),
            (38, 102, 244, 180),
            (20, 68, 255, 220),
        ]):
            sway = math.sin(t + layer * 1.1) * (10 + layer * 3)
            tip_y = by - fh - math.cos(t * 2.0 + layer) * 14.0
            poly = [
                (cx - rad, by),
                (cx - rad * 0.72 + sway * 0.3, by - fh * 0.42),
                (cx + sway, tip_y),
                (cx + rad * 0.72 + sway * 0.3, by - fh * 0.42),
                (cx + rad, by),
            ]
            d.polygon(poly, fill=(val, val, val, alp))
            if layer == 0:
                d.line(poly + [poly[0]], fill=(20, 20, 20, 210), width=3)
        img = img.filter(ImageFilter.GaussianBlur(radius=1.0))
        frames.append(img)
    return frames


def _gen_smoke_rise() -> list[Image.Image]:
    w, h, n = 320, 400, 8
    frames = []
    puffs = [(0.50, 0.0, 28), (0.44, 0.25, 36), (0.56, 0.50, 46), (0.48, 0.75, 56)]
    for i in range(n):
        phase = i / n
        img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        for j, (bx, off, br) in enumerate(puffs):
            u = (phase + off) % 1.0
            y = h * (0.94 - u * 0.88)
            x = w * bx + math.sin((u + j * 0.2) * math.tau) * 26.0
            r = br * (0.55 + u * 0.85)
            alpha = int(math.sin(u * math.pi) * 110)
            v = int(205 + 35 * (1.0 - u))
            d.ellipse([x - r, y - r * 0.75, x + r, y + r * 0.75], fill=(v, v, v, alpha))
        frames.append(img.filter(ImageFilter.GaussianBlur(radius=10.0)))
    return frames


def _gen_mammoth_walk() -> list[Image.Image]:
    w, h, n = 320, 160, 8
    frames = []
    ink = (18, 18, 18, 225)
    hi = (240, 240, 240, 90)
    for i in range(n):
        t = (i / n) * math.tau
        img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        bob = math.sin(t * 2.0) * 3.0
        # Draw 2 silhouettes (large + smaller calf)
        for ox, oy, sc in [(185, 92 + bob, 1.0), (88, 108 - bob * 0.5, 0.62)]:
            # Body
            d.ellipse([ox - 46 * sc, oy - 34 * sc, ox + 42 * sc, oy + 24 * sc], fill=ink)
            # Shoulder hump & head
            d.ellipse([ox + 16 * sc, oy - 48 * sc, ox + 64 * sc, oy + 2 * sc], fill=ink)
            # Trunk
            trunk_sway = math.sin(t) * 6.0 * sc
            d.line([
                (ox + 56 * sc, oy - 20 * sc),
                (ox + 72 * sc + trunk_sway * 0.5, oy + 6 * sc),
                (ox + 66 * sc + trunk_sway, oy + 32 * sc),
            ], fill=ink, width=max(3, int(10 * sc)))
            # Curved white-ink tusks
            d.arc([ox + 44 * sc, oy - 16 * sc, ox + 96 * sc, oy + 28 * sc], 20, 165, fill=hi, width=max(2, int(4 * sc)))
            # Legs animated in walking phase
            for li, lx_off in enumerate([-32, -12, 16, 34]):
                swing = math.sin(t + li * math.pi * 0.5) * 11.0 * sc
                top_x = ox + lx_off * sc
                bot_x = top_x + swing
                d.line([(top_x, oy + 12 * sc), (bot_x, oy + 52 * sc)], fill=ink, width=max(4, int(11 * sc)))
        frames.append(img)
    return frames


def _gen_horses_gallop() -> list[Image.Image]:
    w, h, n = 384, 128, 8
    frames = []
    ink = (20, 20, 20, 215)
    for i in range(n):
        t = (i / n) * math.tau
        img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        for hi_i, (ox, oy, ph, sc) in enumerate([(82, 74, 0.0, 0.85), (196, 68, 2.1, 0.95), (308, 76, 4.2, 0.78)]):
            stride = math.sin(t + ph)
            bob = abs(stride) * -5.0 * sc
            y = oy + bob
            # Body
            d.ellipse([ox - 28 * sc, y - 10 * sc, ox + 26 * sc, y + 10 * sc], fill=ink)
            # Neck + head
            d.polygon([
                (ox + 16 * sc, y - 4 * sc),
                (ox + 34 * sc, y - 24 * sc),
                (ox + 44 * sc, y - 19 * sc),
                (ox + 26 * sc, y + 4 * sc),
            ], fill=ink)
            # Tail
            d.line([(ox - 26 * sc, y - 4 * sc), (ox - 42 * sc, y + 2 * sc + stride * 6.0)], fill=ink, width=max(2, int(4 * sc)))
            # Legs
            f_swing = math.sin(t + ph) * 16.0 * sc
            b_swing = math.sin(t + ph + math.pi) * 16.0 * sc
            d.line([(ox + 18 * sc, y + 6 * sc), (ox + 22 * sc + f_swing, y + 28 * sc)], fill=ink, width=max(2, int(4 * sc)))
            d.line([(ox + 12 * sc, y + 6 * sc), (ox + 14 * sc - f_swing * 0.7, y + 26 * sc)], fill=ink, width=max(2, int(3 * sc)))
            d.line([(ox - 18 * sc, y + 6 * sc), (ox - 22 * sc + b_swing, y + 28 * sc)], fill=ink, width=max(2, int(4 * sc)))
            d.line([(ox - 12 * sc, y + 6 * sc), (ox - 16 * sc - b_swing * 0.7, y + 26 * sc)], fill=ink, width=max(2, int(3 * sc)))
            # Tiny rider silhouette
            d.polygon([
                (ox - 4 * sc, y - 8 * sc),
                (ox + 4 * sc, y - 28 * sc),
                (ox + 12 * sc, y - 26 * sc),
                (ox + 8 * sc, y - 8 * sc),
            ], fill=ink)
        frames.append(img)
    return frames


def _gen_banner_wave() -> list[Image.Image]:
    w, h, n = 160, 280, 8
    frames = []
    ink = (20, 20, 20, 230)
    cloth = (232, 232, 232, 185)
    for i in range(n):
        t = (i / n) * math.tau
        img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        # Pole
        d.line([(36, 18), (36, 268)], fill=ink, width=5)
        d.ellipse([30, 10, 42, 22], fill=ink)
        # Pennant cloth waving smoothly
        pts_top = []
        pts_bot = []
        for s in range(9):
            u = s / 8.0
            x = 38 + u * 96
            wave = math.sin(t - u * 4.2) * (10.0 * u)
            pts_top.append((x, 34 + wave))
            pts_bot.append((x, 128 - u * 18 + wave))
        poly = pts_top + list(reversed(pts_bot))
        d.polygon(poly, fill=cloth)
        d.line(poly + [poly[0]], fill=ink, width=3)
        # Inner engraved stripes
        for k in (0.35, 0.65):
            y1 = 34 + (128 - 34) * k
            stripe = [(38 + (s / 8.0) * 96, y1 - (s / 8.0) * 18 * k + math.sin(t - (s / 8.0) * 4.2) * (10.0 * (s / 8.0))) for s in range(9)]
            d.line(stripe, fill=(40, 40, 40, 165), width=2)
        frames.append(img)
    return frames


def _gen_aurora_veil() -> list[Image.Image]:
    w, h, n = 640, 220, 8
    frames = []
    for i in range(n):
        t = (i / n) * math.tau
        img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        for b in range(3):
            pts = []
            for x in range(0, w + 16, 16):
                u = x / float(w)
                y = 65 + b * 36 + math.sin(u * math.tau * 1.5 + t + b * 1.1) * 24.0
                pts.append((x, y))
            d.line(pts, fill=(246, 246, 246, 78 - b * 18), width=24 - b * 5)
        frames.append(img.filter(ImageFilter.GaussianBlur(radius=9.0)))
    return frames


def _gen_temporal_motes() -> list[Image.Image]:
    w, h, n = 512, 512, 8
    rng = np.random.default_rng(2027)
    seeds = [(float(rng.uniform(0.06, 0.94)), float(rng.uniform(0.06, 0.94)), float(rng.uniform(1.8, 5.2)), float(rng.uniform(0, math.tau))) for _ in range(34)]
    frames = []
    for i in range(n):
        t = (i / n) * math.tau
        img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        for bx, by, r, ph in seeds:
            x = bx * w + math.sin(t + ph) * 14.0
            y = by * h + math.cos(t + ph) * 12.0
            pulse = 0.55 + 0.45 * math.sin(t * 2.0 + ph)
            a = int(195 * pulse)
            rr = r * (0.8 + 0.35 * pulse)
            d.ellipse([x - rr, y - rr, x + rr, y + rr], fill=(252, 252, 252, a))
            if r > 3.5:
                arm = rr * 2.8
                d.line([(x - arm, y), (x + arm, y)], fill=(252, 252, 252, a // 2), width=1)
                d.line([(x, y - arm), (x, y + arm)], fill=(252, 252, 252, a // 2), width=1)
        frames.append(img)
    return frames


def _gen_carving_spark() -> list[Image.Image]:
    w, h, n = 220, 220, 6
    frames = []
    cx, cy = w * 0.5, h * 0.5
    for i in range(n):
        u = i / n
        img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        alpha = int(math.sin(u * math.pi) * 235)
        for k in range(10):
            ang = k * (math.tau / 10.0) + 0.25
            r0 = 8.0 + u * 28.0
            r1 = 22.0 + u * 72.0
            d.line([
                (cx + math.cos(ang) * r0, cy + math.sin(ang) * r0),
                (cx + math.cos(ang) * r1, cy + math.sin(ang) * r1),
            ], fill=(252, 252, 252, alpha), width=2)
        d.ellipse([cx - 8, cy - 8, cx + 8, cy + 8], fill=(255, 255, 255, max(0, alpha - 40)))
        frames.append(img)
    return frames


def _gen_nile_shimmer() -> list[Image.Image]:
    w, h, n = 640, 140, 8
    frames = []
    for i in range(n):
        t = (i / n) * math.tau
        img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        for row in range(6):
            y = 18 + row * 20
            for col in range(8):
                x0 = (col * 84 + int(math.sin(t + row * 0.9 + col) * 16)) % w
                ln = 36 + (row % 3) * 14
                d.line([(x0, y), (min(w, x0 + ln), y)], fill=(242, 242, 242, 85 - row * 6), width=2)
        frames.append(img.filter(ImageFilter.GaussianBlur(radius=0.8)))
    return frames


def _gen_legion_march() -> list[Image.Image]:
    w, h, n = 480, 160, 8
    frames = []
    ink = (18, 18, 18, 222)
    for i in range(n):
        t = (i / n) * math.tau
        img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        for si in range(7):
            ox = 52 + si * 62
            ph = si * 0.8
            bob = abs(math.sin(t + ph)) * -3.5
            oy = 96 + bob
            # Helmet & crest
            d.ellipse([ox - 8, oy - 36, ox + 8, oy - 20], fill=ink)
            d.line([(ox - 4, oy - 39), (ox + 4, oy - 39)], fill=ink, width=4)
            # Shield & torso
            d.rectangle([ox - 12, oy - 18, ox + 12, oy + 20], fill=ink)
            # Spear / pilum
            d.line([(ox + 15, oy - 68), (ox + 15, oy + 24)], fill=ink, width=2)
            # Marching legs
            sw = math.sin(t + ph) * 8.0
            d.line([(ox - 5, oy + 18), (ox - 5 + sw, oy + 48)], fill=ink, width=4)
            d.line([(ox + 5, oy + 18), (ox + 5 - sw, oy + 48)], fill=ink, width=4)
            # Banner on center soldier
            if si == 3:
                d.line([(ox - 18, oy - 80), (ox - 18, oy + 22)], fill=ink, width=3)
                wv = math.sin(t) * 6.0
                d.polygon([(ox - 34, oy - 72), (ox - 2, oy - 72 + wv), (ox - 2, oy - 48 + wv), (ox - 34, oy - 48)], fill=(230, 230, 230, 175))
                d.line([(ox - 34, oy - 72), (ox - 2, oy - 72 + wv), (ox - 2, oy - 48 + wv), (ox - 34, oy - 48), (ox - 34, oy - 72)], fill=ink, width=2)
        frames.append(img)
    return frames


def generate_all_animations(anim_root: Path) -> list[str]:
    generators = {
        "fire_flicker": _gen_fire_flicker,
        "smoke_rise": _gen_smoke_rise,
        "mammoth_walk_silhouette": _gen_mammoth_walk,
        "horses_gallop_distant": _gen_horses_gallop,
        "banner_wave": _gen_banner_wave,
        "aurora_veil": _gen_aurora_veil,
        "temporal_motes": _gen_temporal_motes,
        "carving_spark": _gen_carving_spark,
        "nile_shimmer": _gen_nile_shimmer,
        "legion_march_distant": _gen_legion_march,
    }
    built = []
    for name, fn in generators.items():
        _save_anim_frames(anim_root / name, fn())
        built.append(name)
    return built


def process_manifest(root: Path, manifest_path: Path) -> None:
    data = json.loads(manifest_path.read_text(encoding="utf-8"))
    for scene in data.get("scenes", []):
        sid = scene["scene_id"]
        out_dir = root / "assets" / "story" / "comics" / sid
        for p in scene.get("panels", []):
            src_rel = p.get("source_image", "")
            src_p = root / src_rel
            if not src_p.exists():
                print(f"SKIP missing source: {src_p}")
                continue
            res = process_panel(
                src_p,
                out_dir,
                int(p["panel_num"]),
                fx_kind=str(p.get("fx_kind", "temporal_particles")),
                l1_mode=str(p.get("l1_mode", "center")),
                contrast=float(p.get("contrast", 1.08)),
                seed=int(p.get("seed", 1357)),
            )
            ok, diff = check_is_monochrome(Path(res["L0_bg"]))
            print(f"OK {sid} p{p['panel_num']} -> {TARGET_W}x{TARGET_H} monochrome={ok} max_diff={diff:.2f}")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", type=Path, default=DEFAULT_ROOT)
    ap.add_argument("--build-animations", action="store_true")
    ap.add_argument("--manifest", type=Path, default=None)
    ap.add_argument("--verify-dir", type=Path, default=None)
    args = ap.parse_args()

    if args.build_animations:
        built = generate_all_animations(args.root / "assets" / "story" / "animations")
        print(f"Built {len(built)} B&W animation loops: {', '.join(built)}")

    if args.manifest is not None:
        process_manifest(args.root, args.manifest)

    if args.verify_dir is not None:
        bad = 0
        for png in sorted(args.verify_dir.rglob("p*_L0_bg.png")):
            ok, diff = check_is_monochrome(png)
            if not ok:
                print(f"FAIL non-monochrome: {png} (diff={diff:.2f})")
                bad += 1
        print(f"Monochrome audit complete: failures={bad}")
        return 1 if bad > 0 else 0

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
