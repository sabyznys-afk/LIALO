#!/usr/bin/env python3
"""Generate museum-grade Woodcut Renaissance cartography textures for LIALO's 3D World Globe.

Outputs (2048x1024 equirectangular matching GeographicLocator.lat_lon_to_vec3):
  - assets/maps/globe_woodcut_albedo.png
  - assets/maps/globe_woodcut_mask.png   (R = land_mask, G = elevation_height, B = bathymetry_shelf)
  - assets/maps/globe_woodcut_normal.png (tangent-space normal map from coherent relief)

Uses public-domain Natural Earth vector datasets (50m land, lakes, rivers) cached
under tools/.cache_ne/ and renders crisp coastlines, multi-tier ocean bathymetry,
coherent historical mountain chains + foothills, Great Lakes, major rivers,
16th-century engraved coastal wave-ribbing, and subtle oceanic portolan compass roses
without any pseudo-text.
"""

from __future__ import annotations

import json
import math
import sys
import urllib.request
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

W = 2048
H = 1024

ROOT = Path(__file__).resolve().parents[1]
CACHE_DIR = ROOT / "tools" / ".cache_ne"
OUT_ALBEDO = ROOT / "assets" / "maps" / "globe_woodcut_albedo.png"
OUT_MASK = ROOT / "assets" / "maps" / "globe_woodcut_mask.png"
OUT_NORMAL = ROOT / "assets" / "maps" / "globe_woodcut_normal.png"

NE_URLS = {
    "land": "https://raw.githubusercontent.com/nvkelso/natural-earth-vector/master/geojson/ne_50m_land.geojson",
    "lakes": "https://raw.githubusercontent.com/nvkelso/natural-earth-vector/master/geojson/ne_50m_lakes.geojson",
    "rivers": "https://raw.githubusercontent.com/nvkelso/natural-earth-vector/master/geojson/ne_50m_rivers_lake_centerlines.geojson",
}

ERA_MARKERS = {
    "antika": (26.8, 30.8, True),      # Egypt / Nile valley (land)
    "rim": (41.9, 12.5, True),         # Rome / Italy (land)
    "stredovek": (50.1, 14.4, True),   # Prague / Bohemia (land)
    "objavy": (18.5, -72.3, True),     # Hispaniola / Port-au-Prince (land/island)
    "prohibicia": (41.9, -87.6, True), # Chicago / Lake Michigan shore (land)
}


def load_geojson(key: str) -> dict:
    CACHE_DIR.mkdir(parents=True, exist_ok=True)
    cache_path = CACHE_DIR / f"ne_50m_{key}.geojson"
    if not cache_path.exists():
        url = NE_URLS[key]
        print(f"[cartography] Downloading {url} ...")
        req = urllib.request.urlopen(url, timeout=45)
        data = req.read()
        cache_path.write_bytes(data)
    return json.loads(cache_path.read_text(encoding="utf-8"))


def lon_lat_to_px(lon: float, lat: float) -> tuple[float, float]:
    x = ((lon + 180.0) / 360.0) * W
    y = ((90.0 - lat) / 180.0) * H
    return (x, y)


def _draw_polygon_rings(draw: ImageDraw.ImageDraw, rings: list, fill_val: int, outline_val: int | None = None) -> None:
    if not rings:
        return
    outer = [lon_lat_to_px(pt[0], pt[1]) for pt in rings[0]]
    if len(outer) >= 3:
        draw.polygon(outer, fill=fill_val, outline=outline_val)
    for hole in rings[1:]:
        pts = [lon_lat_to_px(pt[0], pt[1]) for pt in hole]
        if len(pts) >= 3:
            draw.polygon(pts, fill=0)


