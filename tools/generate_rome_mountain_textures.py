"""Generate crisp, strictly seamless 1024x1024 Apennine limestone rock textures
(albedo + tangent-space normal map) for LIALO Imperial Rome (P8-32).

Uses periodic value/ridged/strata noise so UV boundaries wrap with ZERO seams.
100% local $0 Python + NumPy + Pillow.
"""

import os
import numpy as np
from PIL import Image

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
REPO_ROOT = os.path.abspath(os.path.join(SCRIPT_DIR, ".."))
OUT_DIR = os.path.join(REPO_ROOT, "assets", "textures", "terrain")


def periodic_value_noise(size: int, period: int, seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    grid = rng.random((period, period), dtype=np.float32)
    coords = np.linspace(0.0, float(period), size, endpoint=False, dtype=np.float32)
    i0 = np.floor(coords).astype(np.int32) % period
    i1 = (i0 + 1) % period
    f = coords - np.floor(coords)
    u = f * f * (3.0 - 2.0 * f)
    # Vectorized 2D bilinear smoothstep interpolation
    gx = grid[:, i0] * (1.0 - u[None, :]) + grid[:, i1] * u[None, :]
    out = gx[i0, :] * (1.0 - u[:, None]) + gx[i1, :] * u[:, None]
    return out


def periodic_fbm(size: int, base_period: int, octaves: int, seed: int, persistence: float = 0.5) -> np.ndarray:
    total = np.zeros((size, size), dtype=np.float32)
    amp = 1.0
    norm = 0.0
    period = base_period
    for o in range(octaves):
        total += amp * periodic_value_noise(size, period, seed + o * 37)
        norm += amp
        amp *= persistence
        period *= 2
    return total / max(norm, 1e-6)


def periodic_ridged(size: int, base_period: int, octaves: int, seed: int) -> np.ndarray:
    total = np.zeros((size, size), dtype=np.float32)
    amp = 1.0
    norm = 0.0
    period = base_period
    for o in range(octaves):
        n = periodic_value_noise(size, period, seed + o * 53)
        r = 1.0 - np.abs(n * 2.0 - 1.0)
        total += amp * (r * r)
        norm += amp
        amp *= 0.48
        period *= 2
    return total / max(norm, 1e-6)


def build_normal_map(height: np.ndarray, strength: float = 4.2) -> np.ndarray:
    # Periodic central differences so normal map wraps seamlessly
    dhdx = (np.roll(height, -1, axis=1) - np.roll(height, 1, axis=1)) * 0.5 * strength
    dhdy = (np.roll(height, -1, axis=0) - np.roll(height, 1, axis=0)) * 0.5 * strength
    nx = -dhdx
    ny = dhdy  # OpenGL +Y tangent normal
    nz = np.ones_like(height)
    inv_len = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz + 1e-8)
    nx *= inv_len
    ny *= inv_len
    nz *= inv_len
    rgb = np.stack([(nx * 0.5 + 0.5), (ny * 0.5 + 0.5), (nz * 0.5 + 0.5)], axis=-1)
    return np.clip(rgb * 255.0, 0.0, 255.0).astype(np.uint8)


def main() -> None:
    size = 1024
    os.makedirs(OUT_DIR, exist_ok=True)

    # Coordinate grids in [0, 2*pi) for strictly periodic tilted strata
    t = np.linspace(0.0, 2.0 * np.pi, size, endpoint=False, dtype=np.float32)
    yy, xx = np.meshgrid(t, t, indexing="ij")

    warp_a = periodic_fbm(size, 4, 4, seed=101)
    warp_b = periodic_fbm(size, 8, 4, seed=213)
    cracks_macro = periodic_ridged(size, 6, 4, seed=317)
    cracks_fine = periodic_ridged(size, 16, 4, seed=409)
    grit = periodic_fbm(size, 32, 3, seed=521)

    # Tilted sedimentary Apennine limestone bedding planes (integer wave numbers => seamless)
    bed_phase = yy * 7.0 + xx * 1.0 + (warp_a - 0.5) * 4.6 + (warp_b - 0.5) * 1.6
    strata = 0.5 + 0.5 * np.sin(bed_phase)
    strata_sharp = np.power(strata, 0.72) * 0.65 + (0.5 + 0.5 * np.sin(bed_phase * 2.0 + 0.9)) * 0.35

    # Vertical/diagonal fracture gullies carving crisp limestone blocks
    fissure_mask = np.clip((cracks_macro - 0.62) / 0.32, 0.0, 1.0)
    fine_crack_mask = np.clip((cracks_fine - 0.68) / 0.28, 0.0, 1.0)
    sharp_fissures = np.power(fissure_mask, 1.6) * 0.75 + np.power(fine_crack_mask, 1.5) * 0.35
    sharp_fissures = np.clip(sharp_fissures, 0.0, 1.0)

    # Combined heightfield
    height = (
        strata_sharp * 0.44
        + warp_a * 0.28
        + warp_b * 0.14
        + grit * 0.14
        - sharp_fissures * 0.42
    )
    height = (height - height.min()) / max(float(height.max() - height.min()), 1e-6)

    # Cohesive Apennine limestone/slate palette (cool ash-grey + warm dolomite ledges + dark crevices)
    col_crevice = np.array([0.24, 0.23, 0.22], dtype=np.float32)   # Deep weathered slate crack
    col_limestone = np.array([0.56, 0.54, 0.50], dtype=np.float32) # Neutral Apennine grey limestone
    col_dolomite = np.array([0.72, 0.68, 0.62], dtype=np.float32)  # Sun-bleached dolomite crest
    col_lichen = np.array([0.40, 0.42, 0.34], dtype=np.float32)    # Subtle Mediterranean olive-lichen tint

    albedo = (
        col_limestone[None, None, :] * (0.72 + 0.38 * strata_sharp[:, :, None])
    )
    albedo = albedo * (1.0 - (warp_b[:, :, None] * 0.48)) + col_dolomite[None, None, :] * (warp_b[:, :, None] * 0.48)
    lichen_w = np.clip((warp_a - 0.58) * 1.9, 0.0, 0.26) * (1.0 - sharp_fissures * 0.7)
    albedo = albedo * (1.0 - lichen_w[:, :, None]) + col_lichen[None, None, :] * lichen_w[:, :, None]
    # Fine gritty micro-contrast + woodcut-like fissure darkening
    albedo *= (0.88 + 0.24 * grit[:, :, None])
    albedo = albedo * (1.0 - sharp_fissures[:, :, None] * 0.62) + col_crevice[None, None, :] * (sharp_fissures[:, :, None] * 0.62)

    albedo_u8 = np.clip(albedo * 255.0, 0.0, 255.0).astype(np.uint8)
    normal_u8 = build_normal_map(height, strength=6.8)

    alb_path = os.path.join(OUT_DIR, "rome_apennine_rock_albedo.png")
    nrm_path = os.path.join(OUT_DIR, "rome_apennine_rock_normal.png")
    Image.fromarray(albedo_u8, mode="RGB").save(alb_path, optimize=True)
    Image.fromarray(normal_u8, mode="RGB").save(nrm_path, optimize=True)
    print(f"WROTE {alb_path} ({os.path.getsize(alb_path)} B)")
    print(f"WROTE {nrm_path} ({os.path.getsize(nrm_path)} B)")


if __name__ == "__main__":
    main()
