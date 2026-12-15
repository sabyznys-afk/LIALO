#!/usr/bin/env python3
"""Generate high-resolution (4096x2048) colorful Woodcut Renaissance cartography for LIALO's 3D Globe.

Outputs (4096x2048 equirectangular matching GeographicLocator.lat_lon_to_vec3):
  - assets/maps/globe_woodcut_albedo.png  (RGB rich illustrated geography, bilinear coast bleed to prevent halos)
  - assets/maps/globe_woodcut_mask.png    (RGBA: R=SDF coastline (0.5=edge), G=elevation, B=ocean_shelf, A=moisture+river)
  - assets/maps/globe_woodcut_normal.png  (RGB tangent-space relief normal map, antimeridian-seamless)

Uses Natural Earth 50m vector land, lakes, and rivers cached under tools/.cache_ne/.
Rasterizes land & lakes at 2x supersampling (8192x4096) for sub-pixel boundary precision,
computes antimeridian-wrapping distance fields for SDF borders + 5-tier bathymetry, and renders
geographically coherent mountain ranges, hills, woodlands, deserts, plains, lakes, rivers,
and coastal reefs without any pseudo-text.
"""

from __future__ import annotations

import json
import math
import sys
import urllib.request
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parent))
from geo_stylized_warp import unwarp_lon_lat_np, warp_lon_lat, wrap_180

W = 4096
H = 2048
SS = 2  # 2x supersampled coast rasterization (8192x4096)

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


def clamp_val(v: float, lo: float, hi: float) -> float:
    return max(lo, min(hi, v))


def load_geojson(key: str) -> dict:
    CACHE_DIR.mkdir(parents=True, exist_ok=True)
    cache_path = CACHE_DIR / f"ne_50m_{key}.geojson"
    if not cache_path.exists():
        url = NE_URLS[key]
        print(f"[cartography] Downloading {url} ...")
        req = urllib.request.urlopen(url, timeout=45)
        cache_path.write_bytes(req.read())
    return json.loads(cache_path.read_text(encoding="utf-8"))


def lon_lat_to_px(lon: float, lat: float, w: int = W, h: int = H) -> tuple[float, float]:
    return (((lon + 180.0) / 360.0) * w, ((90.0 - lat) / 180.0) * h)


def _subdivide_geo_pts(pts: list, step_deg: float = 1.0, closed: bool = False) -> list[tuple[float, float]]:
    if not pts:
        return []
    out: list[tuple[float, float]] = [(float(pts[0][0]), float(pts[0][1]))]
    n = len(pts)
    limit = n if closed else n - 1
    for i in range(limit):
        x0, y0 = float(pts[i][0]), float(pts[i][1])
        nxt = pts[(i + 1) % n]
        x1, y1 = float(nxt[0]), float(nxt[1])
        dx = x1 - x0
        dy = y1 - y0
        span = max(abs(dx), abs(dy))
        if span > step_deg and span < 180.0:
            segs = max(2, int(math.ceil(span / step_deg)))
            for s in range(1, segs):
                t = float(s) / float(segs)
                out.append((x0 + dx * t, y0 + dy * t))
        if i + 1 < n:
            out.append((x1, y1))
    return out


def _warp_ring_unwrapped(coords: list, step_deg: float = 1.0, closed: bool = True) -> list[tuple[float, float]]:
    """Subdivide in geo space, warp via geo_stylized_warp, and unwrap w_lon across +/-180."""
    sub = _subdivide_geo_pts(coords, step_deg=step_deg, closed=closed)
    if not sub:
        return []
    w_pts = [warp_lon_lat(lon, lat) for lon, lat in sub]
    unwrapped: list[tuple[float, float]] = [(w_pts[0][0], w_pts[0][1])]
    for i in range(1, len(w_pts)):
        prev_u = unwrapped[-1][0]
        step = wrap_180(w_pts[i][0] - w_pts[i - 1][0])
        unwrapped.append((prev_u + step, w_pts[i][1]))
    return unwrapped


def _antimeridian_shifts(unwrapped_pts: list[tuple[float, float]]) -> list[float]:
    if not unwrapped_pts:
        return [0.0]
    xs = [p[0] for p in unwrapped_pts]
    min_x, max_x = min(xs), max(xs)
    shifts: list[float] = []
    for sh in (-360.0, 0.0, 360.0):
        if max_x + sh >= -180.0 and min_x + sh <= 180.0:
            shifts.append(sh)
    return shifts if shifts else [0.0]


def _draw_polygon_rings(draw: ImageDraw.ImageDraw, rings: list, fill_val: int, w: int, h: int) -> None:
    if not rings:
        return
    outer_u = _warp_ring_unwrapped(rings[0], step_deg=1.0, closed=True)
    if len(outer_u) < 3:
        return
    for sh in _antimeridian_shifts(outer_u):
        outer_px = [lon_lat_to_px(lon + sh, lat, w, h) for lon, lat in outer_u]
        draw.polygon(outer_px, fill=fill_val)
    for hole in rings[1:]:
        hole_u = _warp_ring_unwrapped(hole, step_deg=1.0, closed=True)
        if len(hole_u) < 3:
            continue
        for sh in _antimeridian_shifts(hole_u):
            pts_px = [lon_lat_to_px(lon + sh, lat, w, h) for lon, lat in hole_u]
            draw.polygon(pts_px, fill=0)


