"""Generate crisp 256x256 Woodcut Renaissance Czech suit icons (Hearts, Leaves, Acorns, Bells).

Supersampled at 1024x1024 and downsampled via Lanczos for razor-sharp ink contours
(#120D08), warm antique-gold rim highlights, and instant silhouette recognition.
Preserves `tools/backup_suits_orig/` untouched.
"""

import math
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
REPO_ROOT = os.path.abspath(os.path.join(SCRIPT_DIR, ".."))
OUT_DIR = os.path.join(REPO_ROOT, "assets", "ui", "suits")

S = 1024  # supersample size
INK = (18, 13, 8, 255)
GOLD_RIM = (242, 206, 128, 255)


def _finalize(hi: Image.Image, out_name: str):
    out_path = os.path.join(OUT_DIR, out_name)
    final = hi.resize((256, 256), Image.Resampling.LANCZOS)
    final.save(out_path, "PNG")
    print(f"SAVED {out_path} ({final.size[0]}x{final.size[1]})")


def _add_contour_and_halo(mask: Image.Image, fill_rgba: Image.Image, contour_px: int = 18, halo_px: int = 6) -> Image.Image:
    """Composites a warm gold outer halo + bold #120D08 woodcut ink contour around fill_rgba."""
    arr_m = np.array(mask, dtype=np.uint8)
    # Dilate for ink contour
    ink_m = mask.filter(ImageFilter.MaxFilter(contour_px * 2 + 1))
    halo_m = mask.filter(ImageFilter.MaxFilter((contour_px + halo_px) * 2 + 1))

    out = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    halo_layer = Image.new("RGBA", (S, S), (244, 214, 144, 170))
    out.paste(halo_layer, (0, 0), halo_m)

    ink_layer = Image.new("RGBA", (S, S), INK)
    out.paste(ink_layer, (0, 0), ink_m)

    out.paste(fill_rgba, (0, 0), mask)
    return out


def make_hearts():
    # Parametric classic symmetrical heart
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    x = (xx - S * 0.5) / (S * 0.34)
    y = -(yy - S * 0.53) / (S * 0.34)  # +y up
    # Classic heart implicit curve: (x^2 + y^2 - 1)^3 - x^2 * y^3 <= 0
    # Slightly widen & sharpen tip for iconic silhouette
    xs = x * 0.96
    ys = y + 0.14 - 0.10 * np.abs(xs) ** 0.85
    val = (xs ** 2 + ys ** 2 - 1.0) ** 3 - (xs ** 2) * (ys ** 3)
    inside = val <= 0.0

    mask = Image.fromarray((inside.astype(np.uint8) * 255), mode="L")
    fill = np.zeros((S, S, 4), dtype=np.uint8)
    # Gradient + woodcut shading
    light = np.clip(0.55 - 0.38 * x + 0.35 * y, 0.0, 1.0)
    r = np.clip(165 + light * 90, 0, 255)
    g = np.clip(22 + light * 58, 0, 255)
    b = np.clip(28 + light * 48, 0, 255)
    # Glossy upper-left specular crescent
    spec = ((x + 0.38) ** 2 + (y - 0.36) ** 2) < 0.09
    r[spec] = 255
    g[spec] = 148
    b[spec] = 138
    # Subtle woodcut cross-hatching on lower-right shadow lobe (radially feathered)
    lobe_d = np.sqrt(((x - 0.30) / 0.55) ** 2 + ((y + 0.18) / 0.55) ** 2)
    hatch = (((xx + yy) % 24) < 5) & (lobe_d < 1.0)
    r[hatch] *= 0.68
    g[hatch] *= 0.68
    b[hatch] *= 0.68

    fill[..., 0] = r.astype(np.uint8)
    fill[..., 1] = g.astype(np.uint8)
    fill[..., 2] = b.astype(np.uint8)
    fill[..., 3] = 255
    res = _add_contour_and_halo(mask, Image.fromarray(fill, "RGBA"), contour_px=18, halo_px=6)
    _finalize(res, "suit_cerven.png")


