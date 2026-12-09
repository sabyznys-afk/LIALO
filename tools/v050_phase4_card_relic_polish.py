"""v0.5.0 Phase 4: Power Cards, Relics & Shop Icons Woodcut Polish."""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
FONT_PATH = ROOT / "assets" / "fonts" / "LialoBody.ttf"


def fix_oracle_patch() -> None:
    """Blend the light rectangular cover patch in top-left of SPEC_ORACLE.png using clean parchment."""
    p = ROOT / "assets" / "cards" / "SPEC_ORACLE.png"
    arr = np.array(Image.open(p).convert("RGBA"), dtype=np.float32)
    # Sample clean parchment from right side (mirrored) to match paper grain & tone
    src = arr[44:98, 410:492, :3][:, ::-1, :]
    # Feathered mask over (x=48..130, y=44..98)
    h_box, w_box = src.shape[:2]
    yy, xx = np.mgrid[0:h_box, 0:w_box]
    fx = np.minimum(xx / 12.0, (w_box - 1 - xx) / 12.0)
    fy = np.minimum(yy / 10.0, (h_box - 1 - yy) / 10.0)
    alpha = np.clip(np.minimum(fx, fy), 0.0, 1.0)[:, :, None]

    # Match local border luminance slightly
    region = arr[44:98, 48:130, :3]
    arr[44:98, 48:130, :3] = region * (1.0 - alpha) + src * alpha
    Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA").save(p, optimize=True)
    print("Fixed SPEC_ORACLE.png top-left patch")


def soften_era_card_box(rel_path: str, box: tuple[int, int, int, int], fix_tl_corner: bool = False) -> None:
    """Feather outer rectangular border on SPEC_ERA_RA / SPEC_ERA_GOLEM into surrounding parchment."""
    p = ROOT / rel_path
    arr = np.array(Image.open(p).convert("RGBA"), dtype=np.float32)
    parch = np.median(arr[46:80, 120:190, :3], axis=(0, 1))

    if fix_tl_corner:
        # Clean diagonal strap artifact in top-left parchment corner (x=48..145, y=42..98)
        ref = np.array(Image.open(ROOT / "assets" / "cards" / "SPEC_ERA_AQUILA.png").convert("RGBA"), dtype=np.float32)
        src = ref[44:98, 48:145, :3]
        hb, wb = src.shape[:2]
        yy, xx = np.mgrid[0:hb, 0:wb]
        fx = np.minimum(xx / 10.0, (wb - 1 - xx) / 12.0)
        fy = np.minimum(yy / 10.0, (hb - 1 - yy) / 10.0)
        a = np.clip(np.minimum(fx, fy), 0.0, 1.0)[:, :, None]
        arr[44:98, 48:145, :3] = arr[44:98, 48:145, :3] * (1.0 - a) + src * a

    x0, y0, x1, y1 = box
    h, w = arr.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    # Distance inside the box edges (16px soft feather around perimeter)
    dx = np.minimum(xx - x0, x1 - xx)
    dy = np.minimum(yy - y0, y1 - yy)
    d = np.minimum(dx, dy)
    in_vicinity = (xx >= x0 - 6) & (xx <= x1 + 6) & (yy >= y0 - 6) & (yy <= y1 + 6)
    blend = np.where(in_vicinity & (d < 16), np.clip((16.0 - d) / 22.0, 0.0, 0.92), 0.0)[:, :, None]
    arr[:, :, :3] = arr[:, :, :3] * (1.0 - blend) + parch[None, None, :] * blend
    Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA").save(p, optimize=True)
    print(f"Softened box vignette: {rel_path}")


def engrave_era_numerals() -> None:
    """Replace duplicate 'X' in the 5 SPEC_ERA_* top seals with unique XVII..XXI numerals."""
    mapping = [
        ("assets/cards/SPEC_ERA_RA.png", "XVII"),
        ("assets/cards/SPEC_ERA_AQUILA.png", "XVIII"),
        ("assets/cards/SPEC_ERA_GOLEM.png", "XIX"),
        ("assets/cards/SPEC_ERA_KRAKEN.png", "XX"),
        ("assets/cards/SPEC_ERA_TOMMY.png", "XXI"),
    ]
    cx, cy = 312, 73
    inner_r = 17.5

    for rel_path, numeral in mapping:
        p = ROOT / rel_path
        img = Image.open(p).convert("RGBA")
        arr = np.array(img, dtype=np.float32)

        # Sample clean seal parchment color inside seal rim
        seal_parch = np.median(arr[cy - 3:cy + 3, cx - 16:cx - 11, :3], axis=(0, 1))
        yy, xx = np.mgrid[0:arr.shape[0], 0:arr.shape[1]]
        dist = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2)
        clear_w = np.clip((inner_r - dist) / 2.0, 0.0, 1.0)[:, :, None]
        arr[:, :, :3] = arr[:, :, :3] * (1.0 - clear_w) + seal_parch[None, None, :] * clear_w

        out = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")
        draw = ImageDraw.Draw(out)

        font_size = 12 if len(numeral) >= 5 else 13
        try:
            font = ImageFont.truetype(str(FONT_PATH), font_size)
        except OSError:
            font = ImageFont.load_default()

        bbox = draw.textbbox((0, 0), numeral, font=font)
        tw = bbox[2] - bbox[0]
        th = bbox[3] - bbox[1]
        tx = cx - tw / 2.0 - bbox[0]
        ty = cy - th / 2.0 - bbox[1]
        draw.text((tx, ty), numeral, font=font, fill=(34, 24, 16, 245))
        out.save(p, optimize=True)
        print(f"Engraved {numeral} on {rel_path}")


