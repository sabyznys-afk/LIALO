#!/usr/bin/env python3
"""
Procedural Hand-Crafted Woodcut Card Remastering for LIALO (Wave H1 v2).
- Reads always from immutable originals in tools/backup_cards_orig/.
- Tight 82x164 corner cartouches (x=12..94) -> huge bold ranks & symbols without touching inner pips or court art!
- Flood-connected clean RGBA extraction of real hand-drawn suit pips (zero background square artifacts).
- Inner-clipped copperplate/woodcut burin filigree behind ink only (zero AI look).
"""

from __future__ import annotations

import math
import shutil
from collections import deque
from pathlib import Path
from typing import Dict, Tuple

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(r"d:\downpour-godot")
CARDS_DIR = ROOT / "assets" / "cards"
BACKUP_DIR = ROOT / "tools" / "backup_cards_orig_h1"
FONT_DISP = ROOT / "assets" / "fonts" / "LialoDisplay.ttf"

SUITS = {
    "CERVEN": {"ink": (172, 24, 28), "gold": (182, 126, 48), "filigree": (126, 52, 46)},
    "ZELEN": {"ink": (24, 108, 46), "gold": (146, 132, 58), "filigree": (44, 96, 58)},
    "GULA": {"ink": (194, 126, 18), "gold": (196, 146, 46), "filigree": (142, 104, 38)},
    "ZALUD": {"ink": (128, 70, 26), "gold": (166, 120, 56), "filigree": (102, 72, 44)},
}
RANKS = ["7", "8", "9", "10", "D", "H", "K", "E"]


def ensure_backups() -> None:
    BACKUP_DIR.mkdir(parents=True, exist_ok=True)
    for suit in SUITS:
        for rank in RANKS:
            fn = f"{suit}_{rank}.png"
            src = CARDS_DIR / fn
            dst = BACKUP_DIR / fn
            if src.exists() and not dst.exists():
                shutil.copy2(src, dst)


def extract_suit_pip(suit: str) -> Image.Image:
    """Isolate ONLY the clean hand-drawn suit emblem from {suit}_10.png (bottom-left pip sits on pure blank paper!)."""
    im = Image.open(BACKUP_DIR / f"{suit}_10.png").convert("RGBA")
    arr = np.array(im, dtype=np.float32)
    y0, y1, x0, x1 = 560, 675, 118, 225
    sub = arr[y0:y1, x0:x1].copy()
    sh, sw, _ = sub.shape
    lum = 0.299 * sub[:, :, 0] + 0.587 * sub[:, :, 1] + 0.114 * sub[:, :, 2]
    sat = sub[:, :, :3].max(axis=2) - sub[:, :, :3].min(axis=2)

    fg = (lum < 148.0) | (sat > 48.0)

    visited = np.zeros((sh, sw), dtype=bool)
    best_comp = []
    for sy in range(sh):
        for sx in range(sw):
            if fg[sy, sx] and not visited[sy, sx]:
                comp = []
                q = deque([(sy, sx)])
                visited[sy, sx] = True
                while q:
                    cy, cx = q.popleft()
                    comp.append((cy, cx))
                    for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (-1, 1), (1, -1), (1, 1)):
                        ny, nx = cy + dy, cx + dx
                        if 0 <= ny < sh and 0 <= nx < sw and fg[ny, nx] and not visited[ny, nx]:
                            visited[ny, nx] = True
                            q.append((ny, nx))
                if len(comp) > len(best_comp):
                    best_comp = comp

    comp_mask = np.zeros((sh, sw), dtype=np.float32)
    for cy, cx in best_comp:
        comp_mask[cy, cx] = 1.0

    dil = Image.fromarray((comp_mask * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3))
    dil_f = np.array(dil, dtype=np.float32) / 255.0
    dist_paper = np.sqrt((sub[:, :, 0] - 228.0) ** 2 + (sub[:, :, 1] - 222.0) ** 2 + (sub[:, :, 2] - 208.0) ** 2)
    alpha = dil_f * np.clip((dist_paper - 26.0) / 34.0, 0.0, 1.0)
    alpha = np.where(alpha < 0.08, 0.0, alpha)
    sub[:, :, 3] = np.clip(alpha * 255.0, 0.0, 255.0)

    ys, xs = np.where(alpha > 0.15)
    bx0 = max(0, int(xs.min()) - 1)
    bx1 = min(sw, int(xs.max()) + 2)
    by0 = max(0, int(ys.min()) - 1)
    by1 = min(sh, int(ys.max()) + 2)
    return Image.fromarray(sub[by0:by1, bx0:bx1].astype(np.uint8), "RGBA")


