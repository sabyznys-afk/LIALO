#!/usr/bin/env python3
"""Generate seamless 512x512 OpenGL 3.3-friendly stylized textures for LIALO feedback overhaul:
  1. assets/textures/terrain/rome_apennine_rock_{albedo,normal}.png (natural fractured limestone — zero bricks!)
  2. assets/textures/foliage/foliage_leaf_clusters_albedo.png (stylized organic leaf-cluster detail overlay)
  3. assets/textures/props/pravek_bridge_timber_{albedo,normal}.png (weathered hand-hewn timber planks)
"""
from __future__ import annotations

import os
import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def tileable_fbm(size: int, octaves: int = 5, base_freq: int = 4, seed: int = 42) -> np.ndarray:
    rng = np.random.default_rng(seed)
    acc = np.zeros((size, size), dtype=np.float32)
    amp = 0.5
    norm = 0.0
    for o in range(octaves):
        freq = base_freq * (2 ** o)
        grid = rng.random((freq, freq), dtype=np.float32)
        # Tileable bilinear/bicubic upsample via wrap-padded resize
        pad = np.pad(grid, 1, mode="wrap")
        im = Image.fromarray((pad * 255.0).astype(np.uint8))
        # Compute region crop corresponding to inner [1..freq+1]
        scale = size / float(freq)
        up_sz = int(round((freq + 2) * scale))
        up = np.asarray(im.resize((up_sz, up_sz), Image.Resampling.BICUBIC), dtype=np.float32) / 255.0
        off = int(round(scale))
        layer = up[off : off + size, off : off + size]
        if layer.shape != (size, size):
            layer = np.asarray(Image.fromarray((layer * 255.0).astype(np.uint8)).resize((size, size), Image.Resampling.BILINEAR), dtype=np.float32) / 255.0
        acc += layer * amp
        norm += amp
        amp *= 0.5
    acc /= max(1e-6, norm)
    return (acc - acc.min()) / max(1e-6, acc.max() - acc.min())


def height_to_normal(h: np.ndarray, strength: float = 3.2) -> np.ndarray:
    dx = (np.roll(h, -1, axis=1) - np.roll(h, 1, axis=1)) * strength
    dy = (np.roll(h, -1, axis=0) - np.roll(h, 1, axis=0)) * strength
    nx = -dx
    ny = -dy
    nz = np.ones_like(h)
    inv = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz + 1e-8)
    rgb = np.stack([(nx * inv) * 0.5 + 0.5, (ny * inv) * 0.5 + 0.5, (nz * inv) * 0.5 + 0.5], axis=-1)
    return np.clip(rgb * 255.0, 0, 255).astype(np.uint8)


def make_rome_apennine_rock(size: int = 512) -> None:
    out_dir = os.path.join(ROOT, "assets", "textures", "terrain")
    os.makedirs(out_dir, exist_ok=True)
    y, x = np.meshgrid(np.linspace(0, 1, size, endpoint=False), np.linspace(0, 1, size, endpoint=False), indexing="ij")

    n_macro = tileable_fbm(size, octaves=5, base_freq=3, seed=101)
    n_mid = tileable_fbm(size, octaves=4, base_freq=8, seed=202)
    n_fine = tileable_fbm(size, octaves=3, base_freq=24, seed=303)

    # Diagonal geological limestone strata with crisp scree micro-grain — zero cell loops, zero bricks!
    warp = (n_macro - 0.5) * 0.28 + (n_mid - 0.5) * 0.08
    strata = np.sin((x * 0.65 + y * 2.25 + warp) * (2.0 * np.pi * 4.0)) * 0.5 + 0.5
    strata2 = np.sin((x * 0.35 + y * 1.15 - warp * 0.7) * (2.0 * np.pi * 2.0)) * 0.5 + 0.5
    facets = np.power(n_mid, 1.35)
    scree = tileable_fbm(size, octaves=3, base_freq=32, seed=405)

    height = np.clip(n_macro * 0.36 + strata * 0.22 + strata2 * 0.14 + facets * 0.18 + scree * 0.10, 0.0, 1.0)

    # Natural Apennine limestone palette: slate-grey crevices, warm travertine-buff ledges, muted sage-olive lichen
    c_shadow = np.array([0.33, 0.32, 0.29], dtype=np.float32)
    c_mid = np.array([0.55, 0.52, 0.46], dtype=np.float32)
    c_high = np.array([0.72, 0.68, 0.60], dtype=np.float32)
    c_moss = np.array([0.37, 0.43, 0.26], dtype=np.float32)

    t = np.clip((height - 0.18) / 0.68, 0.0, 1.0)[..., None]
    albedo = np.where(t < 0.5, c_shadow[None, None, :] * (1.0 - t * 2.0) + c_mid[None, None, :] * (t * 2.0), c_mid[None, None, :] * (1.0 - (t - 0.5) * 2.0) + c_high[None, None, :] * ((t - 0.5) * 2.0))
    moss_mask = np.clip((strata2 * 0.6 + (1.0 - strata) * 0.4) - 0.52, 0.0, 1.0) * 1.25
    albedo = albedo * (1.0 - moss_mask[..., None] * 0.34) + c_moss[None, None, :] * (moss_mask[..., None] * 0.34)
    albedo += (n_fine[..., None] - 0.5) * 0.09 + (scree[..., None] - 0.5) * 0.05

    albedo_u8 = np.clip(albedo * 255.0, 0, 255).astype(np.uint8)
    normal_u8 = height_to_normal(height, strength=3.6)

    Image.fromarray(albedo_u8).save(os.path.join(out_dir, "rome_apennine_rock_albedo.png"))
    Image.fromarray(normal_u8).save(os.path.join(out_dir, "rome_apennine_rock_normal.png"))
    print("Wrote rome_apennine_rock_{albedo,normal}.png")


