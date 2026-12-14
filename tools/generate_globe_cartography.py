#!/usr/bin/env python3
"""Generate museum-grade Woodcut Renaissance cartography textures for LIALO's 3D World Globe.

Outputs (2048x1024 equirectangular matching GeographicLocator.lat_lon_to_vec3):
  - assets/maps/globe_woodcut_albedo.png
  - assets/maps/globe_woodcut_mask.png

Uses public-domain Natural Earth vector datasets (50m land, lakes, rivers) cached
under tools/.cache_ne/ (ignored by Godot & git) and renders crisp coastlines,
Great Lakes, Nile/Danube/Mississippi rivers, 16th-century engraved coastal wave-ribbing,
and subtle oceanic portolan compass roses without any pseudo-text.
"""

from __future__ import annotations

import json
import math
import os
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
    # Exact inverse of shader:
    # frag_uv.x = (lon + 180) / 360, frag_uv.y = (90 - lat) / 180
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
    # Subtract major lakes from land mask so Great Lakes, Caspian, Victoria etc. read as water
    net_land = np.clip(land_arr - lake_arr, 0.0, 1.0)
    return net_land, lake_arr


def chamfer_distance_px(binary_mask: np.ndarray, max_dist: float = 48.0) -> np.ndarray:
    """Fast deterministic multi-scale distance approximation using horizontal-wrapped blurs."""
    # Exact enough and 100% seam-free across antimeridian (x wraps)
    src = binary_mask.astype(np.float32)
    # Build smooth multi-radius radial falloff with 3x3 iterative erosion/dilation
    # Fast 2-pass chamfer (3-4 metric) on 2048x1024 in vectorized numpy rows/cols
    h, w = src.shape
    inf = max_dist + 4.0
    dist = np.where(src > 0.5, 0.0, inf).astype(np.float32)
    steps = int(math.ceil(max_dist))
    # Iterative 8-neighbor wave propagation capped at max_dist (vectorized slicing: ~0.4s for 36 steps)
    d1 = 1.0
    d2 = 1.4142135
    for _ in range(min(steps, 38)):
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


