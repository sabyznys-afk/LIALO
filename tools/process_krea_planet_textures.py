#!/usr/bin/env python3
r"""Process Krea-generated terrain and cloud textures into seamless Godot-ready assets.

Reads raw Krea PNG captures from D:\AI_PRODUCTION\LIALO\KREA_PLANET\ and writes
seam-free game textures into D:\downpour-godot-wt-globe\assets\maps\krea_planet\:
  - krea_biome_mountains_alps.png    (1024x1024 RGB seamless tileable)
  - krea_biome_desert_sahara.png     (1024x1024 RGB seamless tileable)
  - krea_biome_forest_europe.png     (1024x1024 RGB seamless tileable)
  - krea_biome_ocean_bathymetry.png  (1024x1024 RGB seamless tileable)
  - krea_biome_polar_tundra.png      (1024x1024 RGB seamless tileable)
  - krea_clouds_volumetric.png       (2048x1024 RGBA horizontally periodic + polar fade)
"""

from __future__ import annotations

from pathlib import Path
import numpy as np
from PIL import Image, ImageFilter

RAW_DIR = Path(r"D:\AI_PRODUCTION\LIALO\KREA_PLANET")
OUT_DIR = Path(__file__).resolve().parents[1] / "assets" / "maps" / "krea_planet"

BIOME_TARGETS = [
    ("krea_01_mountains_raw.png", "krea_biome_mountains_alps.png"),
    ("krea_02_desert_raw.png", "krea_biome_desert_sahara.png"),
    ("krea_03_forest_raw.png", "krea_biome_forest_europe.png"),
    ("krea_04_ocean_raw.png", "krea_biome_ocean_bathymetry.png"),
    ("krea_05_polar_raw.png", "krea_biome_polar_tundra.png"),
    ("krea_celestial_moon_raw.png", "krea_celestial_moon.png"),
    ("krea_celestial_sun_raw.png", "krea_celestial_sun.png"),
    ("krea_celestial_gas_giant_raw.png", "krea_celestial_gas_giant.png"),
]


def make_seamless_tile_2d(img: Image.Image, target_size: int = 1024) -> Image.Image:
    """Create a 100% tileable square texture via toroidal diamond alpha blending."""
    rgb = img.convert("RGB").resize((target_size, target_size), Image.Resampling.LANCZOS)
    arr = np.asarray(rgb, dtype=np.float32)

    # Half-shifted copy for seamless wrapping across X and Y
    half = target_size // 2
    shifted = np.roll(np.roll(arr, half, axis=0), half, axis=1)

    # Smooth periodic weight centered at (0.5, 0.5) -> 1.0 in interior, 0.0 at seam edges
    coords = np.linspace(0.0, 2.0 * np.pi, target_size, endpoint=False, dtype=np.float32)
    wx = 0.5 - 0.5 * np.cos(coords)  # 0 at borders (0, N), 1 at center (N/2)
    wy = 0.5 - 0.5 * np.cos(coords)
    w_orig = (wy[:, None] * wx[None, :]) ** 0.75
    w_shift = ((1.0 - wy)[:, None] * (1.0 - wx)[None, :]) ** 0.75
    denom = np.maximum(w_orig + w_shift, 1e-5)

    # Blend with dual-shifted diagonal wrap so zero seam can appear on any edge or corner
    shifted_x = np.roll(arr, half, axis=1)
    shifted_y = np.roll(arr, half, axis=0)
    wx2 = (wy[:, None] * (1.0 - wx)[None, :]) ** 0.75
    wy2 = ((1.0 - wy)[:, None] * wx[None, :]) ** 0.75
    total_w = np.maximum(w_orig + w_shift + wx2 + wy2, 1e-5)

    out = (
        arr * w_orig[..., None]
        + shifted * w_shift[..., None]
        + shifted_x * wx2[..., None]
        + shifted_y * wy2[..., None]
    ) / total_w[..., None]

    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGB")