def make_parchment_tile(base_rgb: Tuple[int, int, int], w: int, h: int, seed: int) -> Image.Image:
    rng = np.random.default_rng(seed)
    noise = rng.normal(0.0, 3.6, (h, w, 1))
    arr = np.zeros((h, w, 3), dtype=np.float32)
    arr[:, :, 0] = base_rgb[0]
    arr[:, :, 1] = base_rgb[1]
    arr[:, :, 2] = base_rgb[2]
    arr = np.clip(arr + noise, 0, 255).astype(np.uint8)
    return Image.fromarray(arr, "RGB").filter(ImageFilter.GaussianBlur(0.45))


def draw_woodcut_filigree_layer(suit: str, rank: str, w: int, h: int) -> Image.Image:
    """Create crisp warm-ink woodcut filigree strictly clipped INSIDE inner card frame [90..450, 102..708]."""
    layer = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    fc = SUITS[suit]["filigree"]
    ink = (42, 32, 24)
    is_court = rank in ("D", "H", "K", "E")

    fx0, fy0, fx1, fy1 = 92, 106, 448, 704
    cx, cy = w * 0.5, h * 0.5

    # 1. Fine diagonal burin corner crosshatching triangles inside inner frame
    for step in range(4, 68, 6):
        alpha_h = int(46 * (1.0 - step / 72.0))
        col_h = (*ink, alpha_h)
        d.line([(fx0 + 2, fy0 + step), (fx0 + step, fy0 + 2)], fill=col_h, width=1)
        d.line([(fx1 - 2, fy1 - step), (fx1 - step, fy1 - 2)], fill=col_h, width=1)
        d.line([(fx1 - step, fy0 + 2), (fx1 - 2, fy0 + step)], fill=col_h, width=1)
        d.line([(fx0 + step, fy1 - 2), (fx0 + 2, fy1 - step)], fill=col_h, width=1)

    # 2. Inner hairline + subtle center horizontal filigree rule top/bottom
    d.rectangle([fx0 + 4, fy0 + 4, fx1 - 4, fy1 - 4], outline=(*fc, 42), width=1)
    for oy in (fy0 + 22, fy1 - 22):
        d.line([(cx - 115, oy), (cx - 20, oy)], fill=(*fc, 56), width=1)
        d.line([(cx + 20, oy), (cx + 115, oy)], fill=(*fc, 56), width=1)
        d.polygon([(cx, oy - 5), (cx + 9, oy), (cx, oy + 5), (cx - 9, oy)], outline=(*fc, 74), fill=(*fc, 22))

    # 3. Suit-specific engraved background motifs centered behind art
    if suit == "CERVEN":
        # Radiating Tudor sunburst lines behind top & bottom arches (strictly inside frame)
        for ang_deg in range(-150, -29, 12):
            a = math.radians(ang_deg)
            p1 = (cx + math.cos(a) * 42, fy0 + 82 + math.sin(a) * 28)
            p2 = (cx + math.cos(a) * 124, fy0 + 82 + math.sin(a) * 48)
            d.line([p1, p2], fill=(*fc, 36), width=1)
        for ang_deg in range(30, 151, 12):
            a = math.radians(ang_deg)
            p1 = (cx + math.cos(a) * 42, fy1 - 82 + math.sin(a) * 28)
            p2 = (cx + math.cos(a) * 124, fy1 - 82 + math.sin(a) * 48)
            d.line([p1, p2], fill=(*fc, 36), width=1)
    elif suit == "ZELEN":
        for side_s in (-1, 1):
            pts = []
            for k in range(28):
                t = k / 27.0
                px = cx + (t - 0.5) * 260
                py = (fy0 + 42 if side_s < 0 else fy1 - 42) + math.sin(t * math.pi * 4.0) * 9.0 * side_s
                pts.append((px, py))
            d.line(pts, fill=(*fc, 48), width=2)
    elif suit == "GULA":
        for rad in (122, 150):
            d.ellipse([cx - rad, cy - rad, cx + rad, cy + rad], outline=(*fc, 28), width=1)
        for k in range(24):
            a = k * (math.tau / 24.0)
            p1 = (cx + math.cos(a) * 122, cy + math.sin(a) * 122)
            p2 = (cx + math.cos(a) * 150, cy + math.sin(a) * 150)
            d.line([p1, p2], fill=(*fc, 30), width=1)
    else:  # ZALUD
        for bx in range(fx0 + 48, fx1 - 36, 34):
            for by in (fy0 + 40, fy1 - 40):
                d.polygon([(bx, by - 8), (bx + 8, by), (bx, by + 8), (bx - 8, by)], outline=(*fc, 52), width=1)

    if is_court:
        # Subtle gothic diamond halo centered behind Court figure chest/head
        for rad in (138, 156):
            d.ellipse([cx - rad, cy - rad, cx + rad, cy + rad], outline=(*fc, 30), width=1)

    # Hard clip everything cleanly inside [fx0, fy0, fx1, fy1] so NOTHING leaks over borders!
    clip = Image.new("L", (w, h), 0)
    cd = ImageDraw.Draw(clip)
    cd.rectangle([fx0, fy0, fx1, fy1], fill=255)
    r_c, g_c, b_c, a_c = layer.split()
    a_np = np.minimum(np.array(a_c), np.array(clip))
    return Image.merge("RGBA", (r_c, g_c, b_c, Image.fromarray(a_np, "L")))


