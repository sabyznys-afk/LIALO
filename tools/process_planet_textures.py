#!/usr/bin/env python3
"""Post-processes Nano Banana generated planetary textures into exact 1024x1024
toroidally seamless tileable albedo + Sobel tangent-space normal maps (and RGBA cloud map)
for LIALO's 3D World Globe.
"""
from __future__ import annotations

import os
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
RAW_DIR = ROOT / "assets" / "textures" / "planet" / "raw"
OUT_DIR = ROOT / "assets" / "textures" / "planet"
TARGET_SIZE = 1024


def make_toroidal_seamless(arr: np.ndarray) -> np.ndarray:
    """Blends wrapped half-shifted copy with diamond distance mask to guarantee 0-seam tiling."""
    h, w = arr.shape[:2]
    shifted = np.roll(np.roll(arr, h // 2, axis=0), w // 2, axis=1)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    dx = np.abs(xx / w - 0.5) * 2.0
    dy = np.abs(yy / h - 0.5) * 2.0
    dist = np.maximum(dx, dy)
    # Weight = 1 in center, smoothly transitions to 0 at edges where shifted copy is centered
    w_orig = np.clip((0.92 - dist) / 0.42, 0.0, 1.0)
    w_orig = w_orig * w_orig * (3.0 - 2.0 * w_orig)
    if arr.ndim == 3:
        w_orig = w_orig[:, :, None]
    out = arr * w_orig + shifted * (1.0 - w_orig)
    return out


def compute_normal_map(rgb: np.ndarray, strength: float = 2.4) -> np.ndarray:
    """Computes wrap-seamless Sobel tangent-space normal map from luminance."""
    lum = (rgb[:, :, 0] * 0.299 + rgb[:, :, 1] * 0.587 + rgb[:, :, 2] * 0.114) / 255.0
    # Toroidal wrap padding for Sobel derivatives
    p = np.pad(lum, 1, mode="wrap")
    gx = (
        (p[0:-2, 2:] + 2.0 * p[1:-1, 2:] + p[2:, 2:])
        - (p[0:-2, 0:-2] + 2.0 * p[1:-1, 0:-2] + p[2:, 0:-2])
    ) * strength
    gy = (
        (p[2:, 0:-2] + 2.0 * p[2:, 1:-1] + p[2:, 2:])
        - (p[0:-2, 0:-2] + 2.0 * p[0:-2, 1:-1] + p[0:-2, 2:])
    ) * strength
    nx = -gx
    ny = -gy
    nz = np.ones_like(nx)
    inv_len = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz + 1e-8)
    nrm = np.stack([(nx * inv_len) * 0.5 + 0.5, (ny * inv_len) * 0.5 + 0.5, (nz * inv_len) * 0.5 + 0.5], axis=-1)
    return np.clip(nrm * 255.0, 0, 255).astype(np.uint8)


def find_raw_file(stem: str) -> Path:
    for ext in (".png", ".jpg", ".jpeg", ".webp"):
        cand = RAW_DIR / f"{stem}{ext}"
        if cand.exists():
            return cand
    # Also check any matching file in RAW_DIR
    if RAW_DIR.exists():
        for p in RAW_DIR.iterdir():
            if stem in p.stem and p.suffix.lower() in (".png", ".jpg", ".jpeg", ".webp"):
                return p
    raise FileNotFoundError(f"Missing raw generated texture for {stem} in {RAW_DIR}")


def process_terrain_pair(raw_stem: str, out_stem: str, normal_strength: float) -> None:
    src = find_raw_file(raw_stem)
    img = Image.open(src).convert("RGB").resize((TARGET_SIZE, TARGET_SIZE), Image.Resampling.LANCZOS)
    arr = np.asarray(img, dtype=np.float32)
    seamless = make_toroidal_seamless(arr)
    albedo_u8 = np.clip(seamless, 0, 255).astype(np.uint8)
    normal_u8 = compute_normal_map(seamless, strength=normal_strength)
    Image.fromarray(albedo_u8, "RGB").save(OUT_DIR / f"{out_stem}_albedo.png", optimize=True)
    Image.fromarray(normal_u8, "RGB").save(OUT_DIR / f"{out_stem}_normal.png", optimize=True)
    print(f"[process_planet_textures] Wrote {out_stem}_albedo.png & _normal.png from {src.name}")


def process_clouds(raw_stem: str, out_name: str) -> None:
    src = find_raw_file(raw_stem)
    img = Image.open(src).convert("RGB").resize((TARGET_SIZE, TARGET_SIZE), Image.Resampling.LANCZOS)
    arr = np.asarray(img, dtype=np.float32)
    seamless = make_toroidal_seamless(arr)
    lum = (seamless[:, :, 0] * 0.30 + seamless[:, :, 1] * 0.59 + seamless[:, :, 2] * 0.11) / 255.0
    # Soft threshold black void -> transparent, clouds -> warm ivory-cream with luminance alpha
    alpha = np.clip((lum - 0.10) / 0.72, 0.0, 1.0)
    alpha = alpha * alpha * (3.0 - 2.0 * alpha)
    # Warm LIALO parchment-ivory cloud tint preserving internal shading depth
    shade = np.clip(0.68 + 0.32 * lum, 0.0, 1.0)
    rgba = np.zeros((TARGET_SIZE, TARGET_SIZE, 4), dtype=np.uint8)
    rgba[:, :, 0] = np.clip(248.0 * shade, 0, 255).astype(np.uint8)
    rgba[:, :, 1] = np.clip(240.0 * shade, 0, 255).astype(np.uint8)
    rgba[:, :, 2] = np.clip(222.0 * shade, 0, 255).astype(np.uint8)
    rgba[:, :, 3] = np.clip(alpha * 255.0, 0, 255).astype(np.uint8)
    Image.fromarray(rgba, "RGBA").save(OUT_DIR / out_name, optimize=True)
    print(f"[process_planet_textures] Wrote {out_name} from {src.name}")


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    process_clouds("planet_cloud_layer_raw", "planet_cloud_layer_seamless.png")
    process_terrain_pair("planet_mountain_rock_raw", "planet_mountain_rock", normal_strength=2.6)
    process_terrain_pair("planet_biome_foliage_raw", "planet_biome_foliage", normal_strength=1.8)
    process_terrain_pair("planet_desert_dunes_raw", "planet_desert_dunes", normal_strength=2.4)
    print("[process_planet_textures] ALL PLANETARY TEXTURES PROCESSED SUCCESSFULLY.")


if __name__ == "__main__":
    main()