def rasterize_land_and_lakes(land_geo: dict, lakes_geo: dict) -> tuple[np.ndarray, np.ndarray]:
    land_img = Image.new("L", (W, H), 0)
    land_draw = ImageDraw.Draw(land_img)
    for feat in land_geo.get("features", []):
        geom = feat.get("geometry") or {}
        gtype = geom.get("type", "")
        coords = geom.get("coordinates") or []
        if gtype == "Polygon":
            _draw_polygon_rings(land_draw, coords, 255)
        elif gtype == "MultiPolygon":
            for poly in coords:
                _draw_polygon_rings(land_draw, poly, 255)

    lake_img = Image.new("L", (W, H), 0)
    lake_draw = ImageDraw.Draw(lake_img)
    for feat in lakes_geo.get("features", []):
        props = feat.get("properties") or {}
        scalerank = int(props.get("scalerank", 5) or 5)
        if scalerank > 3:
            continue
        geom = feat.get("geometry") or {}
        gtype = geom.get("type", "")
        coords = geom.get("coordinates") or []
        if gtype == "Polygon":
            _draw_polygon_rings(lake_draw, coords, 255)
        elif gtype == "MultiPolygon":
            for poly in coords:
                _draw_polygon_rings(lake_draw, poly, 255)

    land_arr = (np.asarray(land_img, dtype=np.uint8) > 127).astype(np.float32)
    lake_arr = (np.asarray(lake_img, dtype=np.uint8) > 127).astype(np.float32)
    net_land = np.clip(land_arr - lake_arr, 0.0, 1.0)
    return net_land, lake_arr


def chamfer_distance_px(binary_mask: np.ndarray, max_dist: float = 64.0) -> np.ndarray:
    """Fast deterministic distance field wrapping cleanly across the antimeridian."""
    src = binary_mask.astype(np.float32)
    inf = max_dist + 4.0
    dist = np.where(src > 0.5, 0.0, inf).astype(np.float32)
    steps = int(math.ceil(max_dist))
    d1 = 1.0
    d2 = 1.4142135
    for _ in range(min(steps, 68)):
        up = np.roll(dist, 1, axis=0)
        up[0, :] = inf
        dn = np.roll(dist, -1, axis=0)
        dn[-1, :] = inf
        lt = np.roll(dist, 1, axis=1)
        rt = np.roll(dist, -1, axis=1)
        ul = np.roll(up, 1, axis=1)
        ur = np.roll(up, -1, axis=1)
        dl = np.roll(dn, 1, axis=1)
        dr = np.roll(dn, -1, axis=1)
        m4 = np.minimum(np.minimum(up, dn), np.minimum(lt, rt)) + d1
        m8 = np.minimum(np.minimum(ul, ur), np.minimum(dl, dr)) + d2
        new_dist = np.minimum(dist, np.minimum(m4, m8))
        if np.array_equal(new_dist, dist):
            break
        dist = new_dist
    return np.clip(dist, 0.0, max_dist)