def clean_old_corner_patches(arr: np.ndarray) -> np.ndarray:
    """Erase the old uneven corner rectangle patches using warm margin paper sampled from card sides."""
    out = arr.copy()
    h, w, _ = out.shape
    sample = out[220:590, 20:64, :3]
    med = np.median(sample.reshape(-1, 3), axis=0)
    base_rgb = (int(med[0]), int(med[1]), int(med[2]))
    patch = np.array(make_parchment_tile(base_rgb, 106, 174, seed=901), dtype=np.float32)

    mask_tl = np.zeros((h, w), dtype=np.float32)
    mask_tl[16:170, 14:96] = 1.0
    mask_br = np.zeros((h, w), dtype=np.float32)
    mask_br[h - 170:h - 16, w - 96:w - 14] = 1.0

    m_tl = np.array(Image.fromarray((mask_tl * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2.0)), dtype=np.float32)[:, :, None] / 255.0
    m_br = np.array(Image.fromarray((mask_br * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2.0)), dtype=np.float32)[:, :, None] / 255.0

    edge_guard = np.ones((h, w, 1), dtype=np.float32)
    edge_guard[:18, :, :] = 0.0
    edge_guard[h - 18:, :, :] = 0.0
    edge_guard[:, :16, :] = 0.0
    edge_guard[:, w - 16:, :] = 0.0

    tile_tl = np.zeros_like(out[:, :, :3])
    tile_tl[16:190, 14:120] = patch[:174, :106]
    tile_br = np.zeros_like(out[:, :, :3])
    tile_br[h - 190:h - 16, w - 120:w - 14] = patch[:174, :106]

    m_tl *= edge_guard
    m_br *= edge_guard
    out[:, :, :3] = out[:, :, :3] * (1.0 - m_tl) + tile_tl * m_tl
    out[:, :, :3] = out[:, :, :3] * (1.0 - m_br) + tile_br * m_br
    return out


