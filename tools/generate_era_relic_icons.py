#!/usr/bin/env python3
"""Generate 5 Era Relic 2D icons (256x256 RGBA, supersampled from 512x512)
in LIALO's Central European Woodcut Renaissance style (#120D08 ink contours,
cross-hatching, and antique gold / era-tinted washes).
"""

from __future__ import annotations

import math
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SIZE = 512
OUT_SIZE = 256
INK = (18, 13, 8, 255)  # #120D08
GOLD_LIGHT = (248, 218, 128, 255)
GOLD_MID = (214, 168, 76, 255)
GOLD_DARK = (138, 96, 36, 255)
PARCHMENT = (240, 228, 203, 255)

OUT_DIR = Path(__file__).resolve().parent.parent / "assets" / "relics"


def _new_canvas() -> tuple[Image.Image, ImageDraw.ImageDraw]:
    img = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img, "RGBA")


def _apply_woodcut_shading(img: Image.Image, seed: int = 1) -> Image.Image:
    """Add subtle woodcut grain/hatching modulation to opaque pixels."""
    arr = np.array(img, dtype=np.float32)
    alpha = arr[..., 3]
    mask = alpha > 20
    if not np.any(mask):
        return img

    yy, xx = np.mgrid[0:SIZE, 0:SIZE]
    # Diagonal woodcut hatching lines
    hatch = np.sin((xx + yy * 0.85) * 0.42 + seed * 1.3)
    # Luminance-dependent crosshatch darkening on shadow side (bottom-right)
    shadow_bias = np.clip((xx + yy - SIZE * 0.85) / (SIZE * 0.9), 0.0, 1.0)
    lum = (0.299 * arr[..., 0] + 0.587 * arr[..., 1] + 0.114 * arr[..., 2]) / 255.0
    hatch_strength = np.where((hatch > 0.55) & (lum < 0.72), 0.12 * shadow_bias, 0.0)
    # Subtle warm paper/engraving micro-noise
    rng = np.random.default_rng(seed)
    grain = rng.normal(0.0, 4.5, (SIZE, SIZE))

    for c in range(3):
        ch = arr[..., c]
        ch = ch * (1.0 - hatch_strength) + grain
        arr[..., c] = np.where(mask, np.clip(ch, 0, 255), 0)

    return Image.fromarray(arr.astype(np.uint8), "RGBA")


def _draw_medallion_ring(draw: ImageDraw.ImageDraw, cx: int, cy: int, r_outer: int, r_inner: int,
                         fill_mid: tuple[int, int, int, int], fill_dark: tuple[int, int, int, int]) -> None:
    """Draw a beveled woodcut ring frame."""
    draw.ellipse((cx - r_outer, cy - r_outer, cx + r_outer, cy + r_outer), fill=fill_dark, outline=INK, width=7)
    draw.ellipse((cx - r_outer + 8, cy - r_outer + 8, cx + r_outer - 8, cy + r_outer - 8),
                 fill=fill_mid, outline=INK, width=4)
    draw.ellipse((cx - r_inner, cy - r_inner, cx + r_inner, cy + r_inner),
                 fill=(34, 24, 16, 255), outline=INK, width=6)


def _save_supersampled(img: Image.Image, filename: str, seed: int) -> None:
    shaded = _apply_woodcut_shading(img, seed=seed)
    # Crisp slight outer ink reinforcement via alpha edge
    out = shaded.resize((OUT_SIZE, OUT_SIZE), Image.Resampling.LANCZOS)
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    out.save(OUT_DIR / filename, "PNG")


