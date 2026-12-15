#!/usr/bin/env python3
"""Build real Natural Earth 1:50m GIS country-picking LUT, catalog, and 6 Regional LOD terrain tiles.

Generates into assets/maps/planet_lod/:
  - country_id_lut.png      (2048x1024 RGBA: R=id%256, G=id//256, B=border mask, A=255)
  - countries_catalog.json  (countries_by_id, iso_to_id, centroids, bboxes, era_id mapping)
  - tile_<id>_albedo.png    (6x 1024x1024 RGB Woodcut Renaissance high-detail terrain tiles)
  - tile_<id>_elev.png      (6x 1024x1024 L 8-bit normalized regional elevation tiles)
  - planet_lod_manifest.json

Uses Public Domain Natural Earth 1:50m vector datasets cached in tools/.cache_ne/.
"""

from __future__ import annotations

import json
import math
import sys
import urllib.error
import urllib.request
import zlib
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parent))
from geo_stylized_warp import unwarp_lon_lat_np, warp_lon_lat, warp_lon_lat_np, wrap_180

ROOT = Path(__file__).resolve().parents[1]
CACHE_DIR = ROOT / "tools" / ".cache_ne"
OUT_DIR = ROOT / "assets" / "maps" / "planet_lod"

LUT_W = 4096
LUT_H = 2048
TILE_SIZE = 1024
TILE_SS = 2

NE_LICENSE = "Natural Earth 1:50m (Public Domain)"
NE_SOURCE_URLS = {
    "land": "https://raw.githubusercontent.com/nvkelso/natural-earth-vector/master/geojson/ne_50m_land.geojson",
    "lakes": "https://raw.githubusercontent.com/nvkelso/natural-earth-vector/master/geojson/ne_50m_lakes.geojson",
    "rivers": "https://raw.githubusercontent.com/nvkelso/natural-earth-vector/master/geojson/ne_50m_rivers_lake_centerlines.geojson",
    "countries": "https://raw.githubusercontent.com/nvkelso/natural-earth-vector/master/geojson/ne_50m_admin_0_countries.geojson",
}

CACHE_FILENAMES = {
    "land": "ne_50m_land.geojson",
    "lakes": "ne_50m_lakes.geojson",
    "rivers": "ne_50m_rivers.geojson",
    "countries": "ne_50m_admin_0_countries.geojson",
}

ERA_BY_ISO = {
    "EGY": "antika",
    "ITA": "rim",
    "CZE": "stredovek",
    "HTI": "objavy",
    "JAM": "objavy",
    "CUB": "objavy",
    "BHS": "objavy",
    "USA": "prohibicia",
    "UKR": "prehistoric_placeholder",
}

LOD_TILES = [
    {
        "id": "egypt_nile",
        "lon_min": 22.0,
        "lat_min": 20.0,
        "lon_max": 38.0,
        "lat_max": 34.0,
        "center_lat": 27.0,
        "center_lon": 30.0,
        "era_id": "antika",
    },
    {
        "id": "italy_rome",
        "lon_min": 5.0,
        "lat_min": 36.0,
        "lon_max": 21.0,
        "lat_max": 48.0,
        "center_lat": 42.0,
        "center_lon": 13.0,
        "era_id": "rim",
    },
    {
        "id": "bohemia_alps",
        "lon_min": 6.0,
        "lat_min": 44.0,
        "lon_max": 24.0,
        "lat_max": 54.0,
        "center_lat": 49.0,
        "center_lon": 15.0,
        "era_id": "stredovek",
    },
    {
        "id": "caribbean_sea",
        "lon_min": -86.0,
        "lat_min": 10.0,
        "lon_max": -62.0,
        "lat_max": 26.0,
        "center_lat": 18.0,
        "center_lon": -74.0,
        "era_id": "objavy",
    },
    {
        "id": "great_lakes_chicago",
        "lon_min": -98.0,
        "lat_min": 34.0,
        "lon_max": -72.0,
        "lat_max": 50.0,
        "center_lat": 42.0,
        "center_lon": -85.0,
        "era_id": "prohibicia",
    },
    {
        "id": "ukraine_steppe",
        "lon_min": 22.0,
        "lat_min": 44.0,
        "lon_max": 42.0,
        "lat_max": 54.0,
        "center_lat": 49.0,
        "center_lon": 32.0,
        "era_id": "prehistoric_placeholder",
    },
]


def clamp_val(v: float, lo: float, hi: float) -> float:
    return max(lo, min(hi, v))


def load_geojson(key: str) -> dict:
    CACHE_DIR.mkdir(parents=True, exist_ok=True)
    cache_path = CACHE_DIR / CACHE_FILENAMES[key]
    if not cache_path.exists():
        url = NE_SOURCE_URLS[key]
        print(f"[planet_gis] Downloading {url} -> {cache_path} ...")
        try:
            with urllib.request.urlopen(url, timeout=60) as resp:
                raw = resp.read()
        except (urllib.error.URLError, TimeoutError, OSError) as exc:
            raise RuntimeError(
                f"Failed to download Natural Earth dataset '{key}' from {url}: {exc}"
            ) from exc
        if len(raw) < 1024:
            raise RuntimeError(f"Downloaded dataset '{key}' from {url} is unexpectedly small ({len(raw)} bytes).")
        cache_path.write_bytes(raw)
    return json.loads(cache_path.read_text(encoding="utf-8"))


def global_lon_lat_to_px(lon: float, lat: float, w: int = LUT_W, h: int = LUT_H) -> tuple[float, float]:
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


def _antimeridian_shifts(unwrapped_pts: list[tuple[float, float]], min_lon: float = -180.0, max_lon: float = 180.0) -> list[float]:
    if not unwrapped_pts:
        return [0.0]
    xs = [p[0] for p in unwrapped_pts]
    min_x, max_x = min(xs), max(xs)
    shifts: list[float] = []
    for sh in (-360.0, 0.0, 360.0):
        if max_x + sh >= min_lon and min_x + sh <= max_lon:
            shifts.append(sh)
    return shifts if shifts else [0.0]


def _compute_warped_tile_bounds(tile_cfg: dict) -> dict:
    gx0 = float(tile_cfg["lon_min"])
    gy0 = float(tile_cfg["lat_min"])
    gx1 = float(tile_cfg["lon_max"])
    gy1 = float(tile_cfg["lat_max"])
    xs, ys = np.meshgrid(np.linspace(gx0, gx1, 49), np.linspace(gy0, gy1, 49))
    wx, wy = warp_lon_lat_np(xs, ys)
    wcx, wcy = warp_lon_lat(float(tile_cfg["center_lon"]), float(tile_cfg["center_lat"]))
    return {
        "id": tile_cfg["id"],
        "era_id": tile_cfg["era_id"],
        "lon_min": round(float(np.min(wx)), 4),
        "lat_min": round(float(np.min(wy)), 4),
        "lon_max": round(float(np.max(wx)), 4),
        "lat_max": round(float(np.max(wy)), 4),
        "center_lat": round(wcy, 4),
        "center_lon": round(wcx, 4),
        "geo_lon_min": gx0,
        "geo_lat_min": gy0,
        "geo_lon_max": gx1,
        "geo_lat_max": gy1,
        "geo_center_lat": float(tile_cfg["center_lat"]),
        "geo_center_lon": float(tile_cfg["center_lon"]),
    }


