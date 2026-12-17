#!/usr/bin/env python3
"""Generate a high-resolution world rivers & valley-carve RGBA mask for LIALO's 3D Globe.

Reads Natural Earth 50m rivers (`tools/.cache_ne/ne_50m_rivers.geojson`), applies the
exact stylized cartographic warp from `geo_stylized_warp.py` matching `globe_woodcut_mask.png`,
and outputs `assets/maps/globe_rivers_mask.png` (4096x2048 RGBA):
  R: crisp river channel water core (scalerank-weighted width + subtle anti-aliasing)
  G: broader river valley carve & alluvial bank corridor (Gaussian blurred for slope/lushness)
  B: downstream flow vector tangent X mapped to [0..255] (128 = 0)
  A: downstream flow vector tangent Y mapped to [0..255] (128 = 0)
"""

from __future__ import annotations

import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))

from geo_stylized_warp import warp_lon_lat, wrap_180  # noqa: E402

OUT_W = 4096
OUT_H = 2048
RIVERS_GEO = ROOT / "tools" / ".cache_ne" / "ne_50m_rivers.geojson"
MASK_TEX = ROOT / "assets" / "maps" / "globe_woodcut_mask.png"
OUT_PATH = ROOT / "assets" / "maps" / "globe_rivers_mask.png"


def _subdivide(coords: list, step_deg: float = 0.35) -> list[tuple[float, float]]:
    if not coords:
        return []
    out: list[tuple[float, float]] = [(float(coords[0][0]), float(coords[0][1]))]
    for i in range(len(coords) - 1):
        x0, y0 = float(coords[i][0]), float(coords[i][1])
        x1, y1 = float(coords[i + 1][0]), float(coords[i + 1][1])
        span = max(abs(x1 - x0), abs(y1 - y0))
        if 180.0 > span > step_deg:
            segs = max(2, int(math.ceil(span / step_deg)))
            for s in range(1, segs):
                t = float(s) / float(segs)
                out.append((x0 + (x1 - x0) * t, y0 + (y1 - y0) * t))
        out.append((x1, y1))
    return out


def _warp_unwrapped(coords: list) -> list[tuple[float, float]]:
    sub = _subdivide(coords, step_deg=0.35)
    if not sub:
        return []
    w_pts = [warp_lon_lat(lon, lat) for lon, lat in sub]
    unwrapped: list[tuple[float, float]] = [(w_pts[0][0], w_pts[0][1])]
    for i in range(1, len(w_pts)):
        prev_x = unwrapped[-1][0]
        step = wrap_180(w_pts[i][0] - w_pts[i - 1][0])
        unwrapped.append((prev_x + step, w_pts[i][1]))
    return unwrapped


def _lon_lat_to_px(lon: float, lat: float) -> tuple[float, float]:
    return (((lon + 180.0) / 360.0) * OUT_W, ((90.0 - lat) / 180.0) * OUT_H)