def rasterize_land_and_lakes(land_geo: dict, lakes_geo: dict) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    """Rasterize at 2x resolution (8192x4096) and downsample for exact sub-pixel SDF & coverage."""
    sw, sh = W * SS, H * SS
    land_img = Image.new("L", (sw, sh), 0)
    land_draw = ImageDraw.Draw(land_img)
    for feat in land_geo.get("features", []):
        geom = feat.get("geometry") or {}
        gtype = geom.get("type", "")
        coords = geom.get("coordinates") or []
        if gtype == "Polygon":
            _draw_polygon_rings(land_draw, coords, 255, sw, sh)
        elif gtype == "MultiPolygon":
            for poly in coords:
                _draw_polygon_rings(land_draw, poly, 255, sw, sh)

    lake_img = Image.new("L", (sw, sh), 0)
    lake_draw = ImageDraw.Draw(lake_img)
    for feat in lakes_geo.get("features", []):
        props = feat.get("properties") or {}
        scalerank = int(props.get("scalerank", 5) or 5)
        if scalerank > 4:
            continue
        geom = feat.get("geometry") or {}
        gtype = geom.get("type", "")
        coords = geom.get("coordinates") or []
        if gtype == "Polygon":
            _draw_polygon_rings(lake_draw, coords, 255, sw, sh)
        elif gtype == "MultiPolygon":
            for poly in coords:
                _draw_polygon_rings(lake_draw, poly, 255, sw, sh)

    land_hi = (np.asarray(land_img, dtype=np.float32) > 127).astype(np.float32)
    lake_hi = (np.asarray(lake_img, dtype=np.float32) > 127).astype(np.float32)
    net_hi = np.clip(land_hi - lake_hi, 0.0, 1.0)

    # 2x2 box filter downsampling gives exact 0.0..1.0 sub-pixel land coverage on 4096x2048
    land_cov = net_hi.reshape(H, SS, W, SS).mean(axis=(1, 3))
    lake_cov = lake_hi.reshape(H, SS, W, SS).mean(axis=(1, 3))
    del land_img, lake_img, land_hi, lake_hi, net_hi
    land_bin = (land_cov >= 0.5).astype(np.float32)
    return land_cov, land_bin, lake_cov


def chamfer_distance_px(binary_mask: np.ndarray, max_dist: float) -> np.ndarray:
    """Antimeridian-wrapping 8-connected chamfer distance field in pixel units."""
    src = binary_mask.astype(np.float32)
    inf = max_dist + 4.0
    dist = np.where(src > 0.5, 0.0, inf).astype(np.float32)
    steps = int(math.ceil(max_dist)) + 1
    d2 = 1.4142135
    for _ in range(steps):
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
        m4 = np.minimum(np.minimum(up, dn), np.minimum(lt, rt)) + 1.0
        m8 = np.minimum(np.minimum(ul, ur), np.minimum(dl, dr)) + d2
        new_dist = np.minimum(dist, np.minimum(m4, m8))
        if np.array_equal(new_dist, dist):
            break
        dist = new_dist
    return np.clip(dist, 0.0, max_dist)


def generate_fbm_2d(seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    noise = rng.normal(0.0, 1.0, (H, W)).astype(np.float32)
    base_img = Image.fromarray(np.clip((noise * 0.25 + 0.5) * 255.0, 0, 255).astype(np.uint8), "L")
    c1 = np.asarray(base_img.filter(ImageFilter.GaussianBlur(radius=34.0)), dtype=np.float32) / 255.0
    c2 = np.asarray(base_img.filter(ImageFilter.GaussianBlur(radius=11.0)), dtype=np.float32) / 255.0
    c3 = np.asarray(base_img.filter(ImageFilter.GaussianBlur(radius=3.2)), dtype=np.float32) / 255.0
    fbm = c1 * 0.50 + c2 * 0.34 + c3 * 0.16
    lo, hi = float(np.percentile(fbm, 3)), float(np.percentile(fbm, 97))
    return np.clip((fbm - lo) / max(1e-5, hi - lo), 0.0, 1.0)


def paint_gaussian_regions(regions: list[tuple[float, float, float, float, float, float]]) -> np.ndarray:
    """Paint geographically localized ellipses: (lon, lat, rx_deg, ry_deg, strength, blur_px)."""
    img = Image.new("L", (W, H), 0)
    draw = ImageDraw.Draw(img)
    for lon, lat, rx_d, ry_d, strength, _ in regions:
        cx, cy = lon_lat_to_px(lon, lat)
        rx = (rx_d / 360.0) * W
        ry = (ry_d / 180.0) * H
        val = int(clamp_val(strength * 255.0, 0, 255))
        draw.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=val)
    arr = np.asarray(img.filter(ImageFilter.GaussianBlur(radius=34.0)), dtype=np.float32) / 255.0
    return np.clip(arr * 1.25, 0.0, 1.0)


