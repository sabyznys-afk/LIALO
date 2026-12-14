#!/usr/bin/env python3
"""Generate clean 1366x768 Woodcut Renaissance static fallback loading screen artwork.

Composites authentic LIALO assets (chronicle_atlas_papyrus.png + title_lialo.png)
into a walnut-and-antique-gold framed loading illustration with zero AI pseudo-text.
Output: assets/ui/loading_fallback_woodcut.png
"""

from __future__ import annotations

import math
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

W = 1366
H = 768

ROOT = Path(__file__).resolve().parents[1]
PAPYRUS_PATH = ROOT / "assets" / "maps" / "chronicle_atlas_papyrus.png"
TITLE_PATH = ROOT / "assets" / "lobby" / "title_lialo.png"
OUT_PATH = ROOT / "assets" / "ui" / "loading_fallback_woodcut.png"


def main() -> int:
    # Base dark walnut + subtle aged papyrus wash
    base = Image.new("RGBA", (W, H), (18, 13, 9, 255))
    if PAPYRUS_PATH.exists():
        pap = Image.open(PAPYRUS_PATH).convert("RGBA").resize((W, H), Image.Resampling.LANCZOS)
        pap_arr = np.asarray(pap, dtype=np.float32) / 255.0
        # Darken richly toward candlelit walnut study so gold astrolabe & title glow cleanly
        yy, xx = np.mgrid[0:H, 0:W]
        nx = (xx - W * 0.5) / (W * 0.5)
        ny = (yy - H * 0.45) / (H * 0.55)
        rad = np.sqrt(nx * nx + ny * ny)
        vig = np.clip(1.0 - rad * 0.72, 0.10, 0.42)
        dark_wash = np.array([0.075, 0.055, 0.038], dtype=np.float32)
        rgb = pap_arr[..., :3] * vig[..., None] + dark_wash * (1.0 - vig[..., None]) * 0.72
        base = Image.fromarray(np.clip(rgb * 255.0, 0, 255).astype(np.uint8), "RGB").convert("RGBA")

    overlay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(overlay)

    cx, cy = W // 2, int(H * 0.44)
    gold = (214, 168, 76, 155)
    gold_soft = (186, 144, 64, 88)
    ink = (18, 13, 8, 220)

    # Outer double-ruled cartographic border
    d.rectangle([20, 20, W - 21, H - 21], outline=ink, width=4)
    d.rectangle([26, 26, W - 27, H - 27], outline=gold, width=2)
    d.rectangle([34, 34, W - 35, H - 35], outline=gold_soft, width=1)

    # Corner brass astrolabe brackets
    for px, py, sx, sy in [(26, 26, 1, 1), (W - 27, 26, -1, 1), (26, H - 27, 1, -1), (W - 27, H - 27, -1, -1)]:
        d.line([(px, py), (px + sx * 42, py)], fill=gold, width=3)
        d.line([(px, py), (px, py + sy * 42)], fill=gold, width=3)
        d.ellipse([px + sx * 12 - 4, py + sy * 12 - 4, px + sx * 12 + 4, py + sy * 12 + 4], fill=gold)

    # Central Renaissance armillary / compass rings
    for r, w_px, col in [(224, 2, gold_soft), (198, 2, gold), (146, 1, gold_soft), (96, 2, gold_soft)]:
        d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=col, width=w_px)

    # 16 radiating rhumb ticks & 5 seal diamonds
    for i in range(32):
        ang = i * (math.pi / 16.0)
        r_in = 148 if i % 2 == 0 else 184
        r_out = 222 if i % 4 == 0 else 206
        x1, y1 = cx + math.cos(ang) * r_in, cy + math.sin(ang) * r_in
        x2, y2 = cx + math.cos(ang) * r_out, cy + math.sin(ang) * r_out
        d.line([(x1, y1), (x2, y2)], fill=gold_soft, width=1 if i % 2 else 2)

    for k in range(5):
        ang = -math.pi * 0.5 + k * (2.0 * math.pi / 5.0)
        sx, sy = cx + math.cos(ang) * 198, cy + math.sin(ang) * 198
        pts = [(sx, sy - 9), (sx + 9, sy), (sx, sy + 9), (sx - 9, sy)]
        d.polygon(pts, fill=(214, 168, 76, 195), outline=ink)

    out = Image.alpha_composite(base, overlay)

    # Composite authentic LIALO engraved crest/title centered cleanly inside the astrolabe ring
    if TITLE_PATH.exists():
        title = Image.open(TITLE_PATH).convert("RGBA")
        target_w = 420
        aspect = title.height / max(1, title.width)
        target_h = max(1, int(round(target_w * aspect)))
        title_resized = title.resize((target_w, target_h), Image.Resampling.LANCZOS)
        # Soft warm drop shadow behind crest
        shadow = Image.new("RGBA", title_resized.size, (0, 0, 0, 0))
        alpha_ch = title_resized.split()[3]
        shadow.paste((10, 6, 4, 180), mask=alpha_ch)
        shadow = shadow.filter(ImageFilter.GaussianBlur(radius=6.0))
        tx = cx - target_w // 2
        ty = cy - target_h // 2
        out.paste(shadow, (tx + 2, ty + 4), shadow)
        out.paste(title_resized, (tx, ty), title_resized)

    OUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    out.convert("RGB").save(OUT_PATH, optimize=True)
    print(f"Wrote {OUT_PATH} ({OUT_PATH.stat().st_size // 1024} KB)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