def build_scarab() -> Image.Image:
    """REL_ERA_SCARAB: Sun Scarab — Egyptian winged solar disk & lapis-gold scarab."""
    img, d = _new_canvas()
    cx, cy = 256, 266

    # Radiating sun rays behind
    for i in range(16):
        ang = (i / 16.0) * math.tau
        r1 = 110
        r2 = 222 if i % 2 == 0 else 184
        w = 18 if i % 2 == 0 else 11
        perp = ang + math.pi * 0.5
        p0 = (cx + math.cos(ang) * r1 + math.cos(perp) * w * 0.4,
              cy + math.sin(ang) * r1 + math.sin(perp) * w * 0.4)
        p1 = (cx + math.cos(ang) * r1 - math.cos(perp) * w * 0.4,
              cy + math.sin(ang) * r1 - math.sin(perp) * w * 0.4)
        p2 = (cx + math.cos(ang) * r2, cy + math.sin(ang) * r2)
        d.polygon([p0, p1, p2], fill=GOLD_MID if i % 2 == 0 else GOLD_DARK, outline=INK, width=4)

    # Outstretched Falcon/Scarab Wings (left & right)
    for side in (-1, 1):
        wing_pts = [
            (cx + side * 44, cy - 10),
            (cx + side * 214, cy - 78),
            (cx + side * 202, cy - 20),
            (cx + side * 172, cy + 28),
            (cx + side * 120, cy + 56),
            (cx + side * 48, cy + 36),
        ]
        d.polygon(wing_pts, fill=GOLD_MID, outline=INK, width=6)
        # Feather ribs
        for f in range(4):
            y_off = -44 + f * 26
            d.line([(cx + side * 54, cy + y_off * 0.4), (cx + side * (196 - f * 18), cy + y_off)],
                   fill=INK, width=4)
            # Lapis inlay accent on upper wing
            if f == 0:
                d.polygon([
                    (cx + side * 66, cy - 14),
                    (cx + side * 170, cy - 54),
                    (cx + side * 160, cy - 30),
                    (cx + side * 68, cy + 2),
                ], fill=(42, 92, 136, 255), outline=INK, width=3)

    # Solar Disk held above
    d.ellipse((cx - 46, cy - 168, cx + 46, cy - 76), fill=GOLD_LIGHT, outline=INK, width=6)
    d.ellipse((cx - 28, cy - 150, cx + 28, cy - 94), fill=(216, 118, 42, 255), outline=INK, width=4)

    # Scarab Legs
    for side in (-1, 1):
        for ly, dy in [(-46, -24), (0, -4), (48, 28)]:
            d.line([(cx + side * 48, cy + ly), (cx + side * 86, cy + ly + dy), (cx + side * 96, cy + ly + dy + 22)],
                   fill=INK, width=9)
            d.line([(cx + side * 48, cy + ly), (cx + side * 86, cy + ly + dy), (cx + side * 96, cy + ly + dy + 22)],
                   fill=GOLD_DARK, width=4)

    # Scarab Body (thorax + elytra)
    d.ellipse((cx - 64, cy - 72, cx + 64, cy + 104), fill=(36, 84, 118, 255), outline=INK, width=7)
    # Gold thorax
    d.chord((cx - 58, cy - 70, cx + 58, cy + 8), 180, 360, fill=GOLD_MID, outline=INK, width=5)
    # Wing seam & highlights
    d.line([(cx, cy - 26), (cx, cy + 102)], fill=INK, width=5)
    d.arc((cx - 48, cy - 10, cx - 6, cy + 86), 110, 250, fill=GOLD_LIGHT, width=4)
    d.arc((cx + 6, cy - 10, cx + 48, cy + 86), 290, 70, fill=GOLD_LIGHT, width=4)
    return img