def build_mountain_relief(land_mask: np.ndarray, fbm_detail: np.ndarray) -> tuple[np.ndarray, np.ndarray, Image.Image]:
    """Build coherent multi-tier mountain ridges, highland plateaus, and woodcut silhouettes."""
    foothill_img = Image.new("L", (W, H), 0)
    ridge_img = Image.new("L", (W, H), 0)
    f_draw = ImageDraw.Draw(foothill_img)
    r_draw = ImageDraw.Draw(ridge_img)

    mole_layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    m_draw = ImageDraw.Draw(mole_layer)

    # (weight, polyline of (lon, lat))
    ranges: list[tuple[float, list[tuple[float, float]]]] = [
        # Europe: Pyrenees, Alps, Apennines, Carpathians, Dinarics/Balkans, Scandinavia, Urals
        (0.72, [(-2.5, 42.9), (0.5, 42.6), (3.1, 42.4)]),
        (0.95, [(5.6, 44.1), (7.6, 45.9), (10.2, 46.6), (13.0, 47.0), (15.8, 47.5)]),
        (0.65, [(8.6, 44.4), (11.5, 43.2), (13.8, 41.9), (15.9, 39.3)]),
        (0.72, [(17.2, 49.2), (20.2, 49.2), (23.8, 48.2), (25.8, 46.5), (24.8, 45.2), (22.3, 45.1)]),
        (0.62, [(15.2, 45.2), (18.4, 43.8), (20.8, 42.5), (22.8, 41.6), (22.1, 39.2)]),
        (0.66, [(5.8, 60.2), (8.8, 62.2), (12.8, 64.8), (16.8, 67.4), (20.5, 69.2)]),
        (0.60, [(58.6, 51.8), (59.2, 57.5), (59.8, 62.5), (63.5, 66.8)]),
        # North Africa, Levant, Anatolia, Caucasus, Persia
        (0.74, [(-7.5, 31.1), (-3.0, 32.8), (1.8, 34.8), (6.5, 36.1)]),
        (0.84, [(36.5, 6.8), (38.8, 9.6), (39.4, 12.2), (38.6, 14.8)]),
        (0.55, [(27.8, -30.8), (29.4, -28.6), (30.6, -25.4)]),
        (0.70, [(29.5, 36.8), (33.5, 37.2), (38.5, 38.6), (42.5, 39.2)]),
        (0.92, [(39.2, 43.7), (43.0, 42.7), (46.8, 41.4), (49.2, 40.6)]),
        (0.78, [(44.2, 36.4), (48.0, 33.8), (52.0, 30.8), (56.2, 27.6)]),
        (0.72, [(49.5, 36.8), (52.5, 35.9), (56.5, 36.8)]),
        # Central Asia & Himalayas / Tibetan Plateau
        (1.00, [(71.5, 35.6), (75.5, 34.4), (79.5, 31.6), (84.0, 29.0), (88.5, 27.8), (94.5, 28.8)]),
        (0.94, [(72.5, 36.8), (77.5, 36.4), (83.0, 35.8), (90.0, 35.6), (96.5, 34.2), (102.0, 31.0)]),
        (0.88, [(68.0, 35.2), (73.5, 37.8), (79.0, 41.5), (86.0, 43.2)]),
        (0.75, [(84.0, 48.2), (91.5, 49.2), (98.5, 50.6), (106.5, 51.6)]),
        # Americas: Alaska, Rockies, Sierra Nevada, Sierra Madre, Appalachians, Andes
        (0.84, [(-153.0, 62.6), (-145.0, 62.8), (-136.0, 59.5)]),
        (0.90, [(-132.0, 56.8), (-124.0, 53.0), (-117.5, 49.5), (-113.0, 45.2), (-109.5, 41.2), (-106.2, 36.8)]),
        (0.72, [(-122.0, 41.2), (-119.5, 37.6), (-117.8, 34.6)]),
        (0.76, [(-107.5, 29.2), (-104.0, 24.5), (-100.5, 20.6), (-96.5, 17.4)]),
        (0.56, [(-84.2, 34.8), (-80.5, 37.2), (-76.5, 40.8), (-72.0, 44.2)]),
        (0.96, [(-75.8, 6.5), (-78.2, -1.8), (-75.2, -9.8), (-71.0, -16.2), (-68.2, -22.5), (-69.8, -32.0), (-71.6, -42.5), (-72.8, -50.5)]),
    ]

    rng = np.random.default_rng(1492)
    for weight, spine in ranges:
        pts = [lon_lat_to_px(lon, lat) for lon, lat in spine]
        foothill_v = int(clamp_val(155 * weight, 70, 220))
        crest_v = int(clamp_val(250 * weight, 130, 255))
        f_draw.line(pts, fill=foothill_v, width=int(18 + 8 * weight), joint="curve")
        r_draw.line(pts, fill=crest_v, width=int(5 + 3 * weight), joint="curve")

        # Draw crisp woodcut mountain silhouettes along range crests (lit western facet, hatched eastern slope)
        for idx in range(len(pts) - 1):
            p0 = pts[idx]
            p1 = pts[idx + 1]
            seg_len = math.hypot(p1[0] - p0[0], p1[1] - p0[1])
            step_px = 6.2 if weight >= 0.80 else 7.6
            count = max(2, int(seg_len / step_px))
            for k in range(count):
                t = (k + 0.5) / float(count)
                mx = p0[0] + (p1[0] - p0[0]) * t + float(rng.uniform(-2.2, 2.2))
                my = p0[1] + (p1[1] - p0[1]) * t + float(rng.uniform(-1.6, 1.6))
                mw = float(rng.uniform(3.0, 4.6) * (0.75 + 0.35 * weight))
                mh = float(rng.uniform(2.8, 4.8) * (0.70 + 0.45 * weight))
                m_draw.polygon([(mx - mw, my + 1.2), (mx, my - mh), (mx + 0.3, my + 1.2)], fill=(224, 200, 152, 178))
                m_draw.polygon([(mx, my - mh), (mx + mw, my + 1.2), (mx + 0.3, my + 1.2)], fill=(116, 82, 46, 195))
                m_draw.line([(mx - mw, my + 1.2), (mx, my - mh), (mx + mw, my + 1.2)], fill=(30, 20, 12, 185), width=1)

    foot_arr = np.asarray(foothill_img.filter(ImageFilter.GaussianBlur(radius=9.0)), dtype=np.float32) / 255.0
    ridge_arr = np.asarray(ridge_img.filter(ImageFilter.GaussianBlur(radius=2.8)), dtype=np.float32) / 255.0
    # Modulate ridge silhouette naturally with fBm so mountain spines aren't uniform sausages
    mod = 0.72 + 0.56 * np.clip(fbm_detail, 0.0, 1.0)
    combined_mtn = np.clip((foot_arr * 0.52 + ridge_arr * 0.78) * mod, 0.0, 1.0) * land_mask
    return combined_mtn, ridge_arr * land_mask, mole_layer


