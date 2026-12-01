"""Build hand-inked 2.5D layered comic panel textures (L0_bg, L1_mid, L3_fg, emissive) and Model Sheets.

Applies a crisp edge-preserving cel-flat paint pass, bold Sobel black ink contours,
print halftone dot screen in shadows, subtle diagonal woodcut hatching, optional
warm sepia grade, weather-specific foreground pop layers, and optional L1 midground
cutouts with adaptive parchment/paper background removal for 4-layer parallax.
"""

from __future__ import annotations

import argparse
from collections import deque
import json
from pathlib import Path
from typing import Any

from PIL import Image, ImageDraw, ImageFilter
import numpy as np


TARGET_W = 1024
TARGET_H = 1280
DEFAULT_PROJECT_ROOT = Path(__file__).resolve().parent.parent


def parse_crop_box(crop_spec: str | list[float] | tuple[float, ...] | None) -> tuple[float, float, float, float] | None:
    if not crop_spec:
        return None
    if isinstance(crop_spec, str):
        parts = [float(p.strip()) for p in crop_spec.split(",") if p.strip()]
    else:
        parts = [float(p) for p in crop_spec]
    if len(parts) != 4:
        raise ValueError(f"Expected 4 normalized crop coords (x0,y0,x1,y1), got: {crop_spec}")
    x0, y0, x1, y1 = parts
    x0 = max(0.0, min(0.95, x0))
    y0 = max(0.0, min(0.95, y0))
    x1 = max(x0 + 0.05, min(1.0, x1))
    y1 = max(y0 + 0.05, min(1.0, y1))
    return (x0, y0, x1, y1)


def center_crop_resize(
    img: Image.Image,
    target_w: int,
    target_h: int,
    crop_norm: tuple[float, float, float, float] | None = None,
) -> Image.Image:
    src = img.convert("RGB")
    if crop_norm is not None:
        sw, sh = src.size
        x0, y0, x1, y1 = crop_norm
        src = src.crop((int(sw * x0), int(sh * y0), int(sw * x1), int(sh * y1)))
    sw, sh = src.size
    target_ratio = target_w / target_h
    src_ratio = sw / sh
    if src_ratio > target_ratio:
        new_w = int(sh * target_ratio)
        left = (sw - new_w) // 2
        box = (left, 0, left + new_w, sh)
    else:
        new_h = int(sw / target_ratio)
        top = (sh - new_h) // 2
        box = (0, top, sw, top + new_h)
    return src.crop(box).resize((target_w, target_h), Image.Resampling.LANCZOS)


