#!/usr/bin/env python3
"""Unify Global Opening Comic panels p2, p3, p4, p5 to true high-contrast B&W woodcut style
matching p1, p6, p7, p8:
- Backs up current files to art_src/backup_comic_pre_phase4_2/
- Removes cream margins and black rectangular book-frame borders cleanly
- Converts p2, p3, p4, p5 to true neutral B&W (R == G == B for every pixel, zero sepia/tints)
- Applies matched deep-shadow / crisp-paper-white contrast curve
- Updates both p{i}_composite.png and p{i}_L0_bg.png
- Generates a 2x4 side-by-side contact sheet for visual verification
"""
from __future__ import annotations

import os
import shutil
import numpy as np
from PIL import Image, ImageDraw

REPO_ROOT = r"D:\downpour-godot"
COMIC_DIR = os.path.join(REPO_ROOT, "assets", "story", "comics", "COMIC_GLOBAL_OPENING")
BAK_DIR = os.path.join(REPO_ROOT, "art_src", "backup_comic_pre_phase4_2")
REVIEW_DIR = os.path.join(REPO_ROOT, "docs", "art_review", "phase4_2_comic")


def backup_once(src: str) -> None:
    os.makedirs(BAK_DIR, exist_ok=True)
    dst = os.path.join(BAK_DIR, os.path.basename(src))
    if os.path.exists(src) and not os.path.exists(dst):
        shutil.copy2(src, dst)


def grade_true_bw(rgb: np.ndarray, low_pct: float = 1.8, high_pct: float = 98.8, gamma: float = 1.08, s_strength: float = 0.28) -> np.ndarray:
    """Convert RGB image to pure neutral high-contrast B&W woodcut engraving (R=G=B)."""
    f = rgb.astype(np.float32)
    lum = 0.299 * f[:, :, 0] + 0.587 * f[:, :, 1] + 0.114 * f[:, :, 2]
    lo = float(np.percentile(lum, low_pct))
    hi = float(np.percentile(lum, high_pct))
    hi = max(hi, lo + 1.0)
    norm = np.clip((lum - lo) / (hi - lo), 0.0, 1.0)
    # Deepen shadows gently without crushing engraving hatching
    g = np.power(norm, gamma)
    # Subtle S-curve for woodcut ink punch matching p1/p6/p7/p8
    s_curve = g * g * (3.0 - 2.0 * g)
    out = g * (1.0 - s_strength) + s_curve * s_strength
    out_u8 = np.clip(out * 255.0, 0, 255).astype(np.uint8)
    return np.stack([out_u8, out_u8, out_u8], axis=-1)


def process_panel(idx: int, crop_box_ltrb: tuple[int, int, int, int], out_size: tuple[int, int], grade_cfg: dict) -> np.ndarray:
    comp_path = os.path.join(COMIC_DIR, f"p{idx}_composite.png")
    bg_path = os.path.join(COMIC_DIR, f"p{idx}_L0_bg.png")
    backup_once(comp_path)
    backup_once(bg_path)

    # Always read from backup so re-running is strictly idempotent
    src_path = os.path.join(BAK_DIR, f"p{idx}_composite.png")
    im = Image.open(src_path).convert("RGB")
    w, h = im.size
    lft, top, rgt, bot = crop_box_ltrb
    cropped = im.crop((lft, top, w - rgt, h - bot))
    resized = cropped.resize(out_size, Image.Resampling.LANCZOS)
    bw = grade_true_bw(np.array(resized), **grade_cfg)
    bw_im = Image.fromarray(bw, mode="RGB")
    bw_im.save(comp_path, "PNG", optimize=True)
    bw_im.save(bg_path, "PNG", optimize=True)
    # Also ensure p4/p5 L2_fx (tiny 0.3% old color tint) is cleared if present
    if idx in (4, 5):
        fx_path = os.path.join(COMIC_DIR, f"p{idx}_L2_fx.png")
        if os.path.exists(fx_path):
            backup_once(fx_path)
            Image.new("RGBA", (16, 16), (0, 0, 0, 0)).save(fx_path, "PNG")
    # Ensure p3 emissive/fx aren't sepia/colored either
    if idx == 3:
        em_path = os.path.join(COMIC_DIR, "p3_emissive.png")
        if os.path.exists(em_path):
            backup_once(em_path)
            em_src = Image.open(os.path.join(BAK_DIR, "p3_emissive.png")).convert("RGB")
            em_g = em_src.convert("L").resize(out_size, Image.Resampling.LANCZOS)
            Image.merge("RGB", (em_g, em_g, em_g)).save(em_path, "PNG", optimize=True)
    print(f"PROCESSED p{idx}: {w}x{h} crop={crop_box_ltrb} -> {out_size[0]}x{out_size[1]} pure B&W")
    return bw


def make_contact_sheet() -> str:
    os.makedirs(REVIEW_DIR, exist_ok=True)
    tw, th = 640, 360
    sheet = Image.new("RGB", (tw * 4, th * 2), (10, 10, 10))
    draw = ImageDraw.Draw(sheet)
    for idx in range(1, 9):
        p = os.path.join(COMIC_DIR, f"p{idx}_composite.png")
        im = Image.open(p).convert("RGB").resize((tw, th), Image.Resampling.LANCZOS)
        col = (idx - 1) % 4
        row = (idx - 1) // 4
        x0, y0 = col * tw, row * th
        sheet.paste(im, (x0, y0))
        draw.rectangle([x0 + 6, y0 + 6, x0 + 58, y0 + 30], fill=(0, 0, 0))
        draw.text((x0 + 14, y0 + 12), f"p{idx}", fill=(255, 255, 255))
    out_p = os.path.join(REVIEW_DIR, "comic_overview_p1_p8.png")
    sheet.save(out_p, "PNG", optimize=True)
    print(f"WROTE {out_p}")
    return out_p


def main() -> int:
    # Crop bounds derived from exact pixel-row/col frame scans (removes beige margins + black book frame completely)
    configs = [
        (2, (52, 46, 52, 42), (1920, 1080), {"low_pct": 1.6, "high_pct": 98.2, "gamma": 1.18, "s_strength": 0.34}),
        (3, (0, 12, 0, 12), (1600, 900), {"low_pct": 1.0, "high_pct": 99.0, "gamma": 1.06, "s_strength": 0.16}),
        (4, (44, 42, 44, 40), (1920, 1080), {"low_pct": 1.8, "high_pct": 98.4, "gamma": 1.22, "s_strength": 0.36}),
        (5, (44, 42, 44, 40), (1920, 1080), {"low_pct": 1.8, "high_pct": 98.4, "gamma": 1.20, "s_strength": 0.36}),
    ]
    for idx, crop_box, out_sz, gcfg in configs:
        process_panel(idx, crop_box, out_sz, gcfg)

    # Verify ALL 8 panels are neutral B&W (chroma == 0)
    print("=== POST-GRADE CHROMA & BORDER CHECK ===")
    for idx in range(1, 9):
        p = os.path.join(COMIC_DIR, f"p{idx}_composite.png")
        arr = np.array(Image.open(p).convert("RGB"))
        max_c = int(np.max(np.abs(arr[:, :, 0].astype(int) - arr[:, :, 1].astype(int)) + np.abs(arr[:, :, 1].astype(int) - arr[:, :, 2].astype(int))))
        p5, p50, p95 = np.percentile(arr[:, :, 0], [5, 50, 95])
        print(f"  p{idx}: {arr.shape[1]}x{arr.shape[0]} max_chroma={max_c} lum(p5={p5:.0f}, p50={p50:.0f}, p95={p95:.0f})")

    make_contact_sheet()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
