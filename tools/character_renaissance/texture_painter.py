"""
LIALO Character Renaissance — Artist-Authored PBR & Woodcut Texture Painter

Generates Albedo, Normal (combining baked geometry normals + authored material
micro-relief), Roughness, AO, and Emission maps using real Cycles-baked AO &
Normal maps + deterministic pure-numpy painterly brushwork and woodcut hatching.
Works inside Blender's embedded Python (using bpy.data.images + numpy) as well
as standalone Python (if PIL is installed).
"""
from __future__ import annotations

import math
import pathlib
from typing import Dict, Optional, Tuple

import numpy as np

try:
    import bpy  # type: ignore
    HAS_BPY = True
except ImportError:
    HAS_BPY = False

try:
    from PIL import Image  # type: ignore
    HAS_PIL = True
except ImportError:
    HAS_PIL = False


def _resize_bilinear(arr: np.ndarray, new_h: int, new_w: int) -> np.ndarray:
    """Pure-numpy bilinear image resize supporting 2D (H,W) or 3D (H,W,C)."""
    in_h, in_w = arr.shape[:2]
    if in_h == new_h and in_w == new_w:
        return arr
    y_coords = np.linspace(0.0, in_h - 1.0, new_h, dtype=np.float32)
    x_coords = np.linspace(0.0, in_w - 1.0, new_w, dtype=np.float32)
    y0 = np.floor(y_coords).astype(np.int32)
    x0 = np.floor(x_coords).astype(np.int32)
    y1 = np.minimum(y0 + 1, in_h - 1)
    x1 = np.minimum(x0 + 1, in_w - 1)
    wy = (y_coords - y0)[:, None]
    wx = (x_coords - x0)[None, :]
    if arr.ndim == 2:
        top = arr[y0][:, x0] * (1.0 - wx) + arr[y0][:, x1] * wx
        bot = arr[y1][:, x0] * (1.0 - wx) + arr[y1][:, x1] * wx
        return (top * (1.0 - wy) + bot * wy).astype(np.float32)
    wy3 = wy[..., None]
    wx3 = wx[..., None]
    top = arr[y0][:, x0, :] * (1.0 - wx3) + arr[y0][:, x1, :] * wx3
    bot = arr[y1][:, x0, :] * (1.0 - wx3) + arr[y1][:, x1, :] * wx3
    return (top * (1.0 - wy3) + bot * wy3).astype(np.float32)


def _load_rgb_arr(path: pathlib.Path, size: Tuple[int, int]) -> np.ndarray:
    w, h = size
    if HAS_PIL:
        img = Image.open(path).convert("RGB").resize((w, h), Image.Resampling.BILINEAR)
        return np.asarray(img, dtype=np.float32) / 255.0
    if HAS_BPY:
        img = bpy.data.images.load(str(path), check_existing=True)
        iw, ih = img.size[0], img.size[1]
        buf = np.empty(iw * ih * 4, dtype=np.float32)
        img.pixels.foreach_get(buf)
        # Blender image pixels are bottom-to-top; flip vertically to top-down row order
        rgba = buf.reshape((ih, iw, 4))[::-1, :, :3]
        return _resize_bilinear(rgba, h, w)
    raise RuntimeError("Neither PIL nor bpy is available to load image")


def _load_gray(path: Optional[pathlib.Path], size: Tuple[int, int], default: float = 1.0) -> np.ndarray:
    if path is None or not path.exists():
        return np.full((size[1], size[0]), default, dtype=np.float32)
    rgb = _load_rgb_arr(path, size)
    return (0.299 * rgb[..., 0] + 0.587 * rgb[..., 1] + 0.114 * rgb[..., 2]).astype(np.float32)


def _load_normal(path: Optional[pathlib.Path], size: Tuple[int, int]) -> np.ndarray:
    if path is None or not path.exists():
        arr = np.zeros((size[1], size[0], 3), dtype=np.float32)
        arr[..., 2] = 1.0
        return arr
    arr = _load_rgb_arr(path, size)
    n = arr * 2.0 - 1.0
    length = np.linalg.norm(n, axis=-1, keepdims=True)
    return n / np.maximum(length, 1e-5)