def stylize_hand_drawn_comic(rgb_img: Image.Image, sepia: float = 0.0) -> Image.Image:
    """Transform smooth painterly art into bold hand-inked comic flats + Ben-Day print halftone."""
    # 1. Edge-preserving paint simplification to flatten soft AI gradients
    flat_img = rgb_img.filter(ImageFilter.MedianFilter(size=5))
    flat_arr = np.asarray(flat_img, dtype=np.float32) / 255.0
    orig_arr = np.asarray(rgb_img, dtype=np.float32) / 255.0

    # 2. 6-level cel-paint quantization on smoothed colors, preserving bright highlights
    luma_orig = 0.299 * orig_arr[:, :, 0] + 0.587 * orig_arr[:, :, 1] + 0.114 * orig_arr[:, :, 2]
    levels = 6.0
    quant = np.floor(flat_arr * levels + 0.38) / levels
    paint = 0.68 * quant + 0.32 * flat_arr
    # Keep fiery/cyan highlights punchy
    hi_mask = np.clip((luma_orig - 0.65) * 2.8, 0.0, 1.0)[:, :, None]
    paint = paint * (1.0 - hi_mask * 0.55) + orig_arr * (hi_mask * 0.55)

    # 3. Bold multi-scale black ink contour extraction (Sobel gradient + dark crevice crush)
    luma_pad = np.pad(luma_orig, 1, mode="edge")
    gx = (
        -luma_pad[:-2, :-2] + luma_pad[:-2, 2:]
        - 2.0 * luma_pad[1:-1, :-2] + 2.0 * luma_pad[1:-1, 2:]
        - luma_pad[2:, :-2] + luma_pad[2:, 2:]
    )
    gy = (
        -luma_pad[:-2, :-2] - 2.0 * luma_pad[:-2, 1:-1] - luma_pad[:-2, 2:]
        + luma_pad[2:, :-2] + 2.0 * luma_pad[2:, 1:-1] + luma_pad[2:, 2:]
    )
    edge_mag = np.sqrt(gx * gx + gy * gy)
    ink_lines = np.clip((edge_mag - 0.18) * 3.4, 0.0, 1.0)
    deep_dark = np.clip((0.14 - luma_orig) * 7.5, 0.0, 1.0)
    ink_mask = np.clip(np.maximum(ink_lines, deep_dark * 0.92), 0.0, 1.0)

    # 4. Print Ben-Day halftone dots + subtle diagonal woodcut hatching in mid-shadows
    h, w = luma_orig.shape
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    dot_grid = 0.5 + 0.5 * np.sin(xx * (2.0 * np.pi / 6.0)) * np.sin((yy + xx * 0.5) * (2.0 * np.pi / 6.0))
    hatch_grid = 0.5 + 0.5 * np.sin((xx + yy) * (2.0 * np.pi / 7.0))
    mid_shadow = np.clip((0.46 - luma_orig) * 2.5, 0.0, 1.0) * (1.0 - deep_dark)
    halftone_cut = np.where((dot_grid > 0.68) | (hatch_grid > 0.86), 0.14 * mid_shadow, 0.0)

    # 5. Subtle warm parchment fiber tint & saturation snap
    paper_rng = np.random.default_rng(1357)
    fiber = (paper_rng.normal(0.0, 0.018, size=(h, w, 1))).astype(np.float32)
    ink_col = np.array([0.045, 0.034, 0.032], dtype=np.float32)

    out = paint * (1.0 - halftone_cut[:, :, None]) + fiber
    out = out * (1.0 - ink_mask[:, :, None]) + ink_col * ink_mask[:, :, None]
    out = np.clip(out * np.array([1.02, 0.99, 0.94], dtype=np.float32), 0.0, 1.0)

    if sepia > 0.001:
        s_amt = float(np.clip(sepia, 0.0, 1.0))
        ol = 0.299 * out[:, :, 0] + 0.587 * out[:, :, 1] + 0.114 * out[:, :, 2]
        sepia_rgb = np.stack(
            [
                np.clip(ol * 1.12 + 0.05, 0.0, 1.0),
                np.clip(ol * 0.92 + 0.02, 0.0, 1.0),
                np.clip(ol * 0.68, 0.0, 1.0),
            ],
            axis=-1,
        )
        out = out * (1.0 - s_amt) + sepia_rgb * s_amt

    return Image.fromarray((out * 255.0).astype(np.uint8), mode="RGB")


def build_emissive_mask(rgb_img: Image.Image) -> Image.Image:
    """Extract glowing gold-leaf and lantern cyan highlights as a soft additive emissive pass."""
    arr = np.asarray(rgb_img, dtype=np.float32) / 255.0
    r, g, b = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2]
    luma = 0.299 * r + 0.587 * g + 0.114 * b
    warm_gold = np.clip((r * 0.65 + g * 0.35 - b * 0.55) * 1.8, 0.0, 1.0)
    cyan_glow = np.clip((b * 0.65 + g * 0.45 - r * 0.45) * 1.9, 0.0, 1.0)
    mask = np.clip((luma - 0.55) * 2.1, 0.0, 1.0) * np.maximum(0.42, np.maximum(warm_gold, cyan_glow))
    out_rgb = np.clip(arr * mask[:, :, None] * 1.28, 0.0, 1.0)
    em_img = Image.fromarray((out_rgb * 255.0).astype(np.uint8), mode="RGB")
    return em_img.filter(ImageFilter.GaussianBlur(radius=2.0))