def build_mountain_relief(land_cov: np.ndarray, fbm_detail: np.ndarray) -> tuple[np.ndarray, np.ndarray, np.ndarray, Image.Image]:
    """Build coherent major mountain ranges, hills/plateaus, and woodcut silhouettes."""
    hill_img = Image.new("L", (W, H), 0)
    foothill_img = Image.new("L", (W, H), 0)
    ridge_img = Image.new("L", (W, H), 0)
    h_draw = ImageDraw.Draw(hill_img)
    f_draw = ImageDraw.Draw(foothill_img)
    r_draw = ImageDraw.Draw(ridge_img)

    mole_layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    m_draw = ImageDraw.Draw(mole_layer)

    ranges: list[tuple[float, list[tuple[float, float]]]] = [
        # Europe & Mediterranean
        (0.75, [(-4.0, 43.0), (0.0, 42.7), (3.1, 42.4)]),                                       # Pyrenees & Cantabria
        (0.96, [(5.5, 44.0), (7.6, 45.9), (10.4, 46.6), (13.2, 47.0), (16.0, 47.6)]),            # Alps
        (0.66, [(8.6, 44.4), (11.5, 43.2), (13.8, 41.9), (15.9, 39.3)]),                         # Apennines
        (0.76, [(17.0, 49.2), (20.4, 49.2), (24.0, 48.1), (26.0, 46.5), (24.8, 45.2), (22.3, 45.1)]),  # Carpathians
        (0.64, [(14.6, 45.8), (18.2, 43.9), (20.8, 42.5), (22.8, 41.5), (22.1, 38.8)]),          # Dinarics & Pindus
        (0.62, [(-5.4, 56.4), (-4.0, 57.5), (1.0, 59.0)]),                                       # Scottish Highlands trace
        (0.72, [(5.8, 60.1), (8.8, 62.2), (13.2, 65.0), (17.2, 67.6), (21.5, 69.5)]),            # Scandinavian Mts
        (0.66, [(58.4, 51.4), (59.2, 57.5), (59.8, 62.5), (64.2, 67.2)]),                        # Urals
        # Africa & Middle East
        (0.78, [(-8.2, 31.0), (-3.0, 32.9), (2.0, 34.9), (7.2, 36.2)]),                          # Atlas
        (0.86, [(36.0, 6.4), (38.8, 9.6), (39.4, 12.2), (38.5, 15.0)]),                          # Ethiopian Highlands
        (0.60, [(27.6, -31.2), (29.4, -28.6), (30.6, -24.8)]),                                   # Drakensberg
        (0.72, [(29.2, 36.8), (33.6, 37.2), (38.5, 38.6), (42.8, 39.2)]),                        # Taurus / Anatolia
        (0.94, [(39.2, 43.8), (43.0, 42.7), (46.8, 41.4), (49.2, 40.6)]),                        # Caucasus
        (0.80, [(44.2, 36.4), (48.0, 33.8), (52.0, 30.8), (56.2, 27.6)]),                        # Zagros
        (0.74, [(49.5, 36.8), (52.5, 35.9), (56.5, 36.8)]),                                      # Alborz
        # Asia
        (1.00, [(71.5, 35.6), (75.5, 34.4), (79.5, 31.6), (84.0, 29.0), (88.5, 27.8), (94.8, 28.8)]),  # Himalayas
        (0.98, [(73.0, 36.2), (76.2, 35.6), (78.5, 34.8)]),                                      # Karakoram
        (0.92, [(72.5, 36.8), (78.5, 36.3), (85.0, 35.8), (92.0, 35.6), (98.0, 33.8), (102.5, 30.8)]),  # Tibetan / Kunlun
        (0.88, [(68.0, 35.2), (73.5, 37.8), (79.5, 41.6), (87.0, 43.2)]),                        # Hindu Kush & Tian Shan
        (0.76, [(84.0, 48.2), (91.5, 49.2), (98.5, 50.6), (106.5, 51.6)]),                       # Altai
        (0.58, [(75.2, 14.0), (76.4, 11.0), (77.4, 8.8)]),                                       # Western Ghats
        # Americas & Oceania
        (0.86, [(-154.0, 62.6), (-145.0, 62.8), (-136.0, 59.5)]),                                # Alaska Range
        (0.92, [(-132.0, 57.2), (-124.0, 53.0), (-117.5, 49.5), (-113.0, 45.2), (-109.5, 41.2), (-106.2, 36.8)]),  # Rockies
        (0.74, [(-122.0, 41.6), (-119.5, 37.8), (-117.8, 34.6)]),                                # Cascades / Sierra Nevada
        (0.78, [(-107.8, 29.5), (-104.2, 24.5), (-100.5, 20.6), (-96.4, 17.3)]),                  # Sierra Madre
        (0.60, [(-84.4, 34.8), (-80.5, 37.2), (-76.5, 40.8), (-71.6, 44.5)]),                     # Appalachians
        (0.98, [(-75.8, 6.8), (-78.2, -1.8), (-75.2, -9.8), (-71.0, -16.2), (-68.2, -22.5), (-69.8, -32.0), (-71.6, -42.5), (-72.8, -51.0)]),  # Andes
        (0.62, [(151.6, -28.0), (150.2, -33.2), (148.2, -36.5)]),                                # Great Dividing Range
        (0.68, [(172.0, -42.2), (170.0, -43.8), (168.0, -45.2)]),                                # Southern Alps (NZ)
    ]

    # Broad upland plateaus & hilly regions (Tibetan Plateau, Iberian Meseta, Bohemia/Bavaria, Anatolia, Brazil)
    plateaus = [
        [(80.0, 32.0), (88.0, 32.0), (95.0, 31.5), (95.0, 35.5), (84.0, 36.0)],  # Tibet
        [(12.5, 49.0), (16.5, 49.0), (17.5, 50.6), (13.0, 50.6)],               # Bohemian Uplands
        [(-6.0, 39.5), (-2.0, 40.5), (-2.5, 42.0), (-6.0, 41.5)],               # Iberia Meseta
        [(-50.0, -14.0), (-43.0, -16.0), (-44.0, -22.0), (-49.0, -21.0)],       # Brazilian Highlands
    ]
    for pl in plateaus:
        pl_w = _warp_ring_unwrapped(pl, step_deg=1.0, closed=True)
        for sh in _antimeridian_shifts(pl_w):
            ppts = [lon_lat_to_px(lon + sh, lat) for lon, lat in pl_w]
            h_draw.polygon(ppts, fill=145)

    rng = np.random.default_rng(1492)
    for weight, spine in ranges:
        spine_w = _warp_ring_unwrapped(spine, step_deg=1.0, closed=False)
        pts = [lon_lat_to_px(lon, lat) for lon, lat in spine_w]
        h_draw.line(pts, fill=int(clamp_val(155 * weight, 70, 200)), width=int(54 + 22 * weight), joint="curve")
        f_draw.line(pts, fill=int(clamp_val(185 * weight, 85, 225)), width=int(32 + 14 * weight), joint="curve")
        r_draw.line(pts, fill=int(clamp_val(252 * weight, 140, 255)), width=int(9 + 5 * weight), joint="curve")

        # Draw crisp woodcut mountain ridge illustrations along spines
        for idx in range(len(pts) - 1):
            p0, p1 = pts[idx], pts[idx + 1]
            seg_len = math.hypot(p1[0] - p0[0], p1[1] - p0[1])
            step_px = 10.5 if weight >= 0.80 else 13.0
            count = max(3, int(seg_len / step_px))
            for k in range(count):
                t = (k + 0.5) / float(count)
                mx = p0[0] + (p1[0] - p0[0]) * t + float(rng.uniform(-4.5, 4.5))
                my = p0[1] + (p1[1] - p0[1]) * t + float(rng.uniform(-3.0, 3.0))
                mw = float(rng.uniform(5.2, 8.4) * (0.76 + 0.36 * weight))
                mh = float(rng.uniform(5.0, 8.8) * (0.70 + 0.48 * weight))
                lit_col = (242, 232, 212, 185) if weight >= 0.86 else (228, 208, 168, 168)
                shd_col = (108, 76, 48, 190) if weight >= 0.86 else (118, 86, 52, 175)
                m_draw.polygon([(mx - mw, my + 2.0), (mx, my - mh), (mx + 0.4, my + 2.0)], fill=lit_col)
                m_draw.polygon([(mx, my - mh), (mx + mw, my + 2.0), (mx + 0.4, my + 2.0)], fill=shd_col)
                m_draw.line([(mx - mw, my + 2.0), (mx, my - mh), (mx + mw, my + 2.0)], fill=(34, 22, 14, 175), width=1)

    hill_arr = np.asarray(hill_img.filter(ImageFilter.GaussianBlur(radius=22.0)), dtype=np.float32) / 255.0
    foot_arr = np.asarray(foothill_img.filter(ImageFilter.GaussianBlur(radius=14.0)), dtype=np.float32) / 255.0
    ridge_arr = np.asarray(ridge_img.filter(ImageFilter.GaussianBlur(radius=4.8)), dtype=np.float32) / 255.0
    mod = 0.76 + 0.48 * np.clip(fbm_detail, 0.0, 1.0)
    combined_mtn = np.clip((hill_arr * 0.30 + foot_arr * 0.45 + ridge_arr * 0.78) * mod, 0.0, 1.0) * land_cov
    return combined_mtn, ridge_arr * land_cov, hill_arr * land_cov, mole_layer