def _save_rgb(arr: np.ndarray, path: pathlib.Path) -> pathlib.Path:
    path.parent.mkdir(parents=True, exist_ok=True)
    clamped = np.clip(arr, 0.0, 1.0).astype(np.float32)
    if HAS_PIL:
        Image.fromarray((clamped * 255.0).astype(np.uint8), mode="RGB").save(path)
        return path
    if HAS_BPY:
        h, w = clamped.shape[:2]
        rgba = np.ones((h, w, 4), dtype=np.float32)
        rgba[..., :3] = clamped[::-1, :, :]  # flip to Blender bottom-up
        img = bpy.data.images.new(path.stem, width=w, height=h, alpha=False)
        img.pixels.foreach_set(rgba.ravel())
        img.filepath_raw = str(path)
        img.file_format = "PNG"
        img.save()
        bpy.data.images.remove(img)
        return path
    raise RuntimeError("Neither PIL nor bpy is available to save image")


def _save_gray(arr: np.ndarray, path: pathlib.Path) -> pathlib.Path:
    rgb = np.repeat(np.clip(arr, 0.0, 1.0)[..., None], 3, axis=-1)
    return _save_rgb(rgb, path)


def _save_normal(n: np.ndarray, path: pathlib.Path) -> pathlib.Path:
    length = np.linalg.norm(n, axis=-1, keepdims=True)
    n_norm = n / np.maximum(length, 1e-5)
    rgb = np.clip(n_norm * 0.5 + 0.5, 0.0, 1.0)
    return _save_rgb(rgb, path)


def _height_to_normal_delta(height: np.ndarray, strength: float = 1.0) -> np.ndarray:
    dh_dx = np.gradient(height, axis=1) * strength
    dh_dy = np.gradient(height, axis=0) * strength
    out = np.zeros((*height.shape, 3), dtype=np.float32)
    out[..., 0] = -dh_dx
    out[..., 1] = dh_dy
    out[..., 2] = 1.0
    return out


def _blend_normals(base_n: np.ndarray, detail_n: np.ndarray) -> np.ndarray:
    r = np.zeros_like(base_n)
    r[..., 0] = base_n[..., 0] + detail_n[..., 0]
    r[..., 1] = base_n[..., 1] + detail_n[..., 1]
    r[..., 2] = base_n[..., 2] * detail_n[..., 2]
    length = np.linalg.norm(r, axis=-1, keepdims=True)
    return r / np.maximum(length, 1e-5)


def _woodcut_hatching(h: int, w: int, ao: np.ndarray, pitch: float = 7.0, strength: float = 0.45) -> np.ndarray:
    """
    Generates crisp directional woodcut engraving strokes concentrated in
    ambient occlusion valleys and shadow crevices.
    """
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    wobble = np.sin(xx * 0.045 + yy * 0.032) * 1.4
    d1 = (xx * 0.76 + yy * 0.65 + wobble) * (2.0 * math.pi / pitch)
    d2 = (xx * 0.64 - yy * 0.77 - wobble * 0.8) * (2.0 * math.pi / (pitch * 1.12))
    line1 = np.clip((np.sin(d1) + 0.35) * 1.6, 0.0, 1.0)
    line2 = np.clip((np.sin(d2) + 0.45) * 1.8, 0.0, 1.0)

    shadow_mask = np.clip((0.78 - ao) / 0.42, 0.0, 1.0)
    deep_mask = np.clip((0.52 - ao) / 0.35, 0.0, 1.0)
    hatch = 1.0 - shadow_mask * strength * (1.0 - line1) * 0.55 - deep_mask * strength * (1.0 - line2) * 0.55
    return np.clip(hatch, 0.18, 1.0)