def tile_lon_lat_to_px(
    lon: float,
    lat: float,
    lon_min: float,
    lat_min: float,
    lon_max: float,
    lat_max: float,
    w: int,
    h: int,
) -> tuple[float, float]:
    u = (lon - lon_min) / (lon_max - lon_min)
    v = (lat_max - lat) / (lat_max - lat_min)
    return (u * w, v * h)


def _iter_feature_polygons(geom: dict) -> list[list[list[list[float]]]]:
    gtype = geom.get("type", "")
    coords = geom.get("coordinates") or []
    if gtype == "Polygon":
        return [coords] if coords else []
    if gtype == "MultiPolygon":
        return [p for p in coords if p]
    return []


def _ring_signed_area_and_centroid(ring: list[list[float]]) -> tuple[float, float, float]:
    """Return (abs_area, cx, cy) in lon/lat space using shoelace formula."""
    if len(ring) < 3:
        return (0.0, 0.0, 0.0)
    a = 0.0
    cx = 0.0
    cy = 0.0
    for i in range(len(ring)):
        x0, y0 = float(ring[i][0]), float(ring[i][1])
        x1, y1 = float(ring[(i + 1) % len(ring)][0]), float(ring[(i + 1) % len(ring)][1])
        cross = x0 * y1 - x1 * y0
        a += cross
        cx += (x0 + x1) * cross
        cy += (y0 + y1) * cross
    area = 0.5 * a
    if abs(area) < 1e-9:
        xs = [float(p[0]) for p in ring]
        ys = [float(p[1]) for p in ring]
        return (0.0, 0.5 * (min(xs) + max(xs)), 0.5 * (min(ys) + max(ys)))
    return (abs(area), cx / (6.0 * area), cy / (6.0 * area))


def _country_geometry_stats(geom: dict) -> tuple[float, float, float, list[float]]:
    """Compute (total_area, main_centroid_lon, main_centroid_lat, [lon_min, lat_min, lon_max, lat_max])."""
    polys = _iter_feature_polygons(geom)
    lon_min, lat_min = 180.0, 90.0
    lon_max, lat_max = -180.0, -90.0
    best_weight = -1.0
    best_cx, best_cy = 0.0, 0.0
    total_area = 0.0

    for poly in polys:
        outer = poly[0]
        if not outer:
            continue
        for pt in outer:
            x, y = float(pt[0]), float(pt[1])
            lon_min = min(lon_min, x)
            lon_max = max(lon_max, x)
            lat_min = min(lat_min, y)
            lat_max = max(lat_max, y)
        area, cx, cy = _ring_signed_area_and_centroid(outer)
        total_area += area
        # Weight by cos(lat) so polar regions do not distort main landmass selection
        weight = area * max(0.1, math.cos(math.radians(clamp_val(cy, -85.0, 85.0))))
        if weight > best_weight:
            best_weight = weight
            best_cx, best_cy = cx, cy

    if lon_min > lon_max:
        return (0.0, 0.0, 0.0, [0.0, 0.0, 0.0, 0.0])
    return (
        total_area,
        round(best_cx, 4),
        round(best_cy, 4),
        [round(lon_min, 4), round(lat_min, 4), round(lon_max, 4), round(lat_max, 4)],
    )


def _resolve_iso_codes(features: list[dict]) -> list[str]:
    """Resolve unique valid ISO-A3 code per Natural Earth country feature, handling -99 quirks."""
    primary_iso = {
        str(f.get("properties", {}).get("ISO_A3", "")).strip()
        for f in features
        if str(f.get("properties", {}).get("ISO_A3", "")).strip() not in ("", "-99")
    }
    used: set[str] = set()
    resolved: list[str] = []
    for feat in features:
        props = feat.get("properties") or {}
        iso_raw = str(props.get("ISO_A3") or "").strip()
        iso_eh = str(props.get("ISO_A3_EH") or "").strip()
        adm0 = str(props.get("ADM0_A3") or "").strip()

        code = ""
        if iso_raw and iso_raw != "-99":
            code = iso_raw
        elif iso_eh and iso_eh != "-99" and (iso_eh not in primary_iso or adm0 == iso_eh):
            code = iso_eh
        elif adm0 and adm0 != "-99":
            code = adm0
        else:
            code = str(props.get("SOV_A3") or "UNK").strip()

        if code in used and adm0 and adm0 not in used:
            code = adm0
        used.add(code)
        resolved.append(code)
    return resolved


