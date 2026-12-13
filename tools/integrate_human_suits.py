#!/usr/bin/env python3
"""Integrate friend-provided original suit symbols from assets_raw_human/suits/ into production UI/gameplay assets.

- Non-destructive: backs up prior production PNGs to tools/backup_suits_orig/ once.
- Never modifies assets_raw_human/suits/.
- Generates 512x512 masters, 128x128 dark-UI variants, 128x128 light-parchment variants,
  and 64x64 contour-stabilized LialoIcons variants.
"""

from __future__ import annotations

import shutil
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

REPO_ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(REPO_ROOT / "tools"))

from human_art_ingest import (  # noqa: E402
    INK_RGB,
    RAW_SUITS_DIR,
    SUIT_SPECS,
    build_enclosed_interior_mask,
    normalize_pencil_sketch,
    sha256_file,
)

BACKUP_DIR = REPO_ROOT / "tools" / "backup_suits_orig"
SUITS_DIR = REPO_ROOT / "assets" / "ui" / "suits"
MASTER_DIR = SUITS_DIR / "master"
PARCH_DIR = SUITS_DIR / "parchment"
ICONS_DIR = REPO_ROOT / "assets" / "ui" / "icons"

SUIT_ICON_MAP = {
    "cerven": "icon_heart.png",
    "zelen": "icon_leaves.png",
    "zalud": "icon_acorn.png",
    "gula": "icon_bell.png",
}

DARK_RIM_RGB = {
    "cerven": (244, 226, 192),
    "zelen": (236, 226, 194),
    "zalud": (242, 224, 186),
    "gula": (248, 232, 190),
}


def backup_once(src: Path, dst_name: str) -> None:
    BACKUP_DIR.mkdir(parents=True, exist_ok=True)
    dst = BACKUP_DIR / dst_name
    if src.exists() and not dst.exists():
        shutil.copy2(src, dst)


def build_dark_ui_variant(master_rgba: Image.Image, rim_rgb: tuple[int, int, int]) -> Image.Image:
    """Add a subtle warm parchment/gold edge rim so #120D08 woodcut ink pops on dark walnut HUDs."""
    alpha = master_rgba.getchannel("A")
    # Dilate alpha gently by ~5px at 512px scale -> crisp ~1.25px warm outline at 128px
    dilated = alpha.filter(ImageFilter.MaxFilter(11)).filter(ImageFilter.GaussianBlur(radius=1.8))
    d_arr = np.asarray(dilated, dtype=np.float32) / 255.0
    rim = np.zeros((master_rgba.height, master_rgba.width, 4), dtype=np.uint8)
    rim[..., 0] = rim_rgb[0]
    rim[..., 1] = rim_rgb[1]
    rim[..., 2] = rim_rgb[2]
    rim[..., 3] = np.clip(d_arr * 225.0, 0, 230).astype(np.uint8)
    out = Image.fromarray(rim, mode="RGBA")
    out.alpha_composite(master_rgba)
    return out


def build_small_icon(dark_512: Image.Image, size_px: int = 64) -> Image.Image:
    """Contour-stabilized icon downsampling for 16-32px button badges."""
    a = dark_512.getchannel("A")
    # Lightly reinforce outer alpha silhouette before LANCZOS downsampling
    stab_a = Image.fromarray(
        np.maximum(np.asarray(a, dtype=np.uint8), (np.asarray(a.filter(ImageFilter.MaxFilter(3)), dtype=np.uint8) * 0.65).astype(np.uint8)),
        mode="L",
    )
    reinforced = dark_512.copy()
    reinforced.putalpha(stab_a)
    return reinforced.resize((size_px, size_px), Image.Resampling.LANCZOS)


def main() -> int:
    MASTER_DIR.mkdir(parents=True, exist_ok=True)
    PARCH_DIR.mkdir(parents=True, exist_ok=True)
    ICONS_DIR.mkdir(parents=True, exist_ok=True)

    for spec in SUIT_SPECS:
        sid = spec["id"]
        raw_path = RAW_SUITS_DIR / spec["raw"]
        if not raw_path.exists():
            raise FileNotFoundError(f"Missing original friend suit drawing: {raw_path}")

        prod_suit = SUITS_DIR / f"suit_{sid}.png"
        prod_icon = ICONS_DIR / SUIT_ICON_MAP[sid]
        backup_once(prod_suit, prod_suit.name)
        backup_once(prod_icon, prod_icon.name)

        ink_rgba, _orig_rev, _stats = normalize_pencil_sketch(raw_path, 512)
        wash_mask = build_enclosed_interior_mask(ink_rgba)

        # Master 512x512 RGBA: full crisp interior wash + #120D08 friend ink linework
        wr, wg, wb = spec["wash_rgb"]
        wash_rgba = np.zeros((512, 512, 4), dtype=np.uint8)
        wash_rgba[..., 0] = wr
        wash_rgba[..., 1] = wg
        wash_rgba[..., 2] = wb
        wash_rgba[..., 3] = np.clip(wash_mask * 235.0, 0, 240).astype(np.uint8)

        master = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
        master.alpha_composite(Image.fromarray(wash_rgba, mode="RGBA"))
        master.alpha_composite(ink_rgba)

        master_out = MASTER_DIR / f"suit_{sid}_master.png"
        master.save(master_out, "PNG", optimize=True)

        # Light parchment variant (128x128)
        parch_128 = master.resize((128, 128), Image.Resampling.LANCZOS)
        parch_out = PARCH_DIR / f"suit_{sid}_parchment.png"
        parch_128.save(parch_out, "PNG", optimize=True)

        # Dark walnut UI variant (128x128) -> replaces assets/ui/suits/suit_<id>.png
        dark_512 = build_dark_ui_variant(master, DARK_RIM_RGB[sid])
        dark_128 = dark_512.resize((128, 128), Image.Resampling.LANCZOS)
        dark_128.save(prod_suit, "PNG", optimize=True)

        # Small icon variant (64x64) -> replaces assets/ui/icons/icon_<name>.png
        icon_64 = build_small_icon(dark_512, 64)
        icon_64.save(prod_icon, "PNG", optimize=True)

        print(f"[{sid}] src_sha256={sha256_file(raw_path)[:16]} -> master={master_out.name}, dark={prod_suit.name}, parch={parch_out.name}, icon={prod_icon.name}")

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
