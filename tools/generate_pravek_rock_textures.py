#!/usr/bin/env python3
"""Generate seamless 1024x1024 stylized layered limestone/granite rock albedo & normal textures
specifically for Prehistoric Ukraine highlands, river cliffs, and boulder props.
Zero brick patterns, zero smooth plastic, natural sedimentary strata + subtle moss weathering."""
from __future__ import annotations

import os
import numpy as np
from PIL import Image

OUT_DIR = r"D:\downpour-godot\assets\textures\terrain"
os.makedirs(OUT_DIR, exist_ok=True)
SIZE = 1024


def _tileable_fbm(size: int, seed: int, octaves: int = 6, base_freq: int = 4) -> np.ndarray:
    rng = np.random.default_rng(seed)
    acc = np.zeros((size, size), dtype=np.float32)
    amp = 0.5
    norm = 0.0
    for o in range(octaves):
        freq = base_freq * (2 ** o)
        if freq > size:
            break
        grid = rng.random((freq, freq), dtype=np.float32)
        # Pad symmetrically via wrap for seamless bicubic resize
        pad = 2
        gpad = np.pad(grid, pad, mode="wrap")
        up = Image.fromarray((gpad * 255.0).astype(np.uint8), mode="L").resize(
            (size + int(round(size * 2 * pad / freq)), size + int(round(size * 2 * pad / freq))),
            Image.Resampling.BICUBIC,
        )
        arr = np.array(up, dtype=np.float32) / 255.0
        off = int(round(size * pad / freq))
        layer = arr[off:off + size, off:off + size]
        acc += layer * amp
        norm += amp
        amp *= 0.52
    return acc / max(1e-5, norm)


def _tileable_voronoi_edge(size: int, seed: int, cells: int = 12) -> tuple[np.ndarray, np.ndarray]:
    rng = np.random.default_rng(seed)
    pts_x = (np.arange(cells)[:, None] + rng.uniform(0.15, 0.85, (cells, cells))) / cells
    pts_y = (np.arange(cells)[None, :] + rng.uniform(0.15, 0.85, (cells, cells))) / cells
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32) / size
    d1 = np.full((size, size), 10.0, dtype=np.float32)
    d2 = np.full((size, size), 10.0, dtype=np.float32)
    # Vectorized over small cell grid? Loop only 9 neighbor cells per pixel via coarse cell index
    cx_idx = np.floor(xx * cells).astype(np.int32) % cells
    cy_idx = np.floor(yy * cells).astype(np.int32) % cells
    for ox in (-1, 0, 1):
        for oy in (-1, 0, 1):
            nx = (cx_idx + ox) % cells
            ny = (cy_idx + oy) % cells
            px = pts_x[nx, ny]
            py = pts_y[nx, ny]
            dx = xx - px
            dy = yy - py
            dx -= np.round(dx)
            dy -= np.round(dy)
            dist = np.sqrt(dx * dx + dy * dy)
            mask1 = dist < d1
            d2 = np.where(mask1, d1, np.minimum(d2, dist))
            d1 = np.where(mask1, dist, d1)
    edge = np.clip((d2 - d1) * cells, 0.0, 1.0)
    return d1 * cells, edge