def _value_noise(h: int, w: int, scale: float, seed: int = 13) -> np.ndarray:
    rng = np.random.default_rng(seed)
    gh = max(4, int(h / scale))
    gw = max(4, int(w / scale))
    grid = rng.uniform(0.0, 1.0, size=(gh, gw)).astype(np.float32)
    return _resize_bilinear(grid, h, w)


def paint_skin_atlas(
    out_dir: pathlib.Path,
    prefix: str,
    baked_ao_path: pathlib.Path,
    baked_nrm_path: pathlib.Path,
    is_theodoric: bool,
    size: int = 1024,
    baked_zone_path: Optional[pathlib.Path] = None,
) -> Dict[str, pathlib.Path]:
    h = w = size
    ao = _load_gray(baked_ao_path, (w, h), 1.0)
    baked_n = _load_normal(baked_nrm_path, (w, h))
    if baked_zone_path and baked_zone_path.exists():
        zone = _load_rgb_arr(baked_zone_path, (w, h))
    else:
        zone = np.zeros((h, w, 3), dtype=np.float32)

    warm_z = np.clip(zone[..., 0], 0.0, 1.0)  # cheeks + nose + lips
    dark_z = np.clip(zone[..., 1], 0.0, 1.0)  # brows + sockets + hair + stubble
    scar_z = np.clip(zone[..., 2], 0.0, 1.0)  # scars

    brush_low = _value_noise(h, w, 44.0, seed=101 if is_theodoric else 202)
    brush_mid = _value_noise(h, w, 14.0, seed=303 if is_theodoric else 404)
    pores = _value_noise(h, w, 3.2, seed=505)

    if is_theodoric:
        base_skin = np.array([0.65, 0.57, 0.46], dtype=np.float32)
        warm_flush = np.array([0.52, 0.38, 0.31], dtype=np.float32)
        crevice_col = np.array([0.16, 0.12, 0.10], dtype=np.float32)
        dark_col = np.array([0.21, 0.17, 0.15], dtype=np.float32)
    else:
        base_skin = np.array([0.70, 0.53, 0.42], dtype=np.float32)
        warm_flush = np.array([0.64, 0.41, 0.34], dtype=np.float32)
        crevice_col = np.array([0.22, 0.14, 0.11], dtype=np.float32)
        dark_col = np.array([0.08, 0.065, 0.06], dtype=np.float32)

    albedo = np.ones((h, w, 3), dtype=np.float32) * base_skin[None, None, :]
    albedo += (brush_low[..., None] - 0.5) * 0.032 + (brush_mid[..., None] - 0.5) * 0.020

    # Subtle natural cheek/nose/lip flush (masked cleanly away from dark hair/brows!)
    warm_clean = warm_z * (1.0 - dark_z)
    flush_amt = 0.18 if is_theodoric else 0.09
    albedo = albedo * (1.0 - flush_amt * warm_clean[..., None]) + warm_flush[None, None, :] * (flush_amt * warm_clean[..., None])

    # Brows, orbital depth, stubble, Capone slicked hair
    albedo = albedo * (1.0 - 0.86 * dark_z[..., None]) + dark_col[None, None, :] * (0.86 * dark_z[..., None])

    # Capone healed scars (subtle desaturated healed skin ridge, no red blotching)
    if not is_theodoric:
        scar_col = np.array([0.55, 0.39, 0.34], dtype=np.float32)
        albedo = albedo * (1.0 - 0.52 * scar_z[..., None]) + scar_col[None, None, :] * (0.52 * scar_z[..., None])

    # Subtle AO deepening & carved woodcut crevice tone (clean painterly skin without noisy stripe grids)
    ao_factor = np.power(np.clip(ao, 0.30, 1.0), 1.12)
    albedo = albedo * (0.48 + 0.52 * ao_factor[..., None])
    deep_ao = np.clip((0.36 - ao) / 0.36, 0.0, 1.0)
    albedo = albedo * (1.0 - 0.30 * deep_ao[..., None]) + crevice_col[None, None, :] * (0.30 * deep_ao[..., None])

    rough = np.full((h, w), 0.54 if is_theodoric else 0.48, dtype=np.float32)
    rough -= 0.08 * warm_z
    rough += 0.14 * (1.0 - ao) + 0.05 * (pores - 0.5)
    if not is_theodoric:
        hair_hi = np.clip((dark_z - 0.75) / 0.25, 0.0, 1.0)
        rough = rough * (1.0 - hair_hi) + 0.35 * hair_hi
        rough = rough * (1.0 - scar_z) + 0.36 * scar_z
    rough = np.clip(rough, 0.28, 0.90)

    micro_h = (pores - 0.5) * 0.32 + (brush_mid - 0.5) * 0.22 - scar_z * 1.3
    detail_n = _height_to_normal_delta(micro_h, strength=1.1)
    final_n = _blend_normals(baked_n, detail_n)

    return {
        "albedo": _save_rgb(albedo, out_dir / f"{prefix}_skin_albedo.png"),
        "normal": _save_normal(final_n, out_dir / f"{prefix}_skin_normal.png"),
        "roughness": _save_gray(rough, out_dir / f"{prefix}_skin_roughness.png"),
        "ao": baked_ao_path,
    }