def _extract_l1_cutout(
    src_img: Image.Image,
    target_w: int,
    target_h: int,
    scale: float = 0.86,
    offset: tuple[float, float] = (0.0, 0.0),
    flip_x: bool = False,
    sepia: float = 0.0,
) -> Image.Image:
    """Cut out foreground subject from parchment/flat backdrop and compose onto 1024x1280 L1_mid."""
    rgba = src_img.convert("RGBA")
    if flip_x:
        rgba = rgba.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    arr = np.asarray(rgba, dtype=np.float32)
    h, w, _ = arr.shape
    rgb = arr[:, :, :3]

    # Sample border corners for adaptive backdrop removal (only if no native alpha)
    has_alpha = bool(np.any(arr[:, :, 3] < 245))
    if not has_alpha:
        corners = np.concatenate(
            [
                rgb[0:10, 0:10].reshape(-1, 3),
                rgb[0:10, w - 10 : w].reshape(-1, 3),
                rgb[h - 10 : h, 0:10].reshape(-1, 3),
                rgb[h - 10 : h, w - 10 : w].reshape(-1, 3),
            ],
            axis=0,
        )
        bg_med = np.median(corners, axis=0)
        dist = np.linalg.norm(rgb - bg_med[None, None, :], axis=-1)
        bg_cand = dist < 44.0

        visited = np.zeros((h, w), dtype=bool)
        q: deque[tuple[int, int]] = deque()
        for sx in range(0, w, 2):
            for sy in (0, h - 1):
                if bg_cand[sy, sx]:
                    visited[sy, sx] = True
                    q.append((sy, sx))
        for sy in range(0, h, 2):
            for sx in (0, w - 1):
                if bg_cand[sy, sx] and not visited[sy, sx]:
                    visited[sy, sx] = True
                    q.append((sy, sx))
        while q:
            cy, cx = q.popleft()
            for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                ny, nx = cy + dy, cx + dx
                if 0 <= ny < h and 0 <= nx < w and not visited[ny, nx] and bg_cand[ny, nx]:
                    visited[ny, nx] = True
                    q.append((ny, nx))
        alpha_arr = np.where(visited, 0.0, 255.0).astype(np.uint8)
        alpha_img = Image.fromarray(alpha_arr, mode="L").filter(ImageFilter.GaussianBlur(radius=1.0))
    else:
        alpha_img = rgba.split()[3]

    styled_rgb = stylize_hand_drawn_comic(rgba.convert("RGB"), sepia=sepia)
    cutout = styled_rgb.convert("RGBA")
    cutout.putalpha(alpha_img)

    # Fit cutout inside target frame at requested scale & offset with subtle dark rim halo
    fit_ratio = min((target_w * scale) / float(w), (target_h * scale) / float(h))
    nw = max(16, int(round(w * fit_ratio)))
    nh = max(16, int(round(h * fit_ratio)))
    cut_resized = cutout.resize((nw, nh), Image.Resampling.LANCZOS)

    canvas = Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    px = int(round((target_w - nw) * 0.5 + offset[0] * target_w))
    py = int(round((target_h - nh) * 0.5 + offset[1] * target_h))

    # Subtle dark ink drop shadow for 2.5D separation over L0_bg
    shadow_alpha = cut_resized.split()[3].point(lambda a: int(a * 0.45)).filter(ImageFilter.GaussianBlur(radius=6.0))
    shadow = Image.new("RGBA", (nw, nh), (10, 8, 7, 255))
    shadow.putalpha(shadow_alpha)
    canvas.paste(shadow, (px + 10, py + 12), shadow)
    canvas.paste(cut_resized, (px, py), cut_resized)
    return canvas


