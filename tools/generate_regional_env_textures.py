#!/usr/bin/env python3
"""Generate seamless 512x512 Woodcut Renaissance PBR textures for LIALO Regional 3D Environments.

Produces albedo + tangent-space normal map pairs under assets/textures/regional_env/:
  - Egypt (antika): limestone_blocks, sandstone_frieze, mudbrick, desert_sand, nile_fertile
  - Rome (rim): travertine, marble_fluted, terracotta_roof, brick_opus, tuscan_grass
  - Bohemia (stredovek): bohemia_masonry, bohemia_slate_roof
  - Chicago (prohibicia): chicago_artdeco_stone, chicago_brick_facade
"""

from __future__ import annotations

import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SIZE = 512
ROOT = Path(__file__).resolve().parents[1]
OUT_DIR = ROOT / "assets" / "textures" / "regional_env"


def periodic_fbm(seed: int, scales: list[tuple[int, float]]) -> np.ndarray:
    """Truly seamless tileable noise using integer-frequency FFT harmonics."""
    rng = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:SIZE, 0:SIZE].astype(np.float32) / float(SIZE)
    out = np.zeros((SIZE, SIZE), dtype=np.float32)
    for freq, amp in scales:
        for _ in range(3):
            kx = int(rng.integers(1, freq + 1))
            ky = int(rng.integers(1, freq + 1))
            ph = float(rng.uniform(0.0, math.tau))
            sgn = -1.0 if rng.random() < 0.5 else 1.0
            out += np.sin(math.tau * (kx * xx + sgn * ky * yy) + ph) * (amp / 3.0)
    lo, hi = float(out.min()), float(out.max())
    return np.clip((out - lo) / max(1e-5, hi - lo), 0.0, 1.0)


def height_to_normal(height: np.ndarray, strength: float = 4.5) -> Image.Image:
    h_l = np.roll(height, 1, axis=1)
    h_r = np.roll(height, -1, axis=1)
    h_u = np.roll(height, 1, axis=0)
    h_d = np.roll(height, -1, axis=0)
    dx = (h_r - h_l) * strength
    dy = (h_d - h_u) * strength
    nx, ny, nz = -dx, -dy, np.ones_like(height, dtype=np.float32)
    norm = np.sqrt(nx * nx + ny * ny + nz * nz) + 1e-6
    rgb = np.stack([(nx / norm) * 0.5 + 0.5, (ny / norm) * 0.5 + 0.5, (nz / norm) * 0.5 + 0.5], axis=-1)
    return Image.fromarray(np.clip(rgb * 255.0, 0, 255).astype(np.uint8), "RGB")


def save_pair(name: str, rgb: np.ndarray, height: np.ndarray, norm_strength: float = 4.2) -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    img_a = Image.fromarray(np.clip(rgb * 255.0, 0, 255).astype(np.uint8), "RGB")
    img_n = height_to_normal(height, norm_strength)
    img_a.save(OUT_DIR / f"{name}_albedo.png", optimize=True)
    img_n.save(OUT_DIR / f"{name}_normal.png", optimize=True)


