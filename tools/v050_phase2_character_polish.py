#!/usr/bin/env python3
"""LIALO v0.5.0 Phase 2 Character Polish:
1. Smooth elliptical bottom-span alpha taper for antika_amenhotep, antika_hypatia, stredovek_karel (0 [WING] flags).
2. Remove protruding horizontal desk lines & table-top props below the desk horizon on all 8 exp_* L1_torso.png
   (and matching L3_prop.png / glow.png bottom edges if present), applying a soft woodcut walnut-shadow fade.
3. Tone back neon-cyan compass glow in objavy_bartholomew/glow.png to warm candlelit gold/amber.
"""

from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
MULTI_DIR = ROOT / "assets" / "characters" / "25d_multi"


def taper_bottom_wings(char_id: str, y_start: int = 910, max_half_w: float = 215.0) -> None:
    p = MULTI_DIR / char_id / "L1_torso.png"
    img = Image.open(p).convert("RGBA")
    arr = np.array(img, dtype=np.float32)
    h, w, _ = arr.shape
    cx = w * 0.5

    yy, xx = np.mgrid[0:h, 0:w]
    # Vertical fade in the bottom 110px
    v_t = np.clip((yy - y_start) / max(1.0, float(h - 1 - y_start)), 0.0, 1.0)
    v_mask = 1.0 - (v_t ** 1.6) * 0.92

    # Horizontal elliptical taper that pulls side wings inward near y=1023
    allowed_hw = w * 0.5 - (v_t ** 1.15) * (w * 0.5 - max_half_w)
    dist_x = np.abs(xx - cx)
    edge_soft = np.clip(1.0 - (dist_x - allowed_hw) / 36.0, 0.0, 1.0)

    combined = np.minimum(v_mask, np.where(yy >= y_start, edge_soft, 1.0))
    arr[:, :, 3] = arr[:, :, 3] * combined
    Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA").save(p, optimize=True)
    print(f"Tapered bottom wings: {char_id}/L1_torso.png")


def clean_exp_desk(char_id: str, desk_y: int, fade_h: int = 58, extra_masks: list[tuple[int, int, int, int]] | None = None) -> None:
    """Remove horizontal desk slab & props below desk_y across L1_torso (and clamp L3_prop/glow below desk_y)."""
    for fname in ("L1_torso.png", "L3_prop.png", "glow.png"):
        p = MULTI_DIR / char_id / fname
        if not p.exists():
            continue
        img = Image.open(p).convert("RGBA")
        arr = np.array(img, dtype=np.float32)
        h, w, _ = arr.shape
        yy, xx = np.mgrid[0:h, 0:w]

        # Soft woodcut fade ending cleanly at desk_y
        fade_start = max(0, desk_y - fade_h)
        t = np.clip((yy - fade_start) / max(1.0, float(desk_y - fade_start)), 0.0, 1.0)
        alpha_mul = np.where(yy >= desk_y, 0.0, np.where(yy >= fade_start, 1.0 - (t ** 1.5), 1.0))

        # Apply any side-prop / inkwell / chip masks
        if extra_masks:
            for (x0, y0, x1, y1) in extra_masks:
                in_box = (xx >= x0) & (xx <= x1) & (yy >= y0) & (yy <= y1)
                alpha_mul = np.where(in_box, 0.0, alpha_mul)

        # Darken slightly into warm walnut shadow in the last 35px before cutoff
        shadow_t = np.clip((yy - (desk_y - 38)) / 38.0, 0.0, 1.0)
        shadow_mul = np.where((yy >= desk_y - 38) & (yy < desk_y), 1.0 - 0.35 * shadow_t, 1.0)
        arr[:, :, 0] *= shadow_mul
        arr[:, :, 1] *= shadow_mul * np.where(shadow_mul < 1.0, 0.96, 1.0)
        arr[:, :, 2] *= shadow_mul * np.where(shadow_mul < 1.0, 0.90, 1.0)
        arr[:, :, 3] *= alpha_mul

        Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA").save(p, optimize=True)
    print(f"Cleaned desk slab: {char_id} (desk_y={desk_y})")


def warm_bartholomew_glow() -> None:
    p = MULTI_DIR / "objavy_bartholomew" / "glow.png"
    img = Image.open(p).convert("RGBA")
    arr = np.array(img, dtype=np.float32)
    lum = 0.299 * arr[:, :, 0] + 0.587 * arr[:, :, 1] + 0.114 * arr[:, :, 2]
    # Shift neon cyan compass glow to warm antique brass/amber candlelight
    arr[:, :, 0] = np.clip(lum * 1.15, 0, 255)
    arr[:, :, 1] = np.clip(lum * 0.84, 0, 255)
    arr[:, :, 2] = np.clip(lum * 0.42, 0, 255)
    arr[:, :, 3] = np.clip(arr[:, :, 3] * 0.72, 0, 255)
    Image.fromarray(arr.astype(np.uint8), "RGBA").save(p, optimize=True)
    print("Warmed glow: objavy_bartholomew/glow.png")


def main() -> None:
    # 1. P1 bottom-span wing tapers
    taper_bottom_wings("antika_amenhotep", y_start=900, max_half_w=205.0)
    taper_bottom_wings("antika_hypatia", y_start=895, max_half_w=205.0)
    taper_bottom_wings("stredovek_karel", y_start=905, max_half_w=210.0)

    # 2. P0 exp_* desk-slab & table-prop removal (coordinates verified visually per character)
    clean_exp_desk("exp_barnabas", desk_y=852, fade_h=54)
    clean_exp_desk("exp_barnacle_bob", desk_y=928, fade_h=55, extra_masks=[(0, 845, 145, 895), (685, 845, 768, 895)])
    clean_exp_desk("exp_ptolemos", desk_y=945, fade_h=55, extra_masks=[(20, 740, 200, 960)])
    clean_exp_desk("exp_tommy_twohats", desk_y=860, fade_h=52, extra_masks=[(40, 810, 205, 870)])
    clean_exp_desk("exp_unnamed_scribe", desk_y=830, fade_h=52)
    clean_exp_desk("exp_vaelen", desk_y=882, fade_h=54)
    clean_exp_desk("exp_vexillus", desk_y=854, fade_h=52)
    clean_exp_desk("exp_zdislava", desk_y=845, fade_h=52)

    # 3. P2 Bartholomew compass glow warmup
    warm_bartholomew_glow()


if __name__ == "__main__":
    main()
