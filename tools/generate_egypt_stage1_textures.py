"""Generate high-resolution (1024x1024) seamless Woodcut Renaissance PBR texture pairs
(albedo + tangent-space normal) for LIALO Stage 1 Egypt Regional Environment Prototype.

All textures wrap period-cleanly across [0..1] UV space via FFT-periodic procedural noise
and layered woodcut ink hatching + hand-tinted mineral wash palettes.

Output: `assets/textures/environments/egypt_stage1/*_{albedo,normal}.png`
"""

import math
from pathlib import Path
import numpy as np
from PIL import Image

REPO_ROOT = Path(__file__).resolve().parents[1]
OUT_DIR = REPO_ROOT / "assets" / "textures" / "environments" / "egypt_stage1"
SIZE = 1024


def periodic_fbm(seed: int, octaves: list[tuple[int, float]], sz: int = SIZE) -> np.ndarray:
    """Isotropic tileable 2D procedural FBM on [0..sz) using exact periodic 2D FFT band-pass synthesis."""
    rng = np.random.default_rng(seed)
    fy = np.fft.fftfreq(sz, d=1.0 / sz)[:, None]
    fx = np.fft.fftfreq(sz, d=1.0 / sz)[None, :]
    rad = np.sqrt(fx * fx + fy * fy)

    acc = np.zeros((sz, sz), dtype=np.float32)
    for freq, amp in octaves:
        f_lo = max(1.0, float(freq) * 0.55)
        f_hi = max(f_lo + 1.5, float(freq) * 1.95)
        band = np.exp(-0.5 * ((rad - freq) / max(1.5, freq * 0.45)) ** 2)
        band[0, 0] = 0.0
        phase = rng.uniform(0.0, math.tau, size=(sz, sz))
        mag = rng.normal(0.0, 1.0, size=(sz, sz)) * band
        spec = mag * (np.cos(phase) + 1j * np.sin(phase))
        spatial = np.fft.ifft2(spec).real.astype(np.float32)
        std = float(spatial.std()) + 1e-6
        acc += (spatial / std) * amp

    lo, hi = float(np.percentile(acc, 1.5)), float(np.percentile(acc, 98.5))
    if hi - lo < 1e-6:
        return np.zeros((SIZE, SIZE), dtype=np.float32)
    return np.clip((acc - lo) / (hi - lo), 0.0, 1.0)


def height_to_normal(h: np.ndarray, strength: float = 5.0) -> Image.Image:
    """Wrap-safe Sobel-like tangent normal map from 0..1 scalar heightfield."""
    hl = np.roll(h, 1, axis=1)
    hr = np.roll(h, -1, axis=1)
    hu = np.roll(h, 1, axis=0)
    hd = np.roll(h, -1, axis=0)
    dx = (hr - hl) * strength
    dy = (hd - hu) * strength
    nx = -dx
    ny = -dy
    nz = np.ones_like(h, dtype=np.float32)
    nlen = np.sqrt(nx * nx + ny * ny + nz * nz) + 1e-6
    rgb = np.stack([(nx / nlen) * 0.5 + 0.5, (ny / nlen) * 0.5 + 0.5, (nz / nlen) * 0.5 + 0.5], axis=-1)
    return Image.fromarray(np.clip(rgb * 255.0, 0, 255).astype(np.uint8), "RGB")


def save_pair(name: str, rgb_f32: np.ndarray, height_f32: np.ndarray, norm_strength: float) -> None:
    albedo = Image.fromarray(np.clip(rgb_f32 * 255.0, 0, 255).astype(np.uint8), "RGB")
    normal = height_to_normal(height_f32, strength=norm_strength)
    albedo.save(OUT_DIR / f"{name}_albedo.png", optimize=True)
    normal.save(OUT_DIR / f"{name}_normal.png", optimize=True)


