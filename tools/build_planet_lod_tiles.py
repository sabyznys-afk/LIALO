#!/usr/bin/env python3
"""Build 5 hierarchical regional 1024x1024 GIS LOD inset tiles from Natural Earth 50m
vector data (`tools/.cache_ne/`) for LIALO's 3D World Globe.

Outputs under `assets/maps/planet_lod/`:
  - `tile_<era_id>_albedo.png` (1024x1024 RGB regional geography with sharp rivers/islands)
  - `tile_<era_id>_mask.png`   (1024x1024 RGBA: R=SDF coast, G=elevation, B=shelf, A=moisture+river)
  - `lod_manifest.json`        (exact lat/lon bounds & resource paths per region)
"""
from __future__ import annotations

import json
import math
import urllib.request
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

TILE_W = 1024
TILE_H = 1024
SS = 2

ROOT = Path(__file__).resolve().parents[1]
CACHE_DIR = ROOT / "tools" / ".cache_ne"
OUT_DIR = ROOT / "assets" / "maps" / "planet_lod"

NE_URLS = {
    "land": "https://raw.githubusercontent.com/nvkelso/natural-earth-vector/master/geojson/ne_50m_land.geojson",
    "lakes": "https://raw.githubusercontent.com/nvkelso/natural-earth-vector/master/geojson/ne_50m_lakes.geojson",
    "rivers": "https://raw.githubusercontent.com/nvkelso/natural-earth-vector/master/geojson/ne_50m_rivers_lake_centerlines.geojson",
}

REGION_TILES = {
    "antika": {"lon_min": 12.0, "lon_max": 54.0, "lat_min": 8.0, "lat_max": 44.0, "center_lat": 26.8, "center_lon": 30.8},
    "rim": {"lon_min": -4.0, "lon_max": 30.0, "lat_min": 26.0, "lat_max": 56.0, "center_lat": 41.9, "center_lon": 12.5},
    "stredovek": {"lon_min": -4.0, "lon_max": 32.0, "lat_min": 36.0, "lat_max": 64.0, "center_lat": 50.1, "center_lon": 14.4},
    "objavy": {"lon_min": -94.0, "lon_max": -54.0, "lat_min": 4.0, "lat_max": 34.0, "center_lat": 18.5, "center_lon": -72.3},
    "prohibicia": {"lon_min": -108.0, "lon_max": -68.0, "lat_min": 26.0, "lat_max": 56.0, "center_lat": 41.9, "center_lon": -87.6},
}

MOUNTAIN_RANGES = [
    (0.75, [(-4.0, 43.0), (0.0, 42.7), (3.1, 42.4)]),
    (0.96, [(5.5, 44.0), (7.6, 45.9), (10.4, 46.6), (13.2, 47.0), (16.0, 47.6)]),
    (0.66, [(8.6, 44.4), (11.5, 43.2), (13.8, 41.9), (15.9, 39.3)]),
    (0.76, [(17.0, 49.2), (20.4, 49.2), (24.0, 48.1), (26.0, 46.5), (24.8, 45.2), (22.3, 45.1)]),
    (0.64, [(14.6, 45.8), (18.2, 43.9), (20.8, 42.5), (22.8, 41.5), (22.1, 38.8)]),
    (0.78, [(-8.2, 31.0), (-3.0, 32.9), (2.0, 34.9), (7.2, 36.2)]),
    (0.86, [(36.0, 6.4), (38.8, 9.6), (39.4, 12.2), (38.5, 15.0)]),
    (0.72, [(29.2, 36.8), (33.6, 37.2), (38.5, 38.6), (42.8, 39.2)]),
    (0.94, [(39.2, 43.8), (43.0, 42.7), (46.8, 41.4), (49.2, 40.6)]),
    (0.80, [(44.2, 36.4), (48.0, 33.8), (52.0, 30.8), (56.2, 27.6)]),
    (0.92, [(-132.0, 57.2), (-124.0, 53.0), (-117.5, 49.5), (-113.0, 45.2), (-109.5, 41.2), (-106.2, 36.8)]),
    (0.60, [(-84.4, 34.8), (-80.5, 37.2), (-76.5, 40.8), (-71.6, 44.5)]),
]

