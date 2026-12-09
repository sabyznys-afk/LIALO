"""v0.5.0 Phase 4 Part 2: Polish title_lialo.png ribbons/banner & differentiate suit H/K court cards."""
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent


def polish_title_lialo() -> None:
    p = ROOT / "assets" / "lobby" / "title_lialo.png"
    img = Image.open(p).convert("RGBA")
    arr = np.array(img, dtype=np.float32)
    h, w, _ = arr.shape
    r, g, b, a = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2], arr[:, :, 3]
    lum = 0.299 * r + 0.587 * g + 0.114 * b

    yy, xx = np.mgrid[0:h, 0:w]
    left_side = xx < (w * 0.5)

    # 1. Replace bright cyan top ribbons (yy < 125, excluding far-right/left shield pips)
    in_ribbon_x = (xx < 270) | (xx > 980)
    is_top_ribbon = in_ribbon_x & (yy < 130) & (a > 40) & (lum > 70) & ((b > r + 14) | (g > r + 14))
    burgundy = np.stack([lum * 1.18, lum * 0.36, lum * 0.30], axis=-1)
    forest = np.stack([lum * 0.52, lum * 0.92, lum * 0.56], axis=-1)
    ribbon_top_col = np.where(left_side[:, :, None], burgundy, forest)
    arr[:, :, :3] = np.where(is_top_ribbon[:, :, None], np.clip(ribbon_top_col, 0, 255), arr[:, :, :3])

    # 2. Replace bright mint-green bottom ribbons (yy >= 165) with burnished antique gold
    is_bot_ribbon = in_ribbon_x & (yy >= 165) & (a > 40) & (lum > 70) & ((g > r + 14) | (b > r + 14))
    gold_rib = np.stack([lum * 1.24, lum * 0.92, lum * 0.40], axis=-1)
    arr[:, :, :3] = np.where(is_bot_ribbon[:, :, None], np.clip(gold_rib, 0, 255), arr[:, :, :3])

    # 3. Warm cool slate-grey central plaque behind "LIALO" into dark walnut (#261C14)
    r2, g2, b2 = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2]
    chroma = np.maximum(np.maximum(r2, g2), b2) - np.minimum(np.minimum(r2, g2), b2)
    in_banner = (xx >= 180) & (xx <= 1050) & (yy >= 45) & (yy <= 240)
    is_slate = in_banner & (a > 120) & (lum >= 35) & (lum <= 95) & (chroma < 32) & (b2 >= r2 - 4)
    walnut = np.stack([lum * 0.96, lum * 0.72, lum * 0.48], axis=-1)
    arr[:, :, :3] = np.where(is_slate[:, :, None], np.clip(walnut, 0, 255), arr[:, :, :3])

    Image.fromarray(arr.astype(np.uint8), "RGBA").save(p, optimize=True)
    print("Polished assets/lobby/title_lialo.png")


def differentiate_suit_court_cards() -> None:
    suit_tints = {
        "CERVEN": np.array([1.22, 0.80, 0.78], dtype=np.float32),  # Venetian crimson
        "GULA": np.array([1.16, 1.02, 0.74], dtype=np.float32),    # Bohemian antique gold
        "ZELEN": np.array([0.82, 1.12, 0.86], dtype=np.float32),   # Forest pine emerald
        "ZALUD": np.array([1.14, 0.92, 0.76], dtype=np.float32),   # Burnished chestnut-bronze
    }
    for suit, tint in suit_tints.items():
        for rank in ("H", "K"):
            p = ROOT / "assets" / "cards" / f"{suit}_{rank}.png"
            arr = np.array(Image.open(p).convert("RGBA"), dtype=np.float32)
            h, w, _ = arr.shape
            yy, xx = np.mgrid[0:h, 0:w]
            r, g, b = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2]
            lum = 0.299 * r + 0.587 * g + 0.114 * b
            chroma = np.maximum(np.maximum(r, g), b) - np.minimum(np.minimum(r, g), b)

            # Central portrait zone only (keep borders/pips/corners untouched)
            in_portrait = (xx >= 115) & (xx <= 425) & (yy >= 145) & (yy <= 585)
            # Exclude parchment paper (bright low-chroma) & dark woodcut ink lines
            is_garment = in_portrait & (lum >= 58) & (lum <= 178) & ((lum < 155) | (chroma > 18))
            # Protect warm skin zone (face/neck)
            is_face = (xx >= 200) & (xx <= 335) & (yy >= 165) & (yy <= 325) & (r > g + 6) & (g > b + 4) & (lum > 115)
            mask = (is_garment & ~is_face)[:, :, None]

            tinted = np.clip(arr[:, :, :3] * tint[None, None, :], 0, 255)
            # Smooth 55% glaze over existing garment shading so ink hatching stays crisp
            arr[:, :, :3] = np.where(mask, arr[:, :, :3] * 0.45 + tinted * 0.55, arr[:, :, :3])
            Image.fromarray(arr.astype(np.uint8), "RGBA").save(p, optimize=True)
            print(f"Tinted court garment: {suit}_{rank}.png")


def main() -> None:
    polish_title_lialo()
    differentiate_suit_court_cards()


if __name__ == "__main__":
    main()
