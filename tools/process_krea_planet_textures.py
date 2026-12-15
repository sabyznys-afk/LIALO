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

WALLS_DIR = Path(r"D:\AI_PRODUCTION\KREA\GENERATED\walls")

BIOME_TARGETS = [
    ("krea_01_mountains_raw.png", "krea_biome_mountains_alps.png"),
    ("krea_02_desert_raw.png", "krea_biome_desert_sahara.png"),
    ("krea_03_forest_raw.png", "krea_biome_forest_europe.png"),
    ("krea_04_ocean_raw.png", "krea_biome_ocean_bathymetry.png"),
    ("krea_05_polar_raw.png", "krea_biome_polar_tundra.png"),
    ("krea_celestial_moon_raw.png", "krea_celestial_moon.png"),
    ("krea_celestial_sun_raw.png", "krea_celestial_sun.png"),
    ("krea_celestial_gas_giant_raw.png", "krea_celestial_gas_giant.png"),
    ("krea_prop_foliage_canopy_raw.png", "krea_prop_foliage_canopy.png"),
    (str(WALLS_DIR / "wall_11_stoneblock_weathered_nb3.png"), "krea_prop_alpine_rock.png"),
    (str(WALLS_DIR / "wall_12_timberpanel_weathered_nb3.png"), "krea_prop_galleon_wood.png"),
    (str(WALLS_DIR / "wall_07_terracotta_weathered_nb3.png"), "krea_prop_terracotta_masonry.png"),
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


def build_terrain_detail_normal_map() -> None:
    """Derive a seamless 1024x1024 tangent-space 3D normal map from Krea mountain & dune reliefs."""
    m_path = OUT_DIR / "krea_biome_mountains_alps.png"
    d_path = OUT_DIR / "krea_biome_desert_sahara.png"
    if not m_path.exists() or not d_path.exists():
        return
    m_arr = np.asarray(Image.open(m_path).convert("L"), dtype=np.float32) / 255.0
    d_arr = np.asarray(Image.open(d_path).convert("L"), dtype=np.float32) / 255.0
    h_field = m_arr * 0.62 + d_arr * 0.38
    # Periodic Sobel gradients so tangent normal map tiles with zero seam
    gx = (np.roll(h_field, -1, axis=1) - np.roll(h_field, 1, axis=1)) * 4.2
    gy = (np.roll(h_field, -1, axis=0) - np.roll(h_field, 1, axis=0)) * 4.2
    nz = np.ones_like(h_field)
    inv_len = 1.0 / np.sqrt(gx * gx + gy * gy + nz * nz)
    nx = (-gx * inv_len) * 0.5 + 0.5
    ny = (-gy * inv_len) * 0.5 + 0.5
    nz_enc = (nz * inv_len) * 0.5 + 0.5
    norm_rgb = np.stack([nx, ny, nz_enc], axis=-1)
    norm_path = OUT_DIR / "krea_terrain_detail_normal.png"
    Image.fromarray(np.clip(norm_rgb * 255.0, 0, 255).astype(np.uint8), "RGB").save(norm_path, optimize=True)
    print(f"[krea_proc] Wrote {norm_path.name} ({norm_path.stat().st_size // 1024} KB)")


def build_terrain_height_ao_map() -> None:
    """Derive seamless 1024x1024 RGBA height + cavity AO pack for Steep POM and crevices."""
    m_path = OUT_DIR / "krea_biome_mountains_alps.png"
    d_path = OUT_DIR / "krea_biome_desert_sahara.png"
    f_path = OUT_DIR / "krea_biome_forest_europe.png"
    if not m_path.exists() or not d_path.exists() or not f_path.exists():
        return

    def _norm_h(p: Path) -> np.ndarray:
        arr = np.asarray(Image.open(p).convert("L"), dtype=np.float32) / 255.0
        lo, hi = np.percentile(arr, [2.0, 98.0])
        return np.clip((arr - lo) / max(1e-4, hi - lo), 0.0, 1.0)

    def _periodic_blur(arr: np.ndarray, rad: int = 8) -> np.ndarray:
        pad = rad * 3
        wrapped = np.pad(arr, ((pad, pad), (pad, pad)), mode="wrap")
        im = Image.fromarray(np.clip(wrapped * 255.0, 0, 255).astype(np.uint8), "L")
        blurred = np.asarray(im.filter(ImageFilter.GaussianBlur(radius=rad)), dtype=np.float32) / 255.0
        return blurred[pad:-pad, pad:-pad]

    hm = _norm_h(m_path)
    hd = _norm_h(d_path)
    hf = _norm_h(f_path)

    # Multi-scale cavity AO comparing fused height vs wrapped neighborhood average
    h_mix = hm * 0.50 + hd * 0.25 + hf * 0.25
    blur_fine = _periodic_blur(h_mix, rad=5)
    blur_coarse = _periodic_blur(h_mix, rad=14)
    cavity = (h_mix - (blur_fine * 0.55 + blur_coarse * 0.45)) * 2.8
    ao = np.clip(0.86 + cavity, 0.35, 1.0)

    rgba = np.empty((hm.shape[0], hm.shape[1], 4), dtype=np.uint8)
    rgba[..., 0] = np.clip(hm * 255.0, 0, 255).astype(np.uint8)
    rgba[..., 1] = np.clip(hd * 255.0, 0, 255).astype(np.uint8)
    rgba[..., 2] = np.clip(hf * 255.0, 0, 255).astype(np.uint8)
    rgba[..., 3] = np.clip(ao * 255.0, 0, 255).astype(np.uint8)

    out_path = OUT_DIR / "krea_terrain_height_ao.png"
    Image.fromarray(rgba, "RGBA").save(out_path, optimize=True)
    print(f"[krea_proc] Wrote {out_path.name} ({out_path.stat().st_size // 1024} KB)")


def build_krea_usage_contact_sheet() -> None:
    """Generate a visual contact sheet documenting every Krea texture used on the 3D globe."""
    from PIL import ImageDraw
    entries = [
        ("krea_biome_mountains_alps.png", "Biomes: Alps / Ranges + Normals"),
        ("krea_biome_desert_sahara.png", "Biomes: Sahara + Pyramids + Mesas"),
        ("krea_biome_forest_europe.png", "Biomes: Forests & Plains"),
        ("krea_biome_ocean_bathymetry.png", "Oceans: Deep Bathymetry"),
        ("krea_biome_polar_tundra.png", "Polar: Arctic & Antarctica Ice"),
        ("krea_clouds_volumetric.png", "Atmosphere: Cloud Shell & Shadows"),
        ("krea_space_nebula_sky.png", "Skybox: Deep Space Nebula"),
        ("krea_celestial_moon.png", "3D Celestial: Distant Moon"),
        ("krea_celestial_sun.png", "3D Celestial: Visible 3D Sun"),
        ("krea_celestial_gas_giant.png", "3D Celestial: Ringed Planetoid"),
        ("krea_prop_foliage_canopy.png", "3D Forests: Pine / Oak / Palm / Cypress"),
        ("krea_prop_alpine_rock.png", "3D Castles & Masonry: Stone Blocks"),
        ("krea_prop_galleon_wood.png", "3D Ships & Harbors: Oak Planks"),
        ("krea_prop_terracotta_masonry.png", "3D Rome Landmarks: Terracotta Brick"),
        ("krea_terrain_detail_normal.png", "Derived 3D Normal Map (Relief)"),
        ("krea_terrain_height_ao.png", "Derived Height/AO Map (POM)"),
    ]
    cols, rows = 4, 4
    cell_w, cell_h = 340, 260
    sheet = Image.new("RGB", (cols * cell_w, rows * cell_h), (20, 15, 11))
    draw = ImageDraw.Draw(sheet)
    for idx, (fname, label) in enumerate(entries):
        p = OUT_DIR / fname
        if not p.exists():
            continue
        r, c = divmod(idx, cols)
        x0, y0 = c * cell_w + 14, r * cell_h + 12
        im = Image.open(p).convert("RGB").resize((312, 204), Image.Resampling.LANCZOS)
        sheet.paste(im, (x0, y0))
        draw.rectangle([x0 - 1, y0 - 1, x0 + 312, y0 + 204], outline=(214, 168, 76), width=2)
        draw.text((x0 + 4, y0 + 212), f"{idx + 1}. {label}", fill=(242, 224, 180))
    sheet_path = OUT_DIR.parents[2] / "reports" / "premium_3d_planet" / "00_krea_assets_used_sheet.png"
    sheet_path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(sheet_path, optimize=True)
    print(f"[krea_proc] Wrote contact sheet -> {sheet_path}")


def main() -> int:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    for raw_name, out_name in BIOME_TARGETS:
        src = Path(raw_name) if Path(raw_name).is_absolute() else (RAW_DIR / raw_name)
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

    build_terrain_detail_normal_map()
    build_terrain_height_ao_map()
    build_krea_usage_contact_sheet()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
