"""Split 2.5D character cutouts into feathered multi-layer puppet textures (L1_torso, L2_head, L3_prop).

Allows independent 3D puppet pivots in BattleTable3D:
  - L0_back:  3D carved tavern chair/throne + depth shadow behind torso
  - L1_torso: Seated torso/cloak with extended lower hem tucked behind the table rim
  - L2_head:  Feathered head/hat/crown cutout for independent look-at, nod & hit-recoil
  - L3_prop:  Feathered dominant weapon/lantern/hand flank for independent ArmRPivot sway
"""

from __future__ import annotations

import argparse
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter


ROOT = Path(__file__).resolve().parent.parent
CHAR_25D_DIR = ROOT / "assets" / "characters" / "25d"
OUT_MULTI_DIR = ROOT / "assets" / "characters" / "25d_multi"
THEODORIC_BODY = ROOT / "assets" / "story" / "sheets" / "theodoric_25d_body.png"
THEODORIC_GLOW = ROOT / "assets" / "story" / "sheets" / "theodoric_25d_lantern_glow.png"


def _smoothstep(edge0: float, edge1: float, x: np.ndarray) -> np.ndarray:
    t = np.clip((x - edge0) / max(1e-5, edge1 - edge0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def build_multilayer_for_character(char_id: str, body_path: Path, glow_path: Path | None) -> Path:
    if not body_path.is_file():
        raise FileNotFoundError(f"Missing body PNG: {body_path}")

    img = Image.open(body_path).convert("RGBA")
    w, h = img.size
    arr = np.asarray(img, dtype=np.float32)
    alpha = arr[:, :, 3] / 255.0

    ys, xs = np.where(alpha > 0.08)
    if len(ys) == 0:
        raise ValueError(f"Empty alpha in {body_path}")

    y_min, y_max = float(ys.min()), float(ys.max())
    x_min, x_max = float(xs.min()), float(xs.max())
    bbox_h = max(16.0, y_max - y_min)
    bbox_w = max(16.0, x_max - x_min)
    cx_mid = 0.5 * (x_min + x_max)

    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    yn = (yy - y_min) / bbox_h
    xn = (xx - x_min) / bbox_w

    # 1. L2_head: Feathered elliptical head/crown region (top ~38% of character silhouette)
    head_y_end = 0.42
    head_mask_y = 1.0 - _smoothstep(0.28, head_y_end, yn)
    head_dx = np.abs(xx - cx_mid) / (bbox_w * 0.42)
    head_mask_x = 1.0 - _smoothstep(0.55, 1.0, head_dx)
    head_w = np.clip(head_mask_y * head_mask_x, 0.0, 1.0)

    # 2. L3_prop: Dominant weapon/lantern flank (pick left vs right outer 34% with higher alpha mass)
    left_mass = float(alpha[:, int(x_min) : int(x_min + bbox_w * 0.32)].sum())
    right_mass = float(alpha[:, int(x_max - bbox_w * 0.32) : int(x_max)].sum())
    prop_on_right = right_mass >= left_mass
    if prop_on_right:
        prop_x = _smoothstep(0.62, 0.78, xn)
    else:
        prop_x = 1.0 - _smoothstep(0.22, 0.38, xn)
    prop_y = _smoothstep(0.18, 0.34, yn) * (1.0 - _smoothstep(0.84, 0.98, yn))
    prop_w = np.clip(prop_x * prop_y * (1.0 - head_w * 0.85), 0.0, 1.0)

    # 3. L1_torso: Seated torso/shoulders with soft collar recess under L2_head & prop blend
    torso_w = np.clip(1.0 - head_w * 0.35 - prop_w * 0.30, 0.0, 1.0)

    out_dir = OUT_MULTI_DIR / char_id
    out_dir.mkdir(parents=True, exist_ok=True)

    for layer_name, mask_w in (("L1_torso", torso_w), ("L2_head", head_w), ("L3_prop", prop_w)):
        out_arr = arr.copy()
        out_arr[:, :, 3] = np.clip(arr[:, :, 3] * mask_w, 0.0, 255.0)
        out_img = Image.fromarray(out_arr.astype(np.uint8), mode="RGBA")
        # Gentle alpha feather for crisp anti-aliased layer overlap
        a_ch = out_img.split()[3].filter(ImageFilter.GaussianBlur(radius=0.6))
        out_img.putalpha(a_ch)
        out_img.save(out_dir / f"{layer_name}.png", format="PNG", optimize=True)

    if glow_path is not None and glow_path.is_file():
        g_img = Image.open(glow_path).convert("RGBA")
        g_img.save(out_dir / "glow.png", format="PNG", optimize=True)

    return out_dir


def main() -> None:
    parser = argparse.ArgumentParser(description="Build 2.5D multi-layer puppet textures for LIALO characters.")
    parser.add_argument("--id", default="", help="Single character id (e.g. antika_khaemwaset or theodoric)")
    parser.add_argument("--all", action="store_true", help="Process all characters in assets/characters/25d/ + theodoric")
    args = parser.parse_args()

    targets: list[tuple[str, Path, Path | None]] = []
    if args.all:
        if THEODORIC_BODY.is_file():
            targets.append(("theodoric", THEODORIC_BODY, THEODORIC_GLOW if THEODORIC_GLOW.is_file() else None))
        for bp in sorted(CHAR_25D_DIR.glob("*_body.png")):
            cid = bp.name[:-9]
            gp = CHAR_25D_DIR / f"{cid}_glow.png"
            targets.append((cid, bp, gp if gp.is_file() else None))
    elif args.id:
        if args.id == "theodoric":
            targets.append(("theodoric", THEODORIC_BODY, THEODORIC_GLOW if THEODORIC_GLOW.is_file() else None))
        else:
            bp = CHAR_25D_DIR / f"{args.id}_body.png"
            gp = CHAR_25D_DIR / f"{args.id}_glow.png"
            targets.append((args.id, bp, gp if gp.is_file() else None))
    else:
        parser.error("Provide --id <char_id> or --all")

    for cid, bp, gp in targets:
        out_dir = build_multilayer_for_character(cid, bp, gp)
        print(f"OK {cid} -> {out_dir}")


if __name__ == "__main__":
    main()