DESERT_BELTS = [
    (12.0, 23.0, 26.0, 8.5, 0.96),
    (46.0, 23.5, 11.5, 7.5, 0.94),
    (55.5, 32.0, 6.5, 4.5, 0.80),
    (-112.0, 31.5, 7.5, 5.5, 0.80),
]

FOREST_BELTS = [
    (14.0, 50.2, 13.0, 5.2, 0.84),
    (19.0, 61.5, 14.0, 5.8, 0.84),
    (-84.0, 38.0, 13.0, 7.5, 0.82),
    (-102.0, 56.0, 24.0, 6.5, 0.78),
]


def load_geojson(key: str) -> dict:
    CACHE_DIR.mkdir(parents=True, exist_ok=True)
    cache_path = CACHE_DIR / f"ne_50m_{key}.geojson"
    if not cache_path.exists():
        req = urllib.request.urlopen(NE_URLS[key], timeout=45)
        cache_path.write_bytes(req.read())
    return json.loads(cache_path.read_text(encoding="utf-8"))


def tile_px(lon: float, lat: float, b: dict, w: int, h: int) -> tuple[float, float]:
    u = (lon - b["lon_min"]) / (b["lon_max"] - b["lon_min"])
    v = (b["lat_max"] - lat) / (b["lat_max"] - b["lat_min"])
    return (u * w, v * h)


def bbox_intersects(coords_list: list, b: dict, pad: float = 4.0) -> bool:
    for pt in coords_list:
        if (
            b["lon_min"] - pad <= pt[0] <= b["lon_max"] + pad
            and b["lat_min"] - pad <= pt[1] <= b["lat_max"] + pad
        ):
            return True
    return False


def draw_poly_tile(draw: ImageDraw.ImageDraw, rings: list, fill_val: int, b: dict, w: int, h: int) -> None:
    if not rings or not bbox_intersects(rings[0], b, pad=22.0):
        return
    outer = [tile_px(pt[0], pt[1], b, w, h) for pt in rings[0]]
    if len(outer) >= 3:
        draw.polygon(outer, fill=fill_val)
    for hole in rings[1:]:
        pts = [tile_px(pt[0], pt[1], b, w, h) for pt in hole]
        if len(pts) >= 3:
            draw.polygon(pts, fill=0)


def chamfer_dist_tile(binary_mask: np.ndarray, max_dist: float) -> np.ndarray:
    src = binary_mask.astype(np.float32)
    inf = max_dist + 4.0
    dist = np.where(src > 0.5, 0.0, inf).astype(np.float32)
    steps = int(math.ceil(max_dist)) + 1
    d2 = 1.4142135
    for _ in range(steps):
        up = np.pad(dist[:-1, :], ((1, 0), (0, 0)), constant_values=inf)
        dn = np.pad(dist[1:, :], ((0, 1), (0, 0)), constant_values=inf)
        lt = np.pad(dist[:, :-1], ((0, 0), (1, 0)), constant_values=inf)
        rt = np.pad(dist[:, 1:], ((0, 0), (0, 1)), constant_values=inf)
        ul = np.pad(up[:, :-1], ((0, 0), (1, 0)), constant_values=inf)
        ur = np.pad(up[:, 1:], ((0, 0), (0, 1)), constant_values=inf)
        dl = np.pad(dn[:, :-1], ((0, 0), (1, 0)), constant_values=inf)
        dr = np.pad(dn[:, 1:], ((0, 0), (0, 1)), constant_values=inf)
        m4 = np.minimum(np.minimum(up, dn), np.minimum(lt, rt)) + 1.0
        m8 = np.minimum(np.minimum(ul, ur), np.minimum(dl, dr)) + d2
        new_dist = np.minimum(dist, np.minimum(m4, m8))
        if np.array_equal(new_dist, dist):
            break
        dist = new_dist
    return np.clip(dist, 0.0, max_dist)