def process_clouds_equirect(src_path: Path, dst_path: Path) -> None:
    """Convert Krea 16:9 black-backed cloud artwork into 2048x1024 seam-free RGBA layer."""
    raw = Image.open(src_path).convert("RGB")
    w_raw, h_raw = raw.size
    # Trim the outer black vignette margin so dense clouds span edge-to-edge
    crop_box = (
        int(w_raw * 0.07),
        int(h_raw * 0.06),
        int(w_raw * 0.93),
        int(h_raw * 0.94),
    )
    cropped = raw.crop(crop_box).resize((2048, 1024), Image.Resampling.LANCZOS)
    arr = np.asarray(cropped, dtype=np.float32) / 255.0

    # Horizontal periodic wrap blend (1024px shift with smooth cosine mask along U)
    shifted_u = np.roll(arr, 1024, axis=1)
    theta = np.linspace(0.0, 2.0 * np.pi, 2048, endpoint=False, dtype=np.float32)
    wu = (0.5 - 0.5 * np.cos(theta))[None, :, None]
    seamless_rgb = arr * wu + shifted_u * (1.0 - wu)

    # Extract clean cloud opacity from luminance, suppressing dark background noise
    lum = seamless_rgb[..., 0] * 0.299 + seamless_rgb[..., 1] * 0.587 + seamless_rgb[..., 2] * 0.114
    alpha = np.clip((lum - 0.08) / 0.72, 0.0, 1.0)
    alpha = np.power(alpha, 0.92)

    # Soft polar attenuation so cloud wisps never pinch visibly at +/-90 deg poles
    v = np.linspace(-1.0, 1.0, 1024, dtype=np.float32)[:, None]
    polar_fade = np.clip((1.0 - np.abs(v)) / 0.14, 0.0, 1.0)
    alpha *= polar_fade * polar_fade * (3.0 - 2.0 * polar_fade)

    # Bright warm cream-white albedo derived smoothly from luminance without noisy channel division
    cloud_rgb = np.empty((1024, 2048, 3), dtype=np.float32)
    t_lit = np.power(alpha, 0.75)
    cloud_rgb[..., 0] = 0.76 + 0.24 * t_lit
    cloud_rgb[..., 1] = 0.78 + 0.20 * t_lit
    cloud_rgb[..., 2] = 0.84 + 0.10 * t_lit

    rgba = np.empty((1024, 2048, 4), dtype=np.uint8)
    rgba[..., :3] = np.clip(cloud_rgb * 255.0, 0, 255).astype(np.uint8)
    rgba[..., 3] = np.clip(alpha * 255.0, 0, 255).astype(np.uint8)
    Image.fromarray(rgba, "RGBA").save(dst_path, optimize=True)


def process_space_nebula_equirect(src_path: Path, dst_path: Path) -> None:
    """Convert Krea 16:9 deep-space artwork into 2048x1024 seam-free skybox texture."""
    raw = Image.open(src_path).convert("RGB").resize((2048, 1024), Image.Resampling.LANCZOS)
    arr = np.asarray(raw, dtype=np.float32) / 255.0
    shifted_u = np.roll(arr, 1024, axis=1)
    theta = np.linspace(0.0, 2.0 * np.pi, 2048, endpoint=False, dtype=np.float32)
    wu = (0.5 - 0.5 * np.cos(theta))[None, :, None]
    seamless = arr * wu + shifted_u * (1.0 - wu)
    # Soft polar attenuation so nebula dust fades cleanly into deep void near +/-90 deg
    v = np.linspace(-1.0, 1.0, 1024, dtype=np.float32)[:, None]
    polar_fade = np.clip((1.0 - np.abs(v)) / 0.18, 0.0, 1.0)
    polar_fade = (polar_fade * polar_fade * (3.0 - 2.0 * polar_fade))[..., None]
    void_col = np.array([0.012, 0.018, 0.036], dtype=np.float32)[None, None, :]
    out = void_col + (seamless - void_col) * (0.25 + 0.75 * polar_fade)
    Image.fromarray(np.clip(out * 255.0, 0, 255).astype(np.uint8), "RGB").save(dst_path, optimize=True)


def main() -> int:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    for raw_name, out_name in BIOME_TARGETS:
        src = RAW_DIR / raw_name
        dst = OUT_DIR / out_name
        if not src.exists():
            print(f"[krea_proc] Skipping absent optional raw asset: {src.name}")
            continue
        out_img = make_seamless_tile_2d(Image.open(src), target_size=1024)
        out_img.save(dst, optimize=True)
        print(f"[krea_proc] Wrote {dst.name} ({dst.stat().st_size // 1024} KB)")

    cloud_src = RAW_DIR / "krea_06_clouds_raw.png"
    cloud_dst = OUT_DIR / "krea_clouds_volumetric.png"
    if cloud_src.exists():
        process_clouds_equirect(cloud_src, cloud_dst)
        print(f"[krea_proc] Wrote {cloud_dst.name} ({cloud_dst.stat().st_size // 1024} KB)")

    neb_src = RAW_DIR / "krea_space_nebula_sky_raw.png"
    neb_dst = OUT_DIR / "krea_space_nebula_sky.png"
    if neb_src.exists():
        process_space_nebula_equirect(neb_src, neb_dst)
        print(f"[krea_proc] Wrote {neb_dst.name} ({neb_dst.stat().st_size // 1024} KB)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
