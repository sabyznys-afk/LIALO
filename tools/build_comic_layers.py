"""Build 2.5D layered comic panel textures (L0_bg, L3_fg, emissive) and organize Model Sheets.

Usage:
    python tools/build_comic_layers.py \
        --sheet-src <path_to_theodoric_png> \
        --panels <p1_png> <p2_png> <p3_png> <p4_png> \
        --scene COMIC_PROLOGUE_INTRO
"""

from __future__ import annotations

import argparse
import os
import shutil
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter
import numpy as np


TARGET_W = 1024
TARGET_H = 1280


def center_crop_resize(img: Image.Image, target_w: int, target_h: int) -> Image.Image:
    src = img.convert("RGB")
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


def build_emissive_mask(rgb_img: Image.Image) -> Image.Image:
    """Extract glowing gold-leaf and lantern cyan highlights as a soft additive emissive pass."""
    arr = np.asarray(rgb_img, dtype=np.float32) / 255.0
    r, g, b = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2]
    luma = 0.299 * r + 0.587 * g + 0.114 * b
    warm_gold = np.clip((r * 0.65 + g * 0.35 - b * 0.55) * 1.8, 0.0, 1.0)
    cyan_glow = np.clip((b * 0.65 + g * 0.45 - r * 0.45) * 1.9, 0.0, 1.0)
    mask = np.clip((luma - 0.52) * 2.2, 0.0, 1.0) * np.maximum(0.45, np.maximum(warm_gold, cyan_glow))
    out_rgb = np.clip(arr * mask[:, :, None] * 1.35, 0.0, 1.0)
    em_img = Image.fromarray((out_rgb * 255.0).astype(np.uint8), mode="RGB")
    return em_img.filter(ImageFilter.GaussianBlur(radius=2.5))


def build_foreground_pop_layer(panel_num: int, w: int, h: int) -> Image.Image:
    """Generate transparent ink-frame corner filigree, drifting rain streaks, and gold embers for L3 parallax."""
    fg = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(fg)

    # Crisp dark ink corner framing silhouette that moves fastest during 2.5D parallax
    ink = (12, 9, 8, 210)
    gold = (242, 200, 104, 155)
    cyan = (107, 229, 255, 130)

    corner = 56
    for cx, cy, dx, dy in [(10, 10, 1, 1), (w - 10, 10, -1, 1), (10, h - 10, 1, -1), (w - 10, h - 10, -1, -1)]:
        draw.line([(cx, cy), (cx + dx * corner, cy)], fill=ink, width=6)
        draw.line([(cx, cy), (cx, cy + dy * corner)], fill=ink, width=6)
        draw.line([(cx + dx * 6, cy + dy * 6), (cx + dx * (corner - 10), cy + dy * 6)], fill=gold, width=2)

    rng = np.random.default_rng(seed=2026 + panel_num * 97)
    if panel_num in (1, 2):
        # Foreground rain streaks & mist motes
        for _ in range(36):
            x0 = int(rng.integers(20, w - 20))
            y0 = int(rng.integers(20, h - 80))
            ln = int(rng.integers(32, 78))
            draw.line([(x0, y0), (x0 - ln // 4, y0 + ln)], fill=(175, 224, 255, 72), width=2)
    else:
        # Foreground golden sparks / glowing dust motes popping over the frame edge
        for _ in range(28):
            x0 = int(rng.integers(28, w - 28))
            y0 = int(rng.integers(28, h - 28))
            rad = int(rng.integers(2, 6))
            col = gold if rng.random() > 0.35 else cyan
            draw.ellipse([x0 - rad, y0 - rad, x0 + rad, y0 + rad], fill=col)

    return fg


def main() -> None:
    parser = argparse.ArgumentParser(description="Build 2.5D comic panel layers for LIALO.")
    parser.add_argument("--project-root", default="d:/downpour-godot")
    parser.add_argument("--sheet-src", default="")
    parser.add_argument("--sheet-name", default="sheet_theodoric.png")
    parser.add_argument("--scene", default="COMIC_PROLOGUE_INTRO")
    parser.add_argument("--panels", nargs="*", default=[])
    args = parser.parse_args()

    root = Path(args.project_root)
    sheets_dir = root / "assets" / "story" / "sheets"
    scene_dir = root / "assets" / "story" / "comics" / args.scene
    sheets_dir.mkdir(parents=True, exist_ok=True)
    scene_dir.mkdir(parents=True, exist_ok=True)

    if args.sheet_src and Path(args.sheet_src).is_file():
        dst_sheet = sheets_dir / args.sheet_name
        with Image.open(args.sheet_src) as shim:
            shim.convert("RGB").save(dst_sheet, format="PNG", optimize=True)
        print(f"OK sheet -> {dst_sheet}")

    for idx, p_path in enumerate(args.panels, start=1):
        src_p = Path(p_path)
        if not src_p.is_file():
            raise FileNotFoundError(f"Missing panel source image: {src_p}")
        with Image.open(src_p) as im:
            l0 = center_crop_resize(im, TARGET_W, TARGET_H)
            em = build_emissive_mask(l0)
            l3 = build_foreground_pop_layer(idx, TARGET_W, TARGET_H)

            p_l0 = scene_dir / f"p{idx}_L0_bg.png"
            p_em = scene_dir / f"p{idx}_emissive.png"
            p_l3 = scene_dir / f"p{idx}_L3_fg.png"
            l0.save(p_l0, format="PNG", optimize=True)
            em.save(p_em, format="PNG", optimize=True)
            l3.save(p_l3, format="PNG", optimize=True)
            print(f"OK panel p{idx} -> {p_l0.name}, {p_em.name}, {p_l3.name}")


if __name__ == "__main__":
    main()