def build_mountain_relief(land_mask: np.ndarray) -> tuple[np.ndarray, Image.Image]:
    """Create stylized 16th-century topographic mountain ridges + crisp woodcut molehills."""
    img = Image.new("L", (W, H), 0)
    draw = ImageDraw.Draw(img)
    mole_layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    m_draw = ImageDraw.Draw(mole_layer)

    # Curated historical mountain spines (lon, lat)
    ranges = [
        # Alps, Pyrenees, Apennines, Carpathians, Balkans
        [(-2.5, 42.7), (3.0, 42.4)],
        [(5.8, 44.2), (8.5, 46.2), (12.5, 47.0), (15.8, 47.6)],
        [(9.2, 44.3), (12.8, 42.5), (15.8, 39.2)],
        [(17.0, 49.2), (21.5, 49.3), (25.5, 47.2), (25.2, 45.2)],
        [(16.0, 44.8), (20.5, 42.5), (23.0, 41.5)],
        # Scandinavia, Atlas, Ethiopian Highlands, Drakensberg
        [(6.0, 60.5), (12.0, 64.5), (18.5, 68.5)],
        [(-5.0, 31.2), (1.0, 34.5), (6.5, 36.2)],
        [(36.5, 7.5), (39.0, 11.5), (38.5, 14.5)],
        [(28.0, -30.5), (30.2, -26.5)],
        # Caucasus, Zagros, Taurus, Urals
        [(39.5, 43.8), (48.0, 41.0)],
        [(30.5, 37.2), (37.5, 37.8)],
        [(44.5, 36.5), (51.5, 31.5), (56.0, 27.5)],
        [(59.0, 52.0), (59.5, 61.0), (64.0, 67.5)],
        # Himalayas, Tibetan Plateau, Altai
        [(72.0, 35.5), (78.5, 32.0), (85.5, 28.2), (94.0, 28.8)],
        [(75.0, 36.5), (86.0, 35.5), (97.0, 33.0), (102.0, 30.5)],
        [(84.0, 48.0), (96.0, 49.5), (106.0, 51.5)],
        # Rockies, Sierra Madre, Appalachians, Andes
        [(-149.0, 62.5), (-132.0, 57.0), (-118.0, 50.0), (-111.0, 43.0), (-106.0, 36.5)],
        [(-107.0, 29.0), (-101.0, 21.0), (-96.0, 17.5)],
        [(-84.0, 35.0), (-78.5, 39.5), (-72.0, 44.0)],
        [(-76.0, 6.0), (-78.0, -3.0), (-73.0, -13.0), (-68.5, -22.0), (-70.0, -34.0), (-72.5, -48.0)],
    ]

    rng = np.random.default_rng(1492)
    for spine in ranges:
        pts = [lon_lat_to_px(lon, lat) for lon, lat in spine]
        draw.line(pts, fill=190, width=10, joint="curve")
        draw.line(pts, fill=245, width=4, joint="curve")
        # Draw classic Renaissance woodcut mountain molehills along segments
        for idx in range(len(pts) - 1):
            p0 = pts[idx]
            p1 = pts[idx + 1]
            seg_len = math.hypot(p1[0] - p0[0], p1[1] - p0[1])
            count = max(2, int(seg_len / 7.5))
            for k in range(count):
                t = (k + 0.5) / float(count)
                mx = p0[0] + (p1[0] - p0[0]) * t + float(rng.uniform(-2.0, 2.0))
                my = p0[1] + (p1[1] - p0[1]) * t + float(rng.uniform(-1.5, 1.5))
                mw = float(rng.uniform(3.2, 4.8))
                mh = float(rng.uniform(2.8, 4.4))
                # Lit left slope fill + shaded right slope + ink ridge outline
                m_draw.polygon([(mx - mw, my + 1.0), (mx, my - mh), (mx + 0.3, my + 1.0)], fill=(216, 192, 146, 155))
                m_draw.polygon([(mx, my - mh), (mx + mw, my + 1.0), (mx + 0.3, my + 1.0)], fill=(128, 92, 54, 175))
                m_draw.line([(mx - mw, my + 1.0), (mx, my - mh), (mx + mw, my + 1.0)], fill=(38, 25, 14, 165), width=1)

    blurred = img.filter(ImageFilter.GaussianBlur(radius=4.5))
    arr = np.asarray(blurred, dtype=np.float32) / 255.0
    return np.clip(arr * land_mask, 0.0, 1.0), mole_layer


def draw_compass_rose(draw: ImageDraw.ImageDraw, lon: float, lat: float, radius_px: float) -> None:
    cx, cy = lon_lat_to_px(lon, lat)
    gold_soft = (212, 172, 96, 138)
    gold_line = (186, 148, 80, 92)
    ink_faint = (48, 34, 20, 110)

    # Radiating portolan rhumb lines
    for k in range(16):
        ang = k * (math.pi / 8.0)
        span = radius_px * (5.8 if k % 2 == 0 else 3.6)
        x2 = cx + math.cos(ang) * span
        y2 = cy + math.sin(ang) * span
        draw.line([(cx, cy), (x2, y2)], fill=gold_line, width=1)

    # Outer compass rings
    draw.ellipse([cx - radius_px, cy - radius_px, cx + radius_px, cy + radius_px], outline=gold_soft, width=2)
    r_in = radius_px * 0.78
    draw.ellipse([cx - r_in, cy - r_in, cx + r_in, cy + r_in], outline=ink_faint, width=1)

    # 8-point mariner star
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
        draw.polygon([(cx, cy), (lx, ly), (px, py)], fill=(216, 176, 98, 148))
        draw.polygon([(cx, cy), (px, py), (rx, ry)], fill=(68, 48, 28, 128))