def make_leaves():
    # Unmistakable Bohemian spade-shaped Linden/Oak leaf with stem, midrib, and veins
    mask = Image.new("L", (S, S), 0)
    draw = ImageDraw.Draw(mask)
    cx = S * 0.50
    # Leaf blade polygon (heart-base linden leaf pointing UP)
    pts = []
    # Right side from stem notch (y=750) up to sharp tip (y=130)
    n_pts = 80
    for i in range(n_pts + 1):
        t = i / n_pts
        # Parametric leaf outline
        ang = t * math.pi
        w = math.sin(ang) ** 0.72 * (1.0 - 0.25 * t) * 320.0
        # Slight cordate notch at base
        y = 740.0 - t * 610.0 + (1.0 - t) ** 2 * 55.0 * math.cos(t * math.pi)
        pts.append((cx + w, y))
    for i in range(n_pts, -1, -1):
        t = i / n_pts
        ang = t * math.pi
        w = math.sin(ang) ** 0.72 * (1.0 - 0.25 * t) * 320.0
        y = 740.0 - t * 610.0 + (1.0 - t) ** 2 * 55.0 * math.cos(t * math.pi)
        pts.append((cx - w, y))
    draw.polygon(pts, fill=255)
    # Curved stem at bottom
    draw.polygon([
        (cx - 22, 725), (cx + 22, 725),
        (cx + 26, 845), (cx + 52, 905),
        (cx + 6, 915), (cx - 18, 845),
    ], fill=255)

    # Rich two-tone green woodcut fill + crisp pale-gold midrib & veins
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    fill = np.zeros((S, S, 4), dtype=np.uint8)
    right_side = xx >= cx
    r = np.where(right_side, 30, 62)
    g = np.where(right_side, 132, 198)
    b = np.where(right_side, 64, 96)
    # Shading gradient
    grad = np.clip(1.12 - (yy / S) * 0.34, 0.72, 1.15)
    r = np.clip(r * grad, 0, 255)
    g = np.clip(g * grad, 0, 255)
    b = np.clip(b * grad, 0, 255)
    fill[..., 0] = r.astype(np.uint8)
    fill[..., 1] = g.astype(np.uint8)
    fill[..., 2] = b.astype(np.uint8)
    fill[..., 3] = 255
    fill_img = Image.fromarray(fill, "RGBA")
    fdraw = ImageDraw.Draw(fill_img)
    # Crisp central midrib & 3 pairs of angled leaf veins in warm cream-gold
    vein_col = (224, 240, 178, 255)
    fdraw.line([(cx, 885), (cx, 170)], fill=vein_col, width=16)
    for vy, vw, dy in [(640, 190, 105), (490, 175, 105), (345, 120, 85)]:
        fdraw.line([(cx, vy), (cx - vw, vy - dy)], fill=vein_col, width=12)
        fdraw.line([(cx, vy), (cx + vw, vy - dy)], fill=vein_col, width=12)

    res = _add_contour_and_halo(mask, fill_img, contour_px=18, halo_px=6)
    _finalize(res, "suit_zelen.png")


def make_acorns():
    # Distinct Bohemian Acorn: cross-hatched dark cap + twig stem + smooth amber-gold pointed nut
    mask = Image.new("L", (S, S), 0)
    mdraw = ImageDraw.Draw(mask)
    fill_img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    fdraw = ImageDraw.Draw(fill_img)

    cx, cy = S * 0.50, S * 0.54
    # Nut body (egg-like pointed bottom)
    nut_pts = []
    for i in range(64):
        a = i * math.tau / 64.0
        sx = math.sin(a)
        cy_a = math.cos(a)
        rx = 225.0 * (1.0 - 0.18 * max(0.0, -cy_a))
        ry = 285.0 if cy_a < 0 else 220.0
        nut_pts.append((cx + sx * rx, cy - cy_a * ry + 55.0))
    mdraw.polygon(nut_pts, fill=255)

    # Nut gradient fill
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    dx = (xx - cx) / 230.0
    dy = (yy - (cy + 55.0)) / 270.0
    light = np.clip(0.58 - 0.42 * dx - 0.25 * dy, 0.0, 1.0)
    arr = np.zeros((S, S, 4), dtype=np.uint8)
    arr[..., 0] = np.clip(148 + light * 98, 0, 255).astype(np.uint8)
    arr[..., 1] = np.clip(82 + light * 88, 0, 255).astype(np.uint8)
    arr[..., 2] = np.clip(28 + light * 48, 0, 255).astype(np.uint8)
    arr[..., 3] = 255
    # Specular highlight on left cheek of nut
    spec = ((dx + 0.34) ** 2 * 1.4 + (dy - 0.05) ** 2) < 0.075
    arr[spec, 0] = 248
    arr[spec, 1] = 208
    arr[spec, 2] = 128
    fill_img = Image.fromarray(arr, "RGBA")
    fdraw = ImageDraw.Draw(fill_img)

    # Acorn cupule cap (wide scalloped dome on top)
    cap_pts = []
    for i in range(41):
        t = i / 40.0
        ang = math.pi * t
        px = cx - math.cos(ang) * 265.0
        py = 445.0 - math.sin(ang) * 215.0
        cap_pts.append((px, py))
    # Slightly curved bottom rim of cap
    for i in range(21):
        t = i / 20.0
        px = cx + 265.0 - t * 530.0
        py = 445.0 + math.sin(t * math.pi) * 44.0
        cap_pts.append((px, py))
    mdraw.polygon(cap_pts, fill=255)
    fdraw.polygon(cap_pts, fill=(102, 62, 32, 255))

    # Cross-hatched woodcut diamond pattern on cap (over warm dark umber cap fill)
    cap_mask = Image.new("L", (S, S), 0)
    ImageDraw.Draw(cap_mask).polygon(cap_pts, fill=255)
    hatch_img = Image.new("RGBA", (S, S), (96, 56, 26, 255))
    hdraw = ImageDraw.Draw(hatch_img)
    for k in range(-600, 1400, 44):
        hdraw.line([(k, 160), (k + 340, 520)], fill=(214, 168, 92, 230), width=7)
        hdraw.line([(k + 340, 160), (k, 520)], fill=(38, 22, 10, 230), width=8)
    fill_img.paste(hatch_img, (0, 0), cap_mask)
    # Bold ink separation line under cap
    fdraw.line(cap_pts[40:] + [cap_pts[0]], fill=INK, width=16)

    # Stem at top
    stem_pts = [(cx - 24, 245), (cx + 24, 245), (cx + 44, 125), (cx - 4, 115)]
    mdraw.polygon(stem_pts, fill=255)
    fdraw.polygon(stem_pts, fill=(122, 76, 38, 255))

    res = _add_contour_and_halo(mask, fill_img, contour_px=18, halo_px=6)
    _finalize(res, "suit_zalud.png")