def build_laurel() -> Image.Image:
    """REL_ERA_LAUREL: Iron Laurel — Roman imperial wreath of iron-bronze & crimson ribbon."""
    img, d = _new_canvas()
    cx, cy = 256, 256
    iron_light = (196, 198, 204, 255)
    iron_mid = (132, 136, 144, 255)
    iron_dark = (74, 76, 84, 255)
    crimson = (156, 38, 34, 255)

    # Crimson imperial ribbons at base
    for side in (-1, 1):
        rib = [
            (cx + side * 10, cy + 132),
            (cx + side * 96, cy + 194),
            (cx + side * 72, cy + 218),
            (cx + side * 46, cy + 196),
            (cx + side * 26, cy + 220),
            (cx + side * 2, cy + 158),
        ]
        d.polygon(rib, fill=crimson, outline=INK, width=5)

    # Left & Right Laurel Branches
    for side in (-1, 1):
        # Stem arc
        pts_stem = []
        for t in range(16):
            frac = t / 15.0
            ang = math.radians(102 + frac * 140) if side == -1 else math.radians(78 - frac * 140)
            r = 152
            pts_stem.append((cx + math.cos(ang) * r, cy + math.sin(ang) * r))
        d.line(pts_stem, fill=INK, width=12)
        d.line(pts_stem, fill=GOLD_DARK, width=6)

        # Leaves along stem
        for i in range(9):
            frac = (i + 0.6) / 9.5
            ang = math.radians(108 + frac * 130) if side == -1 else math.radians(72 - frac * 130)
            bx = cx + math.cos(ang) * 152
            by = cy + math.sin(ang) * 152
            for spread, leaf_len, col in [(-0.48, 54, iron_light), (0.48, 48, iron_mid)]:
                la = ang + spread * side
                tip = (bx + math.cos(la) * leaf_len, by + math.sin(la) * leaf_len)
                perp = la + math.pi * 0.5
                mid = (bx + math.cos(la) * leaf_len * 0.48, by + math.sin(la) * leaf_len * 0.48)
                w = 15
                leaf = [
                    (bx, by),
                    (mid[0] + math.cos(perp) * w, mid[1] + math.sin(perp) * w),
                    tip,
                    (mid[0] - math.cos(perp) * w, mid[1] - math.sin(perp) * w),
                ]
                d.polygon(leaf, fill=col, outline=INK, width=4)
                d.line([(bx, by), tip], fill=iron_dark, width=2)

    # Top imperial rosette / star clasp
    d.ellipse((cx - 26, cy - 178, cx + 26, cy - 126), fill=GOLD_MID, outline=INK, width=5)
    d.ellipse((cx - 12, cy - 164, cx + 12, cy - 140), fill=GOLD_LIGHT, outline=INK, width=3)

    # Bottom binding clasp
    d.rounded_rectangle((cx - 26, cy + 128, cx + 26, cy + 164), radius=8, fill=GOLD_MID, outline=INK, width=5)
    return img