def make_foliage_leaf_clusters(size: int = 512) -> None:
    out_dir = os.path.join(ROOT, "assets", "textures", "foliage")
    os.makedirs(out_dir, exist_ok=True)
    # Neutral grayscale-centered luminous leaf texture multiplied with vertex/species color in shader!
    rng = np.random.default_rng(707)
    n_base = tileable_fbm(size, octaves=4, base_freq=8, seed=708)
    # Deep shadow under-canopy base + 1900 dense overlapping painterly leaves (100% coverage, zero flat gaps!)
    lum = np.full((size, size), 0.34, dtype=np.float32) + (n_base - 0.5) * 0.14

    yy, xx = np.meshgrid(np.arange(size, dtype=np.float32), np.arange(size, dtype=np.float32), indexing="ij")
    for li in range(1900):
        depth_u = float(li) / 1900.0
        cx = rng.uniform(0, size)
        cy = rng.uniform(0, size)
        ang = rng.uniform(0, 2.0 * np.pi)
        rx = rng.uniform(11.0, 25.0) * (1.08 - depth_u * 0.24)
        ry = rng.uniform(6.0, 13.0) * (1.08 - depth_u * 0.24)
        shade = 0.44 + depth_u * 0.52 + rng.uniform(-0.08, 0.08)
        vein_bright = rng.uniform(0.04, 0.10)
        ca, sa = np.cos(ang), np.sin(ang)

        pad = int(rx + 4)
        ys = np.arange(int(cy) - pad, int(cy) + pad + 1)
        xs = np.arange(int(cx) - pad, int(cx) + pad + 1)
        gy, gx = np.meshgrid(ys, xs, indexing="ij")
        dx = gx - cx
        dy = gy - cy
        u = dx * ca + dy * sa
        v = -dx * sa + dy * ca
        taper = 1.0 - 0.32 * np.clip(u / rx, -1.0, 1.0) ** 2
        dist = (u / rx) ** 2 + (v / (ry * taper + 0.001)) ** 2
        mask = dist <= 1.0
        if not np.any(mask):
            continue
        ao = np.clip(1.0 - dist * 0.28, 0.65, 1.0)
        vein = np.exp(-((v / 1.5) ** 2)) * vein_bright * (1.0 - np.abs(u / rx))
        val = np.clip(shade * ao + vein, 0.28, 1.05)
        idx_y = np.mod(gy[mask], size)
        idx_x = np.mod(gx[mask], size)
        lum[idx_y, idx_x] = val[mask]
        rim = (dist > 0.80) & (dist <= 1.0)
        if np.any(rim):
            lum[np.mod(gy[rim], size), np.mod(gx[rim], size)] *= 0.80

    lum = np.clip(lum, 0.28, 1.0)
    rgb = np.stack([lum * 0.99, lum * 1.02, lum * 0.92], axis=-1)
    Image.fromarray(np.clip(rgb * 255.0, 0, 255).astype(np.uint8)).save(os.path.join(out_dir, "foliage_leaf_clusters_albedo.png"))
    print("Wrote foliage_leaf_clusters_albedo.png")


def make_pravek_bridge_timber(size: int = 512) -> None:
    out_dir = os.path.join(ROOT, "assets", "textures", "props")
    os.makedirs(out_dir, exist_ok=True)
    y, x = np.meshgrid(np.linspace(0, 1, size, endpoint=False), np.linspace(0, 1, size, endpoint=False), indexing="ij")
    n_warp = tileable_fbm(size, octaves=4, base_freq=4, seed=911)
    n_grain = tileable_fbm(size, octaves=4, base_freq=12, seed=912)
    grain = np.sin((y * 28.0 + n_warp * 1.9 + np.sin(x * 2.0 * np.pi * 2.0) * 0.25) * 2.0 * np.pi) * 0.5 + 0.5
    knots = np.power(np.clip(1.0 - np.abs(tileable_fbm(size, 3, 5, 913) * 2.0 - 1.0), 0.0, 1.0), 6.0)
    h = np.clip(grain * 0.45 + n_grain * 0.35 + n_warp * 0.20 - knots * 0.22, 0.0, 1.0)

    c_dark = np.array([0.24, 0.16, 0.10], dtype=np.float32)
    c_warm = np.array([0.48, 0.34, 0.21], dtype=np.float32)
    c_grey = np.array([0.40, 0.36, 0.30], dtype=np.float32)
    albedo = c_dark[None, None, :] * (1.0 - h[..., None]) + c_warm[None, None, :] * h[..., None]
    weath = np.clip(n_warp * 1.15 - 0.35, 0.0, 0.42)
    albedo = albedo * (1.0 - weath[..., None]) + c_grey[None, None, :] * weath[..., None]

    Image.fromarray(np.clip(albedo * 255.0, 0, 255).astype(np.uint8)).save(os.path.join(out_dir, "pravek_bridge_timber_albedo.png"))
    Image.fromarray(height_to_normal(h, strength=3.6)).save(os.path.join(out_dir, "pravek_bridge_timber_normal.png"))
    print("Wrote pravek_bridge_timber_{albedo,normal}.png")


if __name__ == "__main__":
    make_rome_apennine_rock()
    make_foliage_leaf_clusters()
    make_pravek_bridge_timber()