def make_ashlar_blocks(
    name: str,
    rows: int,
    cols: int,
    col_a: tuple[float, float, float],
    col_b: tuple[float, float, float],
    ink_col: tuple[float, float, float],
    seed: int,
    norm_strength: float,
    hatch_weight: float = 0.08,
) -> None:
    rng = np.random.default_rng(seed)
    fbm_macro = periodic_fbm(seed, [(2, 0.45), (5, 0.35), (14, 0.20)])
    fbm_grain = periodic_fbm(seed + 17, [(16, 0.50), (42, 0.35), (84, 0.15)])

    yy, xx = np.mgrid[0:SIZE, 0:SIZE]
    row_h = SIZE / float(rows)
    col_w = SIZE / float(cols)
    row_idx = (yy / row_h).astype(np.int32)
    stagger = (row_idx % 2) * (col_w * 0.5)
    x_shift = (xx + stagger) % SIZE
    col_idx = (x_shift / col_w).astype(np.int32)

    dy = (yy % row_h) / row_h
    dx = (x_shift % col_w) / col_w
    dy_wrap = np.minimum(dy, 1.0 - dy) * row_h
    dx_wrap = np.minimum(dx, 1.0 - dx) * col_w

    wobble = (fbm_grain - 0.5) * 3.2
    seam_d = np.minimum(dy_wrap, dx_wrap) + wobble * 0.4
    mortar = np.clip(1.0 - np.clip((seam_d - 1.5) / 4.0, 0.0, 1.0), 0.0, 1.0)
    bevel = np.clip((seam_d - 2.0) / 14.0, 0.0, 1.0)

    block_hash = ((row_idx * 131 + col_idx * 977 + seed) % 97) / 96.0
    t_col = np.clip(block_hash * 0.72 + fbm_macro * 0.28, 0.0, 1.0)

    ca = np.array(col_a, dtype=np.float32)
    cb = np.array(col_b, dtype=np.float32)
    ic = np.array(ink_col, dtype=np.float32)

    rgb = ca[None, None, :] * (1.0 - t_col[..., None]) + cb[None, None, :] * t_col[..., None]
    # Engraved woodcut hatching within stone faces (periodic at 45 degrees)
    hatch = 0.5 + 0.5 * np.sin((xx + yy) * (math.tau * 32.0 / SIZE) + fbm_grain * 2.2)
    rgb *= (0.86 + 0.22 * fbm_grain[..., None] - hatch_weight * (1.0 - hatch[..., None]))
    rgb = rgb * (0.86 + 0.18 * bevel[..., None])
    rgb = rgb * (1.0 - mortar[..., None] * 0.85) + ic[None, None, :] * (mortar[..., None] * 0.85)

    # Micro weather pitting
    pits = np.clip((fbm_grain - 0.72) * 3.2, 0.0, 1.0)
    h = np.clip(bevel * 0.76 + fbm_grain * 0.22 - mortar * 0.65 - pits * 0.14, 0.0, 1.0)
    save_pair(name, rgb, h, norm_strength)


