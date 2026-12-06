"""Build 768x1024 RGBA 4-layer 2.5D puppet sets for the 8 LIALO v0.4.2 bespoke expansion characters.

1. Performs corner-seeded flood-fill background removal (preserves interior bright whites such as eyes, linen, scrolls, and Aces!).
2. Synthesizes subtle additive candlelit glow.png masks for eyes, amber spectacles, alembic, and gold trim.
3. Splits cutouts cleanly into L1_torso.png, L2_head.png, L3_prop.png via build_character_multilayer_25d.build_multilayer_for_character.
"""

from __future__ import annotations

import argparse
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_character_multilayer_25d import build_multilayer_for_character

ROOT = Path(__file__).resolve().parent.parent
RAW_DIR = ROOT / "artifacts_tmp"
OUT_25D_DIR = ROOT / "assets" / "characters" / "25d"

EXP_CHARS = [
    "exp_barnabas",
    "exp_vaelen",
    "exp_ptolemos",
    "exp_unnamed_scribe",
    "exp_vexillus",
    "exp_zdislava",
    "exp_barnacle_bob",
    "exp_tommy_twohats",
]


def extract_clean_cutout(src_path: Path, target_w: int = 768, target_h: int = 1024) -> Image.Image:
    im = Image.open(src_path).convert("RGBA")
    # Preserve aspect ratio while fitting inside 768x1024 anchored toward bottom table line
    scale = min(target_w / im.width, target_h / im.height)
    new_w = max(1, int(round(im.width * scale)))
    new_h = max(1, int(round(im.height * scale)))
    resized = im.resize((new_w, new_h), Image.Resampling.LANCZOS)

    canvas = Image.new("RGBA", (target_w, target_h), (255, 255, 255, 255))
    paste_x = (target_w - new_w) // 2
    paste_y = target_h - new_h
    canvas.paste(resized, (paste_x, paste_y))

    arr = np.asarray(canvas, dtype=np.uint8).copy()
    rgb = arr[:, :, :3].astype(np.int16)
    luma = (rgb[:, :, 0] * 30 + rgb[:, :, 1] * 59 + rgb[:, :, 2] * 11) // 100
    sat = rgb.max(axis=2) - rgb.min(axis=2)

    # Background candidate: bright near-white pixel connected to outer frame edges
    is_bg_cand = (luma >= 224) & (sat <= 34)
    visited = np.zeros((target_h, target_w), dtype=bool)
    q: deque[tuple[int, int]] = deque()

    for x in range(target_w):
        for y in (0, target_h - 1):
            if is_bg_cand[y, x] and not visited[y, x]:
                visited[y, x] = True
                q.append((y, x))
    for y in range(target_h):
        for x in (0, target_w - 1):
            if is_bg_cand[y, x] and not visited[y, x]:
                visited[y, x] = True
                q.append((y, x))

    while q:
        cy, cx = q.popleft()
        for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
            if 0 <= ny < target_h and 0 <= nx < target_w and not visited[ny, nx]:
                if is_bg_cand[ny, nx]:
                    visited[ny, nx] = True
                    q.append((ny, nx))

    alpha = np.where(visited, 0, 255).astype(np.uint8)
    alpha_img = Image.fromarray(alpha, mode="L").filter(ImageFilter.GaussianBlur(radius=0.8))
    # Harden interior away from edge slightly while keeping crisp feathering
    alpha_arr = np.asarray(alpha_img, dtype=np.float32)
    alpha_arr = np.clip((alpha_arr - 28.0) * (255.0 / 215.0), 0.0, 255.0).astype(np.uint8)
    arr[:, :, 3] = alpha_arr
    # Zero RGB on transparent pixels so mipmaps don't bleed white halos
    transparent_mask = arr[:, :, 3] <= 2
    arr[transparent_mask, :3] = 0
    return Image.fromarray(arr, mode="RGBA")


def synthesize_glow_layer(cutout: Image.Image) -> Image.Image:
    arr = np.asarray(cutout, dtype=np.float32)
    r = arr[:, :, 0] / 255.0
    g = arr[:, :, 1] / 255.0
    b = arr[:, :, 2] / 255.0
    a = arr[:, :, 3] / 255.0

    # Highlight luminous warm brass/gold/amber/emerald details inside upper/middle silhouette
    h, w = r.shape
    yy, _ = np.mgrid[0:h, 0:w].astype(np.float32)
    yn = yy / float(h)
    warm_gold = np.clip((r - b) * 1.45, 0.0, 1.0) * np.clip(g * 0.9 + 0.1, 0.0, 1.0)
    emerald_flask = np.clip((g - r) * 1.6, 0.0, 1.0) * np.clip(g * 1.2, 0.0, 1.0)
    luminous = np.maximum(warm_gold, emerald_flask)
    mask = (luminous > 0.28) & (a > 0.7) & (yn > 0.14) & (yn < 0.88)

    out = np.zeros_like(arr)
    strength = np.where(mask, np.clip((luminous - 0.25) * 1.6, 0.0, 1.0), 0.0)
    out[:, :, 0] = np.clip(arr[:, :, 0] * 1.08, 0.0, 255.0)
    out[:, :, 1] = np.clip(arr[:, :, 1] * 1.04, 0.0, 255.0)
    out[:, :, 2] = np.clip(arr[:, :, 2] * 0.90, 0.0, 255.0)
    out[:, :, 3] = np.clip(strength * 210.0, 0.0, 255.0)
    glow_img = Image.fromarray(out.astype(np.uint8), mode="RGBA")
    g_alpha = glow_img.split()[3].filter(ImageFilter.GaussianBlur(radius=2.2))
    glow_img.putalpha(g_alpha)
    return glow_img


def find_raw_asset(cid: str) -> Path | None:
    for ext in (".png", ".jpg", ".jpeg", ".webp"):
        cand = RAW_DIR / f"{cid}_raw{ext}"
        if cand.is_file():
            return cand
        cand2 = RAW_DIR / f"{cid}{ext}"
        if cand2.is_file():
            return cand2
    # Glob fallback inside artifacts_tmp
    for p in sorted(RAW_DIR.glob(f"*{cid}*")):
        if p.suffix.lower() in (".png", ".jpg", ".jpeg", ".webp"):
            return p
    return None


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--only", default="", help="Optional single exp_* id")
    args = parser.parse_args()

    OUT_25D_DIR.mkdir(parents=True, exist_ok=True)
    targets = [args.only] if args.only else EXP_CHARS
    for cid in targets:
        raw_p = find_raw_asset(cid)
        if raw_p is None:
            raise FileNotFoundError(f"Missing generated raw illustration for {cid} in {RAW_DIR}")
        cutout = extract_clean_cutout(raw_p)
        body_p = OUT_25D_DIR / f"{cid}_body.png"
        glow_p = OUT_25D_DIR / f"{cid}_glow.png"
        cutout.save(body_p, format="PNG", optimize=True)
        glow = synthesize_glow_layer(cutout)
        glow.save(glow_p, format="PNG", optimize=True)
        out_dir = build_multilayer_for_character(cid, body_p, glow_p)
        print(f"BUILT {cid} ({raw_p.name}) -> {out_dir}")


if __name__ == "__main__":
    main()