def build_normal_map(height_field: np.ndarray, strength: float = 8.2) -> Image.Image:
    """Compute antimeridian-seamless tangent-space normal map from topographic height."""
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
    rgb = np.stack([(nx / norm) * 0.5 + 0.5, (ny / norm) * 0.5 + 0.5, (nz / norm) * 0.5 + 0.5], axis=-1)
    return Image.fromarray(np.clip(rgb * 255.0, 0, 255).astype(np.uint8), "RGB")


def draw_compass_rose(draw: ImageDraw.ImageDraw, lon: float, lat: float, radius_px: float) -> None:
    w_lon, w_lat = warp_lon_lat(lon, lat)
    cx, cy = lon_lat_to_px(w_lon, w_lat)
    gold_soft = (218, 178, 98, 118)
    gold_line = (196, 158, 84, 72)
    ink_faint = (36, 26, 16, 92)
    for k in range(16):
        ang = k * (math.pi / 8.0)
        span = radius_px * (5.6 if k % 2 == 0 else 3.4)
        draw.line([(cx, cy), (cx + math.cos(ang) * span, cy + math.sin(ang) * span)], fill=gold_line, width=1)
    draw.ellipse([cx - radius_px, cy - radius_px, cx + radius_px, cy + radius_px], outline=gold_soft, width=2)
    r_in = radius_px * 0.78
    draw.ellipse([cx - r_in, cy - r_in, cx + r_in, cy + r_in], outline=ink_faint, width=1)
    for k in range(8):
        ang = k * (math.pi / 4.0)
        len_k = radius_px * (0.98 if k % 2 == 0 else 0.68)
        px, py = cx + math.cos(ang) * len_k, cy + math.sin(ang) * len_k
        lx, ly = cx + math.cos(ang - 0.22) * (radius_px * 0.22), cy + math.sin(ang - 0.22) * (radius_px * 0.22)
        rx, ry = cx + math.cos(ang + 0.22) * (radius_px * 0.22), cy + math.sin(ang + 0.22) * (radius_px * 0.22)
        draw.polygon([(cx, cy), (lx, ly), (px, py)], fill=(222, 182, 102, 134))
        draw.polygon([(cx, cy), (px, py), (rx, ry)], fill=(64, 46, 26, 116))


