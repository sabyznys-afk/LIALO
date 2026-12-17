#!/usr/bin/env python3
"""Integrate the 4 user-provided RGBA suit symbols into LIALO production UI/gameplay assets.

- Non-destructive: backs up prior production PNGs to tools/backup_suits_orig/ once.
- Centers and normalizes each symbol inside 512x512 with balanced padding.
- Generates 512x512 masters, 128x128 dark-UI variants (warm rim), 128x128 light-parchment variants,
  and 64x64 contour-stabilized LialoIcons variants.
"""

from __future__ import annotations

import shutil
import sys
from pathlib import Path

import numpy as np
from PIL import Image

REPO_ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(REPO_ROOT / "tools"))

from integrate_human_suits import (  # noqa: E402
    DARK_RIM_RGB,
    ICONS_DIR,
    MASTER_DIR,
    PARCH_DIR,
    SUIT_ICON_MAP,
    SUITS_DIR,
    backup_once,
    build_dark_ui_variant,
    build_small_icon,
)

USER_SUIT_SOURCES: dict[str, Path] = {
    "zelen": Path(r"C:/Users/arnos/.gemini/antigravity/brain/8c2daa1d-7136-4feb-b4ff-348cf186f72b/.user_uploaded/media_1797548831950_57f7898a.png"),
    "zalud": Path(r"C:/Users/arnos/.gemini/antigravity/brain/8c2daa1d-7136-4feb-b4ff-348cf186f72b/.user_uploaded/media_1797548831959_3ffb4545.png"),
    "gula": Path(r"C:/Users/arnos/.gemini/antigravity/brain/8c2daa1d-7136-4feb-b4ff-348cf186f72b/.user_uploaded/media_1797548831965_1ae58878.png"),
    "cerven": Path(r"C:/Users/arnos/.gemini/antigravity/brain/8c2daa1d-7136-4feb-b4ff-348cf186f72b/.user_uploaded/media_1797548831976_3cfec9c1.png"),
}


def normalize_centered_rgba(src_path: Path, canvas_size: int = 512, margin: int = 28) -> Image.Image:
    """Crop to non-transparent bounding box and center cleanly inside canvas_size x canvas_size."""
    im = Image.open(src_path).convert("RGBA")
    arr = np.asarray(im)
    nz = np.argwhere(arr[..., 3] > 8)
    if nz.size == 0:
        raise ValueError(f"Empty alpha channel in {src_path}")
    y0, x0 = nz.min(axis=0)
    y1, x1 = nz.max(axis=0) + 1
    cropped = im.crop((int(x0), int(y0), int(x1), int(y1)))

    target_max = canvas_size - 2 * margin
    scale = min(target_max / cropped.width, target_max / cropped.height)
    new_w = max(1, int(round(cropped.width * scale)))
    new_h = max(1, int(round(cropped.height * scale)))
    resized = cropped.resize((new_w, new_h), Image.Resampling.LANCZOS)

    out = Image.new("RGBA", (canvas_size, canvas_size), (0, 0, 0, 0))
    ox = (canvas_size - new_w) // 2
    oy = (canvas_size - new_h) // 2
    out.alpha_composite(resized, (ox, oy))
    return out


def main() -> int:
    MASTER_DIR.mkdir(parents=True, exist_ok=True)
    PARCH_DIR.mkdir(parents=True, exist_ok=True)
    ICONS_DIR.mkdir(parents=True, exist_ok=True)

    for sid, src_path in USER_SUIT_SOURCES.items():
        if not src_path.exists():
            raise FileNotFoundError(f"Missing uploaded suit PNG: {src_path}")

        master_out = MASTER_DIR / f"suit_{sid}_master.png"
        parch_out = PARCH_DIR / f"suit_{sid}_parchment.png"
        prod_suit = SUITS_DIR / f"suit_{sid}.png"
        prod_icon = ICONS_DIR / SUIT_ICON_MAP[sid]

        backup_once(master_out, master_out.name)
        backup_once(parch_out, parch_out.name)
        backup_once(prod_suit, prod_suit.name)
        backup_once(prod_icon, prod_icon.name)

        master = normalize_centered_rgba(src_path, 512, 28)
        master.save(master_out, "PNG", optimize=True)

        parch_128 = master.resize((128, 128), Image.Resampling.LANCZOS)
        parch_128.save(parch_out, "PNG", optimize=True)

        dark_512 = build_dark_ui_variant(master, DARK_RIM_RGB[sid])
        dark_128 = dark_512.resize((128, 128), Image.Resampling.LANCZOS)
        dark_128.save(prod_suit, "PNG", optimize=True)

        icon_64 = build_small_icon(dark_512, 64)
        icon_64.save(prod_icon, "PNG", optimize=True)

        print(f"[{sid}] integrated -> {master_out.name}, {prod_suit.name}, {parch_out.name}, {prod_icon.name}")

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