def clamp_val(v: float, lo: float, hi: float) -> float:
    return max(lo, min(hi, v))


def generate_fbm_2d(seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    noise = rng.normal(0.0, 1.0, (H, W)).astype(np.float32)
    base_img = Image.fromarray(np.clip((noise * 0.25 + 0.5) * 255.0, 0, 255).astype(np.uint8), "L")
    c1 = np.asarray(base_img.filter(ImageFilter.GaussianBlur(radius=18.0)), dtype=np.float32) / 255.0
    c2 = np.asarray(base_img.filter(ImageFilter.GaussianBlur(radius=6.0)), dtype=np.float32) / 255.0
    c3 = np.asarray(base_img.filter(ImageFilter.GaussianBlur(radius=1.6)), dtype=np.float32) / 255.0
    fbm = c1 * 0.52 + c2 * 0.32 + c3 * 0.16
    lo, hi = float(np.percentile(fbm, 3)), float(np.percentile(fbm, 97))
    return np.clip((fbm - lo) / max(1e-5, hi - lo), 0.0, 1.0)


def build_normal_map(height_field: np.ndarray, strength: float = 5.5) -> Image.Image:
    """Compute antimeridian-seamless tangent-space normal map from topographic height."""
    # Wrap X (longitude), clamp Y (latitude)
    h_l = np.roll(height_field, 1, axis=1)
    h_r = np.roll(height_field, -1, axis=1)
    h_u = np.vstack([height_field[:1, :], height_field[:-1, :]])
    h_d = np.vstack([height_field[1:, :], height_field[-1:, :]])

    dx = (h_r - h_l) * strength
    dy = (h_d - h_u) * strength
    nx = -dx
    ny = -dy
    nz = np.ones_like(height_field, dtype=np.float32)
    norm = np.sqrt(nx * nx + ny * ny + nz * nz) + 1e-6
    nx /= norm
    ny /= norm
    nz /= norm

    rgb = np.stack([nx * 0.5 + 0.5, ny * 0.5 + 0.5, nz * 0.5 + 0.5], axis=-1)
    return Image.fromarray(np.clip(rgb * 255.0, 0, 255).astype(np.uint8), "RGB")


def draw_compass_rose(draw: ImageDraw.ImageDraw, lon: float, lat: float, radius_px: float) -> None:
    cx, cy = lon_lat_to_px(lon, lat)
    gold_soft = (212, 172, 96, 132)
    gold_line = (186, 148, 80, 82)
    ink_faint = (48, 34, 20, 102)

    for k in range(16):
        ang = k * (math.pi / 8.0)
        span = radius_px * (5.6 if k % 2 == 0 else 3.4)
        x2 = cx + math.cos(ang) * span
        y2 = cy + math.sin(ang) * span
        draw.line([(cx, cy), (x2, y2)], fill=gold_line, width=1)

    draw.ellipse([cx - radius_px, cy - radius_px, cx + radius_px, cy + radius_px], outline=gold_soft, width=2)
    r_in = radius_px * 0.78
    draw.ellipse([cx - r_in, cy - r_in, cx + r_in, cy + r_in], outline=ink_faint, width=1)

    for k in range(8):
        ang = k * (math.pi / 4.0)
        len_k = radius_px * (0.98 if k % 2 == 0 else 0.68)
        px = cx + math.cos(ang) * len_k
        py = cy + math.sin(ang) * len_k
        left = ang - 0.22
        right = ang + 0.22
        lx = cx + math.cos(left) * (radius_px * 0.22)
        ly = cy + math.sin(left) * (radius_px * 0.22)
        rx = cx + math.cos(right) * (radius_px * 0.22)
        ry = cy + math.sin(right) * (radius_px * 0.22)
        draw.polygon([(cx, cy), (lx, ly), (px, py)], fill=(216, 176, 98, 142))
        draw.polygon([(cx, cy), (px, py), (rx, ry)], fill=(68, 48, 28, 122))


def main() -> int:
    land_geo = load_geojson("land")
    lakes_geo = load_geojson("lakes")
    rivers_geo = load_geojson("rivers")

    print("[cartography] Rasterizing Natural Earth 50m land & lakes ...")
    land_mask, lake_mask = rasterize_land_and_lakes(land_geo, lakes_geo)

    for eid, (lat, lon, expect_land) in ERA_MARKERS.items():
        px, py = lon_lat_to_px(lon, lat)
        ix = int(round(px)) % W
        iy = max(0, min(H - 1, int(round(py))))
        patch = land_mask[max(0, iy - 2):min(H, iy + 3), max(0, ix - 2):min(W, ix + 3)]
        val = float(np.max(patch))
        print(f"  marker {eid:10s} ({lat:6.2f}, {lon:7.2f}) -> px=({ix:4d},{iy:4d}) land_max={val:.1f}")
        if expect_land and val < 0.5:
            print(f"[ERROR] Destination {eid} did not land on landmass!", file=sys.stderr)
            return 2

    print("[cartography] Computing bathymetry & interior distance fields ...")
    ocean_dist = chamfer_distance_px(land_mask, max_dist=64.0)
    interior_dist = chamfer_distance_px(1.0 - land_mask, max_dist=42.0)

    fbm_macro = generate_fbm_2d(1537)
    fbm_detail = generate_fbm_2d(1618)

    mtn_relief, ridge_core, mole_layer = build_mountain_relief(land_mask, fbm_detail)

    y_idx = np.linspace(0.0, 1.0, H, dtype=np.float32)[:, None]
    lat_grid = 90.0 - y_idx * 180.0
    abs_lat = np.abs(lat_grid)

    # Multi-tier ocean bathymetry: coastal shallows -> continental shelf -> pelagic -> abyssal basin
    shelf = np.exp(-ocean_dist / 13.5)
    near_shore = np.exp(-ocean_dist / 4.5)
    abyss_t = np.clip((ocean_dist - 16.0) / 40.0, 0.0, 1.0)
    basin_mod = (fbm_macro - 0.5) * 0.20

    ocean_shallow = np.array([76.0, 126.0, 130.0], dtype=np.float32) / 255.0
    ocean_shelf = np.array([38.0, 82.0, 96.0], dtype=np.float32) / 255.0
    ocean_pelagic = np.array([21.0, 49.0, 66.0], dtype=np.float32) / 255.0
    ocean_abyss = np.array([10.0, 27.0, 41.0], dtype=np.float32) / 255.0

    ocean_rgb = ocean_pelagic * (1.0 - shelf[..., None]) + ocean_shelf * shelf[..., None]
    ocean_rgb = ocean_rgb * (1.0 - abyss_t[..., None] * 0.72) + ocean_abyss * (abyss_t[..., None] * 0.72)
    ocean_rgb = ocean_rgb * (1.0 - near_shore[..., None] * 0.68) + ocean_shallow * (near_shore[..., None] * 0.68)
    ocean_rgb += basin_mod[..., None] * np.array([0.04, 0.07, 0.08], dtype=np.float32) * (1.0 - shelf[..., None])

    # 16th-century engraved woodcut coastal wave-ribbing (4 concentric shoreline waves)
    wave_band = np.where((ocean_dist > 1.0) & (ocean_dist < 18.0), 1.0, 0.0)
    ripple = np.power(np.maximum(0.0, np.cos((ocean_dist - 1.4) * (math.pi / 2.3))), 7.0)
    ripple_fade = np.exp(-ocean_dist / 10.5) * wave_band
    ripple_ink = ripple * ripple_fade * 0.58
    ocean_rgb = ocean_rgb * (1.0 - ripple_ink[..., None]) + (np.array([11.0, 21.0, 30.0]) / 255.0) * ripple_ink[..., None]

    # Richer continent biome & elevation separation (coast -> fertile plain -> arid belt -> highland umber -> snowy crest)
    inland_t = np.clip(interior_dist / 28.0, 0.0, 1.0)
    desert_belt = np.exp(-((abs_lat - 23.5) / 13.5) ** 2) * (0.65 + 0.35 * fbm_macro)
    temperate_belt = np.exp(-((abs_lat - 48.0) / 14.0) ** 2)

    land_coast = np.array([236.0, 221.0, 186.0], dtype=np.float32) / 255.0
    land_plain = np.array([212.0, 192.0, 146.0], dtype=np.float32) / 255.0
    land_verdant = np.array([186.0, 184.0, 134.0], dtype=np.float32) / 255.0
    land_desert = np.array([228.0, 194.0, 130.0], dtype=np.float32) / 255.0
    land_high = np.array([164.0, 131.0, 88.0], dtype=np.float32) / 255.0
    land_crest = np.array([224.0, 212.0, 192.0], dtype=np.float32) / 255.0
    land_polar = np.array([239.0, 232.0, 214.0], dtype=np.float32) / 255.0

    land_rgb = land_coast * (1.0 - inland_t[..., None] * 0.68) + land_plain * (inland_t[..., None] * 0.68)
    land_rgb = land_rgb * (1.0 - temperate_belt[..., None] * 0.28) + land_verdant * (temperate_belt[..., None] * 0.28)
    land_rgb = land_rgb * (1.0 - desert_belt[..., None] * 0.42) + land_desert * (desert_belt[..., None] * 0.42)
    land_rgb = land_rgb * (1.0 - mtn_relief[..., None] * 0.62) + land_high * (mtn_relief[..., None] * 0.62)
    crest_t = np.clip((ridge_core - 0.58) / 0.35, 0.0, 1.0)
    land_rgb = land_rgb * (1.0 - crest_t[..., None] * 0.52) + land_crest * (crest_t[..., None] * 0.52)

    polar_t = np.clip((abs_lat - 66.0) / 11.0, 0.0, 1.0)
    land_rgb = land_rgb * (1.0 - polar_t[..., None] * 0.86) + land_polar * (polar_t[..., None] * 0.86)
    land_rgb += (fbm_detail[..., None] - 0.5) * 0.065

    # Composite ocean & land
    rgb = ocean_rgb * (1.0 - land_mask[..., None]) + land_rgb * land_mask[..., None]

    base_u8 = np.clip(rgb * 255.0, 0, 255).astype(np.uint8)
    canvas = Image.fromarray(base_u8, "RGB").convert("RGBA")

    # Mask woodcut mountain silhouettes strictly inside land_mask
    mole_arr = np.asarray(mole_layer, dtype=np.float32)
    mole_arr[..., 3] *= land_mask
    canvas = Image.alpha_composite(canvas, Image.fromarray(np.clip(mole_arr, 0, 255).astype(np.uint8), "RGBA"))

    # Draw major rivers on land only
    river_layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    r_draw = ImageDraw.Draw(river_layer)
    for feat in rivers_geo.get("features", []):
        props = feat.get("properties") or {}
        sr = int(props.get("scalerank", 6) or 6)
        if sr > 5:
            continue
        width_px = 2 if sr <= 3 else 1
        geom = feat.get("geometry") or {}
        gtype = geom.get("type", "")
        coords = geom.get("coordinates") or []
        lines = [coords] if gtype == "LineString" else (coords if gtype == "MultiLineString" else [])
        for line in lines:
            pts = [lon_lat_to_px(pt[0], pt[1]) for pt in line]
            if len(pts) >= 2:
                r_draw.line(pts, fill=(38, 78, 94, 200), width=width_px)

    river_arr = np.asarray(river_layer, dtype=np.float32)
    river_arr[..., 3] *= land_mask
    canvas = Image.alpha_composite(canvas, Image.fromarray(np.clip(river_arr, 0, 255).astype(np.uint8), "RGBA"))

    # Draw oceanic portolan compass roses & faint rhumb lines strictly over open ocean
    ocean_overlay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    o_draw = ImageDraw.Draw(ocean_overlay)
    draw_compass_rose(o_draw, -24.0, -20.0, 36.0)
    draw_compass_rose(o_draw, 76.0, -22.0, 34.0)
    draw_compass_rose(o_draw, -142.0, -6.0, 38.0)
    o_arr = np.asarray(ocean_overlay, dtype=np.float32)
    o_arr[..., 3] *= (1.0 - land_mask) * (1.0 - lake_mask)
    canvas = Image.alpha_composite(canvas, Image.fromarray(np.clip(o_arr, 0, 255).astype(np.uint8), "RGBA"))

    # Crisp anti-aliased #120D08 woodcut ink coastline border (zero pixel stair-stepping)
    grad_x = np.abs(np.roll(land_mask, -1, axis=1) - land_mask)
    grad_y = np.abs(np.vstack([land_mask[1:, :], land_mask[-1:, :]]) - land_mask)
    coast_edge = np.clip(grad_x + grad_y, 0.0, 1.0)
    coast_img = Image.fromarray((coast_edge * 255.0).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(radius=0.85))
    coast_arr = np.clip((np.asarray(coast_img, dtype=np.float32) / 255.0) * 1.55, 0.0, 0.92)

    final_arr = np.asarray(canvas.convert("RGB"), dtype=np.float32) / 255.0
    ink_rgb = np.array([18.0, 13.0, 8.0], dtype=np.float32) / 255.0
    final_arr = final_arr * (1.0 - coast_arr[..., None]) + ink_rgb * coast_arr[..., None]

    OUT_ALBEDO.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(np.clip(final_arr * 255.0, 0, 255).astype(np.uint8), "RGB").save(OUT_ALBEDO, optimize=True)

    # Elevation field combining continental plateau + coherent mountain ranges
    elev_val = np.clip((interior_dist / 42.0) * 0.24 + mtn_relief * 0.86, 0.0, 1.0) * land_mask

    # Mask texture: R = land_mask, G = elevation, B = bathymetry_shelf
    r_img = Image.fromarray((land_mask * 255.0).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(radius=0.6))
    r_u8 = np.asarray(r_img, dtype=np.uint8)
    g_u8 = np.clip(elev_val * 255.0, 0, 255).astype(np.uint8)
    b_u8 = np.clip(shelf * 255.0, 0, 255).astype(np.uint8)
    mask_rgb = np.stack([r_u8, g_u8, b_u8], axis=-1)
    Image.fromarray(mask_rgb, "RGB").save(OUT_MASK, optimize=True)

    # Topographic tangent-space normal map (softly smoothed continental edge + crisp ridges)
    smooth_land = np.asarray(Image.fromarray((land_mask * 255.0).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(radius=1.2)), dtype=np.float32) / 255.0
    height_for_normal = smooth_land * 0.14 + elev_val * 0.86
    normal_img = build_normal_map(height_for_normal, strength=6.5)
    normal_img.save(OUT_NORMAL, optimize=True)

    print(f"[cartography] Wrote {OUT_ALBEDO} ({OUT_ALBEDO.stat().st_size // 1024} KB)")
    print(f"[cartography] Wrote {OUT_MASK} ({OUT_MASK.stat().st_size // 1024} KB)")
    print(f"[cartography] Wrote {OUT_NORMAL} ({OUT_NORMAL.stat().st_size // 1024} KB)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