def woodcut_harmonize_icon(rel_path: str, desat: float = 0.44, contour_ink: float = 0.52) -> None:
    """Tame bright 3D/clay/neon colors to aged woodcut brass/parchment and sharpen ink contours."""
    p = ROOT / rel_path
    if not p.exists():
        return
    img = Image.open(p).convert("RGBA")
    arr = np.array(img, dtype=np.float32)
    rgb = arr[:, :, :3]
    alpha = arr[:, :, 3]

    lum = 0.299 * rgb[:, :, 0] + 0.587 * rgb[:, :, 1] + 0.114 * rgb[:, :, 2]

    # Warm antique sepia/brass wash target
    sepia = np.stack([
        np.clip(lum * 1.08, 0, 228),
        np.clip(lum * 0.94, 0, 206),
        np.clip(lum * 0.72, 0, 168),
    ], axis=-1)

    # Blend original toward warm sepia wash
    harmonized = rgb * (1.0 - desat) + sepia * desat

    # Compress over-bright highlights (>215) to avoid plastic sheen
    hi = np.clip((harmonized - 208.0) / 47.0, 0.0, 1.0)
    harmonized = harmonized - hi * 18.0

    # Deepen dark shadows gently for engraved weight
    dark_w = np.clip((75.0 - lum) / 75.0, 0.0, 1.0)[:, :, None]
    harmonized = harmonized * (1.0 - 0.16 * dark_w)

    # Interior luminance edge detection (crisp woodcut ink hatching boost)
    gx = np.abs(np.diff(lum, axis=1, prepend=lum[:, :1]))
    gy = np.abs(np.diff(lum, axis=0, prepend=lum[:1, :]))
    edge = np.clip((np.sqrt(gx * gx + gy * gy) - 10.0) / 38.0, 0.0, 1.0)

    # Silhouette dark ink rim via alpha blur difference
    a_blur = np.array(img.split()[3].filter(ImageFilter.GaussianBlur(radius=2.0)), dtype=np.float32)
    rim = np.clip((alpha - a_blur) / 90.0, 0.0, 1.0) * (alpha > 20)

    ink_mask = np.clip(np.maximum(edge * contour_ink, rim * 0.85), 0.0, 0.82)[:, :, None]
    ink_color = np.array([18.0, 13.0, 8.0], dtype=np.float32)[None, None, :]
    harmonized = harmonized * (1.0 - ink_mask) + ink_color * ink_mask

    arr[:, :, :3] = np.clip(harmonized, 0, 255)
    Image.fromarray(arr.astype(np.uint8), "RGBA").save(p, optimize=True)


def main() -> None:
    fix_oracle_patch()
    soften_era_card_box("assets/cards/SPEC_ERA_RA.png", (64, 118, 476, 572), fix_tl_corner=True)
    engrave_era_numerals()

    # Shop icons (heavy clay/neon normalization)
    shop_targets = [
        ("assets/shop/bell.png", 0.42, 0.50),
        ("assets/shop/chalice.png", 0.36, 0.48),
        ("assets/shop/eye.png", 0.52, 0.54),
        ("assets/shop/gauntlet.png", 0.50, 0.52),
        ("assets/shop/key.png", 0.42, 0.50),
        ("assets/shop/mirror.png", 0.60, 0.56),
        ("assets/shop/phial.png", 0.40, 0.48),
        ("assets/shop/scroll.png", 0.44, 0.50),
        ("assets/shop/urn.png", 0.44, 0.50),
        ("assets/shop/whetstone.png", 0.46, 0.52),
    ]
    for path, d, c in shop_targets:
        woodcut_harmonize_icon(path, desat=d, contour_ink=c)

    # Clay/bright REL_* relics
    rel_targets = [
        ("assets/relics/REL_GREEN_CANOPY.png", 0.52, 0.56),
        ("assets/relics/REL_KNUCKLE.png", 0.56, 0.56),
        ("assets/relics/REL_PRISM_ORB.png", 0.58, 0.54),
        ("assets/relics/REL_SEVEN_GRIMOIRE.png", 0.50, 0.54),
        ("assets/relics/REL_STORMCAP.png", 0.54, 0.54),
        ("assets/relics/REL_RED_SEAL.png", 0.48, 0.52),
        ("assets/relics/REL_ROYAL.png", 0.46, 0.52),
        ("assets/relics/REL_PHOENIX_F.png", 0.46, 0.52),
        ("assets/relics/REL_MERCHANT_LEDGER.png", 0.46, 0.52),
        ("assets/relics/REL_PRSI_PURIST.png", 0.46, 0.52),
        ("assets/relics/REL_WOODCUTTER.png", 0.44, 0.50),
        ("assets/relics/REL_IRON_BOOT.png", 0.42, 0.50),
        ("assets/relics/REL_OVERCHARGE.png", 0.44, 0.50),
    ]
    for path, d, c in rel_targets:
        woodcut_harmonize_icon(path, desat=d, contour_ink=c)

    # Oversaturated TRELIC_* relics
    for p in sorted((ROOT / "assets" / "relics").glob("TRELIC_*.png")):
        woodcut_harmonize_icon(f"assets/relics/{p.name}", desat=0.45, contour_ink=0.46)

    print("Harmonized shop, REL_*, and TRELIC_* icons")


if __name__ == "__main__":
    main()
