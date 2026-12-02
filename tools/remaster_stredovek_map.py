#!/usr/bin/env python3
"""Harmonize assets/maps/region_stredovek.png into unified engraved woodcut parchment matching Antika/Prohibicia."""
from __future__ import annotations

import shutil
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(r"d:\downpour-godot")
SRC = ROOT / "assets" / "maps" / "region_stredovek.png"
BACKUP = ROOT / "tools" / "backup_maps_orig" / "region_stredovek.png"


def main() -> None:
    BACKUP.parent.mkdir(parents=True, exist_ok=True)
    if not BACKUP.exists():
        shutil.copy2(SRC, BACKUP)
    im = Image.open(BACKUP).convert("RGBA")
    w, h = im.size
    arr = np.array(im, dtype=np.float32)

    # Desaturate bright pastel textbook fill into warm antique parchment + preserve crisp dark borders/rivers
    lum = 0.299 * arr[:, :, 0] + 0.587 * arr[:, :, 1] + 0.114 * arr[:, :, 2]
    # Softly flatten mid-density blurry print clutter via median/unsharp separation while sharpening coastlines
    sharp = np.array(im.filter(ImageFilter.UnsharpMask(radius=1.4, percent=140, threshold=4)), dtype=np.float32)
    s_lum = 0.299 * sharp[:, :, 0] + 0.587 * sharp[:, :, 1] + 0.114 * sharp[:, :, 2]

    # Map luminance onto antique vellum cream (224,202,158) <-> sepia ink (42,30,20)
    t = np.clip((s_lum - 36.0) / 185.0, 0.0, 1.0)
    ink_r = 38.0 + t * 194.0
    ink_g = 26.0 + t * 176.0
    ink_b = 18.0 + t * 134.0
    parch = np.stack([ink_r, ink_g, ink_b], axis=2)

    # Blend subtle olive/gold/ocean undertone from original where gentle (keep zero harsh textbook blocks)
    graded = parch * 0.72 + sharp[:, :, :3] * 0.28

    # Warm rag paper weave + outer antique sepia border vignette
    rng = np.random.default_rng(1348)
    grain = rng.normal(0.0, 3.2, (h, w, 1))
    yy, xx = np.mgrid[0:h, 0:w]
    vx = (xx / w - 0.5) * 1.15
    vy = (yy / h - 0.5)
    vig = np.clip(1.0 - np.clip(np.sqrt(vx * vx + vy * vy) - 0.38, 0.0, 1.0) * 0.78, 0.42, 1.0)
    graded = np.clip((graded + grain) * vig[:, :, None], 0, 255).astype(np.uint8)
    out = Image.fromarray(graded, "RGB").convert("RGBA")

    # Ornate antique cartographic double-ruled frame matching Prohibicia & Antika
    d = ImageDraw.Draw(out)
    d.rectangle([14, 14, w - 15, h - 15], outline=(46, 32, 20, 235), width=4)
    d.rectangle([24, 24, w - 25, h - 25], outline=(98, 72, 40, 210), width=2)
    for (cx, cy) in [(24, 24), (w - 25, 24), (24, h - 25), (w - 25, h - 25)]:
        d.ellipse([cx - 8, cy - 8, cx + 8, cy + 8], fill=(162, 118, 52, 235), outline=(42, 28, 18, 255), width=2)

    out.save(SRC, optimize=True)
    print(f"Remastered {SRC} ({w}x{h}) cleanly from {BACKUP}.")


if __name__ == "__main__":
    main()