def build_astronomical() -> Image.Image:
    """REL_ERA_ASTRONOMICAL: Prague Astronomical Astrolabe/Clock — zodiacal brass dial & moon."""
    img, d = _new_canvas()
    cx, cy = 256, 266

    # Top suspension ring
    d.ellipse((cx - 26, 22, cx + 26, 74), outline=INK, width=12)
    d.ellipse((cx - 26, 22, cx + 26, 74), outline=GOLD_MID, width=6)
    d.rectangle((cx - 16, 62, cx + 16, 92), fill=GOLD_DARK, outline=INK, width=5)

    # Outer brass bezel & inner midnight-blue celestial plate
    _draw_medallion_ring(d, cx, cy, 186, 144, GOLD_MID, GOLD_DARK)
    d.ellipse((cx - 144, cy - 144, cx + 144, cy + 144), fill=(24, 42, 74, 255), outline=INK, width=5)

    # 12 radial zodiac ticks on bezel
    for i in range(12):
        ang = (i / 12.0) * math.tau
        x0, y0 = cx + math.cos(ang) * 148, cy + math.sin(ang) * 148
        x1, y1 = cx + math.cos(ang) * 180, cy + math.sin(ang) * 180
        d.line([(x0, y0), (x1, y1)], fill=INK, width=5)

    # Off-center ecliptic zodiac ring (iconic Prague Orloj)
    ex, ey = cx + 14, cy - 20
    d.ellipse((ex - 96, ey - 96, ex + 96, ey + 96), outline=INK, width=18)
    d.ellipse((ex - 96, ey - 96, ex + 96, ey + 96), outline=GOLD_LIGHT, width=10)
    d.ellipse((ex - 96, ey - 96, ex + 96, ey + 96), outline=INK, width=3)

    # Earth center disk
    d.ellipse((cx - 32, cy - 32, cx + 32, cy + 32), fill=(62, 108, 92, 255), outline=INK, width=5)

    # Sun & Moon hands
    # Sun hand
    sun_ang = math.radians(-42)
    sx, sy = cx + math.cos(sun_ang) * 108, cy + math.sin(sun_ang) * 108
    d.line([(cx, cy), (sx, sy)], fill=INK, width=9)
    d.line([(cx, cy), (sx, sy)], fill=GOLD_LIGHT, width=4)
    d.ellipse((sx - 20, sy - 20, sx + 20, sy + 20), fill=GOLD_LIGHT, outline=INK, width=4)

    # Moon hand
    moon_ang = math.radians(145)
    mx, my = cx + math.cos(moon_ang) * 92, cy + math.sin(moon_ang) * 92
    d.line([(cx, cy), (mx, my)], fill=INK, width=8)
    d.line([(cx, cy), (mx, my)], fill=PARCHMENT, width=3)
    d.ellipse((mx - 16, my - 16, mx + 16, my + 16), fill=PARCHMENT, outline=INK, width=4)
    d.chord((mx - 16, my - 16, mx + 16, my + 16), 90, 270, fill=(44, 48, 62, 255), outline=INK, width=3)

    # Center pin
    d.ellipse((cx - 12, cy - 12, cx + 12, cy + 12), fill=GOLD_LIGHT, outline=INK, width=4)
    return img


def build_compass() -> Image.Image:
    """REL_ERA_COMPASS: Tempest Compass — Age of Exploration brass mariner's rose."""
    img, d = _new_canvas()
    cx, cy = 256, 264

    # Top gimbal ring
    d.ellipse((cx - 24, 24, cx + 24, 72), outline=INK, width=11)
    d.ellipse((cx - 24, 24, cx + 24, 72), outline=GOLD_MID, width=5)

    # Brass housing + parchment dial
    _draw_medallion_ring(d, cx, cy, 182, 148, GOLD_MID, GOLD_DARK)
    d.ellipse((cx - 148, cy - 148, cx + 148, cy + 148), fill=PARCHMENT, outline=INK, width=5)

    # Degree ticks
    for i in range(24):
        ang = (i / 24.0) * math.tau
        r0 = 132 if i % 2 == 0 else 138
        d.line([(cx + math.cos(ang) * r0, cy + math.sin(ang) * r0),
                (cx + math.cos(ang) * 146, cy + math.sin(ang) * 146)], fill=INK, width=3)

    # Secondary 4-point rose (diagonal)
    for i in range(4):
        ang = math.radians(45 + i * 90)
        perp = ang + math.pi * 0.5
        tip = (cx + math.cos(ang) * 102, cy + math.sin(ang) * 102)
        p_l = (cx + math.cos(perp) * 18, cy + math.sin(perp) * 18)
        p_r = (cx - math.cos(perp) * 18, cy - math.sin(perp) * 18)
        d.polygon([(cx, cy), p_l, tip], fill=(46, 98, 128, 255), outline=INK, width=4)
        d.polygon([(cx, cy), tip, p_r], fill=(28, 62, 86, 255), outline=INK, width=4)

    # Primary 4-point cardinal rose
    for i in range(4):
        ang = math.radians(i * 90)
        perp = ang + math.pi * 0.5
        tip = (cx + math.cos(ang) * 134, cy + math.sin(ang) * 134)
        p_l = (cx + math.cos(perp) * 24, cy + math.sin(perp) * 24)
        p_r = (cx - math.cos(perp) * 24, cy - math.sin(perp) * 24)
        col_a = (176, 46, 38, 255) if i == 3 else GOLD_LIGHT
        col_b = (112, 26, 22, 255) if i == 3 else GOLD_DARK
        d.polygon([(cx, cy), p_l, tip], fill=col_a, outline=INK, width=4)
        d.polygon([(cx, cy), tip, p_r], fill=col_b, outline=INK, width=4)

    # Center jewel cap
    d.ellipse((cx - 18, cy - 18, cx + 18, cy + 18), fill=GOLD_MID, outline=INK, width=5)
    d.ellipse((cx - 7, cy - 7, cx + 7, cy + 7), fill=GOLD_LIGHT, outline=INK, width=2)
    return img


