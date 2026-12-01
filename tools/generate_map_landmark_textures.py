#!/usr/bin/env python3
"""Generate 4 seamless 512x512 hand-inked architectural woodcut textures for the 3D Campaign Map Landmarks (Wave E4)."""

from __future__ import annotations

import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

from generate_tankard_relic import _add_paper_grain

ROOT = TOOLS_DIR.parent
OUT_DIR = ROOT / "assets" / "textures" / "map_landmarks"
RNG = np.random.default_rng(4401)


def _wash(W: int, H: int, base_rgb: tuple[float, float, float], amp: float = 9.0) -> np.ndarray:
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    u = (x / W) * math.tau
    v = (y / H) * math.tau
    field = (
        np.sin(u * 4.0 + np.cos(v * 3.0) * 0.8) * 0.45
        + np.cos(v * 6.0 - np.sin(u * 3.0) * 0.7) * 0.35
        + np.sin((u + v) * 8.0) * 0.20
    ) * amp
    arr = np.zeros((H, W, 3), dtype=np.float32)
    arr[:, :] = np.array(base_rgb, dtype=np.float32)
    arr += field[..., None]
    return arr


def gen_stone_ashlar(path: Path) -> None:
    """Dressed masonry ashlar blocks with hand-inked mortar lines & chisel crosshatching."""
    W, H = 512, 512
    arr = _wash(W, H, (232.0, 224.0, 208.0), amp=10.0)
    img = Image.fromarray(_add_paper_grain(arr, 0.030), mode="RGB")
    draw = ImageDraw.Draw(img)

    ink = (52, 42, 34)
    soft_ink = (118, 102, 86)
    hi = (250, 245, 234)
    rows = 8
    row_h = H // rows
    for r in range(rows):
        y0 = r * row_h
        # Horizontal wavy ink mortar joint
        pts_h = [(px, y0 + int(math.sin((px / float(W)) * math.tau * 2.0 + r * 1.1) * 1.5)) for px in range(0, W + 16, 16)]
        draw.line(pts_h, fill=ink, width=2)
        draw.line([(px, py + 2) for px, py in pts_h], fill=hi, width=1)
        cols = 4
        col_w = W // cols
        shift = (col_w // 2) if (r % 2 == 1) else 0
        for c in range(cols):
            vx = (c * col_w + shift) % W
            pts_v = [(vx + int(math.sin(t * 2.0 + c) * 1.2), y0 + int((t / 4.0) * row_h)) for t in range(5)]
            draw.line(pts_v, fill=ink, width=2)
            # Subtle diagonal chisel strokes inside each stone block
            bx = (vx + 10) % W
            for s in range(6):
                sx = bx + s * 16 + int(RNG.integers(-2, 3))
                if 4 <= (sx % W) <= W - 16:
                    sy = y0 + 8 + int(RNG.integers(0, max(6, row_h - 24)))
                    draw.line([(sx, sy), (sx + 10, sy + 9)], fill=soft_ink, width=1)
    img.save(path, "PNG")


def gen_roof_shingles(path: Path) -> None:
    """Scalloped slate roof tiles & overlapping masonry brickwork."""
    W, H = 512, 512
    arr = _wash(W, H, (214.0, 206.0, 198.0), amp=11.0)
    img = Image.fromarray(_add_paper_grain(arr, 0.032), mode="RGB")
    draw = ImageDraw.Draw(img)

    ink = (38, 32, 28)
    soft = (96, 86, 78)
    hi = (242, 238, 228)
    rows = 12
    rh = H // rows
    cols = 10
    cw = W // cols
    for r in range(rows):
        y0 = r * rh
        off_x = (cw // 2) if (r % 2 == 1) else 0
        draw.line([(0, y0), (W, y0)], fill=ink, width=2)
        draw.line([(0, y0 + 2), (W, y0 + 2)], fill=hi, width=1)
        for c in range(cols):
            x0 = (c * cw + off_x) % W
            draw.line([(x0, y0), (x0, y0 + rh)], fill=ink, width=2)
            for k in range(3):
                hx = x0 + 8 + k * 12
                if hx + 6 < W:
                    draw.line([(hx, y0 + 6), (hx + 4, y0 + rh - 6)], fill=soft, width=1)
    img.save(path, "PNG")


def gen_wood_planks(path: Path) -> None:
    """Hand-inked castle oak & galleon ship hull planking with woodgrain & nails."""
    W, H = 512, 512
    arr = _wash(W, H, (224.0, 208.0, 184.0), amp=12.0)
    img = Image.fromarray(_add_paper_grain(arr, 0.030), mode="RGB")
    draw = ImageDraw.Draw(img)

    ink = (42, 28, 18)
    grain = (108, 82, 56)
    planks = 8
    pw = W // planks
    for p in range(planks):
        x0 = p * pw
        draw.line([(x0, 0), (x0, H)], fill=ink, width=3)
        for g in range(3):
            gx = x0 + 14 + g * 16
            pts = [(gx + int(math.sin((py / float(H)) * math.tau * 2.0 + p + g) * 3.0), py) for py in range(0, H + 16, 16)]
            draw.line(pts, fill=grain, width=1)
        # Butt seam with iron nails
        sy = ((p * 173 + 64) % (H - 40)) + 20
        draw.line([(x0, sy), (x0 + pw, sy)], fill=ink, width=2)
        for nx in (x0 + 12, x0 + pw - 12):
            draw.ellipse([nx - 3, sy - 9, nx + 3, sy - 3], fill=ink)
            draw.ellipse([nx - 3, sy + 3, nx + 3, sy + 9], fill=ink)
    img.save(path, "PNG")


def gen_deco_fluted(path: Path) -> None:
    """Crisp vertical fluted limestone pilasters / Art-Deco ribs & horizontal cornices."""
    W, H = 512, 512
    arr = _wash(W, H, (234.0, 226.0, 210.0), amp=8.0)
    img = Image.fromarray(_add_paper_grain(arr, 0.026), mode="RGB")
    draw = ImageDraw.Draw(img)

    ink = (48, 38, 30)
    mid = (128, 112, 94)
    hi = (252, 248, 238)
    for x in range(0, W, 16):
        draw.line([(x, 0), (x, H)], fill=ink if (x % 64 == 0) else mid, width=2 if (x % 64 == 0) else 1)
        draw.line([(x + 3, 0), (x + 3, H)], fill=hi, width=1)
    for y in range(0, H, 128):
        draw.line([(0, y), (W, y)], fill=ink, width=2)
        draw.line([(0, y + 6), (W, y + 6)], fill=mid, width=1)
    img.save(path, "PNG")


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    gen_stone_ashlar(OUT_DIR / "map_stone_woodcut_ink.png")
    gen_roof_shingles(OUT_DIR / "map_roof_woodcut_ink.png")
    gen_wood_planks(OUT_DIR / "map_wood_woodcut_ink.png")
    gen_deco_fluted(OUT_DIR / "map_deco_facade_ink.png")
    print("[E4_MAP_TEXTURES_OK] 4 architectural woodcut textures written to", OUT_DIR)


if __name__ == "__main__":
    main()