def generate_pravek_rock() -> None:
    y, x = np.mgrid[0:SIZE, 0:SIZE].astype(np.float32) / SIZE
    # Domain-warped organic multi-octave rock (zero Voronoi polygons, zero brick/worm bands!)
    warp_x = (_tileable_fbm(SIZE, 4301, octaves=4, base_freq=4) - 0.5) * 0.22
    warp_y = (_tileable_fbm(SIZE, 4319, octaves=4, base_freq=4) - 0.5) * 0.22

    n_macro = _tileable_fbm(SIZE, 4111, octaves=5, base_freq=4)
    n_mid = _tileable_fbm(SIZE, 4127, octaves=5, base_freq=8)
    n_detail = _tileable_fbm(SIZE, 4159, octaves=5, base_freq=16)
    n_grit = _tileable_fbm(SIZE, 4177, octaves=3, base_freq=64)

    # Bilinear wrap sampling helper (eliminates pixel-step seam artifacts on domain-warped edges!)
    def _sample_wrap(tex: np.ndarray, ux: np.ndarray, uy: np.ndarray) -> np.ndarray:
        fx = (ux * SIZE) % SIZE
        fy = (uy * SIZE) % SIZE
        x0 = np.floor(fx).astype(np.int32) % SIZE
        y0 = np.floor(fy).astype(np.int32) % SIZE
        x1 = (x0 + 1) % SIZE
        y1 = (y0 + 1) % SIZE
        tx = fx - np.floor(fx)
        ty = fy - np.floor(fy)
        top = tex[y0, x0] * (1.0 - tx) + tex[y0, x1] * tx
        bot = tex[y1, x0] * (1.0 - tx) + tex[y1, x1] * tx
        return top * (1.0 - ty) + bot * ty

    # Periodic soft rock bedding planes (purely seamless across tile wrap: sin(2*pi*...))
    wx = (x + warp_x) % 1.0
    wy = (y + warp_y) % 1.0
    m_w = _sample_wrap(n_macro, wx, wy)
    d_w = _sample_wrap(n_mid, (wx + 0.31) % 1.0, (wy + 0.17) % 1.0)
    ridged = 1.0 - np.abs(d_w - 0.5) * 2.0  # Soft natural rock ridges (0..1)
    # Crisp faceted granite fracture planes (seamless, zero horizontal brick stripes)
    f_w = _sample_wrap(n_detail, (wx + 0.63) % 1.0, (wy + 0.41) % 1.0)
    cracks = np.clip((0.12 - np.abs(f_w - 0.5)) / 0.12, 0.0, 1.0) * np.clip(0.85 - m_w * 0.7, 0.0, 1.0)
    seams = np.clip((0.18 - np.abs(n_mid - 0.5)) / 0.18, 0.0, 1.0) * np.clip(1.0 - n_macro * 1.15, 0.0, 1.0)
    strata = 0.5 + 0.5 * np.sin((wy * 2.0 + wx * 1.0 + m_w * 1.5) * 2.0 * np.pi)

    height = (
        0.30 * m_w
        + 0.24 * ridged
        + 0.22 * n_detail
        + 0.08 * strata
        + 0.16 * n_grit
        - 0.22 * seams
        - 0.16 * cracks
    )
    height = np.clip((height - height.min()) / max(1e-5, height.max() - height.min()), 0.0, 1.0)

    # Authentic Ukrainian steppe granite / weathered limestone palette
    c_shadow = np.array([72.0, 68.0, 60.0], dtype=np.float32)
    c_mid = np.array([124.0, 116.0, 102.0], dtype=np.float32)
    c_light = np.array([164.0, 155.0, 138.0], dtype=np.float32)
    c_ochre = np.array([140.0, 122.0, 96.0], dtype=np.float32)
    c_lichen = np.array([98.0, 108.0, 74.0], dtype=np.float32)

    low_t = np.clip(height * 1.9, 0.0, 1.0)
    high_t = np.clip((height - 0.48) * 1.9, 0.0, 1.0)
    alb = c_shadow * (1.0 - low_t[:, :, None]) + c_mid * low_t[:, :, None]
    alb = alb * (1.0 - high_t[:, :, None]) + c_light * high_t[:, :, None]
    # Warm iron/ochre mineral streaks
    warm_w = np.clip((strata * 0.55 + d_w * 0.45 - 0.48) * 1.35, 0.0, 0.36)
    alb = alb * (1.0 - warm_w[:, :, None]) + c_ochre * warm_w[:, :, None]
    # Subtle lichen/moss patches on upper weathered pockets
    lichen_w = np.clip((m_w * 0.65 + (1.0 - ridged) * 0.35 - 0.65) * 2.0, 0.0, 0.34)
    alb = alb * (1.0 - lichen_w[:, :, None]) + c_lichen * lichen_w[:, :, None]
    # Crisp micro-grain speckle & soft crevice darkening
    grain = 0.88 + 0.24 * n_grit
    shade = (1.0 - seams * 0.34) * grain
    alb = np.clip(alb * shade[:, :, None], 0, 255).astype(np.uint8)

    alb_path = os.path.join(OUT_DIR, "pravek_steppe_rock_albedo.png")
    Image.fromarray(alb, mode="RGB").save(alb_path, "PNG")

    # Derive tileable tangent-space normal map via wrap-around Sobel differences
    dx = (np.roll(height, -1, axis=1) - np.roll(height, 1, axis=1)) * 7.0
    dy = (np.roll(height, -1, axis=0) - np.roll(height, 1, axis=0)) * 7.0
    nz = np.ones_like(height)
    inv_len = 1.0 / np.sqrt(dx * dx + dy * dy + nz * nz)
    nrm = np.stack([(-dx * inv_len) * 0.5 + 0.5, (-dy * inv_len) * 0.5 + 0.5, (nz * inv_len) * 0.5 + 0.5], axis=-1)
    nrm_u8 = np.clip(nrm * 255.0, 0, 255).astype(np.uint8)

    nrm_path = os.path.join(OUT_DIR, "pravek_steppe_rock_normal.png")
    Image.fromarray(nrm_u8, mode="RGB").save(nrm_path, "PNG")
    print(f"WROTE {alb_path}")
    print(f"WROTE {nrm_path}")


if __name__ == "__main__":
    generate_pravek_rock()
