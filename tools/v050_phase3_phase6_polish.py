"""v0.5.0 Phase 3 (Map Warmth) & Phase 6 (Comic Shadow Lift) Polish Script."""
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent


def warm_region_antika() -> None:
    ref_p = ROOT / "assets" / "maps" / "region_stredovek.png"
    tgt_p = ROOT / "assets" / "maps" / "region_antika.png"

    ref = np.array(Image.open(ref_p).convert("RGB"), dtype=np.float32)
    tgt = np.array(Image.open(tgt_p).convert("RGBA"), dtype=np.float32)

    ref_lum = 0.299 * ref[:, :, 0] + 0.587 * ref[:, :, 1] + 0.114 * ref[:, :, 2]
    tgt_lum = 0.299 * tgt[:, :, 0] + 0.587 * tgt[:, :, 1] + 0.114 * tgt[:, :, 2]

    ref_parch = ref[ref_lum > 115].mean(axis=0)
    tgt_parch = tgt[tgt_lum > 115][:, :3].mean(axis=0)

    # Channel multipliers to nudge Antika parchment warmth toward Stredovek (60% blend, preserving ink)
    ratio = np.clip(ref_parch / np.maximum(tgt_parch, 1.0), 0.78, 1.28)
    blend_ratio = 1.0 + 0.60 * (ratio - 1.0)

    # Weight so dark ink lines (lum < 65) keep their crisp #120D08 tone
    ink_protect = np.clip((tgt_lum - 55.0) / 70.0, 0.0, 1.0)[:, :, None]
    eff_mul = 1.0 + ink_protect * (blend_ratio[None, None, :] - 1.0)

    tgt[:, :, :3] = np.clip(tgt[:, :, :3] * eff_mul, 0, 255)
    Image.fromarray(tgt.astype(np.uint8), "RGBA").save(tgt_p, optimize=True)
    print(f"Warmed region_antika.png (ratio={blend_ratio.round(3).tolist()})")


def lift_comic_shadows(rel_path: str, lift_strength: float = 0.28) -> None:
    p = ROOT / rel_path
    img = Image.open(p).convert("RGBA")
    arr = np.array(img, dtype=np.float32)
    rgb = arr[:, :, :3] / 255.0
    lum = 0.299 * rgb[:, :, 0] + 0.587 * rgb[:, :, 1] + 0.114 * rgb[:, :, 2]

    # Bell-shaped lift centered in dark midtones (lum 0.08..0.48), zero at true black (<0.05) and highlights (>0.70)
    low = np.clip((lum - 0.05) / 0.12, 0.0, 1.0)
    high = np.clip((0.72 - lum) / 0.32, 0.0, 1.0)
    weight = (low * high) * lift_strength

    # Warm candlelit shadow lift (slightly warmer R/G than B)
    scale = 1.0 + weight[:, :, None] * np.array([1.06, 0.98, 0.86], dtype=np.float32)[None, None, :]
    arr[:, :, :3] = np.clip(rgb * scale * 255.0, 0, 255)
    Image.fromarray(arr.astype(np.uint8), "RGBA").save(p, optimize=True)
    print(f"Lifted shadows: {rel_path}")


def main() -> None:
    warm_region_antika()
    lift_comic_shadows("assets/story/comics/COMIC_PROLOGUE_INTRO/p1_L0_bg.png", lift_strength=0.34)
    lift_comic_shadows("assets/story/comics/COMIC_ERA2_WIN/p3_L0_bg.png", lift_strength=0.30)


if __name__ == "__main__":
    main()