def build_foreground_pop_layer(panel_num: int, w: int, h: int, weather: str = "") -> Image.Image:
    """Generate transparent hand-inked corner filigree and weather/mood particles for L3 parallax."""
    fg = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(fg)

    ink = (12, 9, 8, 225)
    gold = (242, 200, 104, 175)
    cyan = (107, 229, 255, 145)

    corner = 56
    for cx, cy, dx, dy in [(10, 10, 1, 1), (w - 10, 10, -1, 1), (10, h - 10, 1, -1), (w - 10, h - 10, -1, -1)]:
        draw.line([(cx, cy), (cx + dx * corner, cy)], fill=ink, width=7)
        draw.line([(cx, cy), (cx, cy + dy * corner)], fill=ink, width=7)
        draw.line([(cx + dx * 6, cy + dy * 6), (cx + dx * (corner - 10), cy + dy * 6)], fill=gold, width=2)

    rng = np.random.default_rng(seed=2026 + panel_num * 97)
    w_mode = weather.strip().lower()
    if w_mode == "" and panel_num in (1, 2):
        w_mode = "rain"

    if w_mode == "rain":
        for _ in range(36):
            x0 = int(rng.integers(20, w - 20))
            y0 = int(rng.integers(20, h - 80))
            ln = int(rng.integers(32, 78))
            draw.line([(x0, y0), (x0 - ln // 4, y0 + ln)], fill=(175, 224, 255, 78), width=2)
    elif w_mode == "sand":
        for _ in range(42):
            x0 = int(rng.integers(20, w - 120))
            y0 = int(rng.integers(40, h - 40))
            ln = int(rng.integers(45, 110))
            draw.line([(x0, y0), (x0 + ln, y0 + int(rng.integers(-6, 8)))], fill=(246, 208, 128, 86), width=2)
    elif w_mode == "embers":
        for _ in range(34):
            x0 = int(rng.integers(24, w - 24))
            y0 = int(rng.integers(36, h - 24))
            rad = int(rng.integers(2, 6))
            col = (255, 146, 54, 170) if rng.random() > 0.35 else (255, 214, 96, 185)
            draw.ellipse([x0 - rad, y0 - rad, x0 + rad, y0 + rad], fill=col)
    elif w_mode == "lightning":
        for _ in range(10):
            x0 = int(rng.integers(60, w - 60))
            y0 = int(rng.integers(30, h // 2))
            pts = [(x0, y0)]
            for _s in range(4):
                x0 += int(rng.integers(-28, 28))
                y0 += int(rng.integers(24, 58))
                pts.append((x0, y0))
            draw.line(pts, fill=(135, 240, 255, 165), width=2)
    elif w_mode == "smoke":
        for _ in range(18):
            x0 = int(rng.integers(40, w - 140))
            y0 = int(rng.integers(60, h - 80))
            rw = int(rng.integers(48, 120))
            rh = int(rng.integers(14, 34))
            draw.ellipse([x0, y0, x0 + rw, y0 + rh], fill=(175, 165, 155, 42))
    elif w_mode == "sun":
        for _ in range(32):
            x0 = int(rng.integers(28, w - 28))
            y0 = int(rng.integers(28, h - 28))
            rad = int(rng.integers(3, 7))
            draw.ellipse([x0 - rad, y0 - rad, x0 + rad, y0 + rad], fill=(255, 224, 124, 155))
    elif w_mode == "cutin":
        cx_mid, cy_mid = w // 2, h // 2
        for ai in range(28):
            ang = float(ai) * (2.0 * np.pi / 28.0) + float(rng.uniform(-0.04, 0.04))
            r0 = int(rng.integers(310, 420))
            r1 = 740
            p0 = (int(cx_mid + np.cos(ang) * r0), int(cy_mid + np.sin(ang) * r0))
            p1 = (int(cx_mid + np.cos(ang) * r1), int(cy_mid + np.sin(ang) * r1))
            draw.line([p0, p1], fill=ink if ai % 2 == 0 else (246, 198, 92, 160), width=3)
    elif w_mode == "flashback":
        for edge_i in range(44):
            y_t = int((edge_i / 43.0) * h)
            x_j = int(rng.integers(8, 28))
            draw.line([(0, y_t), (x_j, y_t + 6)], fill=(14, 10, 8, 160), width=4)
            draw.line([(w, y_t), (w - x_j, y_t + 6)], fill=(14, 10, 8, 160), width=4)
    else:
        for _ in range(28):
            x0 = int(rng.integers(28, w - 28))
            y0 = int(rng.integers(28, h - 28))
            rad = int(rng.integers(2, 6))
            col = gold if rng.random() > 0.35 else cyan
            draw.ellipse([x0 - rad, y0 - rad, x0 + rad, y0 + rad], fill=col)

    return fg


def build_action_fx_layer(panel_num: int, w: int, h: int, fx_mode: str = "") -> Image.Image:
    """Generate dramatic dark-woodcut action FX overlay (slashes, lightning, bursts) for L2_fx."""
    fx = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    mode = fx_mode.strip().lower()
    if not mode or mode == "none":
        return fx
    draw = ImageDraw.Draw(fx)
    rng = np.random.default_rng(seed=9100 + panel_num * 53 + sum(ord(c) for c in mode))
    cx, cy = w // 2, h // 2

    if mode in ("slash", "seal_shatter"):
        for si in range(7):
            y0 = int(h * (0.18 + si * 0.11)) + int(rng.integers(-24, 24))
            y1 = int(h * (0.08 + si * 0.11)) + int(rng.integers(-24, 24))
            draw.line([(36, y0), (w - 36, y1)], fill=(12, 9, 8, 200), width=8 if si % 2 == 0 else 4)
            draw.line([(48, y0 - 4), (w - 48, y1 - 4)], fill=(255, 224, 132, 195), width=3)
        if mode == "seal_shatter":
            for ri in range(18):
                ang = float(ri) * (2.0 * np.pi / 18.0) + float(rng.uniform(-0.1, 0.1))
                r0 = int(rng.integers(70, 150))
                r1 = int(rng.integers(240, 440))
                draw.line(
                    [(int(cx + np.cos(ang) * r0), int(cy + np.sin(ang) * r0)), (int(cx + np.cos(ang) * r1), int(cy + np.sin(ang) * r1))],
                    fill=(255, 196, 86, 175),
                    width=3,
                )
    elif mode in ("sand_burst", "fire_burst", "smoke_swirl"):
        col_a = (248, 200, 112, 135) if mode == "sand_burst" else ((255, 136, 48, 155) if mode == "fire_burst" else (196, 190, 178, 95))
        col_b = (12, 9, 8, 175)
        for bi in range(24):
            ang = float(rng.uniform(-0.6, 0.6))
            y_b = int(rng.integers(60, h - 60))
            x_b = int(rng.integers(40, w // 2))
            ln = int(rng.integers(140, 360))
            p1 = (x_b + int(np.cos(ang) * ln), y_b + int(np.sin(ang) * ln))
            draw.line([(x_b, y_b), p1], fill=col_a if bi % 2 == 0 else col_b, width=3 if bi % 3 else 5)
    elif mode == "lightning_crack":
        for _ in range(8):
            x0 = int(rng.integers(90, w - 90))
            y0 = 24
            pts = [(x0, y0)]
            for _s in range(7):
                x0 += int(rng.integers(-55, 55))
                y0 += int(rng.integers(75, 150))
                pts.append((x0, y0))
            draw.line(pts, fill=(115, 238, 255, 215), width=4)
            draw.line([(px + 3, py) for px, py in pts], fill=(12, 9, 8, 180), width=2)
    elif mode == "dawn_rays":
        for ri in range(14):
            ang = -0.35 + float(ri) * 0.085
            p0 = (w // 2, -40)
            p1 = (int(w // 2 + np.sin(ang) * 1400), int(np.cos(ang) * 1400))
            draw.line([p0, p1], fill=(255, 228, 148, 86), width=10)
    return fx


def process_panel(
    scene_dir: Path,
    idx: int,
    src_path: Path,
    weather: str = "",
    sepia: float = 0.0,
    crop_norm: tuple[float, float, float, float] | None = None,
    l1_mid_path: Path | None = None,
    l1_scale: float = 0.86,
    l1_offset: tuple[float, float] = (0.0, 0.0),
    l1_flip: bool = False,
    fx_mode: str = "",
) -> None:
    if not src_path.is_file():
        raise FileNotFoundError(f"Missing panel source image: {src_path}")
    scene_dir.mkdir(parents=True, exist_ok=True)
    with Image.open(src_path) as im:
        resized = center_crop_resize(im, TARGET_W, TARGET_H, crop_norm=crop_norm)
        l0 = stylize_hand_drawn_comic(resized, sepia=sepia)
        em = build_emissive_mask(l0)
        l3 = build_foreground_pop_layer(idx, TARGET_W, TARGET_H, weather=weather)

        p_l0 = scene_dir / f"p{idx}_L0_bg.png"
        p_em = scene_dir / f"p{idx}_emissive.png"
        p_l3 = scene_dir / f"p{idx}_L3_fg.png"
        l0.save(p_l0, format="PNG", optimize=True)
        em.save(p_em, format="PNG", optimize=True)
        l3.save(p_l3, format="PNG", optimize=True)
        created = [p_l0.name, p_em.name, p_l3.name]

    if l1_mid_path is not None:
        if not l1_mid_path.is_file():
            raise FileNotFoundError(f"Missing L1 midground source image: {l1_mid_path}")
        with Image.open(l1_mid_path) as m_im:
            l1 = _extract_l1_cutout(
                m_im,
                TARGET_W,
                TARGET_H,
                scale=l1_scale,
                offset=l1_offset,
                flip_x=l1_flip,
                sepia=sepia,
            )
            p_l1 = scene_dir / f"p{idx}_L1_mid.png"
            l1.save(p_l1, format="PNG", optimize=True)
            created.append(p_l1.name)

    if fx_mode.strip() and fx_mode.strip().lower() != "none":
        l2 = build_action_fx_layer(idx, TARGET_W, TARGET_H, fx_mode=fx_mode)
        p_l2 = scene_dir / f"p{idx}_L2_fx.png"
        l2.save(p_l2, format="PNG", optimize=True)
        created.append(p_l2.name)

    print(f"OK stylized {scene_dir.name} p{idx} -> {', '.join(created)}")


def run_batch(root: Path, manifest_path: Path) -> None:
    if not manifest_path.is_file():
        raise FileNotFoundError(f"Batch manifest not found: {manifest_path}")
    data: Any = json.loads(manifest_path.read_text(encoding="utf-8"))
    scenes: list[dict[str, Any]] = data if isinstance(data, list) else data.get("scenes", [])
    sheets_dir = root / "assets" / "story" / "sheets"
    sheets_dir.mkdir(parents=True, exist_ok=True)
    if isinstance(data, dict):
        for sh in data.get("sheets", []):
            sh_src = Path(sh["src"])
            if sh_src.is_file():
                dst_sheet = sheets_dir / sh["name"]
                with Image.open(sh_src) as shim:
                    stylize_hand_drawn_comic(shim.convert("RGB")).save(dst_sheet, format="PNG", optimize=True)
                print(f"OK stylized sheet -> {dst_sheet}")

    for sc in scenes:
        scene_id = sc["scene"]
        scene_dir = root / "assets" / "story" / "comics" / scene_id
        weather = str(sc.get("weather", ""))
        sepia = float(sc.get("sepia", 0.0))
        for idx, panel in enumerate(sc.get("panels", []), start=1):
            if isinstance(panel, str):
                p_cfg: dict[str, Any] = {"src": panel}
            else:
                p_cfg = panel
            p_idx = int(p_cfg.get("index", idx))
            src_p = Path(p_cfg["src"])
            l1_raw = p_cfg.get("l1_mid")
            l1_p = Path(l1_raw) if l1_raw else None
            off_raw = p_cfg.get("l1_offset", [0.0, 0.0])
            process_panel(
                scene_dir=scene_dir,
                idx=p_idx,
                src_path=src_p,
                weather=str(p_cfg.get("weather", weather)),
                sepia=float(p_cfg.get("sepia", sepia)),
                crop_norm=parse_crop_box(p_cfg.get("crop")),
                l1_mid_path=l1_p,
                l1_scale=float(p_cfg.get("l1_scale", 0.86)),
                l1_offset=(float(off_raw[0]), float(off_raw[1])),
                l1_flip=bool(p_cfg.get("l1_flip", False)),
                fx_mode=str(p_cfg.get("fx_mode", sc.get("fx_mode", ""))),
            )


def main() -> None:
    parser = argparse.ArgumentParser(description="Build hand-inked 2.5D comic panel layers for LIALO.")
    parser.add_argument("--project-root", default=str(DEFAULT_PROJECT_ROOT))
    parser.add_argument("--sheet-src", default="")
    parser.add_argument("--sheet-name", default="sheet_theodoric.png")
    parser.add_argument("--scene", default="COMIC_PROLOGUE_INTRO")
    parser.add_argument("--panels", nargs="*", default=[])
    parser.add_argument("--weather", default="")
    parser.add_argument("--sepia", type=float, default=0.0)
    parser.add_argument("--crop", default="")
    parser.add_argument("--l1-mid", default="")
    parser.add_argument("--l1-scale", type=float, default=0.86)
    parser.add_argument("--l1-offset", default="0.0,0.0")
    parser.add_argument("--l1-flip", action="store_true")
    parser.add_argument("--batch", default="")
    args = parser.parse_args()

    root = Path(args.project_root)
    if args.batch:
        run_batch(root, Path(args.batch))
        return

    sheets_dir = root / "assets" / "story" / "sheets"
    scene_dir = root / "assets" / "story" / "comics" / args.scene
    sheets_dir.mkdir(parents=True, exist_ok=True)
    scene_dir.mkdir(parents=True, exist_ok=True)

    if args.sheet_src and Path(args.sheet_src).is_file():
        dst_sheet = sheets_dir / args.sheet_name
        with Image.open(args.sheet_src) as shim:
            styled_sheet = stylize_hand_drawn_comic(shim.convert("RGB"), sepia=args.sepia)
            styled_sheet.save(dst_sheet, format="PNG", optimize=True)
        print(f"OK stylized sheet -> {dst_sheet}")

    off_parts = [float(v.strip()) for v in args.l1_offset.split(",") if v.strip()]
    l1_off = (off_parts[0], off_parts[1]) if len(off_parts) == 2 else (0.0, 0.0)
    l1_path = Path(args.l1_mid) if args.l1_mid else None
    crop_box = parse_crop_box(args.crop) if args.crop else None

    for idx, p_path in enumerate(args.panels, start=1):
        process_panel(
            scene_dir=scene_dir,
            idx=idx,
            src_path=Path(p_path),
            weather=args.weather,
            sepia=args.sepia,
            crop_norm=crop_box,
            l1_mid_path=l1_path,
            l1_scale=args.l1_scale,
            l1_offset=l1_off,
            l1_flip=args.l1_flip,
        )


if __name__ == "__main__":
    main()
