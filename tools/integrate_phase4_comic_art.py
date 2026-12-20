#!/usr/bin/env python3
"""Integrate the 4 verified Krea Nano Banana 3 (0 CU) opening comic woodcut plates into LIALO:
- Back up existing time_machine_observatory_ref.png and p{2,4,5}_*.png to art_src/backup_comic_pre_phase4/
- Auto-trim pure black letterbox bars from top/bottom before resizing (LANCZOS) to 1920x1080 RGB PNG
- Clear p2_L1_mid.png, p2_L2_fx.png, p4_L1_mid.png, p5_L1_mid.png to transparent 16x16 RGBA PNG
  so legacy anomaly/floating-ring overlays never appear on top of the new artwork.
"""
from __future__ import annotations

import os
import shutil
import numpy as np
from PIL import Image

REPO = r"D:\downpour-godot"
COMIC_DIR = os.path.join(REPO, "assets", "story", "comics", "COMIC_GLOBAL_OPENING")
REF_PATH = os.path.join(REPO, "assets", "story", "design", "time_machine_observatory_ref.png")
BACKUP_DIR = os.path.join(REPO, "art_src", "backup_comic_pre_phase4")
SRC_DIR = r"C:\Users\arnos\.gemini\antigravity\brain\3dcbd909-4f00-4003-a770-6d8cce77268a\browser_sandbox\screenshots"

SOURCES = {
    "ref": os.path.join(SRC_DIR, "step_203_shot_1.png"),
    "p2": os.path.join(SRC_DIR, "step_203_shot_2.png"),
    "p4": os.path.join(SRC_DIR, "step_205_shot_1.png"),
    "p5": os.path.join(SRC_DIR, "step_205_shot_2.png"),
}


def backup_file(path: str) -> None:
    if os.path.isfile(path):
        os.makedirs(BACKUP_DIR, exist_ok=True)
        dst = os.path.join(BACKUP_DIR, os.path.basename(path))
        if not os.path.exists(dst):
            shutil.copy2(path, dst)


def trim_letterbox_and_resize(src_path: str, size: tuple[int, int] = (1920, 1080)) -> Image.Image:
    im = Image.open(src_path).convert("RGB")
    arr = np.array(im)
    # Trim dark letterbox horizontal bars (95th percentile brightness < 25 handles anti-aliased edges cleanly)
    row_p95 = np.percentile(arr, 95, axis=(1, 2))
    non_black_rows = np.where(row_p95 >= 25.0)[0]
    if non_black_rows.size > 0:
        y0, y1 = int(non_black_rows[0]), int(non_black_rows[-1]) + 1
    else:
        y0, y1 = 0, arr.shape[0]
    col_p95 = np.percentile(arr[y0:y1], 95, axis=(0, 2))
    non_black_cols = np.where(col_p95 >= 25.0)[0]
    if non_black_cols.size > 0:
        x0, x1 = int(non_black_cols[0]), int(non_black_cols[-1]) + 1
    else:
        x0, x1 = 0, arr.shape[1]
    cropped = im.crop((x0, y0, x1, y1))
    # Enforce exact 16:9 center crop to avoid any stretch
    cw, ch = cropped.size
    target_ar = size[0] / size[1]
    if cw / max(1, ch) > target_ar:
        nw = int(round(ch * target_ar))
        ox = (cw - nw) // 2
        cropped = cropped.crop((ox, 0, ox + nw, ch))
    elif cw / max(1, ch) < target_ar:
        nh = int(round(cw / target_ar))
        oy = (ch - nh) // 2
        cropped = cropped.crop((0, oy, cw, oy + nh))
    print(f"TRIMMED {os.path.basename(src_path)}: {im.size} -> ({x0},{y0})-({x1},{y1}) -> 16:9 {cropped.size}")
    return cropped.resize(size, Image.Resampling.LANCZOS)


def main() -> None:
    for k, p in SOURCES.items():
        if not os.path.isfile(p):
            raise FileNotFoundError(f"Missing source {k}: {p}")

    # Backup originals
    backup_file(REF_PATH)
    for fn in ["p2_composite.png", "p2_L0_bg.png", "p2_L1_mid.png", "p2_L2_fx.png",
               "p4_composite.png", "p4_L0_bg.png", "p4_L1_mid.png",
               "p5_composite.png", "p5_L0_bg.png", "p5_L1_mid.png"]:
        backup_file(os.path.join(COMIC_DIR, fn))

    # Integrate new 1920x1080 plates
    ref_img = trim_letterbox_and_resize(SOURCES["ref"])
    os.makedirs(os.path.dirname(REF_PATH), exist_ok=True)
    ref_img.save(REF_PATH, "PNG")
    print(f"WROTE {REF_PATH}")

    for tag in ("p2", "p4", "p5"):
        img = trim_letterbox_and_resize(SOURCES[tag])
        for suffix in ("composite", "L0_bg"):
            out = os.path.join(COMIC_DIR, f"{tag}_{suffix}.png")
            img.save(out, "PNG")
            print(f"WROTE {out}")

    # Clear legacy mid/fx overlay layers that held old machine/anomaly art
    blank = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    for fn in ["p2_L1_mid.png", "p2_L2_fx.png", "p4_L1_mid.png", "p5_L1_mid.png"]:
        out = os.path.join(COMIC_DIR, fn)
        blank.save(out, "PNG")
        print(f"CLEARED OVERLAY {out}")


if __name__ == "__main__":
    main()