def paint_garments_atlas(
    out_dir: pathlib.Path,
    prefix: str,
    baked_ao_path: pathlib.Path,
    baked_nrm_path: pathlib.Path,
    is_theodoric: bool,
    size: int = 1024,
) -> Dict[str, pathlib.Path]:
    h = w = size
    ao = _load_gray(baked_ao_path, (w, h), 1.0)
    baked_n = _load_normal(baked_nrm_path, (w, h))

    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    weave_u = np.sin(xx * (2.0 * math.pi / 2.6))
    weave_v = np.sin(yy * (2.0 * math.pi / 2.6))
    twill = np.sin((xx + yy) * (2.0 * math.pi / 3.5)) * 0.5 + 0.5
    wear = _value_noise(h, w, 36.0, seed=707 if is_theodoric else 808)
    tooth = _value_noise(h, w, 6.0, seed=909)

    yy_uv = 1.0 - (yy / float(h - 1))
    xx_uv = xx / float(w - 1)

    if is_theodoric:
        # Theodoric Cloth Atlas UV regions:
        #   u <= 0.65: Heavy Bohemian Walnut-Brown Wool Robes, Mantle & Outer Hood
        #   u > 0.65, v >= 0.66: Antique Ochre/Gold Woven Mantle Hem Trim & Stitching
        #   u > 0.65, 0.34 <= v < 0.66: Deep Charcoal-Walnut Inner Hood Lining & Oiled Leather Belt
        #   u > 0.65, v < 0.34: Aged Rag Parchment Scroll & Ruled Ledger Lines
        base = np.array([0.19, 0.155, 0.135], dtype=np.float32)
        fold_hi = np.array([0.36, 0.30, 0.24], dtype=np.float32)
        ridge_factor = np.clip((ao - 0.62) / 0.38, 0.0, 1.0)
        wool_rgb = base[None, None, :] * (1.0 - 0.56 * ridge_factor[..., None]) + fold_hi[None, None, :] * (0.56 * ridge_factor[..., None])
        wool_rgb += (wear[..., None] - 0.5) * 0.048 + (tooth[..., None] - 0.5) * 0.028

        trim_col = np.array([0.46, 0.35, 0.18], dtype=np.float32)
        stitch = np.clip(1.0 - np.abs(np.mod(xx + yy * 0.3, 14.0) - 7.0) / 1.4, 0.0, 1.0)
        trim_rgb = trim_col[None, None, :] * (1.0 - 0.42 * stitch[..., None]) + np.array([0.16, 0.11, 0.07], dtype=np.float32)[None, None, :] * (0.42 * stitch[..., None])

        lining_rgb = np.ones((h, w, 3), dtype=np.float32) * np.array([0.095, 0.080, 0.072], dtype=np.float32)[None, None, :]
        lining_rgb += (wear[..., None] - 0.5) * 0.025

        parch_rgb = np.ones((h, w, 3), dtype=np.float32) * np.array([0.74, 0.66, 0.52], dtype=np.float32)[None, None, :]
        rule_line = np.clip(1.0 - np.abs(np.mod(yy, 22.0) - 11.0) / 1.1, 0.0, 1.0) * 0.25
        parch_rgb = parch_rgb * (1.0 - rule_line[..., None]) + np.array([0.38, 0.28, 0.18], dtype=np.float32)[None, None, :] * rule_line[..., None]

        m_wool = (xx_uv <= 0.65)[..., None]
        m_trim = ((xx_uv > 0.65) & (yy_uv >= 0.66))[..., None]
        m_lining = ((xx_uv > 0.65) & (yy_uv >= 0.34) & (yy_uv < 0.66))[..., None]
        m_parch = ((xx_uv > 0.65) & (yy_uv < 0.34))[..., None]

        albedo = wool_rgb * m_wool + trim_rgb * m_trim + lining_rgb * m_lining + parch_rgb * m_parch
        weave_mod = 0.96 + 0.04 * (weave_u * weave_v)
        hatch = _woodcut_hatching(h, w, ao, pitch=6.2, strength=0.46)
        albedo = albedo * weave_mod[..., None] * np.power(ao[..., None], 1.20) * hatch[..., None]
        rough = (
            (0.86 + 0.06 * (1.0 - ao)) * m_wool[..., 0]
            + 0.62 * m_trim[..., 0]
            + 0.78 * m_lining[..., 0]
            + 0.80 * m_parch[..., 0]
        )
        rough = np.clip(rough + 0.04 * (tooth - 0.5), 0.56, 0.96)
        micro_h = (weave_u * 0.18 + weave_v * 0.18 + (tooth - 0.5) * 0.42) * 0.38 + stitch * m_trim[..., 0] * 0.45
    else:
        # Capone Cloth Atlas UV regions:
        #   u <= 0.68: Charcoal Pinstripe Suit (Jacket, Lapels, Sleeves)
        #   u > 0.68, v >= 0.66: Ivory Cotton Shirt Collar & Pocket Square
        #   u > 0.68, 0.34 <= v < 0.66: Dark Crimson-Oxblood Silk Necktie
        #   u > 0.68, v < 0.34: Crimson Silk Lapel Rose
        base = np.array([0.135, 0.135, 0.155], dtype=np.float32)
        pin_col = np.array([0.60, 0.57, 0.51], dtype=np.float32)
        pin_phase = np.abs(np.mod(xx, 16.0) - 8.0)
        pin_line = np.clip(1.0 - pin_phase / 1.15, 0.0, 1.0) * (0.72 + 0.28 * twill)
        suit_rgb = base[None, None, :] * (1.0 - 0.52 * pin_line[..., None]) + pin_col[None, None, :] * (0.52 * pin_line[..., None])
        suit_rgb += (wear[..., None] - 0.5) * 0.032

        ivory_rgb = np.ones((h, w, 3), dtype=np.float32) * np.array([0.82, 0.77, 0.67], dtype=np.float32)[None, None, :]
        ivory_rgb += (tooth[..., None] - 0.5) * 0.025

        tie_rgb = np.ones((h, w, 3), dtype=np.float32) * np.array([0.17, 0.065, 0.075], dtype=np.float32)[None, None, :]
        tie_stripe = np.clip(1.0 - np.abs(np.mod(xx + yy, 22.0) - 11.0) / 2.0, 0.0, 1.0)
        tie_rgb = tie_rgb * (1.0 - 0.38 * tie_stripe[..., None]) + np.array([0.38, 0.13, 0.14], dtype=np.float32)[None, None, :] * (0.38 * tie_stripe[..., None])

        rose_rgb = np.ones((h, w, 3), dtype=np.float32) * np.array([0.62, 0.07, 0.08], dtype=np.float32)[None, None, :]
        rose_rgb += (wear[..., None] - 0.5) * 0.08

        m_suit = (xx_uv <= 0.68)[..., None]
        m_ivory = ((xx_uv > 0.68) & (yy_uv >= 0.66))[..., None]
        m_tie = ((xx_uv > 0.68) & (yy_uv >= 0.34) & (yy_uv < 0.66))[..., None]
        m_rose = ((xx_uv > 0.68) & (yy_uv < 0.34))[..., None]

        albedo = suit_rgb * m_suit + ivory_rgb * m_ivory + tie_rgb * m_tie + rose_rgb * m_rose
        hatch = _woodcut_hatching(h, w, ao, pitch=6.5, strength=0.40)
        albedo = albedo * (0.93 + 0.07 * twill[..., None]) * np.power(ao[..., None], 1.24) * hatch[..., None]

        rough = (
            (0.76 - 0.05 * twill) * m_suit[..., 0]
            + 0.72 * m_ivory[..., 0]
            + 0.32 * m_tie[..., 0]
            + 0.42 * m_rose[..., 0]
        )
        rough = np.clip(rough + 0.10 * (1.0 - ao), 0.28, 0.92)
        micro_h = (twill * 0.42 + (tooth - 0.5) * 0.34) * 0.36

    detail_n = _height_to_normal_delta(micro_h, strength=1.1)
    final_n = _blend_normals(baked_n, detail_n)

    return {
        "albedo": _save_rgb(albedo, out_dir / f"{prefix}_cloth_albedo.png"),
        "normal": _save_normal(final_n, out_dir / f"{prefix}_cloth_normal.png"),
        "roughness": _save_gray(rough, out_dir / f"{prefix}_cloth_roughness.png"),
        "ao": baked_ao_path,
    }