def main() -> int:
    land_geo = load_geojson("land")
    lakes_geo = load_geojson("lakes")
    rivers_geo = load_geojson("rivers")

    print("[cartography] Rasterizing 8192x4096 supersampled Natural Earth 50m land & lakes ...")
    land_cov, land_bin, lake_cov = rasterize_land_and_lakes(land_geo, lakes_geo)

    for eid, (lat, lon, expect_land) in ERA_MARKERS.items():
        w_lon, w_lat = warp_lon_lat(lon, lat)
        px, py = lon_lat_to_px(w_lon, w_lat)
        ix = int(round(px)) % W
        iy = max(0, min(H - 1, int(round(py))))
        patch = land_bin[max(0, iy - 3):min(H, iy + 4), max(0, ix - 3):min(W, ix + 4)]
        val = float(np.max(patch))
        print(f"  marker {eid:10s} ({lat:6.2f}, {lon:7.2f}) -> warp=({w_lat:6.2f}, {w_lon:7.2f}) px=({ix:4d},{iy:4d}) land_max={val:.1f}")
        if expect_land and val < 0.5:
            print(f"[ERROR] Destination {eid} did not land on landmass!", file=sys.stderr)
            return 2

    print("[cartography] Computing antimeridian-wrapping SDF coastlines & bathymetry ...")
    ocean_dist_full = chamfer_distance_px(land_bin, max_dist=112.0)
    interior_dist_full = chamfer_distance_px(1.0 - land_bin, max_dist=72.0)

    # Signed Distance Field (R channel): smooth subpixel coastline iso-contour at 0.5 across +-6 px
    signed_dist = interior_dist_full - ocean_dist_full
    signed_dist = np.where((ocean_dist_full <= 1.2) & (interior_dist_full <= 1.2), (land_cov - 0.5) * 1.4, signed_dist)
    # Apply wrap-safe Gaussian filter on clamped narrow band to eliminate 4-neighbor chamfer lattice corners
    sd_clamp = np.clip(signed_dist, -12.0, 12.0)
    sd_u8 = np.clip((sd_clamp + 12.0) / 24.0 * 255.0, 0, 255).astype(np.uint8)
    sd_pad = np.concatenate([sd_u8[:, -8:], sd_u8, sd_u8[:, :8]], axis=1)
    sd_blur = np.asarray(Image.fromarray(sd_pad, "L").filter(ImageFilter.GaussianBlur(radius=0.85)), dtype=np.float32)[:, 8:-8]
    signed_smooth = (sd_blur / 255.0) * 24.0 - 12.0
    sdf_norm = np.clip(0.5 + signed_smooth / 10.0, 0.0, 1.0)

    fbm_macro = generate_fbm_2d(1537)
    fbm_detail = generate_fbm_2d(1618)

    print("[cartography] Painting coherent geographic deserts, woodlands & mountain relief ...")
    # Localized real-world desert belts evaluated in real geo space, then inverse-warped to globe pixels
    desert_geo = paint_gaussian_regions([
        (12.0, 23.0, 26.0, 8.5, 0.96, 34.0),     # Sahara
        (46.0, 23.5, 11.5, 7.5, 0.94, 34.0),     # Arabian Desert
        (55.5, 32.0, 6.5, 4.5, 0.80, 34.0),      # Iranian Kavir/Lut
        (63.0, 41.5, 9.0, 5.0, 0.78, 34.0),      # Kyzylkum / Karakum
        (71.5, 27.0, 4.5, 4.0, 0.80, 34.0),      # Thar Desert
        (84.0, 39.5, 9.5, 3.8, 0.85, 34.0),      # Taklamakan
        (103.0, 42.5, 11.5, 4.8, 0.82, 34.0),    # Gobi Desert
        (-112.0, 31.5, 7.5, 5.5, 0.80, 34.0),    # Sonora / Mojave
        (-69.5, -24.0, 2.8, 6.5, 0.86, 34.0),    # Atacama
        (18.5, -23.5, 5.5, 5.5, 0.84, 34.0),     # Namib / Kalahari
        (132.0, -24.5, 14.5, 7.2, 0.90, 34.0),   # Australian Outback
    ])

    # Localized dense tropical rainforests & temperate woodlands evaluated in real geo space
    forest_geo = paint_gaussian_regions([
        (-62.0, -4.5, 15.5, 9.5, 0.96, 34.0),    # Amazon Basin
        (21.5, 0.5, 10.5, 6.8, 0.92, 34.0),      # Congo Basin
        (104.0, 12.0, 11.0, 9.5, 0.88, 34.0),    # SE Asia
        (114.0, 0.5, 14.0, 6.5, 0.88, 34.0),     # Maritime Borneo/Sumatra
        (14.0, 50.2, 13.0, 5.2, 0.82, 34.0),     # Central European / Bohemian Forest
        (19.0, 61.5, 14.0, 5.8, 0.84, 34.0),     # Scandinavia / Fennoscandia
        (68.0, 61.0, 46.0, 7.5, 0.80, 34.0),     # Siberian Taiga West-Central
        (118.0, 59.0, 24.0, 7.0, 0.78, 34.0),    # Siberian Taiga East
        (-84.0, 38.0, 13.0, 7.5, 0.80, 34.0),    # Eastern N. America Woodlands
        (-102.0, 56.0, 24.0, 6.5, 0.78, 34.0),   # Canadian Boreal Forest
        (-124.5, 48.0, 4.8, 7.5, 0.84, 34.0),    # Pacific Northwest Temperates
        (78.5, 19.0, 7.5, 6.0, 0.70, 34.0),      # Indian Deccan / Monsoon Forests
        (114.0, 28.0, 9.5, 6.5, 0.76, 34.0),     # South China
    ])

    desert_mask = np.empty((H, W), dtype=np.float32)
    forest_mask = np.empty((H, W), dtype=np.float32)
    w_lon_1d = np.linspace(-180.0, 180.0, W, endpoint=False, dtype=np.float64) + 180.0 / W
    w_lat_1d = np.linspace(90.0, -90.0, H, endpoint=False, dtype=np.float64) - 90.0 / H
    geo_lat_1d = np.empty(H, dtype=np.float32)
    for y0 in range(0, H, 256):
        y1 = min(H, y0 + 256)
        w_lon_s, w_lat_s = np.meshgrid(w_lon_1d, w_lat_1d[y0:y1])
        geo_lon_s, geo_lat_s = unwarp_lon_lat_np(w_lon_s, w_lat_s)
        geo_lat_1d[y0:y1] = geo_lat_s[:, 0].astype(np.float32)

        gx = np.mod(((geo_lon_s + 180.0) / 360.0) * W - 0.5, float(W))
        gy = np.clip(((90.0 - geo_lat_s) / 180.0) * H - 0.5, 0.0, float(H - 1))
        x0 = np.floor(gx).astype(np.int32)
        y0_i = np.floor(gy).astype(np.int32)
        fx = (gx - x0).astype(np.float32)
        fy = (gy - y0_i).astype(np.float32)
        x0w = x0 % W
        x1w = (x0 + 1) % W
        y0c = np.clip(y0_i, 0, H - 1)
        y1c = np.clip(y0_i + 1, 0, H - 1)

        d00 = desert_geo[y0c, x0w]
        d10 = desert_geo[y0c, x1w]
        d01 = desert_geo[y1c, x0w]
        d11 = desert_geo[y1c, x1w]
        desert_mask[y0:y1] = (d00 * (1.0 - fx) + d10 * fx) * (1.0 - fy) + (d01 * (1.0 - fx) + d11 * fx) * fy

        f00 = forest_geo[y0c, x0w]
        f10 = forest_geo[y0c, x1w]
        f01 = forest_geo[y1c, x0w]
        f11 = forest_geo[y1c, x1w]
        forest_mask[y0:y1] = (f00 * (1.0 - fx) + f10 * fx) * (1.0 - fy) + (f01 * (1.0 - fx) + f11 * fx) * fy

    del desert_geo, forest_geo
    desert_mask *= (0.72 + 0.28 * fbm_macro)
    forest_mask *= (0.70 + 0.30 * fbm_macro)

    mtn_relief, ridge_core, hill_core, mole_layer = build_mountain_relief(land_cov, fbm_detail)

    lat_grid = geo_lat_1d[:, None]
    abs_lat = np.abs(lat_grid)

    col_abyss = np.array([13.0, 36.0, 62.0], dtype=np.float32) / 255.0
    col_pelagic = np.array([23.0, 65.0, 98.0], dtype=np.float32) / 255.0
    col_shelf = np.array([37.0, 106.0, 130.0], dtype=np.float32) / 255.0
    col_shallow = np.array([67.0, 158.0, 162.0], dtype=np.float32) / 255.0
    col_reef = np.array([93.0, 184.0, 178.0], dtype=np.float32) / 255.0
    col_ripple = np.array([12.0, 26.0, 42.0], dtype=np.float32) / 255.0

    col_coast_meadow = np.array([182.0, 184.0, 128.0], dtype=np.float32) / 255.0
    col_plain = np.array([154.0, 168.0, 102.0], dtype=np.float32) / 255.0
    col_fertile = np.array([124.0, 150.0, 82.0], dtype=np.float32) / 255.0
    col_woodland = np.array([72.0, 114.0, 66.0], dtype=np.float32) / 255.0
    col_rainforest = np.array([54.0, 104.0, 56.0], dtype=np.float32) / 255.0
    col_desert_gold = np.array([218.0, 178.0, 104.0], dtype=np.float32) / 255.0
    col_desert_terra = np.array([196.0, 140.0, 80.0], dtype=np.float32) / 255.0
    col_highland = np.array([138.0, 114.0, 74.0], dtype=np.float32) / 255.0
    col_mtn_slate = np.array([116.0, 88.0, 64.0], dtype=np.float32) / 255.0
    col_snow = np.array([242.0, 236.0, 224.0], dtype=np.float32) / 255.0

    # Strip-based color assembly keeps peak RAM low on 4096x2048
    base_u8 = np.empty((H, W, 3), dtype=np.uint8)
    shelf_full = np.exp(-ocean_dist_full / 24.0).astype(np.float32)
    strip_h = 256
    for y0 in range(0, H, strip_h):
        y1 = min(H, y0 + strip_h)
        od = ocean_dist_full[y0:y1]
        idist = interior_dist_full[y0:y1]
        alat = abs_lat[y0:y1]
        fbm_m = fbm_macro[y0:y1]
        fbm_d = fbm_detail[y0:y1]
        sh = shelf_full[y0:y1]
        lcov = land_cov[y0:y1]

        near_reef = np.exp(-od / 7.5)
        warm_sea = np.exp(-((alat - 18.0) / 26.0) ** 2)
        abyss_t = np.clip((od - 28.0) / 76.0, 0.0, 1.0)
        basin_mod = (fbm_m - 0.5) * 0.24

        oc = col_pelagic * (1.0 - sh[..., None]) + col_shelf * sh[..., None]
        oc = oc * (1.0 - abyss_t[..., None] * 0.78) + col_abyss * (abyss_t[..., None] * 0.78)
        reef_c = col_shallow * (1.0 - warm_sea[..., None] * 0.55) + col_reef * (warm_sea[..., None] * 0.55)
        oc = oc * (1.0 - near_reef[..., None] * 0.78) + reef_c * (near_reef[..., None] * 0.78)
        oc += basin_mod[..., None] * np.array([0.05, 0.08, 0.10], dtype=np.float32) * (1.0 - near_reef[..., None])

        wave_band = np.where((od > 2.2) & (od < 34.0), 1.0, 0.0).astype(np.float32)
        ripple = np.power(np.maximum(0.0, np.cos((od - 2.4) * (math.pi / 4.2))), 6.0)
        ripple_ink = ripple * np.exp(-od / 18.0) * wave_band * 0.44
        oc = oc * (1.0 - ripple_ink[..., None]) + col_ripple * ripple_ink[..., None]

        inland_t = np.clip(idist / 48.0, 0.0, 1.0)
        temperate_lat = np.exp(-((alat - 46.0) / 18.0) ** 2)
        lc = col_coast_meadow * (1.0 - inland_t[..., None] * 0.65) + col_plain * (inland_t[..., None] * 0.65)
        lc = lc * (1.0 - temperate_lat[..., None] * 0.42) + col_fertile * (temperate_lat[..., None] * 0.42)

        trop_w = np.exp(-((alat - 2.0) / 19.0) ** 2)
        f_col = col_woodland * (1.0 - trop_w[..., None] * 0.65) + col_rainforest * (trop_w[..., None] * 0.65)
        forest_eff = forest_mask[y0:y1] * (1.0 - desert_mask[y0:y1] * 0.75) * (1.0 - ridge_core[y0:y1] * 0.6)
        lc = lc * (1.0 - forest_eff[..., None] * 0.85) + f_col * (forest_eff[..., None] * 0.85)

        d_col = col_desert_gold * (1.0 - fbm_d[..., None] * 0.45) + col_desert_terra * (fbm_d[..., None] * 0.45)
        desert_eff = desert_mask[y0:y1] * (1.0 - mtn_relief[y0:y1] * 0.30)
        lc = lc * (1.0 - desert_eff[..., None] * 0.88) + d_col * (desert_eff[..., None] * 0.88)

        lc = lc * (1.0 - hill_core[y0:y1][..., None] * 0.38) + col_highland * (hill_core[y0:y1][..., None] * 0.38)
        lc = lc * (1.0 - mtn_relief[y0:y1][..., None] * 0.70) + col_mtn_slate * (mtn_relief[y0:y1][..., None] * 0.70)
        crest_t = np.clip((ridge_core[y0:y1] - 0.56) / 0.36, 0.0, 1.0)
        lc = lc * (1.0 - crest_t[..., None] * 0.72) + col_snow * (crest_t[..., None] * 0.72)

        polar_t = np.clip((alat - 65.5) / 10.5, 0.0, 1.0)
        lc = lc * (1.0 - polar_t[..., None] * 0.88) + col_snow * (polar_t[..., None] * 0.88)
        lc += (fbm_d[..., None] - 0.5) * 0.075

        is_land_blend = np.where(od <= 3.0, np.clip(1.0 - (od - 0.8) / 2.6, 0.0, 1.0), 0.0)
        hard_mask = np.maximum(lcov, is_land_blend * 0.96)
        strip_rgb = oc * (1.0 - hard_mask[..., None]) + lc * hard_mask[..., None]
        base_u8[y0:y1] = np.clip(strip_rgb * 255.0, 0, 255).astype(np.uint8)

    del fbm_macro, fbm_detail, desert_mask, ridge_core
    canvas = Image.fromarray(base_u8, "RGB").convert("RGBA")
    del base_u8

    # Woodcut mountain silhouettes strictly on land (low-RAM uint8 alpha mask)
    r_m, g_m, b_m, a_m = mole_layer.split()
    a_m_u8 = np.clip((np.asarray(a_m, dtype=np.float32) * land_cov), 0, 255).astype(np.uint8)
    canvas = Image.alpha_composite(canvas, Image.merge("RGBA", (r_m, g_m, b_m, Image.fromarray(a_m_u8, "L"))))
    del mole_layer, r_m, g_m, b_m, a_m, a_m_u8

    # Crisp Natural Earth 50m rivers with green fertile riverbanks & luminous cerulean water
    river_bank_layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    river_core_layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    rb_draw = ImageDraw.Draw(river_bank_layer)
    rc_draw = ImageDraw.Draw(river_core_layer)
    for feat in rivers_geo.get("features", []):
        props = feat.get("properties") or {}
        sr = int(props.get("scalerank", 6) or 6)
        if sr > 6:
            continue
        w_core = 3 if sr <= 2 else (2 if sr <= 4 else 1)
        w_bank = w_core + 4
        geom = feat.get("geometry") or {}
        gtype = geom.get("type", "")
        coords = geom.get("coordinates") or []
        lines = [coords] if gtype == "LineString" else (coords if gtype == "MultiLineString" else [])
        for line in lines:
            line_w = _warp_ring_unwrapped(line, step_deg=1.0, closed=False)
            if len(line_w) < 2:
                continue
            for sh in _antimeridian_shifts(line_w):
                pts = [lon_lat_to_px(lon + sh, lat) for lon, lat in line_w]
                rb_draw.line(pts, fill=(84, 134, 68, 128), width=w_bank)
                rc_draw.line(pts, fill=(44, 118, 146, 225), width=w_core)

    rb_r, rb_g, rb_b, rb_a = river_bank_layer.split()
    rb_a_u8 = np.clip((np.asarray(rb_a, dtype=np.float32) * land_cov), 0, 255).astype(np.uint8)
    canvas = Image.alpha_composite(canvas, Image.merge("RGBA", (rb_r, rb_g, rb_b, Image.fromarray(rb_a_u8, "L"))))
    del river_bank_layer, rb_r, rb_g, rb_b, rb_a, rb_a_u8

    rc_r, rc_g, rc_b, rc_a = river_core_layer.split()
    rc_a_f32 = (np.asarray(rc_a, dtype=np.float32) / 255.0) * land_cov
    canvas = Image.alpha_composite(canvas, Image.merge("RGBA", (rc_r, rc_g, rc_b, Image.fromarray(np.clip(rc_a_f32 * 255.0, 0, 255).astype(np.uint8), "L"))))
    del river_core_layer, rc_r, rc_g, rc_b, rc_a

    # Oceanic portolan compass roses strictly over open ocean
    ocean_overlay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    o_draw = ImageDraw.Draw(ocean_overlay)
    draw_compass_rose(o_draw, -24.0, -20.0, 68.0)
    draw_compass_rose(o_draw, 76.0, -22.0, 64.0)
    draw_compass_rose(o_draw, -142.0, -6.0, 72.0)
    o_r, o_g, o_b, o_a = ocean_overlay.split()
    ocean_mask = np.clip(1.0 - np.clip(land_cov + lake_cov, 0.0, 1.0), 0.0, 1.0) * np.where(ocean_dist_full > 6.0, 1.0, 0.0)
    o_a_u8 = np.clip(np.asarray(o_a, dtype=np.float32) * ocean_mask, 0, 255).astype(np.uint8)
    canvas = Image.alpha_composite(canvas, Image.merge("RGBA", (o_r, o_g, o_b, Image.fromarray(o_a_u8, "L"))))
    del ocean_overlay, o_r, o_g, o_b, o_a, o_a_u8, ocean_mask

    OUT_ALBEDO.parent.mkdir(parents=True, exist_ok=True)
    canvas.convert("RGB").save(OUT_ALBEDO, optimize=True)
    del canvas

    # Elevation field combining continental plateau + hills + mountain ranges
    elev_val = np.clip((interior_dist_full / 72.0) * 0.22 + hill_core * 0.22 + mtn_relief * 0.85, 0.0, 1.0) * land_cov
    moisture_val = np.clip(forest_mask * 0.72 + rc_a_f32 * 0.8, 0.0, 1.0) * land_cov

    # RGBA Mask: R = SDF coastline (0.5 edge), G = elevation, B = bathymetry shelf, A = moisture/rivers
    mask_rgba = np.empty((H, W, 4), dtype=np.uint8)
    mask_rgba[..., 0] = np.clip(sdf_norm * 255.0, 0, 255).astype(np.uint8)
    mask_rgba[..., 1] = np.clip(elev_val * 255.0, 0, 255).astype(np.uint8)
    mask_rgba[..., 2] = np.clip(shelf_full * 255.0, 0, 255).astype(np.uint8)
    mask_rgba[..., 3] = np.clip(1.0 + moisture_val * 254.0, 1, 255).astype(np.uint8)
    Image.fromarray(mask_rgba, "RGBA").save(OUT_MASK, optimize=True)
    del mask_rgba, sdf_norm, shelf_full, moisture_val, forest_mask, rc_a_f32

    # Topographic tangent-space normal map (softly smoothed continental shelf + sharp relief)
    smooth_land = np.asarray(Image.fromarray((land_cov * 255.0).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(radius=2.2)), dtype=np.float32) / 255.0
    height_for_normal = smooth_land * 0.14 + elev_val * 0.86
    normal_img = build_normal_map(height_for_normal, strength=8.2)
    normal_img.save(OUT_NORMAL, optimize=True)

    print(f"[cartography] Wrote {OUT_ALBEDO} ({OUT_ALBEDO.stat().st_size // 1024} KB, {W}x{H})")
    print(f"[cartography] Wrote {OUT_MASK} ({OUT_MASK.stat().st_size // 1024} KB, RGBA SDF)")
    print(f"[cartography] Wrote {OUT_NORMAL} ({OUT_NORMAL.stat().st_size // 1024} KB, {W}x{H})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