def draw_corner_index_block(
    rank_label: str,
    suit_pip: Image.Image,
    suit_info: Dict[str, Tuple[int, int, int]],
    w: int,
    h: int,
) -> Image.Image:
    """Render tight, ultra-crisp 86x168 woodcut corner shield (x=10..96) that NEVER covers pips or figures."""
    bw, bh = 88, 166
    block = Image.new("RGBA", (bw, bh), (0, 0, 0, 0))
    d = ImageDraw.Draw(block)
    ink_col = suit_info["ink"]
    dark_ink = (22, 15, 12, 255)
    parch = (242, 234, 217, 248)
    rim_col = (*suit_info["gold"], 235)

    # Compact chamfered woodcut corner cartouche shield (stays strictly <= x=86 on card -> well left of inner art!)
    pad = [(4, 4), (78, 4), (84, 12), (84, 148), (72, 160), (10, 160), (4, 152)]
    sh = [(x + 2, y + 3) for (x, y) in pad]
    d.polygon(sh, fill=(18, 12, 10, 82))
    d.polygon(pad, fill=parch, outline=dark_ink)
    inner = [(8, 8), (74, 8), (80, 14), (80, 146), (70, 156), (13, 156), (8, 150)]
    d.polygon(inner, outline=rim_col)

    # Huge bold rank glyph (~2x size, razor legible in 3D hand!)
    f_sz = 52 if rank_label == "10" else 64
    font = ImageFont.truetype(str(FONT_DISP), f_sz)
    cx = 44
    cy_rank = 42
    d.text((cx + 2, cy_rank + 2), rank_label, font=font, fill=(18, 12, 10, 130), anchor="mm", stroke_width=3, stroke_fill=(18, 12, 10, 130))
    d.text((cx, cy_rank), rank_label, font=font, fill=(*ink_col, 255), anchor="mm", stroke_width=3, stroke_fill=dark_ink)

    # Separator diamond rule
    d.line([(16, 79), (72, 79)], fill=(*ink_col, 185), width=2)
    d.polygon([(cx, 75), (cx + 4, 79), (cx, 83), (cx - 4, 79)], fill=(*ink_col, 240))

    # Large clean transparent suit emblem (~58px tall)
    pw, ph = suit_pip.size
    target_h = 58
    target_w = min(64, max(44, int(round(pw * (target_h / max(1, ph))))))
    pip_big = suit_pip.resize((target_w, target_h), Image.Resampling.BICUBIC)
    block.alpha_composite(pip_big, (cx - target_w // 2, 118 - target_h // 2))

    # Place at (10, 12) TL and rotated 180-deg BR
    full = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    full.alpha_composite(block, (10, 12))
    block_br = block.rotate(180)
    full.alpha_composite(block_br, (w - bw - 10, h - bh - 12))
    return full


def remaster_card(suit: str, rank: str, pip_cache: Dict[str, Image.Image]) -> None:
    fn = f"{suit}_{rank}.png"
    src_im = Image.open(BACKUP_DIR / fn).convert("RGBA")
    arr = np.array(src_im, dtype=np.float32)
    h, w, _ = arr.shape

    arr = clean_old_corner_patches(arr)

    # Subtle woodcut filigree behind ink only (paper lum >= 170)
    filigree = draw_woodcut_filigree_layer(suit, rank, w, h)
    f_arr = np.array(filigree, dtype=np.float32)
    lum = 0.299 * arr[:, :, 0] + 0.587 * arr[:, :, 1] + 0.114 * arr[:, :, 2]
    paper_mask = np.clip((lum - 168.0) / 40.0, 0.0, 1.0)
    fa = (f_arr[:, :, 3] / 255.0) * paper_mask
    arr[:, :, :3] = arr[:, :, :3] * (1.0 - fa[:, :, None]) + f_arr[:, :, :3] * fa[:, :, None]

    base_im = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")
    if rank in ("7", "8", "9", "10"):
        base_im = base_im.filter(ImageFilter.UnsharpMask(radius=1.0, percent=65, threshold=4))

    corners = draw_corner_index_block(rank, pip_cache[suit], SUITS[suit], w, h)
    out = Image.alpha_composite(base_im, corners)

    out_arr = np.array(out, dtype=np.float32)
    yy, xx = np.mgrid[0:h, 0:w]
    ex = np.minimum(xx, w - 1 - xx) / 16.0
    ey = np.minimum(yy, h - 1 - yy) / 16.0
    edge_f = np.clip(np.minimum(ex, ey), 0.0, 1.0)
    vig = 0.91 + 0.09 * edge_f
    out_arr[:, :, :3] = np.clip(out_arr[:, :, :3] * vig[:, :, None], 0, 255)
    Image.fromarray(out_arr.astype(np.uint8), "RGBA").save(CARDS_DIR / fn, optimize=True)


def main() -> None:
    import traceback
    try:
        ensure_backups()
        pip_cache = {}
        for s in SUITS:
            pip_cache[s] = extract_suit_pip(s)
            print(f"PIP {s}: {pip_cache[s].size}", flush=True)
        count = 0
        for suit in SUITS:
            for rank in RANKS:
                remaster_card(suit, rank, pip_cache)
                count += 1
        print(f"Remastered {count} cards cleanly (v2) into {CARDS_DIR}.", flush=True)
    except Exception:
        print(traceback.format_exc(), flush=True)
        raise


if __name__ == "__main__":
    main()