def main() -> None:
    if not RIVERS_GEO.exists():
        raise FileNotFoundError(f"Missing cached Natural Earth rivers GeoJSON: {RIVERS_GEO}")

    with open(RIVERS_GEO, "r", encoding="utf-8") as f:
        rivers_geo = json.load(f)

    # Load land mask at globe resolution so rivers naturally stop at ocean SDF shoreline
    if MASK_TEX.exists():
        mask_img = Image.open(MASK_TEX).convert("RGBA").resize((OUT_W, OUT_H), Image.Resampling.BILINEAR)
        mask_r = np.asarray(mask_img, dtype=np.float32)[..., 0] / 255.0
        # Sea level sits at R = 0.50; fade smoothly across shoreline
        land_cov = np.clip((mask_r - 0.485) / 0.035, 0.0, 1.0)
    else:
        land_cov = np.ones((OUT_H, OUT_W), dtype=np.float32)

    core_img = Image.new("L", (OUT_W, OUT_H), 0)
    valley_img = Image.new("L", (OUT_W, OUT_H), 0)
    flow_x_img = Image.new("L", (OUT_W, OUT_H), 128)
    flow_y_img = Image.new("L", (OUT_W, OUT_H), 128)

    d_core = ImageDraw.Draw(core_img)
    d_val = ImageDraw.Draw(valley_img)
    d_fx = ImageDraw.Draw(flow_x_img)
    d_fy = ImageDraw.Draw(flow_y_img)

    famous_rivers = (
        "Nile", "White Nile", "Blue Nile", "Congo", "Niger", "Zambezi",
        "Danube", "Donau", "Rhine", "Rhein", "Volga", "Elbe", "Loire", "Dnieper",
        "Euphrates", "Tigris", "Indus", "Ganges", "Yangtze", "Yellow",
        "Amazon", "Mississippi", "Missouri",
    )

    drawn_segments = 0
    for feat in rivers_geo.get("features", []):
        props = feat.get("properties") or {}
        rname = str(props.get("name") or "").strip()
        if not rname:
            continue
        rlow = rname.lower()
        is_famous = any(m.lower() in rlow for m in famous_rivers)
        if not is_famous:
            continue
        sr = int(props.get("scalerank", 6) or 6)
        if sr <= 1 or "nile" in rlow or "amazon" in rlow:
            w_core = 6
        elif sr <= 4:
            w_core = 5
        else:
            w_core = 4
        w_valley = w_core + 12

        geom = feat.get("geometry") or {}
        gtype = geom.get("type", "")
        coords = geom.get("coordinates") or []
        lines = [coords] if gtype == "LineString" else (coords if gtype == "MultiLineString" else [])
        for line in lines:
            w_pts = _warp_unwrapped(line)
            if len(w_pts) < 2:
                continue
            xs = [p[0] for p in w_pts]
            shifts = [sh for sh in (-360.0, 0.0, 360.0) if max(xs) + sh >= -180.0 and min(xs) + sh <= 180.0]
            if not shifts:
                shifts = [0.0]
            for sh in shifts:
                px_pts = [_lon_lat_to_px(lon + sh, lat) for lon, lat in w_pts]
                d_core.line(px_pts, fill=255, width=w_core, joint="curve")
                d_val.line(px_pts, fill=255, width=w_valley, joint="curve")
                for k in range(len(px_pts) - 1):
                    p0 = px_pts[k]
                    p1 = px_pts[k + 1]
                    dx = p1[0] - p0[0]
                    dy = p1[1] - p0[1]
                    ln = math.hypot(dx, dy)
                    if ln > 0.05:
                        vx = int(max(0, min(255, round((dx / ln) * 127.0 + 128.0))))
                        vy = int(max(0, min(255, round((dy / ln) * 127.0 + 128.0))))
                        d_fx.line([p0, p1], fill=vx, width=w_core + 4)
                        d_fy.line([p0, p1], fill=vy, width=w_core + 4)
                drawn_segments += 1

    core_arr = np.asarray(core_img.filter(ImageFilter.GaussianBlur(radius=0.85)), dtype=np.float32) * land_cov
    # Boost normalized core slightly after sub-pixel blur so narrow 2px streams stay crisp
    core_arr = np.clip(core_arr * 1.18, 0.0, 255.0).astype(np.uint8)
    valley_arr = (np.asarray(valley_img.filter(ImageFilter.GaussianBlur(radius=5.2)), dtype=np.float32) * land_cov)
    valley_arr = np.clip(valley_arr, 0.0, 255.0).astype(np.uint8)
    fx_arr = np.asarray(flow_x_img.filter(ImageFilter.GaussianBlur(radius=1.5)), dtype=np.uint8)
    fy_arr = np.asarray(flow_y_img.filter(ImageFilter.GaussianBlur(radius=1.5)), dtype=np.uint8)

    rgba = np.stack([core_arr, valley_arr, fx_arr, fy_arr], axis=-1)
    out_img = Image.fromarray(rgba, mode="RGBA")
    out_img.save(OUT_PATH, optimize=True)
    print(f"Wrote {OUT_PATH} ({OUT_W}x{OUT_H}) from {drawn_segments} river polylines, size={OUT_PATH.stat().st_size // 1024} KB")


if __name__ == "__main__":
    main()