def paint_props_texture(
    out_dir: pathlib.Path,
    prefix: str,
    baked_ao_path: Optional[pathlib.Path],
    baked_nrm_path: Optional[pathlib.Path],
    is_theodoric: bool,
    size: int = 1024,
) -> Dict[str, pathlib.Path]:
    h = w = size
    ao = _load_gray(baked_ao_path, (w, h), 1.0)
    baked_n = _load_normal(baked_nrm_path, (w, h))
    grain = _value_noise(h, w, 12.0, seed=1101 if is_theodoric else 1202)
    fine = _value_noise(h, w, 3.5, seed=1303)

    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    xx_uv = xx / float(w - 1)
    yy_uv = 1.0 - (yy / float(h - 1))

    if is_theodoric:
        # Theodoric Props Atlas UV regions:
        #   u <= 0.65: Hammered Antique Brass + Iron Patina (Lantern Cage, Clasp, Inkhorn)
        #   u > 0.65, v >= 0.50: Ivory-Gold Goose-Feather Quill Vane with Fine Barbs
        #   u > 0.65, v < 0.50: Oiled Dark Saddle Leather & Iron Studs (Cloak Tab, Belt Strap)
        base = np.array([0.64, 0.48, 0.22], dtype=np.float32)
        patina = np.array([0.16, 0.22, 0.19], dtype=np.float32)
        pat_mask = np.clip((0.72 - ao) / 0.45, 0.0, 1.0)
        brass_rgb = base[None, None, :] * (1.0 - 0.65 * pat_mask[..., None]) + patina[None, None, :] * (0.65 * pat_mask[..., None])
        brass_rgb += (grain[..., None] - 0.5) * 0.08

        barb = np.clip(np.sin((xx * 1.4 - yy * 0.8) * 1.2) * 0.5 + 0.5, 0.0, 1.0)
        quill_rgb = np.array([0.78, 0.71, 0.57], dtype=np.float32)[None, None, :] * (0.86 + 0.14 * barb[..., None])

        leather_rgb = np.array([0.15, 0.10, 0.075], dtype=np.float32)[None, None, :] + (grain[..., None] - 0.5) * 0.03

        m_brass = (xx_uv <= 0.65)[..., None]
        m_quill = ((xx_uv > 0.65) & (yy_uv >= 0.50))[..., None]
        m_leather = ((xx_uv > 0.65) & (yy_uv < 0.50))[..., None]

        albedo = (brass_rgb * m_brass + quill_rgb * m_quill + leather_rgb * m_leather) * np.power(ao[..., None], 1.15)
        rough = (
            (0.32 + 0.32 * pat_mask) * m_brass[..., 0]
            + 0.72 * m_quill[..., 0]
            + 0.60 * m_leather[..., 0]
        )
        rough = np.clip(rough + 0.08 * (fine - 0.5), 0.22, 0.88)
        micro_h = (grain - 0.5) * 0.52 + (fine - 0.5) * 0.24 + barb * m_quill[..., 0] * 0.45
    else:
        # Capone Props Atlas UV regions:
        #   u <= 0.65: Champagne-Cream 1920s Brushed Felt Fedora
        #   u > 0.65, v >= 0.66: Dark Charcoal Grosgrain Hatband & Horn Buttons
        #   u > 0.65, 0.34 <= v < 0.66: Brushed Antique Gold (Tie Bar, Stickpin, Cufflinks, Cigar Band)
        #   u > 0.65, v < 0.34: Hand-Rolled Maduro Havana Cigar Leaf & Silver Ash
        felt_base = np.array([0.78, 0.72, 0.61], dtype=np.float32)
        felt_patina = np.array([0.58, 0.50, 0.39], dtype=np.float32)
        pat_mask = np.clip((0.84 - ao) / 0.48, 0.0, 1.0)
        felt_rgb = felt_base[None, None, :] * (1.0 - 0.46 * pat_mask[..., None]) + felt_patina[None, None, :] * (0.46 * pat_mask[..., None])
        felt_rgb += (grain[..., None] - 0.5) * 0.042 + (fine[..., None] - 0.5) * 0.028

        band_rgb = np.ones((h, w, 3), dtype=np.float32) * np.array([0.11, 0.11, 0.12], dtype=np.float32)[None, None, :]
        rib = np.sin(yy * 1.4) * 0.02
        band_rgb += rib[..., None]

        gold_rgb = np.ones((h, w, 3), dtype=np.float32) * np.array([0.80, 0.61, 0.25], dtype=np.float32)[None, None, :]
        gold_rgb += (grain[..., None] - 0.5) * 0.06

        cigar_rgb = np.ones((h, w, 3), dtype=np.float32) * np.array([0.33, 0.18, 0.095], dtype=np.float32)[None, None, :]
        vein = np.sin((xx + yy * 0.4) * 0.45) * 0.03
        cigar_rgb += vein[..., None] + (fine[..., None] - 0.5) * 0.04

        m_felt = (xx_uv <= 0.65)[..., None]
        m_band = ((xx_uv > 0.65) & (yy_uv >= 0.66))[..., None]
        m_gold = ((xx_uv > 0.65) & (yy_uv >= 0.34) & (yy_uv < 0.66))[..., None]
        m_cigar = ((xx_uv > 0.65) & (yy_uv < 0.34))[..., None]

        albedo = felt_rgb * m_felt + band_rgb * m_band + gold_rgb * m_gold + cigar_rgb * m_cigar
        hatch = _woodcut_hatching(h, w, ao, pitch=7.0, strength=0.34)
        albedo *= np.power(ao[..., None], 1.18) * hatch[..., None]

        rough = (
            (0.84 + 0.04 * (fine - 0.5)) * m_felt[..., 0]
            + 0.62 * m_band[..., 0]
            + 0.28 * m_gold[..., 0]
            + 0.72 * m_cigar[..., 0]
        )
        rough = np.clip(rough + 0.08 * (1.0 - ao), 0.22, 0.94)
        micro_h = (fine - 0.5) * 0.45 + rib * m_band[..., 0] * 1.2 + vein * m_cigar[..., 0] * 1.5

    detail_n = _height_to_normal_delta(micro_h, strength=1.0)
    final_n = _blend_normals(baked_n, detail_n)
    return {
        "albedo": _save_rgb(albedo, out_dir / f"{prefix}_props_albedo.png"),
        "normal": _save_normal(final_n, out_dir / f"{prefix}_props_normal.png"),
        "roughness": _save_gray(rough, out_dir / f"{prefix}_props_roughness.png"),
    }