def make_bells():
    # Classic Bohemian Gold Hawk-Bell (Kule): top loop, spherical bell, equatorial ridge, bottom slit & holes
    mask = Image.new("L", (S, S), 0)
    mdraw = ImageDraw.Draw(mask)
    cx, cy = S * 0.50, S * 0.55
    r_bell = 290.0

    # Top suspension ring
    mdraw.ellipse([cx - 88, 128, cx + 88, 296], fill=255)
    # Main bell sphere
    mdraw.ellipse([cx - r_bell, cy - r_bell, cx + r_bell, cy + r_bell], fill=255)
    # Equatorial ridge band
    mdraw.rounded_rectangle([cx - r_bell - 22, cy - 36, cx + r_bell + 22, cy + 36], radius=24, fill=255)

    # Rich antique-gold shading
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    dx = (xx - cx) / r_bell
    dy = (yy - cy) / r_bell
    light = np.clip(0.56 - 0.42 * dx - 0.34 * dy, 0.0, 1.0)
    arr = np.zeros((S, S, 4), dtype=np.uint8)
    arr[..., 0] = np.clip(175 + light * 80, 0, 255).astype(np.uint8)
    arr[..., 1] = np.clip(120 + light * 105, 0, 255).astype(np.uint8)
    arr[..., 2] = np.clip(28 + light * 75, 0, 255).astype(np.uint8)
    arr[..., 3] = 255
    # Bright gold specular band
    spec = ((dx + 0.30) ** 2 + (dy + 0.34) ** 2) < 0.085
    arr[spec, 0] = 255
    arr[spec, 1] = 242
    arr[spec, 2] = 165
    fill_img = Image.fromarray(arr, "RGBA")
    fdraw = ImageDraw.Draw(fill_img)

    # Inner hole of top loop
    fdraw.ellipse([cx - 42, 174, cx + 42, 252], fill=INK)
    # Bold equatorial ridge outline
    fdraw.rounded_rectangle([cx - r_bell - 14, cy - 30, cx + r_bell + 14, cy + 30], radius=20, fill=(238, 188, 68, 255), outline=INK, width=14)
    # Classic hawk-bell lower slit + twin sound-holes
    fdraw.ellipse([cx - 125, cy + 88, cx - 35, cy + 178], fill=INK)
    fdraw.ellipse([cx + 35, cy + 88, cx + 125, cy + 178], fill=INK)
    fdraw.line([(cx - 80, cy + 133), (cx + 80, cy + 133)], fill=INK, width=32)
    fdraw.line([(cx, cy + 133), (cx, cy + r_bell - 8)], fill=INK, width=32)

    res = _add_contour_and_halo(mask, fill_img, contour_px=18, halo_px=6)
    _finalize(res, "suit_gula.png")


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    make_hearts()
    make_leaves()
    make_acorns()
    make_bells()


if __name__ == "__main__":
    main()