def make_ashlar_blocks(
    name: str,
    rows: int,
    cols: int,
    base_col: tuple[float, float, float],
    alt_col: tuple[float, float, float],
    mortar_col: tuple[float, float, float],
    seed: int,
    norm_strength: float = 4.5,
) -> None:
    rng = np.random.default_rng(seed)
    fbm = periodic_fbm(seed, [(2, 0.5), (6, 0.35), (14, 0.15)])
    h_field = np.ones((SIZE, SIZE), dtype=np.float32) * 0.72 + (fbm - 0.5) * 0.18
    rgb = np.zeros((SIZE, SIZE, 3), dtype=np.float32)

    row_h = SIZE // rows
    col_w = SIZE // cols
    y_grid, x_grid = np.mgrid[0:SIZE, 0:SIZE]
    r_idx = y_grid // row_h
    x_shift = (x_grid + (r_idx % 2) * (col_w // 2)) % SIZE
    c_idx = x_shift // col_w

    in_y = y_grid % row_h
    in_x = x_shift % col_w
    mortar = (in_y < 3) | (in_x < 3) | (in_y >= row_h - 1) | (in_x >= col_w - 1)

    block_tint = np.zeros((SIZE, SIZE, 3), dtype=np.float32)
    b0 = np.array(base_col, dtype=np.float32)
    b1 = np.array(alt_col, dtype=np.float32)
    m_c = np.array(mortar_col, dtype=np.float32)

    tile_rand = rng.uniform(0.0, 1.0, (rows + 2, cols + 2))
    t_map = tile_rand[r_idx % rows, c_idx % cols]
    block_tint = b0 * (1.0 - t_map[..., None]) + b1 * t_map[..., None]
    block_tint *= (0.88 + 0.24 * fbm[..., None])

    # Carved woodcut ink cross-hatching across block faces
    hatch = np.abs(np.sin((x_grid * 0.36 + y_grid * 0.24) + fbm * 2.0)) > 0.94
    rgb = block_tint.copy()
    rgb[hatch] *= 0.80
    rgb[mortar] = m_c
    h_field[mortar] *= 0.30
    h_field[hatch] -= 0.05

    save_pair(name, rgb, h_field, norm_strength)


def main() -> int:
    # 1. EGYPT (antika)
    make_ashlar_blocks(
        "egypt_limestone_blocks", 8, 4,
        (0.86, 0.75, 0.52), (0.78, 0.65, 0.42), (0.34, 0.26, 0.16), seed=101, norm_strength=4.6
    )
    make_ashlar_blocks(
        "egypt_mudbrick", 14, 7,
        (0.68, 0.50, 0.31), (0.58, 0.41, 0.25), (0.28, 0.19, 0.11), seed=102, norm_strength=5.0
    )

    # Egypt Sandstone Frieze (warm ochre sandstone with carved turquoise/lapis/gold band)
    fbm_f = periodic_fbm(103, [(3, 0.5), (9, 0.35), (20, 0.15)])
    yy, xx = np.mgrid[0:SIZE, 0:SIZE]
    frieze_rgb = np.ones((SIZE, SIZE, 3), dtype=np.float32) * np.array([0.82, 0.68, 0.42], dtype=np.float32)
    frieze_rgb *= (0.86 + 0.28 * fbm_f[..., None])
    frieze_h = 0.65 + (fbm_f - 0.5) * 0.22
    band = (yy > 190) & (yy < 322)
    chevr = ((xx // 16 + yy // 16) % 2) == 0
    frieze_rgb[band & chevr] = np.array([0.14, 0.54, 0.58], dtype=np.float32)
    frieze_rgb[band & (~chevr)] = np.array([0.88, 0.68, 0.24], dtype=np.float32)
    border_b = ((yy >= 184) & (yy <= 192)) | ((yy >= 320) & (yy <= 328))
    frieze_rgb[border_b] = np.array([0.18, 0.12, 0.07], dtype=np.float32)
    frieze_h[band] += 0.14
    frieze_h[border_b] -= 0.16
    save_pair("egypt_sandstone_frieze", frieze_rgb, frieze_h, 4.8)

    # Egypt Desert Sand (organic wind-drifted desert sand grains)
    fbm_s = periodic_fbm(104, [(2, 0.48), (5, 0.32), (14, 0.20)])
    fbm_fine = periodic_fbm(114, [(8, 0.50), (22, 0.50)])
    sand_h = fbm_s * 0.68 + fbm_fine * 0.32
    sand_rgb = np.array([0.82, 0.67, 0.40], dtype=np.float32) * (0.86 + 0.24 * sand_h[..., None])
    save_pair("egypt_desert_sand", sand_rgb, sand_h, 3.0)

    # Egypt Nile Fertile Terrace (organic lush clover/date-palm terrace, zero parallel stripe lines)
    fbm_n = periodic_fbm(105, [(3, 0.44), (9, 0.34), (24, 0.22)])
    fbm_tuft = periodic_fbm(115, [(14, 0.55), (30, 0.45)])
    nile_h = fbm_n * 0.65 + fbm_tuft * 0.35
    nile_rgb = np.array([0.27, 0.45, 0.19], dtype=np.float32) * (0.82 + 0.34 * nile_h[..., None])
    save_pair("egypt_nile_fertile", nile_rgb, nile_h, 3.2)

    # 2. ROME (rim)
    make_ashlar_blocks(
        "rome_travertine", 10, 5,
        (0.88, 0.82, 0.70), (0.81, 0.74, 0.60), (0.38, 0.32, 0.24), seed=201, norm_strength=4.5
    )
    make_ashlar_blocks(
        "rome_brick_opus", 20, 8,
        (0.62, 0.31, 0.22), (0.54, 0.25, 0.18), (0.34, 0.26, 0.20), seed=202, norm_strength=4.8
    )

    # Fluted Classical Marble
    fbm_m = periodic_fbm(203, [(2, 0.45), (7, 0.35), (18, 0.20)])
    flute = 0.5 + 0.5 * np.cos(xx * (math.tau * 16.0 / SIZE))
    marble_h = flute * 0.68 + fbm_m * 0.22
    marble_rgb = np.array([0.92, 0.89, 0.82], dtype=np.float32) * (0.84 + 0.20 * flute[..., None] + 0.12 * fbm_m[..., None])
    save_pair("rome_marble_fluted", marble_rgb, marble_h, 5.2)

    # Roman Terracotta Barrel-Tile Roof
    fbm_t = periodic_fbm(204, [(3, 0.45), (10, 0.35), (22, 0.20)])
    col_barrel = np.abs(np.cos(xx * (math.tau * 12.0 / SIZE)))
    row_lap = 1.0 - (yy % (SIZE // 10)) / float(SIZE // 10)
    terra_h = col_barrel * 0.62 + row_lap * 0.32 + fbm_t * 0.08
    terra_rgb = np.array([0.74, 0.31, 0.18], dtype=np.float32) * (0.76 + 0.34 * terra_h[..., None])
    seam = (yy % (SIZE // 10)) < 3
    terra_rgb[seam] *= 0.55
    save_pair("rome_terracotta_roof", terra_rgb, terra_h, 5.4)

    # Roman Tuscan Olive/Meadow Grass
    fbm_tg = periodic_fbm(205, [(3, 0.45), (11, 0.35), (26, 0.20)])
    tg_rgb = np.array([0.36, 0.48, 0.22], dtype=np.float32) * (0.82 + 0.36 * fbm_tg[..., None])
    save_pair("rome_tuscan_grass", tg_rgb, fbm_tg, 3.8)

    # 3. BOHEMIA & CHICAGO
    make_ashlar_blocks(
        "bohemia_masonry", 12, 6,
        (0.56, 0.52, 0.46), (0.46, 0.42, 0.37), (0.20, 0.17, 0.14), seed=301, norm_strength=4.8
    )
    make_ashlar_blocks(
        "bohemia_slate_roof", 16, 10,
        (0.28, 0.32, 0.38), (0.22, 0.26, 0.32), (0.12, 0.14, 0.18), seed=302, norm_strength=4.6
    )
    make_ashlar_blocks(
        "chicago_artdeco_stone", 10, 5,
        (0.68, 0.63, 0.55), (0.58, 0.54, 0.47), (0.24, 0.22, 0.20), seed=401, norm_strength=4.4
    )
    make_ashlar_blocks(
        "chicago_brick_facade", 18, 8,
        (0.46, 0.22, 0.17), (0.38, 0.18, 0.14), (0.18, 0.15, 0.14), seed=402, norm_strength=4.8
    )

    print(f"[regional_textures] Generated {len(list(OUT_DIR.glob('*.png')))} PNGs in {OUT_DIR}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