def paint_eye_texture(
    out_dir: pathlib.Path,
    prefix: str,
    iris_rgb: Tuple[float, float, float],
    sclera_rgb: Tuple[float, float, float] = (0.91, 0.87, 0.79),
    size: int = 512,
) -> pathlib.Path:
    h = w = size
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    dx = (xx / float(w - 1)) - 0.5
    dy = (yy / float(h - 1)) - 0.5
    r = np.sqrt(dx * dx + dy * dy)
    ang = np.arctan2(dy, dx)

    edge_warm = np.clip((r - 0.24) / 0.22, 0.0, 1.0)
    sclera = np.ones((h, w, 3), dtype=np.float32) * np.array((min(sclera_rgb[0], 0.80), min(sclera_rgb[1], 0.75), min(sclera_rgb[2], 0.67)), dtype=np.float32)[None, None, :]
    vein_tint = np.array([0.74, 0.56, 0.50], dtype=np.float32)
    sclera = sclera * (1.0 - 0.28 * edge_warm[..., None]) + vein_tint[None, None, :] * (0.28 * edge_warm[..., None])

    iris_r = 0.305
    pupil_r = 0.132
    iris_mask = np.clip((iris_r - r) / 0.014, 0.0, 1.0)
    limbal = np.exp(-0.5 * ((r - iris_r * 0.93) / 0.014) ** 2)

    fibers = 0.5 + 0.5 * np.sin(ang * 42.0 + np.sin(r * 90.0) * 1.2)
    fibers2 = 0.5 + 0.5 * np.cos(ang * 73.0 - r * 55.0)
    fiber_mix = 0.65 * fibers + 0.35 * fibers2

    iris_base = np.array(iris_rgb, dtype=np.float32)
    iris_dark = iris_base * 0.36
    iris_col = iris_dark[None, None, :] * (1.0 - 0.72 * fiber_mix[..., None]) + iris_base[None, None, :] * (0.72 * fiber_mix[..., None])
    limbal_col = np.array([0.04, 0.04, 0.05], dtype=np.float32)
    iris_col = iris_col * (1.0 - 0.85 * limbal[..., None]) + limbal_col[None, None, :] * (0.85 * limbal[..., None])

    img = sclera * (1.0 - iris_mask[..., None]) + iris_col * iris_mask[..., None]

    pupil_mask = np.clip((pupil_r - r) / 0.008, 0.0, 1.0)
    pupil_col = np.array([0.015, 0.015, 0.02], dtype=np.float32)
    img = img * (1.0 - pupil_mask[..., None]) + pupil_col[None, None, :] * pupil_mask[..., None]

    return _save_rgb(img, out_dir / f"{prefix}_eye_albedo.png")


def paint_lantern_glow_texture(out_dir: pathlib.Path, size: int = 512) -> pathlib.Path:
    h = w = size
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    u = xx / float(w - 1)
    v = 1.0 - (yy / float(h - 1))
    dist = np.sqrt(((u - 0.5) / 0.42) ** 2 + ((v - 0.45) / 0.46) ** 2)
    core = np.clip(1.0 - dist, 0.0, 1.0) ** 1.4
    outer = np.array([0.12, 0.58, 0.56], dtype=np.float32)
    inner = np.array([0.64, 1.00, 0.94], dtype=np.float32)
    col = outer[None, None, :] * (1.0 - core[..., None]) + inner[None, None, :] * core[..., None]
    return _save_rgb(col, out_dir / "theodoric_lantern_emission.png")