def main() -> int:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    yy, xx = np.mgrid[0:SIZE, 0:SIZE]
    u = (xx.astype(np.float32) / SIZE) * math.tau
    v = (yy.astype(np.float32) / SIZE) * math.tau

    # 1. Sahara Wind-Rippled Dune Sand (2048x2048 seamless PBR for zero close-up pixelation)
    s2k = 2048
    y2, x2 = np.mgrid[0:s2k, 0:s2k]
    u2 = (x2.astype(np.float32) / s2k) * math.tau
    v2 = (y2.astype(np.float32) / s2k) * math.tau
    s_macro = periodic_fbm(101, [(3, 0.44), (7, 0.34), (16, 0.22)], s2k)
    s_micro = periodic_fbm(102, [(28, 0.48), (72, 0.34), (160, 0.18)], s2k)
    s_grain = periodic_fbm(103, [(240, 0.60), (420, 0.40)], s2k)
    aeolian_big = 0.5 + 0.5 * np.sin(u2 * 8.0 + v2 * 2.0 + s_macro * 5.4 + s_micro * 1.2)
    aeolian_fine = 0.5 + 0.5 * np.sin(u2 * 26.0 + v2 * 7.0 + s_micro * 3.8 + s_grain * 0.9)
    sand_h = np.clip(aeolian_big * 0.34 + aeolian_fine * 0.20 + s_macro * 0.28 + s_micro * 0.12 + s_grain * 0.06, 0.0, 1.0)
    col_sand_lit = np.array([0.92, 0.77, 0.48], dtype=np.float32)
    col_sand_trough = np.array([0.69, 0.51, 0.28], dtype=np.float32)
    sand_rgb = col_sand_trough * (1.0 - sand_h[..., None]) + col_sand_lit * sand_h[..., None]
    sand_rgb *= (0.93 + 0.14 * s_grain[..., None])
    sand_albedo_2k = Image.fromarray(np.clip(sand_rgb * 255.0, 0, 255).astype(np.uint8), "RGB")
    sand_normal_2k = height_to_normal(sand_h, strength=4.8)
    sand_albedo_2k.save(OUT_DIR / "egypt_dune_sand_albedo.png", optimize=True)
    sand_normal_2k.save(OUT_DIR / "egypt_dune_sand_normal.png", optimize=True)
    reg_dir = REPO_ROOT / "assets" / "textures" / "regional_env"
    if reg_dir.exists():
        sand_albedo_2k.save(reg_dir / "egypt_desert_sand_albedo.png", optimize=True)
        sand_normal_2k.save(reg_dir / "egypt_desert_sand_normal.png", optimize=True)

    # 2. Nile Fertile Alluvial Floodplain (date-palm grove turf, sedge, rich humus)
    f_macro = periodic_fbm(201, [(3, 0.44), (8, 0.34), (20, 0.22)])
    f_micro = periodic_fbm(202, [(24, 0.52), (64, 0.48)])
    clump = np.clip((f_macro - 0.35) * 1.6, 0.0, 1.0)
    col_lush = np.array([0.26, 0.47, 0.19], dtype=np.float32)
    col_olive = np.array([0.40, 0.46, 0.22], dtype=np.float32)
    col_soil = np.array([0.24, 0.22, 0.13], dtype=np.float32)
    nile_rgb = col_olive * (1.0 - clump[..., None]) + col_lush * clump[..., None]
    loam_mix = np.clip((0.36 - f_macro) * 2.4, 0.0, 1.0)
    nile_rgb = nile_rgb * (1.0 - loam_mix[..., None]) + col_soil * loam_mix[..., None]
    nile_rgb *= (0.86 + 0.28 * f_micro[..., None])
    nile_h = np.clip(f_macro * 0.55 + f_micro * 0.45, 0.0, 1.0)
    save_pair("egypt_nile_fertile", nile_rgb, nile_h, 4.4)

    # 3. Nubian Sandstone Escarpment Strata (horizontal sedimentary cliff layers + natural weathered grain)
    b_macro = periodic_fbm(301, [(3, 0.45), (8, 0.35), (20, 0.20)])
    b_fine = periodic_fbm(302, [(24, 0.55), (60, 0.45)])
    strata = 0.5 + 0.5 * np.sin(v * 11.0 + b_macro * 3.2)
    ledges = np.clip((strata - 0.35) * 1.9, 0.0, 1.0)
    joint = np.clip((0.18 - np.abs(strata - 0.5)) * 4.5, 0.0, 1.0) * (0.4 + 0.6 * b_fine)
    rock_h = np.clip(ledges * 0.52 + b_macro * 0.28 + b_fine * 0.20 - joint * 0.28, 0.0, 1.0)
    col_mesa_a = np.array([0.66, 0.47, 0.27], dtype=np.float32)
    col_mesa_b = np.array([0.38, 0.25, 0.15], dtype=np.float32)
    bed_rgb = col_mesa_b * (1.0 - rock_h[..., None]) + col_mesa_a * rock_h[..., None]
    bed_rgb *= (1.0 - joint[..., None] * 0.32)
    save_pair("egypt_bedrock_strata", bed_rgb, rock_h, 5.6)

    # 4. Wet Nile River Silt & Shore Pebbles
    w_macro = periodic_fbm(401, [(4, 0.45), (12, 0.35), (32, 0.20)])
    w_pebble = periodic_fbm(402, [(28, 0.60), (68, 0.40)])
    peb = np.clip((w_pebble - 0.52) * 2.6, 0.0, 1.0)
    col_mud = np.array([0.22, 0.18, 0.12], dtype=np.float32)
    col_peb = np.array([0.46, 0.38, 0.27], dtype=np.float32)
    wet_rgb = col_mud * (1.0 - peb[..., None]) + col_peb * peb[..., None]
    wet_rgb *= (0.88 + 0.24 * w_macro[..., None])
    wet_h = np.clip(w_macro * 0.45 + peb * 0.55, 0.0, 1.0)
    save_pair("egypt_wet_silt", wet_rgb, wet_h, 4.8)

    # 5. Monumental Giza Limestone Ashlar Blocks (pyramids, quay, temple columns)
    make_ashlar_blocks(
        "egypt_limestone_ashlar",
        rows=8,
        cols=4,
        col_a=(0.86, 0.74, 0.52),
        col_b=(0.74, 0.60, 0.39),
        ink_col=(0.24, 0.17, 0.10),
        seed=501,
        norm_strength=5.4,
        hatch_weight=0.09,
    )

    # 6. Hand-Plastered Mudbrick Adobe (Nile village & granary domes)
    make_ashlar_blocks(
        "egypt_mudbrick_adobe",
        rows=14,
        cols=7,
        col_a=(0.64, 0.47, 0.30),
        col_b=(0.52, 0.36, 0.22),
        ink_col=(0.20, 0.14, 0.09),
        seed=601,
        norm_strength=5.0,
        hatch_weight=0.06,
    )

    # 7. Egyptian Lapis-Turquoise & Antique Gold Temple Frieze
    frieze_rgb = np.zeros((SIZE, SIZE, 3), dtype=np.float32)
    lapis = np.array([0.09, 0.42, 0.46], dtype=np.float32)
    gold = np.array([0.84, 0.65, 0.22], dtype=np.float32)
    ochre = np.array([0.74, 0.56, 0.33], dtype=np.float32)
    ink = np.array([0.11, 0.08, 0.05], dtype=np.float32)
    frieze_rgb[:, :] = ochre[None, None, :] * (0.90 + 0.18 * s_micro[::2, ::2, None])
    # Top/bottom lotus-checkered carved cornice band
    band = (yy >= 320) & (yy < 704)
    cell_x = (xx // 48) % 2
    cell_y = ((yy - 320) // 48) % 2
    chk = (cell_x ^ cell_y) == 0
    frieze_rgb[band & chk] = lapis
    frieze_rgb[band & (~chk)] = gold
    border_band = ((yy >= 304) & (yy < 324)) | ((yy >= 700) & (yy < 720))
    frieze_rgb[border_band] = ink
    frieze_h = s_micro[::2, ::2] * 0.35 + (band.astype(np.float32) * chk.astype(np.float32)) * 0.45 + 0.20
    save_pair("egypt_lapis_gold_frieze", frieze_rgb, frieze_h, 4.8)

    # 8. Date Palm Pinnate Frond Leaf Texture (rich multi-tonal botanical palm texture)
    p_noise = periodic_fbm(801, [(6, 0.45), (18, 0.35), (48, 0.20)])
    # Longitudinal central rachis & pinnate leaflet veins
    rachis = np.exp(-(((xx / float(SIZE) - 0.5) * 14.0) ** 2))
    vein = 0.5 + 0.5 * np.sin((yy * 0.14 + np.abs(xx - SIZE * 0.5) * 0.09))
    palm_h = np.clip(0.35 + 0.30 * p_noise + 0.22 * vein + 0.15 * rachis, 0.0, 1.0)
    col_leaf_a = np.array([0.20, 0.39, 0.15], dtype=np.float32)
    col_leaf_b = np.array([0.34, 0.48, 0.20], dtype=np.float32)
    col_rachis = np.array([0.52, 0.46, 0.24], dtype=np.float32)
    palm_rgb = col_leaf_a * (1.0 - vein[..., None]) + col_leaf_b * vein[..., None]
    palm_rgb *= (0.84 + 0.30 * p_noise[..., None])
    palm_rgb = palm_rgb * (1.0 - rachis[..., None] * 0.7) + col_rachis * (rachis[..., None] * 0.7)
    save_pair("egypt_palm_frond", palm_rgb, palm_h, 4.2)

    files = sorted(OUT_DIR.glob("*.png"))
    print(f"[egypt_stage1_textures] Generated {len(files)} 1024x1024 PNGs in {OUT_DIR}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