def main() -> int:
    land_geo = load_geojson("land")
    lakes_geo = load_geojson("lakes")
    rivers_geo = load_geojson("rivers")

    print("[cartography] Rasterizing Natural Earth 50m land & lakes ...")
    land_mask, lake_mask = rasterize_land_and_lakes(land_geo, lakes_geo)

    # Verify all 5 destination coordinates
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

    print("[cartography] Computing coastal distance fields ...")
    ocean_dist = chamfer_distance_px(land_mask, max_dist=36.0)
    interior_dist = chamfer_distance_px(1.0 - land_mask, max_dist=34.0)
    mtn_relief, mole_layer = build_mountain_relief(land_mask)

    # Deterministic parchment grain
    rng = np.random.default_rng(1537)
    fine_grain = rng.normal(0.0, 1.0, (H, W)).astype(np.float32)
    grain_img = Image.fromarray(np.clip((fine_grain * 0.25 + 0.5) * 255.0, 0, 255).astype(np.uint8), "L")
    coarse_grain = np.asarray(grain_img.filter(ImageFilter.GaussianBlur(radius=3.0)), dtype=np.float32) / 255.0 - 0.5
    micro_grain = np.asarray(grain_img.filter(ImageFilter.GaussianBlur(radius=0.8)), dtype=np.float32) / 255.0 - 0.5

    # Latitude grid for polar ice & warm biome tinting
    y_idx = np.linspace(0.0, 1.0, H, dtype=np.float32)[:, None]
    lat_grid = 90.0 - y_idx * 180.0
    abs_lat = np.abs(lat_grid)

    # Ocean colors: coastal turquoise-slate -> deep Prussian indigo
    shelf = np.exp(-ocean_dist / 12.0)
    ocean_deep = np.array([15.0, 36.0, 49.0], dtype=np.float32) / 255.0
    ocean_mid = np.array([31.0, 68.0, 84.0], dtype=np.float32) / 255.0
    ocean_shallow = np.array([72.0, 118.0, 124.0], dtype=np.float32) / 255.0

    ocean_rgb = ocean_deep * (1.0 - shelf[..., None]) + ocean_mid * shelf[..., None]
    near_shore = np.exp(-ocean_dist / 4.2)
    ocean_rgb = ocean_rgb * (1.0 - near_shore[..., None] * 0.62) + ocean_shallow * (near_shore[..., None] * 0.62)

    # 16th-century engraved woodcut coastal wave-ribbing (4 crisp concentric ripples)
    wave_band = np.where((ocean_dist > 1.0) & (ocean_dist < 18.0), 1.0, 0.0)
    ripple = np.power(np.maximum(0.0, np.cos((ocean_dist - 1.4) * (math.pi / 2.3))), 7.0)
    ripple_fade = np.exp(-ocean_dist / 10.5) * wave_band
    ripple_ink = ripple * ripple_fade * 0.58
    ocean_rgb = ocean_rgb * (1.0 - ripple_ink[..., None]) + (np.array([12.0, 22.0, 30.0]) / 255.0) * ripple_ink[..., None]
    ocean_rgb += coarse_grain[..., None] * 0.032 + micro_grain[..., None] * 0.015

    # Land colors: aged rag parchment -> ochre plains -> subtle umber highlands
    inland_t = np.clip(interior_dist / 26.0, 0.0, 1.0)
    desert_belt = np.exp(-((abs_lat - 23.0) / 14.0) ** 2)
    land_coast = np.array([236.0, 220.0, 185.0], dtype=np.float32) / 255.0
    land_plain = np.array([214.0, 190.0, 145.0], dtype=np.float32) / 255.0
    land_desert = np.array([224.0, 193.0, 132.0], dtype=np.float32) / 255.0
    land_high = np.array([182.0, 152.0, 108.0], dtype=np.float32) / 255.0
    land_polar = np.array([239.0, 232.0, 214.0], dtype=np.float32) / 255.0

    land_rgb = land_coast * (1.0 - inland_t[..., None] * 0.65) + land_plain * (inland_t[..., None] * 0.65)
    land_rgb = land_rgb * (1.0 - desert_belt[..., None] * 0.35) + land_desert * (desert_belt[..., None] * 0.35)
    land_rgb = land_rgb * (1.0 - mtn_relief[..., None] * 0.42) + land_high * (mtn_relief[..., None] * 0.42)

    # Polar ivory parchment
    polar_t = np.clip((abs_lat - 66.0) / 11.0, 0.0, 1.0)
    land_rgb = land_rgb * (1.0 - polar_t[..., None] * 0.85) + land_polar * (polar_t[..., None] * 0.85)
    land_rgb += coarse_grain[..., None] * 0.055 + micro_grain[..., None] * 0.025

    # Composite ocean & land
    rgb = ocean_rgb * (1.0 - land_mask[..., None]) + land_rgb * land_mask[..., None]

    # Convert to PIL RGBA to overlay molehills, rivers, crisp coastlines, and oceanic compass roses
    base_u8 = np.clip(rgb * 255.0, 0, 255).astype(np.uint8)
    canvas = Image.fromarray(base_u8, "RGB").convert("RGBA")

    # Mask mountain molehills strictly inside land_mask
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
                r_draw.line(pts, fill=(38, 78, 94, 195), width=width_px)

    # Mask rivers strictly inside land_mask
    river_arr = np.asarray(river_layer, dtype=np.float32)
    river_arr[..., 3] *= land_mask
    river_masked = Image.fromarray(np.clip(river_arr, 0, 255).astype(np.uint8), "RGBA")
    canvas = Image.alpha_composite(canvas, river_masked)

    # Draw oceanic portolan compass roses & faint rhumb lines strictly over open ocean
    ocean_overlay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    o_draw = ImageDraw.Draw(ocean_overlay)
    draw_compass_rose(o_draw, -24.0, -20.0, 36.0)  # South Atlantic
    draw_compass_rose(o_draw, 76.0, -22.0, 34.0)   # Indian Ocean
    draw_compass_rose(o_draw, -142.0, -6.0, 38.0)  # Central Pacific
    o_arr = np.asarray(ocean_overlay, dtype=np.float32)
    o_arr[..., 3] *= (1.0 - land_mask) * (1.0 - lake_mask)
    ocean_masked = Image.fromarray(np.clip(o_arr, 0, 255).astype(np.uint8), "RGBA")
    canvas = Image.alpha_composite(canvas, ocean_masked)

    # Crisp 1.5px #120D08 woodcut ink coastline border (without bloating tiny islands/lakes)
    grad_x = np.abs(np.roll(land_mask, -1, axis=1) - land_mask)
    grad_y = np.abs(np.vstack([land_mask[1:, :], land_mask[-1:, :]]) - land_mask)
    coast_edge = np.clip(grad_x + grad_y, 0.0, 1.0)
    coast_img = Image.fromarray((coast_edge * 255.0).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(radius=0.55))
    coast_arr = np.asarray(coast_img, dtype=np.float32) / 255.0
    coast_arr = np.clip(coast_arr * 1.45, 0.0, 0.94)

    final_arr = np.asarray(canvas.convert("RGB"), dtype=np.float32) / 255.0
    ink_rgb = np.array([18.0, 13.0, 8.0], dtype=np.float32) / 255.0
    final_arr = final_arr * (1.0 - coast_arr[..., None]) + ink_rgb * coast_arr[..., None]

    OUT_ALBEDO.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(np.clip(final_arr * 255.0, 0, 255).astype(np.uint8), "RGB").save(OUT_ALBEDO, optimize=True)

    # Build mask texture: R = land_mask, G = elevation, B = coastal shelf
    # Slightly soften R edge by 0.6px for smooth shader specular transition
    r_img = Image.fromarray((land_mask * 255.0).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(radius=0.6))
    r_u8 = np.asarray(r_img, dtype=np.uint8)
    elev_val = np.clip((interior_dist / 32.0) * 0.45 + mtn_relief * 0.75, 0.0, 1.0) * land_mask
    g_u8 = np.clip(elev_val * 255.0, 0, 255).astype(np.uint8)
    b_u8 = np.clip(shelf * 255.0, 0, 255).astype(np.uint8)
    mask_rgb = np.stack([r_u8, g_u8, b_u8], axis=-1)
    Image.fromarray(mask_rgb, "RGB").save(OUT_MASK, optimize=True)

    print(f"[cartography] Wrote {OUT_ALBEDO} ({OUT_ALBEDO.stat().st_size // 1024} KB)")
    print(f"[cartography] Wrote {OUT_MASK} ({OUT_MASK.stat().st_size // 1024} KB)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