def build_country_lut_and_catalog(countries_geo: dict) -> tuple[dict, np.ndarray]:
    """Rasterize 2048x1024 RGBA country ID LUT (with crisp border mask) and catalog JSON."""
    features = countries_geo.get("features") or []
    if not features:
        raise RuntimeError("ne_50m_admin_0_countries.geojson contains zero features.")

    iso_codes = _resolve_iso_codes(features)
    records = []
    for feat, iso_a3 in zip(features, iso_codes):
        props = feat.get("properties") or {}
        geom = feat.get("geometry") or {}
        area, clat_lon_x, clat_y, bbox = _country_geometry_stats(geom)
        w_clon, w_clat = warp_lon_lat(clat_lon_x, clat_y)
        records.append({
            "iso_a3": iso_a3,
            "name": str(props.get("NAME") or props.get("ADMIN") or iso_a3),
            "centroid_lon": clat_lon_x,
            "centroid_lat": clat_y,
            "warped_lon": round(w_clon, 4),
            "warped_lat": round(w_clat, 4),
            "bbox": bbox,
            "era_id": ERA_BY_ISO.get(iso_a3, ""),
            "area": area,
            "geom": geom,
        })

    # Sort deterministically by ISO code for stable IDs, but draw largest-area countries first
    # so small enclaves (San Marino, Vatican, Lesotho) are never overwritten.
    records.sort(key=lambda r: r["iso_a3"])
    for idx, rec in enumerate(records, start=1):
        rec["id"] = idx

    id_buf = np.zeros((LUT_H, LUT_W), dtype=np.int32)
    draw_order = sorted(records, key=lambda r: r["area"], reverse=True)

    for rec in draw_order:
        cid = rec["id"]
        polys = _iter_feature_polygons(rec["geom"])
        for poly in polys:
            outer_u = _warp_ring_unwrapped(poly[0], step_deg=1.0, closed=True)
            if len(outer_u) < 3:
                continue
            holes_u = [
                hu for hu in (_warp_ring_unwrapped(hole, step_deg=1.0, closed=True) for hole in poly[1:])
                if len(hu) >= 3
            ]
            for sh in _antimeridian_shifts(outer_u):
                outer_pts = [global_lon_lat_to_px(lon + sh, lat, LUT_W, LUT_H) for lon, lat in outer_u]
                xs = [p[0] for p in outer_pts]
                ys = [p[1] for p in outer_pts]
                x0 = max(0, int(math.floor(min(xs))) - 1)
                x1 = min(LUT_W, int(math.ceil(max(xs))) + 2)
                y0 = max(0, int(math.floor(min(ys))) - 1)
                y1 = min(LUT_H, int(math.ceil(max(ys))) + 2)
                if x1 <= x0 or y1 <= y0:
                    continue
                local_img = Image.new("L", (x1 - x0, y1 - y0), 0)
                local_draw = ImageDraw.Draw(local_img)
                local_draw.polygon([(px - x0, py - y0) for px, py in outer_pts], fill=255)
                for hole_u in holes_u:
                    for h_sh in _antimeridian_shifts(hole_u):
                        hpts = [
                            (px - x0, py - y0)
                            for px, py in (global_lon_lat_to_px(lon + h_sh, lat, LUT_W, LUT_H) for lon, lat in hole_u)
                        ]
                        if len(hpts) >= 3:
                            local_draw.polygon(hpts, fill=0)
                mask = np.asarray(local_img, dtype=np.uint8) > 0
                id_buf[y0:y1, x0:x1][mask] = cid

    # Crisp 2px inter-country land border mask (only where two different countries id > 0 meet)
    up = np.vstack([id_buf[:1, :], id_buf[:-1, :]])
    dn = np.vstack([id_buf[1:, :], id_buf[-1:, :]])
    lt = np.roll(id_buf, 1, axis=1)
    rt = np.roll(id_buf, -1, axis=1)

    is_land = id_buf > 0
    border = (
        (is_land & (up > 0) & (up != id_buf))
        | (is_land & (dn > 0) & (dn != id_buf))
        | (is_land & (lt > 0) & (lt != id_buf))
        | (is_land & (rt > 0) & (rt != id_buf))
    )
    border_u8 = np.where(border, 255, 0).astype(np.uint8)
    border_soft = Image.fromarray(border_u8, "L").filter(ImageFilter.GaussianBlur(radius=0.85))
    border_arr = np.clip(np.asarray(border_soft, dtype=np.float32) * 1.45, 0, 255).astype(np.uint8)
    near_land = is_land | (up > 0) | (dn > 0) | (lt > 0) | (rt > 0)
    border_arr = np.where(near_land, border_arr, 0).astype(np.uint8)

    lut_rgba = np.empty((LUT_H, LUT_W, 4), dtype=np.uint8)
    lut_rgba[..., 0] = (id_buf % 256).astype(np.uint8)
    lut_rgba[..., 1] = (id_buf // 256).astype(np.uint8)
    lut_rgba[..., 2] = border_arr
    lut_rgba[..., 3] = 255

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    lut_path = OUT_DIR / "country_id_lut.png"
    Image.fromarray(lut_rgba, "RGBA").save(lut_path, optimize=True)

    countries_by_id: dict[str, dict] = {}
    iso_to_id: dict[str, int] = {}
    for rec in records:
        cid = rec["id"]
        countries_by_id[str(cid)] = {
            "id": cid,
            "iso_a3": rec["iso_a3"],
            "name": rec["name"],
            "centroid_lat": rec["centroid_lat"],
            "centroid_lon": rec["centroid_lon"],
            "warped_lat": rec["warped_lat"],
            "warped_lon": rec["warped_lon"],
            "bbox": rec["bbox"],
            "era_id": rec["era_id"],
        }
        iso_to_id[rec["iso_a3"]] = cid

    catalog = {
        "source": "Natural Earth Admin 0 - Countries (1:50m)",
        "source_url": NE_SOURCE_URLS["countries"],
        "license": NE_LICENSE,
        "lut_width": LUT_W,
        "lut_height": LUT_H,
        "countries_by_id": countries_by_id,
        "iso_to_id": iso_to_id,
    }
    catalog_path = OUT_DIR / "countries_catalog.json"
    catalog_path.write_text(json.dumps(catalog, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

    uniq_ids = int(np.sum(np.unique(id_buf) > 0))
    print(f"[planet_gis] Wrote {lut_path} ({LUT_W}x{LUT_H}, {uniq_ids} rasterized country IDs, {lut_path.stat().st_size // 1024} KB)")
    print(f"[planet_gis] Wrote {catalog_path} ({len(countries_by_id)} entries)")
    return catalog, id_buf


def _ring_intersects_bbox(coords: list, lon_min: float, lat_min: float, lon_max: float, lat_max: float, pad: float = 2.5) -> bool:
    xs = [p[0] for p in coords]
    ys = [p[1] for p in coords]
    if not xs:
        return False
    return not (
        max(xs) < lon_min - pad
        or min(xs) > lon_max + pad
        or max(ys) < lat_min - pad
        or min(ys) > lat_max + pad
    )


def _chamfer_distance_nonwrapping(binary_mask: np.ndarray, max_dist: float) -> np.ndarray:
    """8-connected chamfer distance field on a regional tile without wrapping across tile edges."""
    src = binary_mask.astype(np.float32)
    inf = max_dist + 6.0
    dist = np.where(src > 0.5, 0.0, inf).astype(np.float32)
    steps = int(math.ceil(max_dist)) + 1
    d2 = 1.4142135
    h, w = dist.shape

    for _ in range(steps):
        up = np.empty_like(dist)
        up[0, :] = inf
        up[1:, :] = dist[:-1, :]

        dn = np.empty_like(dist)
        dn[-1, :] = inf
        dn[:-1, :] = dist[1:, :]

        lt = np.empty_like(dist)
        lt[:, 0] = inf
        lt[:, 1:] = dist[:, :-1]

        rt = np.empty_like(dist)
        rt[:, -1] = inf
        rt[:, :-1] = dist[:, 1:]

        ul = np.full((h, w), inf, dtype=np.float32)
        ul[1:, 1:] = dist[:-1, :-1]

        ur = np.full((h, w), inf, dtype=np.float32)
        ur[1:, :-1] = dist[:-1, 1:]

        dl = np.full((h, w), inf, dtype=np.float32)
        dl[:-1, 1:] = dist[1:, :-1]

        dr = np.full((h, w), inf, dtype=np.float32)
        dr[:-1, :-1] = dist[1:, 1:]

        m4 = np.minimum(np.minimum(up, dn), np.minimum(lt, rt)) + 1.0
        m8 = np.minimum(np.minimum(ul, ur), np.minimum(dl, dr)) + d2
        new_dist = np.minimum(dist, np.minimum(m4, m8))
        if np.array_equal(new_dist, dist):
            break
        dist = new_dist
    return np.clip(dist, 0.0, max_dist)


def _generate_regional_fbm_and_ridges(
    lon_grid: np.ndarray,
    lat_grid: np.ndarray,
    seed: int,
) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    """Deterministic multi-octave fBm + directional ridge relief in geographic degree space."""
    # Analytic multi-octave trigonometric/hash value noise + directional ridged octaves
    def _hash_noise(x: np.ndarray, y: np.ndarray, s: int) -> np.ndarray:
        ix = np.floor(x).astype(np.int64)
        iy = np.floor(y).astype(np.int64)
        fx = x - ix
        fy = y - iy
        ux = fx * fx * (3.0 - 2.0 * fx)
        uy = fy * fy * (3.0 - 2.0 * fy)

        def h2(gx: np.ndarray, gy: np.ndarray) -> np.ndarray:
            v = (gx * 374761393 + gy * 668265263 + s * 1442695041) & 0xFFFFFFFF
            v = ((v ^ (v >> 13)) * 1274126177) & 0xFFFFFFFF
            v = v ^ (v >> 16)
            return (v & 0xFFFFFF).astype(np.float32) / float(0xFFFFFF)

        n00 = h2(ix, iy)
        n10 = h2(ix + 1, iy)
        n01 = h2(ix, iy + 1)
        n11 = h2(ix + 1, iy + 1)
        nx0 = n00 * (1.0 - ux) + n10 * ux
        nx1 = n01 * (1.0 - ux) + n11 * ux
        return nx0 * (1.0 - uy) + nx1 * uy

    fbm_macro = np.zeros_like(lon_grid, dtype=np.float32)
    fbm_detail = np.zeros_like(lon_grid, dtype=np.float32)
    ridges = np.zeros_like(lon_grid, dtype=np.float32)

    # Macro octaves (degrees)
    amp = 0.52
    freq = 0.28
    for oct_i in range(4):
        fbm_macro += amp * _hash_noise(lon_grid * freq, lat_grid * freq, seed + oct_i * 31)
        freq *= 2.03
        amp *= 0.50

    # Fine detail octaves
    amp = 0.48
    freq = 1.65
    for oct_i in range(4):
        fbm_detail += amp * _hash_noise(lon_grid * freq, lat_grid * freq, seed + 200 + oct_i * 43)
        freq *= 2.07
        amp *= 0.52

    # Multi-directional ridge octaves (balanced aspect so ridges never look vertically stretched)
    angles = [0.42, -0.58, 1.08, -0.15]
    freqs = [0.55, 1.15, 2.35, 4.60]
    amps = [0.44, 0.28, 0.17, 0.11]
    for oct_i, (ang, fq, am) in enumerate(zip(angles, freqs, amps)):
        ca, sa = math.cos(ang), math.sin(ang)
        rx = (lon_grid * ca - lat_grid * sa) * fq * 1.12
        ry = (lon_grid * sa + lat_grid * ca) * fq * 0.88
        n = _hash_noise(rx, ry, seed + 500 + oct_i * 67)
        r = 1.0 - np.abs(2.0 * n - 1.0)
        ridges += am * np.power(np.clip(r, 0.0, 1.0), 1.55)

    def _norm(a: np.ndarray) -> np.ndarray:
        lo, hi = float(np.percentile(a, 2)), float(np.percentile(a, 98))
        return np.clip((a - lo) / max(1e-5, hi - lo), 0.0, 1.0)

    return _norm(fbm_macro), _norm(fbm_detail), _norm(ridges)


def _paint_deg_gaussians(
    lon_grid: np.ndarray,
    lat_grid: np.ndarray,
    blobs: list[tuple[float, float, float, float, float]],
) -> np.ndarray:
    """Evaluate smooth elliptical geographic biome fields: (lon, lat, rx_deg, ry_deg, strength)."""
    acc = np.zeros_like(lon_grid, dtype=np.float32)
    for clon, clat, rx, ry, strength in blobs:
        d2 = ((lon_grid - clon) / max(0.2, rx)) ** 2 + ((lat_grid - clat) / max(0.2, ry)) ** 2
        acc = np.maximum(acc, strength * np.exp(-1.15 * d2))
    return np.clip(acc, 0.0, 1.0)


def _regional_mountain_ranges() -> list[tuple[float, float, list[tuple[float, float]]]]:
    """Physical mountain spines: (weight, half_width_deg, [(lon, lat), ...])."""
    return [
        # Europe & Mediterranean (Italy, Bohemia/Alps, Ukraine)
        (0.98, 1.15, [(5.5, 44.0), (7.2, 45.8), (9.8, 46.5), (12.4, 46.7), (14.6, 47.2), (16.2, 47.6)]),  # Alps
        (0.84, 0.85, [(7.8, 46.2), (11.2, 46.8), (13.8, 46.4)]),  # High Alpine Pennine/Dolomite crest
        (0.70, 0.65, [(8.6, 44.4), (10.8, 43.8), (12.8, 42.5), (14.2, 41.6), (15.8, 39.6), (16.0, 38.2)]),  # Apennines
        (0.56, 0.55, [(13.5, 37.8), (15.0, 37.7)]),  # Sicily / Etna
        (0.52, 0.50, [(9.0, 42.2), (9.3, 40.0)]),    # Corsica / Sardinia spines
        (0.64, 0.72, [(12.2, 50.3), (13.6, 50.7), (15.6, 50.8), (17.2, 50.1)]),  # Ore & Giant Mts (Bohemian rim)
        (0.58, 0.68, [(12.7, 49.4), (13.6, 48.9), (14.4, 48.6)]),  # Sumava / Bohemian Forest
        (0.80, 0.95, [(18.4, 49.3), (20.2, 49.1), (22.6, 48.8), (24.5, 47.9), (26.0, 46.4), (24.8, 45.3), (22.4, 45.2)]),  # Carpathians + Tatras
        (0.64, 0.78, [(14.6, 45.6), (17.4, 44.1), (19.6, 42.8), (21.5, 41.6)]),  # Dinarics
        (0.62, 0.55, [(33.8, 44.5), (34.6, 44.8), (35.3, 45.0)]),  # Crimean Mountains
        # Egypt & Red Sea / Levant
        (0.68, 0.75, [(32.8, 28.5), (33.8, 26.5), (34.7, 24.4), (35.6, 22.0), (36.3, 20.2)]),  # Red Sea Hills
        (0.74, 0.65, [(33.4, 29.2), (34.0, 28.5), (34.5, 29.1)]),  # Sinai Massif (Mt Catherine)
        (0.60, 0.70, [(35.4, 32.8), (35.6, 31.2), (35.4, 29.8)]),  # Levant / Judea / Jordan Highlands
        # Caribbean
        (0.72, 0.45, [(-71.6, 19.2), (-70.8, 19.0), (-70.1, 18.6)]),  # Cordillera Central (Hispaniola)
        (0.58, 0.40, [(-77.4, 20.0), (-75.8, 20.1)]),                  # Sierra Maestra (Cuba)
        (0.54, 0.35, [(-77.6, 18.2), (-76.4, 18.1)]),                  # Blue Mountains (Jamaica)
        (0.74, 0.85, [(-85.6, 14.5), (-84.2, 11.2), (-83.0, 9.8)]),    # Central American Cordillera
        # North America (Great Lakes / Appalachians)
        (0.66, 1.35, [(-84.4, 34.8), (-82.0, 36.2), (-79.8, 38.0), (-77.8, 40.4), (-75.6, 42.4), (-74.0, 44.1)]),  # Appalachians & Adirondacks
        (0.46, 1.40, [(-89.0, 47.8), (-84.5, 48.8), (-78.0, 48.2), (-73.5, 47.0)]),  # Laurentian Shield hills
        (0.42, 0.90, [(-93.8, 37.2), (-91.5, 37.6)]),                  # Ozark rim
    ]


def _regional_plateaus() -> list[tuple[float, list[tuple[float, float]]]]:
    return [
        (0.32, [(12.8, 49.1), (16.4, 49.0), (17.1, 50.3), (13.3, 50.3)]),  # Bohemian Massif
        (0.28, [(8.5, 47.8), (12.0, 47.9), (12.5, 49.2), (9.0, 49.0)]),     # Bavarian / Swabian Plateau
        (0.26, [(24.0, 48.8), (28.5, 48.2), (30.0, 49.4), (25.0, 50.0)]),   # Podolian Upland
        (0.24, [(36.5, 47.8), (39.5, 47.9), (39.8, 49.0), (37.0, 48.8)]),   # Donets Ridge
        (0.28, [(25.0, 21.5), (27.5, 22.0), (27.0, 24.5), (24.5, 24.0)]),   # Gilf Kebir Plateau (SW Egypt)
        (0.22, [(-81.5, 38.0), (-78.5, 39.8), (-76.5, 41.5), (-79.5, 41.0)]),  # Allegheny Plateau
    ]


def build_regional_lod_tile(
    tile_cfg: dict,
    land_geo: dict,
    lakes_geo: dict,
    rivers_geo: dict,
    countries_geo: dict,
) -> None:
    wb = _compute_warped_tile_bounds(tile_cfg)
    tid = wb["id"]
    lon_min = wb["lon_min"]
    lat_min = wb["lat_min"]
    lon_max = wb["lon_max"]
    lat_max = wb["lat_max"]
    geo_lon_min = wb["geo_lon_min"]
    geo_lat_min = wb["geo_lat_min"]
    geo_lon_max = wb["geo_lon_max"]
    geo_lat_max = wb["geo_lat_max"]
    era_id = wb["era_id"]

    sw, sh = TILE_SIZE * TILE_SS, TILE_SIZE * TILE_SS
    px_per_deg_x = TILE_SIZE / (lon_max - lon_min)
    px_per_deg_y = TILE_SIZE / (lat_max - lat_min)
    geo_span = 0.5 * ((geo_lon_max - geo_lon_min) + (geo_lat_max - geo_lat_min))
    px_per_geo_deg = TILE_SIZE / max(1e-4, geo_span)

    # 1. Supersampled vector land & lakes (warped into tile's sphere-angle bounds)
    land_img = Image.new("L", (sw, sh), 0)
    land_draw = ImageDraw.Draw(land_img)
    for feat in land_geo.get("features", []):
        for poly in _iter_feature_polygons(feat.get("geometry") or {}):
            if not _ring_intersects_bbox(poly[0], geo_lon_min, geo_lat_min, geo_lon_max, geo_lat_max, pad=8.0):
                continue
            outer_u = _warp_ring_unwrapped(poly[0], step_deg=0.5, closed=True)
            if len(outer_u) < 3:
                continue
            for sh_lon in _antimeridian_shifts(outer_u, lon_min - 8.0, lon_max + 8.0):
                outer = [tile_lon_lat_to_px(lon + sh_lon, lat, lon_min, lat_min, lon_max, lat_max, sw, sh) for lon, lat in outer_u]
                land_draw.polygon(outer, fill=255)
            for hole in poly[1:]:
                hole_u = _warp_ring_unwrapped(hole, step_deg=0.5, closed=True)
                if len(hole_u) < 3:
                    continue
                for sh_lon in _antimeridian_shifts(hole_u, lon_min - 8.0, lon_max + 8.0):
                    hpts = [tile_lon_lat_to_px(lon + sh_lon, lat, lon_min, lat_min, lon_max, lat_max, sw, sh) for lon, lat in hole_u]
                    land_draw.polygon(hpts, fill=0)

    lake_img = Image.new("L", (sw, sh), 0)
    lake_draw = ImageDraw.Draw(lake_img)
    for feat in lakes_geo.get("features", []):
        props = feat.get("properties") or {}
        if int(props.get("scalerank", 5) or 5) > 5:
            continue
        for poly in _iter_feature_polygons(feat.get("geometry") or {}):
            if not _ring_intersects_bbox(poly[0], geo_lon_min, geo_lat_min, geo_lon_max, geo_lat_max, pad=6.0):
                continue
            outer_u = _warp_ring_unwrapped(poly[0], step_deg=0.5, closed=True)
            if len(outer_u) < 3:
                continue
            for sh_lon in _antimeridian_shifts(outer_u, lon_min - 8.0, lon_max + 8.0):
                outer = [tile_lon_lat_to_px(lon + sh_lon, lat, lon_min, lat_min, lon_max, lat_max, sw, sh) for lon, lat in outer_u]
                lake_draw.polygon(outer, fill=255)
            for hole in poly[1:]:
                hole_u = _warp_ring_unwrapped(hole, step_deg=0.5, closed=True)
                if len(hole_u) < 3:
                    continue
                for sh_lon in _antimeridian_shifts(hole_u, lon_min - 8.0, lon_max + 8.0):
                    hpts = [tile_lon_lat_to_px(lon + sh_lon, lat, lon_min, lat_min, lon_max, lat_max, sw, sh) for lon, lat in hole_u]
                    lake_draw.polygon(hpts, fill=0)

    land_hi = (np.asarray(land_img, dtype=np.float32) > 127).astype(np.float32)
    lake_hi = (np.asarray(lake_img, dtype=np.float32) > 127).astype(np.float32)
    net_hi = np.clip(land_hi - lake_hi, 0.0, 1.0)
    land_cov = net_hi.reshape(TILE_SIZE, TILE_SS, TILE_SIZE, TILE_SS).mean(axis=(1, 3))
    lake_cov = lake_hi.reshape(TILE_SIZE, TILE_SS, TILE_SIZE, TILE_SS).mean(axis=(1, 3))
    land_bin = (land_cov >= 0.5).astype(np.float32)
    del land_img, lake_img, land_hi, lake_hi, net_hi

    # 2. Non-wrapping regional chamfer distance fields for bathymetry & shoreline contours
    ocean_dist = _chamfer_distance_nonwrapping(land_bin, max_dist=96.0)
    interior_dist = _chamfer_distance_nonwrapping(1.0 - land_bin, max_dist=72.0)

    # 3. Real geographic coordinate grids (unwarped from warped tile UV) for biome & ridge noise
    w_xs = np.linspace(lon_min, lon_max, TILE_SIZE, endpoint=False, dtype=np.float64) + 0.5 / px_per_deg_x
    w_ys = np.linspace(lat_max, lat_min, TILE_SIZE, endpoint=False, dtype=np.float64) - 0.5 / px_per_deg_y
    w_lon_grid, w_lat_grid = np.meshgrid(w_xs, w_ys)
    geo_lon_grid, geo_lat_grid = unwarp_lon_lat_np(w_lon_grid, w_lat_grid)
    lon_grid = geo_lon_grid.astype(np.float32)
    lat_grid = geo_lat_grid.astype(np.float32)
    abs_lat = np.abs(lat_grid)

    seed = (zlib.crc32(tid.encode("utf-8")) % 100000) + 1492
    fbm_macro, fbm_detail, ridges = _generate_regional_fbm_and_ridges(lon_grid, lat_grid, seed)

    # 4. Mountain spines & upland plateaus (warped into tile pixels, scaled in geo-degree visual width)
    hill_img = Image.new("L", (TILE_SIZE, TILE_SIZE), 0)
    ridge_img = Image.new("L", (TILE_SIZE, TILE_SIZE), 0)
    h_draw = ImageDraw.Draw(hill_img)
    r_draw = ImageDraw.Draw(ridge_img)

    for weight, poly_pts in _regional_plateaus():
        if not _ring_intersects_bbox(poly_pts, geo_lon_min, geo_lat_min, geo_lon_max, geo_lat_max, pad=6.0):
            continue
        pl_w = _warp_ring_unwrapped(poly_pts, step_deg=0.5, closed=True)
        ppts = [tile_lon_lat_to_px(lon, lat, lon_min, lat_min, lon_max, lat_max, TILE_SIZE, TILE_SIZE) for lon, lat in pl_w]
        h_draw.polygon(ppts, fill=int(clamp_val(weight * 255.0, 20, 175)))

    for weight, half_w_deg, spine in _regional_mountain_ranges():
        if not _ring_intersects_bbox(spine, geo_lon_min, geo_lat_min, geo_lon_max, geo_lat_max, pad=6.0):
            continue
        sp_w = _warp_ring_unwrapped(spine, step_deg=0.4, closed=False)
        pts = [tile_lon_lat_to_px(lon, lat, lon_min, lat_min, lon_max, lat_max, TILE_SIZE, TILE_SIZE) for lon, lat in sp_w]
        w_hill = max(14, int(round(half_w_deg * 2.1 * px_per_geo_deg)))
        w_ridge = max(6, int(round(half_w_deg * 0.72 * px_per_geo_deg)))
        h_draw.line(pts, fill=int(clamp_val(weight * 190.0, 75, 215)), width=w_hill, joint="curve")
        r_draw.line(pts, fill=int(clamp_val(weight * 255.0, 120, 255)), width=w_ridge, joint="curve")

    blur_hill = max(14.0, 0.55 * px_per_geo_deg)
    blur_ridge = max(6.0, 0.22 * px_per_geo_deg)
    hill_arr = np.asarray(hill_img.filter(ImageFilter.GaussianBlur(radius=blur_hill)), dtype=np.float32) / 255.0
    ridge_spine = np.asarray(ridge_img.filter(ImageFilter.GaussianBlur(radius=blur_ridge)), dtype=np.float32) / 255.0

    # Combine spine ridges with multi-octave directional ridge field
    ridge_field = np.clip(ridge_spine * (0.58 + 0.62 * ridges) + hill_arr * ridges * 0.34, 0.0, 1.0) * land_cov
    mtn_relief = np.clip(hill_arr * 0.38 + ridge_field * 0.88, 0.0, 1.0) * land_cov

    # 5. Regional biome masks (Sahara/Arabia/Levant deserts & European/Caribbean/NA woodlands)
    desert_mask = _paint_deg_gaussians(lon_grid, lat_grid, [
        (16.0, 24.5, 16.0, 7.5, 0.96),   # Sahara / Libya
        (33.0, 25.0, 7.5, 6.2, 0.92),    # Eastern Desert / Upper Egypt
        (39.0, 25.0, 8.5, 6.5, 0.94),    # Arabian Desert / Hejaz
        (34.5, 30.2, 3.2, 2.2, 0.82),    # Sinai / Negev
    ]) * (0.74 + 0.26 * fbm_macro)

    forest_mask = _paint_deg_gaussians(lon_grid, lat_grid, [
        (14.5, 49.8, 7.5, 3.8, 0.86),    # Bohemian & Central European Forest
        (10.5, 46.5, 5.5, 2.4, 0.78),    # Alpine conifer belt
        (24.0, 48.2, 4.5, 2.8, 0.80),    # Carpathian forests
        (-71.5, 19.0, 5.0, 3.5, 0.90),   # Hispaniola / Caribbean rainforest
        (-78.5, 21.5, 5.5, 2.8, 0.85),   # Cuba woodlands
        (-84.5, 13.0, 4.5, 3.5, 0.92),   # Central America rainforest
        (-83.0, 40.0, 11.0, 6.5, 0.82),  # Eastern NA / Appalachian woodlands
        (-89.5, 47.0, 9.0, 4.0, 0.80),   # Great Lakes boreal/mixed forest
    ]) * (0.72 + 0.28 * fbm_macro)

    steppe_mask = _paint_deg_gaussians(lon_grid, lat_grid, [
        (33.5, 47.8, 9.0, 3.2, 0.78),    # Pontic-Caspian steppe (Ukraine)
    ]) * (0.70 + 0.30 * fbm_macro)

    # 6. River & fertile riverbank masks (drawn early so Nile Valley lushness feeds biome + elevation carve)
    river_bank_img = Image.new("L", (TILE_SIZE, TILE_SIZE), 0)
    river_core_img = Image.new("L", (TILE_SIZE, TILE_SIZE), 0)
    river_carve_img = Image.new("L", (TILE_SIZE, TILE_SIZE), 0)
    rb_draw = ImageDraw.Draw(river_bank_img)
    rc_draw = ImageDraw.Draw(river_core_img)
    rv_draw = ImageDraw.Draw(river_carve_img)

    for feat in rivers_geo.get("features", []):
        props = feat.get("properties") or {}
        sr = int(props.get("scalerank", 6) or 6)
        if sr > 6:
            continue
        rname = str(props.get("name") or "")
        w_core = 4 if sr <= 2 else (3 if sr <= 4 else 2)
        if "Nile" in rname or "Branch" in rname:
            w_core = 5
            w_bank = 26  # Lush ancient Nile corridor in Egypt
        else:
            w_bank = w_core + 8
        geom = feat.get("geometry") or {}
        gtype = geom.get("type", "")
        coords = geom.get("coordinates") or []
        lines = [coords] if gtype == "LineString" else (coords if gtype == "MultiLineString" else [])
        for line in lines:
            if not _ring_intersects_bbox(line, geo_lon_min, geo_lat_min, geo_lon_max, geo_lat_max, pad=5.0):
                continue
            line_w = _warp_ring_unwrapped(line, step_deg=0.4, closed=False)
            pts = [tile_lon_lat_to_px(lon, lat, lon_min, lat_min, lon_max, lat_max, TILE_SIZE, TILE_SIZE) for lon, lat in line_w]
            if len(pts) >= 2:
                rb_draw.line(pts, fill=255, width=w_bank, joint="curve")
                rc_draw.line(pts, fill=255, width=w_core, joint="curve")
                rv_draw.line(pts, fill=255, width=w_core + 4, joint="curve")

    river_bank = (np.asarray(river_bank_img.filter(ImageFilter.GaussianBlur(radius=4.0)), dtype=np.float32) / 255.0) * land_cov
    river_core = (np.asarray(river_core_img.filter(ImageFilter.GaussianBlur(radius=0.6)), dtype=np.float32) / 255.0) * land_cov
    river_carve = (np.asarray(river_carve_img.filter(ImageFilter.GaussianBlur(radius=3.2)), dtype=np.float32) / 255.0) * land_cov

    # 7. Elevation field (0 = sea/lake, 255 = highest regional peak, lakes/rivers carved downward)
    continental_rise = np.clip(interior_dist / 56.0, 0.0, 1.0) * 0.18
    upland_noise = (fbm_macro * 0.60 + ridges * 0.40) * 0.14
    raw_elev = (continental_rise + upland_noise + hill_arr * 0.24 + ridge_field * 0.72) * land_cov
    # Carve lakes smoothly to 0 and river valleys downward
    lake_carve = np.clip(1.0 - lake_cov * 1.15, 0.0, 1.0)
    raw_elev = np.maximum(0.0, raw_elev * lake_carve - river_carve * 0.20)
    # Polish lightly for smooth vertex/normal sampling
    elev_smooth = np.asarray(
        Image.fromarray(np.clip(raw_elev * 255.0, 0, 255).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(radius=0.8)),
        dtype=np.float32,
    ) / 255.0
    elev_smooth *= land_bin
    peak = float(np.max(elev_smooth))
    if peak > 1e-4:
        elev_norm = np.clip(elev_smooth / peak, 0.0, 1.0)
    else:
        elev_norm = elev_smooth
    elev_u8 = np.clip(np.round(elev_norm * 255.0), 0, 255).astype(np.uint8)
    elev_path = OUT_DIR / f"tile_{tid}_elev.png"
    Image.fromarray(elev_u8, "L").save(elev_path, optimize=True)

    # 8. Compute natural baked NW raking hillshade + sweeping desert dunes & contour shading
    # Smooth wind-swept Saharan dune ripples (gentle diagonal ergs, no noisy squiggles on plains)
    dune_phase = (lon_grid * 0.82 + lat_grid * 0.57) * 3.8 + fbm_macro * 4.2
    dune_field = 0.5 + 0.5 * np.sin(dune_phase)
    relief_for_shade = (
        elev_norm
        + ridges * (0.025 + 0.16 * np.clip(mtn_relief * 1.3, 0.0, 1.0)) * land_cov
        + dune_field * (0.032 * desert_mask * (1.0 - mtn_relief * 0.7)) * land_cov
    )
    h_l = np.hstack([relief_for_shade[:, :1], relief_for_shade[:, :-1]])
    h_r = np.hstack([relief_for_shade[:, 1:], relief_for_shade[:, -1:]])
    h_u = np.vstack([relief_for_shade[:1, :], relief_for_shade[:-1, :]])
    h_d = np.vstack([relief_for_shade[1:, :], relief_for_shade[-1:, :]])
    dx = (h_r - h_l) * 7.8
    dy = (h_d - h_u) * 7.8
    n_vec = np.stack([-dx, -dy, np.ones_like(elev_norm)], axis=-1)
    n_len = np.sqrt(np.sum(n_vec * n_vec, axis=-1, keepdims=True)) + 1e-6
    n_unit = n_vec / n_len
    light_dir = np.array([-0.58, 0.48, 0.66], dtype=np.float32)
    light_dir /= float(np.linalg.norm(light_dir))
    hillshade = np.clip(np.sum(n_unit * light_dir[None, None, :], axis=-1), 0.46, 1.30)

    slope_mag = np.clip(np.sqrt(dx * dx + dy * dy) * 0.36, 0.0, 1.0) * np.clip(mtn_relief * 1.4, 0.18, 1.0)
    contour_bands = np.power(np.abs(np.cos(elev_norm * math.pi * 10.0)), 16.0)
    contour_ink = contour_bands * slope_mag * land_cov * 0.14

    # 9. LIALO Woodcut Renaissance palette assembly
    col_abyss = np.array([13.0, 36.0, 62.0], dtype=np.float32) / 255.0
    col_pelagic = np.array([23.0, 65.0, 98.0], dtype=np.float32) / 255.0
    col_shelf = np.array([37.0, 106.0, 130.0], dtype=np.float32) / 255.0
    col_shallow = np.array([67.0, 158.0, 162.0], dtype=np.float32) / 255.0
    col_reef = np.array([93.0, 184.0, 178.0], dtype=np.float32) / 255.0
    col_ripple = np.array([12.0, 26.0, 42.0], dtype=np.float32) / 255.0

    col_coast_meadow = np.array([182.0, 184.0, 128.0], dtype=np.float32) / 255.0
    col_plain = np.array([154.0, 168.0, 102.0], dtype=np.float32) / 255.0
    col_fertile = np.array([124.0, 150.0, 82.0], dtype=np.float32) / 255.0
    col_steppe_ochre = np.array([184.0, 168.0, 106.0], dtype=np.float32) / 255.0
    col_woodland = np.array([72.0, 114.0, 66.0], dtype=np.float32) / 255.0
    col_rainforest = np.array([54.0, 104.0, 56.0], dtype=np.float32) / 255.0
    col_desert_gold = np.array([218.0, 178.0, 104.0], dtype=np.float32) / 255.0
    col_desert_terra = np.array([196.0, 140.0, 80.0], dtype=np.float32) / 255.0
    col_highland = np.array([138.0, 114.0, 74.0], dtype=np.float32) / 255.0
    col_mtn_slate = np.array([116.0, 88.0, 64.0], dtype=np.float32) / 255.0
    col_snow = np.array([242.0, 236.0, 224.0], dtype=np.float32) / 255.0
    col_river_bank = np.array([92.0, 140.0, 70.0], dtype=np.float32) / 255.0
    col_river_water = np.array([44.0, 118.0, 146.0], dtype=np.float32) / 255.0

    shelf = np.exp(-ocean_dist / 26.0).astype(np.float32)
    near_reef = np.exp(-ocean_dist / 8.5).astype(np.float32)
    warm_sea = np.exp(-((abs_lat - 18.0) / 26.0) ** 2)
    abyss_t = np.clip((ocean_dist - 30.0) / 64.0, 0.0, 1.0)

    oc = col_pelagic * (1.0 - shelf[..., None]) + col_shelf * shelf[..., None]
    oc = oc * (1.0 - abyss_t[..., None] * 0.72) + col_abyss * (abyss_t[..., None] * 0.72)
    reef_c = col_shallow * (1.0 - warm_sea[..., None] * 0.58) + col_reef * (warm_sea[..., None] * 0.58)
    oc = oc * (1.0 - near_reef[..., None] * 0.80) + reef_c * (near_reef[..., None] * 0.80)
    oc += ((fbm_macro - 0.5)[..., None] * 0.16) * np.array([0.05, 0.08, 0.10], dtype=np.float32)

    wave_band = np.where((ocean_dist > 2.2) & (ocean_dist < 30.0), 1.0, 0.0).astype(np.float32)
    ripple = np.power(np.maximum(0.0, np.cos((ocean_dist - 2.4) * (math.pi / 4.8))), 6.0)
    ripple_ink = ripple * np.exp(-ocean_dist / 16.0) * wave_band * 0.38
    oc = oc * (1.0 - ripple_ink[..., None]) + col_ripple * ripple_ink[..., None]

    inland_t = np.clip(interior_dist / 42.0, 0.0, 1.0)
    temperate_lat = np.exp(-((abs_lat - 46.0) / 16.0) ** 2)
    lc = col_coast_meadow * (1.0 - inland_t[..., None] * 0.55) + col_plain * (inland_t[..., None] * 0.55)
    lc = lc * (1.0 - temperate_lat[..., None] * 0.44) + col_fertile * (temperate_lat[..., None] * 0.44)
    lc = lc * (1.0 - steppe_mask[..., None] * 0.58) + col_steppe_ochre * (steppe_mask[..., None] * 0.58)

    trop_w = np.exp(-((abs_lat - 15.0) / 14.0) ** 2)
    f_col = col_woodland * (1.0 - trop_w[..., None] * 0.55) + col_rainforest * (trop_w[..., None] * 0.55)
    forest_eff = forest_mask * (1.0 - desert_mask * 0.80) * (1.0 - ridge_field * 0.55)
    lc = lc * (1.0 - forest_eff[..., None] * 0.82) + f_col * (forest_eff[..., None] * 0.82)

    dune_wave = np.clip(dune_field * 0.55 + fbm_detail * 0.45, 0.0, 1.0)
    d_col = col_desert_gold * (1.0 - dune_wave[..., None] * 0.44) + col_desert_terra * (dune_wave[..., None] * 0.44)
    desert_eff = desert_mask * (1.0 - mtn_relief * 0.25)
    lc = lc * (1.0 - desert_eff[..., None] * 0.90) + d_col * (desert_eff[..., None] * 0.90)

    # Fertile green riverbanks (carve lush Nile valley into Sahara!)
    bank_strength = 0.88 if era_id == "antika" else 0.55
    lc = lc * (1.0 - river_bank[..., None] * bank_strength) + col_river_bank * (river_bank[..., None] * bank_strength)

    col_mtn_rock = np.array([142.0, 122.0, 100.0], dtype=np.float32) / 255.0
    col_snow_crest = np.array([248.0, 243.0, 232.0], dtype=np.float32) / 255.0
    lc = lc * (1.0 - hill_arr[..., None] * 0.34) + col_highland * (hill_arr[..., None] * 0.34)
    lc = lc * (1.0 - mtn_relief[..., None] * 0.68) + col_mtn_slate * (mtn_relief[..., None] * 0.68)
    rock_t = np.clip((ridge_field - 0.32) / 0.28, 0.0, 1.0) * (0.45 + 0.55 * ridges)
    lc = lc * (1.0 - rock_t[..., None] * 0.58) + col_mtn_rock * (rock_t[..., None] * 0.58)

    # Raking hillshade + subtle contour shading applied before sunlit alpine snow crests
    lc *= np.where(land_cov > 0.05, hillshade, 1.0)[..., None]
    crest_t = np.clip((ridge_field - 0.48) / 0.34, 0.0, 1.0) * (0.35 + 0.65 * ridges) * (1.0 - desert_mask * 0.88)
    snow_lit = col_snow_crest * (0.86 + 0.14 * np.clip(hillshade, 0.5, 1.2))[..., None]
    lc = lc * (1.0 - crest_t[..., None] * 0.86) + snow_lit * (crest_t[..., None] * 0.86)

    col_contour = np.array([54.0, 38.0, 24.0], dtype=np.float32) / 255.0
    lc = lc * (1.0 - contour_ink[..., None]) + col_contour * contour_ink[..., None]
    lc += (fbm_detail[..., None] - 0.5) * 0.055

    # Crisp shoreline blend + ink coastline
    is_land_blend = np.where(ocean_dist <= 2.4, np.clip(1.0 - (ocean_dist - 0.7) / 2.2, 0.0, 1.0), 0.0)
    hard_mask = np.maximum(land_cov, is_land_blend * 0.95)
    rgb = oc * (1.0 - hard_mask[..., None]) + lc * hard_mask[..., None]

    # Woodcut ink coastline contour where land meets ocean or lake
    coast_ink = np.exp(-((ocean_dist - 0.65) / 0.85) ** 2) * (1.0 - land_cov * 0.35) * 0.78
    ink_col = np.array([28.0, 18.0, 11.0], dtype=np.float32) / 255.0
    rgb = rgb * (1.0 - coast_ink[..., None]) + ink_col * coast_ink[..., None]

    # River water overlay
    rgb = rgb * (1.0 - river_core[..., None] * 0.92) + col_river_water * (river_core[..., None] * 0.92)

    canvas = Image.fromarray(np.clip(rgb * 255.0, 0, 255).astype(np.uint8), "RGB").convert("RGBA")

    # Subtle cartographic inter-country borders on land from Admin-0 vectors
    border_img = Image.new("RGBA", (TILE_SIZE, TILE_SIZE), (0, 0, 0, 0))
    b_draw = ImageDraw.Draw(border_img)
    for feat in countries_geo.get("features", []):
        for poly in _iter_feature_polygons(feat.get("geometry") or {}):
            if not _ring_intersects_bbox(poly[0], geo_lon_min, geo_lat_min, geo_lon_max, geo_lat_max, pad=6.0):
                continue
            outer_u = _warp_ring_unwrapped(poly[0], step_deg=0.5, closed=True)
            if len(outer_u) < 2:
                continue
            for sh_lon in _antimeridian_shifts(outer_u, lon_min - 8.0, lon_max + 8.0):
                pts = [tile_lon_lat_to_px(lon + sh_lon, lat, lon_min, lat_min, lon_max, lat_max, TILE_SIZE, TILE_SIZE) for lon, lat in outer_u]
                if len(pts) >= 2:
                    b_draw.line(pts, fill=(46, 30, 18, 92), width=2)
    br, bg, bb, ba = border_img.split()
    ba_u8 = np.clip(np.asarray(ba, dtype=np.float32) * land_cov * np.where(interior_dist > 2.0, 1.0, 0.0), 0, 255).astype(np.uint8)
    canvas = Image.alpha_composite(canvas, Image.merge("RGBA", (br, bg, bb, Image.fromarray(ba_u8, "L"))))

    albedo_path = OUT_DIR / f"tile_{tid}_albedo.png"
    canvas.convert("RGB").save(albedo_path, optimize=True)
    print(
        f"[planet_lod] Wrote {albedo_path.name} ({albedo_path.stat().st_size // 1024} KB) "
        f"& {elev_path.name} ({elev_path.stat().st_size // 1024} KB, elev range {int(elev_u8.min())}..{int(elev_u8.max())})"
    )


def write_manifest() -> None:
    tiles_out = []
    for cfg in LOD_TILES:
        wb = _compute_warped_tile_bounds(cfg)
        tiles_out.append(
            {
                "id": wb["id"],
                "lon_min": wb["lon_min"],
                "lat_min": wb["lat_min"],
                "lon_max": wb["lon_max"],
                "lat_max": wb["lat_max"],
                "center_lat": wb["center_lat"],
                "center_lon": wb["center_lon"],
                "geo_bounds": [wb["geo_lon_min"], wb["geo_lat_min"], wb["geo_lon_max"], wb["geo_lat_max"]],
                "era_id": wb["era_id"],
                "albedo_path": f"res://assets/maps/planet_lod/tile_{wb['id']}_albedo.png",
                "elev_path": f"res://assets/maps/planet_lod/tile_{wb['id']}_elev.png",
            }
        )
    manifest = {
        "tiles": tiles_out,
        "country_lut_path": "res://assets/maps/planet_lod/country_id_lut.png",
        "countries_catalog_path": "res://assets/maps/planet_lod/countries_catalog.json",
        "license": NE_LICENSE,
    }
    manifest_path = OUT_DIR / "planet_lod_manifest.json"
    manifest_path.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    print(f"[planet_lod] Wrote {manifest_path}")


def main() -> int:
    only_lut = "--only-lut" in sys.argv[1:]
    countries_geo = load_geojson("countries")
    build_country_lut_and_catalog(countries_geo)

    if not only_lut:
        land_geo = load_geojson("land")
        lakes_geo = load_geojson("lakes")
        rivers_geo = load_geojson("rivers")
        for tile_cfg in LOD_TILES:
            build_regional_lod_tile(tile_cfg, land_geo, lakes_geo, rivers_geo, countries_geo)

    write_manifest()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
