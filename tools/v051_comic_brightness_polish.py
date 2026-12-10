"""Adaptive woodcut-safe shadow lift for overly dark LIALO comic layers."""
from __future__ import annotations

import glob
import os
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
COMICS_DIR = ROOT / "assets" / "story" / "comics"
QA_DIR = Path(tempfile.gettempdir()) / "v051_comic_bright_qa"
MEAN_LUM_THRESHOLD = 48.0
TARGET_MEAN_LUM = 54.0


def compute_lum(rgb: np.ndarray) -> np.ndarray:
    return 0.299 * rgb[..., 0] + 0.587 * rgb[..., 1] + 0.114 * rgb[..., 2]


def measure_mean_lum(arr: np.ndarray) -> float:
    rgb = arr[..., :3].astype(np.float32)
    lum = compute_lum(rgb)
    if arr.shape[2] == 4:
        mask = arr[..., 3] > 16
        if not np.any(mask):
            return 255.0
        return float(np.mean(lum[mask]))
    return float(np.mean(lum))


def lift_shadows(arr: np.ndarray, target_lum: float = TARGET_MEAN_LUM) -> tuple[np.ndarray, float, float]:
    before_lum = measure_mean_lum(arr)
    if before_lum >= MEAN_LUM_THRESHOLD:
        return arr, before_lum, before_lum

    rgb = arr[..., :3].astype(np.float32) / 255.0
    lum = compute_lum(rgb)
    if arr.shape[2] == 4:
        mask = arr[..., 3] > 16
    else:
        mask = np.ones(lum.shape, dtype=bool)

    # Ink-preservation weight: keep deep #120D08 contours (lum <= 0.03) dark.
    ink_w = np.clip((lum - 0.025) / 0.095, 0.0, 1.0)
    # Shadow-focus mask: lift darks/midtones more than bright highlights.
    shadow_w = np.clip(1.0 - lum, 0.0, 1.0) ** 1.15

    # Binary search lift strength so mean luminance reaches target_lum (capped safely).
    lo, hi = 0.05, 1.65
    best_strength = 0.5
    for _ in range(18):
        mid = 0.5 * (lo + hi)
        cand_lum = np.clip(lum + mid * ink_w * shadow_w * (lum ** 0.55), 0.0, 1.0)
        mean_cand = float(np.mean(cand_lum[mask]) * 255.0)
        best_strength = mid
        if mean_cand < target_lum:
            lo = mid
        else:
            hi = mid

    new_lum = np.clip(lum + best_strength * ink_w * shadow_w * (lum ** 0.55), 0.0, 1.0)
    scale = new_lum / np.maximum(lum, 1e-4)
    # Avoid extreme channel blowouts on near-black pixels
    scale = np.where(lum < 0.02, 1.0, np.minimum(scale, 3.2))
    out_rgb = np.clip(rgb * scale[..., None], 0.0, 1.0)
    out_arr = arr.copy()
    out_arr[..., :3] = np.round(out_rgb * 255.0).astype(np.uint8)
    after_lum = measure_mean_lum(out_arr)
    return out_arr, before_lum, after_lum


def build_contact_sheet(samples: list[tuple[str, Image.Image, Image.Image, float, float]]) -> Path:
    QA_DIR.mkdir(parents=True, exist_ok=True)
    if not samples:
        out = QA_DIR / "contact_sheet.png"
        Image.new("RGB", (640, 120), (24, 18, 12)).save(out)
        return out

    thumb_w, thumb_h = 360, 270
    pad = 16
    label_h = 28
    cols = 2  # Before | After
    rows = len(samples)
    sheet_w = cols * thumb_w + (cols + 1) * pad
    sheet_h = rows * (thumb_h + label_h) + (rows + 1) * pad
    sheet = Image.new("RGB", (sheet_w, sheet_h), (23, 17, 12))
    draw = ImageDraw.Draw(sheet)

    for idx, (rel_name, img_before, img_after, b_lum, a_lum) in enumerate(samples):
        y = pad + idx * (thumb_h + label_h + pad)
        for col, (im, tag) in enumerate([(img_before, f"BEFORE ({b_lum:.1f})"), (img_after, f"AFTER ({a_lum:.1f})")]):
            x = pad + col * (thumb_w + pad)
            bg = Image.new("RGB", (thumb_w, thumb_h), (18, 13, 8))
            fit = im.convert("RGB")
            fit.thumbnail((thumb_w, thumb_h), Image.Resampling.LANCZOS)
            ox = (thumb_w - fit.width) // 2
            oy = (thumb_h - fit.height) // 2
            bg.paste(fit, (ox, oy))
            sheet.paste(bg, (x, y))
            draw.text((x + 4, y + thumb_h + 4), f"{rel_name} | {tag}", fill=(240, 228, 203))

    out_path = QA_DIR / "contact_sheet.png"
    sheet.save(out_path)
    return out_path


def main() -> int:
    patterns = [
        str(COMICS_DIR / "*" / "*_L0_bg.png"),
        str(COMICS_DIR / "*" / "*_L1_mid.png"),
    ]
    files: list[Path] = []
    for pat in patterns:
        files.extend(Path(p) for p in sorted(glob.glob(pat)))

    modified: list[tuple[str, float, float]] = []
    samples_for_sheet: list[tuple[str, Image.Image, Image.Image, float, float]] = []

    for path in files:
        with Image.open(path) as im:
            orig_mode = im.mode
            rgba = im.convert("RGBA") if orig_mode in ("RGBA", "LA", "P") else im.convert("RGB")
            arr = np.array(rgba)
            before_lum = measure_mean_lum(arr)
            if before_lum >= MEAN_LUM_THRESHOLD:
                continue
            out_arr, b_lum, a_lum = lift_shadows(arr)
            out_img = Image.fromarray(out_arr, mode=rgba.mode)
            if orig_mode == "RGB" and out_img.mode != "RGB":
                out_img = out_img.convert("RGB")
            out_img.save(path, optimize=True)
            rel = str(path.relative_to(COMICS_DIR)).replace("\\", "/")
            modified.append((rel, b_lum, a_lum))
            if len(samples_for_sheet) < 10 or "COMIC_ERA5_INTRO/p2" in rel or "COMIC_CITY_HMS_PEARL/p2" in rel:
                if len(samples_for_sheet) >= 10:
                    samples_for_sheet[-1] = (rel, rgba.copy(), out_img.copy(), b_lum, a_lum)
                else:
                    samples_for_sheet.append((rel, rgba.copy(), out_img.copy(), b_lum, a_lum))

    sheet_path = build_contact_sheet(samples_for_sheet)
    print(f"Scanned {len(files)} comic layers; brightened {len(modified)} dark layers (mean_lum < {MEAN_LUM_THRESHOLD}):")
    for rel, b_lum, a_lum in modified:
        print(f"  {rel}: {b_lum:.1f} -> {a_lum:.1f}")
    print(f"Contact sheet saved: {sheet_path}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