def build_ledger() -> Image.Image:
    """REL_ERA_LEDGER: Ouroboros Ledger — 1929 bound leather ledger & serpent-ring seal."""
    img, d = _new_canvas()

    # Bound Ledger Tome (tilted slightly for 2.5D depth)
    # Page block bottom/right edge
    d.rounded_rectangle((114, 72, 412, 444), radius=14, fill=PARCHMENT, outline=INK, width=7)
    # Leather cover
    d.rounded_rectangle((96, 58, 392, 428), radius=14, fill=(76, 44, 30, 255), outline=INK, width=7)
    # Spine band
    d.rounded_rectangle((96, 58, 144, 428), radius=12, fill=(52, 28, 18, 255), outline=INK, width=6)

    # Gold corner brackets
    for (bx, by) in [(152, 66), (344, 66), (152, 382), (344, 382)]:
        d.rectangle((bx, by, bx + 40, by + 38), fill=GOLD_MID, outline=INK, width=4)

    # Inner ruled gold frame
    d.rectangle((158, 86, 372, 400), outline=GOLD_DARK, width=4)

    # Ouroboros Serpent Ring embossed on cover
    cx, cy = 266, 242
    d.ellipse((cx - 76, cy - 76, cx + 76, cy + 76), outline=INK, width=24)
    d.ellipse((cx - 76, cy - 76, cx + 76, cy + 76), outline=GOLD_MID, width=15)
    d.ellipse((cx - 76, cy - 76, cx + 76, cy + 76), outline=GOLD_LIGHT, width=5)

    # Serpent scales/notches around ring
    for i in range(16):
        ang = (i / 16.0) * math.tau
        px = cx + math.cos(ang) * 76
        py = cy + math.sin(ang) * 76
        d.ellipse((px - 4, py - 4, px + 4, py + 4), fill=INK)

    # Serpent head biting tail at top
    head = [(cx - 18, cy - 90), (cx + 16, cy - 82), (cx + 12, cy - 62), (cx - 18, cy - 68)]
    d.polygon(head, fill=GOLD_LIGHT, outline=INK, width=4)
    d.ellipse((cx - 4, cy - 81, cx + 3, cy - 74), fill=INK)

    # Ledger bookmark ribbon
    d.polygon([(208, 428), (242, 428), (242, 482), (225, 464), (208, 482)],
              fill=(152, 36, 32, 255), outline=INK, width=5)
    return img


def main() -> None:
    specs = [
        ("REL_ERA_SCARAB.png", build_scarab, 11),
        ("REL_ERA_LAUREL.png", build_laurel, 22),
        ("REL_ERA_ASTRONOMICAL.png", build_astronomical, 33),
        ("REL_ERA_COMPASS.png", build_compass, 44),
        ("REL_ERA_LEDGER.png", build_ledger, 55),
    ]
    for fname, fn, seed in specs:
        img = fn()
        _save_supersampled(img, fname, seed)
        print(f"Generated {OUT_DIR / fname}")


if __name__ == "__main__":
    main()