def build_region_tile(era_id: str, b: dict, land_geo: dict, lakes_geo: dict, rivers_geo: dict) -> dict:
    sw, sh = TILE_W * SS, TILE_H * SS
    land_img = Image.new("L", (sw, sh), 0)
    l_draw = ImageDraw.Draw(land_img)
    for feat in land_geo.get("features", []):
        geom = feat.get("geometry") or {}
        gt = geom.get("type", "")
        coords = geom.get("coordinates") or []
        if gt == "Polygon":
            draw_poly_tile(l_draw, coords, 255, b, sw, sh)
        elif gt == "MultiPolygon":
            for poly in coords:
                draw_poly_tile(l_draw, poly, 255, b, sw, sh)

    lake_img = Image.new("L", (sw, sh), 0)
    k_draw = ImageDraw.Draw(lake_img)
    for feat in lakes_geo.get("features", []):
        props = feat.get("properties") or {}
        if int(props.get("scalerank", 5) or 5) > 6:
            continue
        geom = feat.get("geometry") or {}
        gt = geom.get("type", "")
        coords = geom.get("coordinates") or []
        if gt == "Polygon":
            draw_poly_tile(k_draw, coords, 255, b, sw, sh)
        elif gt == "MultiPolygon":
            for poly in coords:
                draw_poly_tile(k_draw, poly, 255, b, sw, sh)

    land_hi = (np.asarray(land_img, dtype=np.float32) > 127).astype(np.float32)
    lake_hi = (np.asarray(lake_img, dtype=np.float32) > 127).astype(np.float32)
    net_hi = np.clip(land_hi - lake_hi, 0.0, 1.0)
    land_cov = net_hi.reshape(TILE_H, SS, TILE_W, SS).mean(axis=(1, 3))
    land_bin = (land_cov >= 0.5).astype(np.float32)

    ocean_dist = chamfer_dist_tile(land_bin, max_dist=96.0)
    interior_dist = chamfer_dist_tile(1.0 - land_bin, max_dist=64.0)
    signed_dist = interior_dist - ocean_dist
    signed_dist = np.where((ocean_dist <= 1.2) & (interior_dist <= 1.2), (land_cov - 0.5) * 1.4, signed_dist)
    sd_clamp = np.clip(signed_dist, -12.0, 12.0)
    sd_u8 = np.clip((sd_clamp + 12.0) / 24.0 * 255.0, 0, 255).astype(np.uint8)
    sd_blur = np.asarray(Image.fromarray(sd_u8, "L").filter(ImageFilter.GaussianBlur(radius=0.75)), dtype=np.float32)
    sdf_norm = np.clip(0.5 + ((sd_blur / 255.0) * 24.0 - 12.0) / 10.0, 0.0, 1.0)

    # Coordinate grids for regional biome synthesis
    lon_vec = np.linspace(b["lon_min"], b["lon_max"], TILE_W, dtype=np.float32)[None, :]
    lat_vec = np.linspace(b["lat_max"], b["lat_min"], TILE_H, dtype=np.float32)[:, None]
    abs_lat = np.abs(lat_vec)

    rng = np.random.default_rng(abs(hash(era_id)) % (2**31))
    noise = rng.normal(0.0, 1.0, (TILE_H, TILE_W)).astype(np.float32)
    n_img = Image.fromarray(np.clip((noise * 0.25 + 0.5) * 255.0, 0, 255).astype(np.uint8), "L")
    fbm_m = (
        np.asarray(n_img.filter(ImageFilter.GaussianBlur(radius=24.0)), dtype=np.float32) * 0.55
        + np.asarray(n_img.filter(ImageFilter.GaussianBlur(radius=7.5)), dtype=np.float32) * 0.30
        + np.asarray(n_img.filter(ImageFilter.GaussianBlur(radius=2.2)), dtype=np.float32) * 0.15
    ) / 255.0
    fbm_d = (
        np.asarray(n_img.filter(ImageFilter.GaussianBlur(radius=5.5)), dtype=np.float32) * 0.65
        + np.asarray(n_img.filter(ImageFilter.GaussianBlur(radius=1.8)), dtype=np.float32) * 0.35
    ) / 255.0

    # Geographic desert & woodland belts
    desert = np.zeros((TILE_H, TILE_W), dtype=np.float32)
    for dlon, dlat, rx, ry, st_val in DESERT_BELTS:
        g = np.exp(-(((lon_vec - dlon) / rx) ** 2 + ((lat_vec - dlat) / ry) ** 2)) * st_val
        desert = np.maximum(desert, g)
    desert = np.clip(desert * (0.76 + 0.24 * fbm_m), 0.0, 1.0)

    forest = np.zeros((TILE_H, TILE_W), dtype=np.float32)
    for flon, flat, rx, ry, st_val in FOREST_BELTS:
        g = np.exp(-(((lon_vec - flon) / rx) ** 2 + ((lat_vec - flat) / ry) ** 2)) * st_val
        forest = np.maximum(forest, g)
    forest = np.clip(forest * (0.74 + 0.26 * fbm_m), 0.0, 1.0)

    # Mountain spines
    hill_img = Image.new("L", (TILE_W, TILE_H), 0)
    ridge_img = Image.new("L", (TILE_W, TILE_H), 0)
    h_draw = ImageDraw.Draw(hill_img)
    r_draw = ImageDraw.Draw(ridge_img)
    for w_m, spine in MOUNTAIN_RANGES:
        pts = [tile_px(pt[0], pt[1], b, TILE_W, TILE_H) for pt in spine]
        h_draw.line(pts, fill=int(min(220, 175 * w_m)), width=int(48 + 18 * w_m), joint="curve")
        r_draw.line(pts, fill=int(min(255, 250 * w_m)), width=int(10 + 6 * w_m), joint="curve")
    hill_arr = np.asarray(hill_img.filter(ImageFilter.GaussianBlur(radius=18.0)), dtype=np.float32) / 255.0
    ridge_arr = np.asarray(ridge_img.filter(ImageFilter.GaussianBlur(radius=5.0)), dtype=np.float32) / 255.0
    mtn_relief = np.clip((hill_arr * 0.42 + ridge_arr * 0.78) * (0.78 + 0.44 * fbm_d), 0.0, 1.0) * land_cov

    # Palette matching generate_globe_cartography.py
    col_abyss = np.array([13.0, 36.0, 62.0], dtype=np.float32) / 255.0
    col_pelagic = np.array([23.0, 65.0, 98.0], dtype=np.float32) / 255.0
    col_shelf = np.array([37.0, 106.0, 130.0], dtype=np.float32) / 255.0
    col_shallow = np.array([67.0, 158.0, 162.0], dtype=np.float32) / 255.0
    col_reef = np.array([93.0, 184.0, 178.0], dtype=np.float32) / 255.0
    col_coast_meadow = np.array([182.0, 184.0, 128.0], dtype=np.float32) / 255.0
    col_plain = np.array([154.0, 168.0, 102.0], dtype=np.float32) / 255.0
    col_fertile = np.array([124.0, 150.0, 82.0], dtype=np.float32) / 255.0
    col_woodland = np.array([72.0, 114.0, 66.0], dtype=np.float32) / 255.0
    col_desert_gold = np.array([218.0, 178.0, 104.0], dtype=np.float32) / 255.0
    col_desert_terra = np.array([196.0, 140.0, 80.0], dtype=np.float32) / 255.0
    col_highland = np.array([138.0, 114.0, 74.0], dtype=np.float32) / 255.0
    col_mtn_slate = np.array([116.0, 88.0, 64.0], dtype=np.float32) / 255.0
    col_snow = np.array([242.0, 236.0, 224.0], dtype=np.float32) / 255.0

    shelf = np.exp(-ocean_dist / 26.0).astype(np.float32)
    near_reef = np.exp(-ocean_dist / 8.5)
    warm_sea = np.exp(-((abs_lat - 18.0) / 26.0) ** 2)
    abyss_t = np.clip((ocean_dist - 28.0) / 68.0, 0.0, 1.0)
    oc = col_pelagic * (1.0 - shelf[..., None]) + col_shelf * shelf[..., None]
    oc = oc * (1.0 - abyss_t[..., None] * 0.78) + col_abyss * (abyss_t[..., None] * 0.78)
    reef_c = col_shallow * (1.0 - warm_sea[..., None] * 0.55) + col_reef * (warm_sea[..., None] * 0.55)
    oc = oc * (1.0 - near_reef[..., None] * 0.78) + reef_c * (near_reef[..., None] * 0.78)

    inland_t = np.clip(interior_dist / 42.0, 0.0, 1.0)
    temperate = np.exp(-((abs_lat - 46.0) / 18.0) ** 2)
    lc = col_coast_meadow * (1.0 - inland_t[..., None] * 0.65) + col_plain * (inland_t[..., None] * 0.65)
    lc = lc * (1.0 - temperate[..., None] * 0.42) + col_fertile * (temperate[..., None] * 0.42)

    f_eff = forest * (1.0 - desert * 0.75) * (1.0 - ridge_arr * 0.6)
    lc = lc * (1.0 - f_eff[..., None] * 0.85) + col_woodland * (f_eff[..., None] * 0.85)

    d_col = col_desert_gold * (1.0 - fbm_d[..., None] * 0.45) + col_desert_terra * (fbm_d[..., None] * 0.45)
    d_eff = desert * (1.0 - mtn_relief * 0.30)
    lc = lc * (1.0 - d_eff[..., None] * 0.88) + d_col * (d_eff[..., None] * 0.88)

    lc = lc * (1.0 - hill_arr[..., None] * 0.38) + col_highland * (hill_arr[..., None] * 0.38)
    lc = lc * (1.0 - mtn_relief[..., None] * 0.70) + col_mtn_slate * (mtn_relief[..., None] * 0.70)
    crest_t = np.clip((ridge_arr - 0.56) / 0.36, 0.0, 1.0)
    lc = lc * (1.0 - crest_t[..., None] * 0.70) + col_snow * (crest_t[..., None] * 0.70)
    lc += (fbm_d[..., None] - 0.5) * 0.075

    is_land_blend = np.where(ocean_dist <= 3.0, np.clip(1.0 - (ocean_dist - 0.8) / 2.6, 0.0, 1.0), 0.0)
    hard_mask = np.maximum(land_cov, is_land_blend * 0.96)
    rgb_f = oc * (1.0 - hard_mask[..., None]) + lc * hard_mask[..., None]
    canvas = Image.fromarray(np.clip(rgb_f * 255.0, 0, 255).astype(np.uint8), "RGB").convert("RGBA")

    # High-res Natural Earth 50m rivers + lush green riparian floodplains (Nile, Danube, Mississippi)
    rb_layer = Image.new("RGBA", (TILE_W, TILE_H), (0, 0, 0, 0))
    rc_layer = Image.new("RGBA", (TILE_W, TILE_H), (0, 0, 0, 0))
    rb_d = ImageDraw.Draw(rb_layer)
    rc_d = ImageDraw.Draw(rc_layer)
    for feat in rivers_geo.get("features", []):
        props = feat.get("properties") or {}
        sr = int(props.get("scalerank", 7) or 7)
        if sr > 7:
            continue
        w_core = 4 if sr <= 2 else (3 if sr <= 4 else 2)
        w_bank = w_core + 8
        geom = feat.get("geometry") or {}
        gt = geom.get("type", "")
        coords = geom.get("coordinates") or []
        lines = [coords] if gt == "LineString" else (coords if gt == "MultiLineString" else [])
        for line in lines:
            if not bbox_intersects(line, b, pad=8.0):
                continue
            pts = [tile_px(pt[0], pt[1], b, TILE_W, TILE_H) for pt in line]
            if len(pts) >= 2:
                rb_d.line(pts, fill=(80, 138, 62, 155), width=w_bank)
                rc_d.line(pts, fill=(42, 120, 150, 235), width=w_core)

    rb_r, rb_g, rb_b, rb_a = rb_layer.split()
    rb_a_f = np.asarray(rb_a, dtype=np.float32) * land_cov
    canvas = Image.alpha_composite(canvas, Image.merge("RGBA", (rb_r, rb_g, rb_b, Image.fromarray(np.clip(rb_a_f, 0, 255).astype(np.uint8), "L"))))

    rc_r, rc_g, rc_b, rc_a = rc_layer.split()
    rc_a_f = (np.asarray(rc_a, dtype=np.float32) / 255.0) * land_cov
    canvas = Image.alpha_composite(canvas, Image.merge("RGBA", (rc_r, rc_g, rc_b, Image.fromarray(np.clip(rc_a_f * 255.0, 0, 255).astype(np.uint8), "L"))))

    albedo_path = OUT_DIR / f"tile_{era_id}_albedo.png"
    mask_path = OUT_DIR / f"tile_{era_id}_mask.png"
    canvas.convert("RGB").save(albedo_path, optimize=True)

    elev_val = np.clip((interior_dist / 64.0) * 0.22 + hill_arr * 0.24 + mtn_relief * 0.84, 0.0, 1.0) * land_cov
    moisture_val = np.clip(forest * 0.72 + rc_a_f * 0.85, 0.0, 1.0) * land_cov

    mask_rgba = np.empty((TILE_H, TILE_W, 4), dtype=np.uint8)
    mask_rgba[..., 0] = np.clip(sdf_norm * 255.0, 0, 255).astype(np.uint8)
    mask_rgba[..., 1] = np.clip(elev_val * 255.0, 0, 255).astype(np.uint8)
    mask_rgba[..., 2] = np.clip(shelf * 255.0, 0, 255).astype(np.uint8)
    mask_rgba[..., 3] = np.clip(1.0 + moisture_val * 254.0, 1, 255).astype(np.uint8)
    Image.fromarray(mask_rgba, "RGBA").save(mask_path, optimize=True)

    print(f"[planet_lod] Built {era_id:10s} -> {albedo_path.name} ({albedo_path.stat().st_size // 1024} KB)")
    return {
        "era_id": era_id,
        "lon_min": b["lon_min"],
        "lon_max": b["lon_max"],
        "lat_min": b["lat_min"],
        "lat_max": b["lat_max"],
        "center_lat": b["center_lat"],
        "center_lon": b["center_lon"],
        "albedo_path": f"res://assets/maps/planet_lod/tile_{era_id}_albedo.png",
        "mask_path": f"res://assets/maps/planet_lod/tile_{era_id}_mask.png",
    }


def main() -> int:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    land_geo = load_geojson("land")
    lakes_geo = load_geojson("lakes")
    rivers_geo = load_geojson("rivers")
    manifest = {"version": 1, "tile_size": [TILE_W, TILE_H], "tiles": {}}
    for era_id, bounds in REGION_TILES.items():
        manifest["tiles"][era_id] = build_region_tile(era_id, bounds, land_geo, lakes_geo, rivers_geo)
    (OUT_DIR / "lod_manifest.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    print(f"[planet_lod] Wrote {OUT_DIR / 'lod_manifest.json'}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
