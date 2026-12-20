import os
import shutil
import numpy as np
from PIL import Image, ImageFilter

REPO = r"D:\downpour-godot"
CARDS_DIR = os.path.join(REPO, "assets", "cards")
OFF_DIR = os.path.join(REPO, "assets", "ui", "suits", "official")
LOBBY_PATH = os.path.join(REPO, "assets", "lobby", "title_lialo.png")
BK_CARDS = os.path.join(REPO, "art_src", "backup_cards_pre_phase4")
BK_LOBBY = os.path.join(REPO, "art_src", "backup_lobby_pre_phase4")

os.makedirs(BK_CARDS, exist_ok=True)
os.makedirs(BK_LOBBY, exist_ok=True)

SUITS = ["CERVEN", "ZELEN", "ZALUD", "GULA"]
NUM_RANKS = ["7", "8", "9", "10"]
COURT_RANKS = ["D", "H", "K", "E"]

# Symmetrical classic Prsi pip layouts inside 540x810 card canvas (x, y, rotate_deg)
PIP_LAYOUTS: dict[str, list[tuple[float, float, float]]] = {
    "7": [
        (182.0, 204.0, 0.0), (358.0, 204.0, 0.0),
        (270.0, 316.0, 0.0),
        (182.0, 424.0, 0.0), (358.0, 424.0, 0.0),
        (182.0, 586.0, 180.0), (358.0, 586.0, 180.0),
    ],
    "8": [
        (182.0, 198.0, 0.0), (358.0, 198.0, 0.0),
        (270.0, 304.0, 0.0),
        (182.0, 405.0, 0.0), (358.0, 405.0, 0.0),
        (270.0, 506.0, 180.0),
        (182.0, 612.0, 180.0), (358.0, 612.0, 180.0),
    ],
    "9": [
        (182.0, 196.0, 0.0), (358.0, 196.0, 0.0),
        (182.0, 326.0, 0.0), (358.0, 326.0, 0.0),
        (270.0, 405.0, 0.0),
        (182.0, 484.0, 180.0), (358.0, 484.0, 180.0),
        (182.0, 614.0, 180.0), (358.0, 614.0, 180.0),
    ],
    "10": [
        (182.0, 194.0, 0.0), (358.0, 194.0, 0.0),
        (270.0, 276.0, 0.0),
        (182.0, 344.0, 0.0), (358.0, 344.0, 0.0),
        (182.0, 466.0, 180.0), (358.0, 466.0, 180.0),
        (270.0, 534.0, 180.0),
        (182.0, 616.0, 180.0), (358.0, 616.0, 180.0),
    ],
}


def trim_alpha(im: Image.Image, pad_px: int = 3) -> Image.Image:
    rgba = im.convert("RGBA")
    arr = np.array(rgba)
    ys, xs = np.where(arr[:, :, 3] > 20)
    if len(ys) == 0:
        return rgba
    y0 = max(0, int(ys.min()) - pad_px)
    y1 = min(arr.shape[0], int(ys.max()) + 1 + pad_px)
    x0 = max(0, int(xs.min()) - pad_px)
    x1 = min(arr.shape[1], int(xs.max()) + 1 + pad_px)
    return rgba.crop((x0, y0, x1, y1))


def load_official_emblems() -> dict[str, Image.Image]:
    out = {}
    for sid in SUITS:
        p = os.path.join(OFF_DIR, f"{sid.lower()}.png")
        out[sid] = trim_alpha(Image.open(p), pad_px=3)
    return out


def paste_centered(base: Image.Image, icon: Image.Image, cx: float, cy: float, max_w: float, max_h: float, rotate_deg: float = 0.0) -> None:
    src = icon.rotate(rotate_deg, expand=True, resample=Image.Resampling.BICUBIC) if rotate_deg else icon
    iw, ih = src.size
    sc = min(max_w / max(1, iw), max_h / max(1, ih))
    nw = max(4, int(round(iw * sc)))
    nh = max(4, int(round(ih * sc)))
    resized = src.resize((nw, nh), Image.Resampling.LANCZOS)
    px = int(round(cx - nw * 0.5))
    py = int(round(cy - nh * 0.5))
    base.alpha_composite(resized, (px, py))


def update_lobby_title(emblems: dict[str, Image.Image]) -> None:
    bk_dst = os.path.join(BK_LOBBY, "title_lialo.png")
    if not os.path.exists(bk_dst):
        shutil.copy2(LOBBY_PATH, bk_dst)
    im = Image.open(bk_dst).convert("RGBA")
    arr = np.array(im)
    # Tight vertical bounds prevent catching floating sparkle diamonds below RIGHT_BOT shield
    shields = [
        ("LEFT_TOP", (0, 95, 70, 148), "CERVEN"),
        ("LEFT_BOT", (0, 95, 150, 232), "GULA"),
        ("RIGHT_TOP", (1135, 1230, 70, 148), "ZELEN"),
        ("RIGHT_BOT", (1135, 1230, 150, 232), "ZALUD"),
    ]
    boxes = []
    for name, (x0, x1, y0, y1), sid in shields:
        roi = arr[y0:y1, x0:x1]
        cream = (roi[:, :, 3] > 200) & (roi[:, :, 0] > 175) & (roi[:, :, 1] > 160) & (roi[:, :, 2] > 118)
        ry, rx = np.where(cream)
        if len(ry) == 0:
            continue
        sy0, sy1 = y0 + int(ry.min()), y0 + int(ry.max())
        sx0, sx1 = x0 + int(rx.min()), x0 + int(rx.max())
        fill_col = tuple(int(v) for v in np.median(roi[cream], axis=0))
        fill_col = (fill_col[0], fill_col[1], fill_col[2], 255)
        for yy in range(sy0 + 5, sy1 - 7):
            row = arr[yy, sx0:sx1 + 1]
            c_idx = np.where((row[:, 3] > 200) & (row[:, 0] > 170) & (row[:, 1] > 155) & (row[:, 2] > 115))[0]
            if len(c_idx) >= 2:
                lx = sx0 + int(c_idx[0]) + 4
                rx_e = sx0 + int(c_idx[-1]) - 4
                if rx_e > lx:
                    arr[yy, lx:rx_e] = fill_col
        boxes.append((name, sid, sx0, sy0, sx1, sy1))
        print(f"Lobby shield {name} ({sid}): box=({sx0},{sy0},{sx1},{sy1})")

    out_im = Image.fromarray(arr, mode="RGBA")
    for name, sid, sx0, sy0, sx1, sy1 in boxes:
        paste_centered(out_im, emblems[sid], (sx0 + sx1) * 0.5, (sy0 + sy1) * 0.5, (sx1 - sx0) * 0.78, (sy1 - sy0) * 0.78)
    out_im.save(LOBBY_PATH, "PNG")
    print(f"UPDATED {LOBBY_PATH}")


def _build_seamless_parchment_patch(arr: np.ndarray, x0: int, y0: int, x1: int, y1: int, rng: np.random.Generator) -> np.ndarray:
    """Create a warm aged parchment fill matching the card's exact paper tone + subtle organic fiber grain."""
    # Sample quiet pale parchment from side margins inside the ornate frame
    samples = []
    for box in [(108, 128, 140, 670), (412, 432, 140, 670)]:
        bx0, bx1, by0, by1 = box
        strip = arr[by0:by1, bx0:bx1, :3]
        lum = 0.299 * strip[:, :, 0] + 0.587 * strip[:, :, 1] + 0.114 * strip[:, :, 2]
        good = strip[lum > 195]
        if len(good) > 0:
            samples.append(good)
    base_rgb = np.median(np.concatenate(samples, axis=0), axis=0) if samples else np.array([232.0, 224.0, 206.0])
    ph = y1 - y0
    pw = x1 - x0
    yy, xx = np.mgrid[0:ph, 0:pw]
    # Gentle vignette toward card frame edges + subtle rag-paper texture
    nx = (xx / max(1.0, pw - 1.0)) * 2.0 - 1.0
    ny = (yy / max(1.0, ph - 1.0)) * 2.0 - 1.0
    rad = np.sqrt(nx * nx * 0.85 + ny * ny * 0.65)
    vig = 1.0 - np.clip((rad - 0.55) * 0.08, 0.0, 0.06)
    noise = rng.normal(0.0, 2.6, size=(ph, pw, 1)).astype(np.float32)
    out = np.zeros((ph, pw, 4), dtype=np.uint8)
    rgb = base_rgb[None, None, :] * vig[:, :, None] + noise
    out[:, :, :3] = np.clip(rgb, 0, 255).astype(np.uint8)
    out[:, :, 3] = 255
    return out


def _soft_erase_court_mini_pip(arr: np.ndarray, rx0: int, ry0: int, rx1: int, ry1: int) -> bool:
    roi = arr[ry0:ry1, rx0:rx1, :3].astype(np.float32)
    lum = 0.299 * roi[:, :, 0] + 0.587 * roi[:, :, 1] + 0.114 * roi[:, :, 2]
    if (lum < 130).sum() < 160:
        return False
    # Sample surrounding quiet parchment
    ring = arr[max(0, ry0 - 8):min(810, ry1 + 8), max(0, rx0 - 8):min(540, rx1 + 8), :3]
    rlum = 0.299 * ring[:, :, 0] + 0.587 * ring[:, :, 1] + 0.114 * ring[:, :, 2]
    good = ring[rlum > 195]
    fill = np.median(good, axis=0) if len(good) >= 10 else np.array([232, 224, 206])
    patch = arr[ry0:ry1, rx0:rx1]
    plum = 0.299 * patch[:, :, 0] + 0.587 * patch[:, :, 1] + 0.114 * patch[:, :, 2]
    psat = patch[:, :, :3].max(axis=2).astype(np.float32) - patch[:, :, :3].min(axis=2).astype(np.float32)
    pip_px = (plum < 176) | (psat > 26)
    dil = np.array(Image.fromarray((pip_px.astype(np.uint8) * 255), mode="L").filter(ImageFilter.MaxFilter(5))) > 127
    patch[dil, 0] = int(fill[0])
    patch[dil, 1] = int(fill[1])
    patch[dil, 2] = int(fill[2])
    patch[dil, 3] = 255
    return True


def process_card(sid: str, rank: str, emblem: Image.Image, rng: np.random.Generator) -> None:
    fn = f"{sid}_{rank}.png"
    src_path = os.path.join(CARDS_DIR, fn)
    bk_path = os.path.join(BK_CARDS, fn)
    if not os.path.exists(bk_path):
        shutil.copy2(src_path, bk_path)
    arr = np.array(Image.open(bk_path).convert("RGBA"))

    # 1. Cleanly replace top-left & bottom-right corner badge icons on ALL 32 cards
    tl_sample = arr[97:102, 24:84, :3].reshape(-1, 3)
    tl_col = tuple(int(v) for v in np.median(tl_sample, axis=0)) + (255,)
    arr[97:162, 23:84] = tl_col
    br_sample = arr[709:714, 456:516, :3].reshape(-1, 3)
    br_col = tuple(int(v) for v in np.median(br_sample, axis=0)) + (255,)
    arr[648:713, 456:517] = br_col

    if rank in NUM_RANKS:
        # 2. Cleanly replace the inner parchment field (106, 112, 434, 698) so zero old bell loops or pips remain!
        parch = _build_seamless_parchment_patch(arr, 106, 112, 434, 698, rng)
        arr_f = arr[112:698, 106:434].astype(np.float32)
        p_f = parch.astype(np.float32)
        ph, pw, _ = p_f.shape
        wy = np.minimum(np.arange(ph), np.arange(ph)[::-1]) / 6.0
        wx = np.minimum(np.arange(pw), np.arange(pw)[::-1]) / 6.0
        alpha = np.clip(np.minimum(wy[:, None], wx[None, :]), 0.0, 1.0)
        arr[112:698, 106:434] = np.clip(arr_f * (1.0 - alpha[:, :, None]) + p_f * alpha[:, :, None], 0, 255).astype(np.uint8)

    small_pips = []
    if rank in COURT_RANKS:
        for rx0, ry0, rx1, ry1, rot in [(388, 96, 444, 168, 0.0), (96, 642, 152, 714, 180.0)]:
            if _soft_erase_court_mini_pip(arr, rx0, ry0, rx1, ry1):
                small_pips.append(((rx0 + rx1) * 0.5, (ry0 + ry1) * 0.5, rot))

    out_im = Image.fromarray(arr, mode="RGBA")
    # Stamp crisp official 512x512 emblems into corner badges (bold, clear, zero halo!)
    paste_centered(out_im, emblem, 54.0, 128.0, 56.0, 56.0, 0.0)
    paste_centered(out_im, emblem, 486.0, 681.0, 56.0, 56.0, 180.0)

    if rank in NUM_RANKS:
        # Stamp subtle large centered watermark of the official suit emblem (9% opacity)
        wm = emblem.copy()
        wm_arr = np.array(wm)
        wm_arr[:, :, 3] = (wm_arr[:, :, 3].astype(np.float32) * 0.11).astype(np.uint8)
        wm_im = Image.fromarray(wm_arr, mode="RGBA")
        paste_centered(out_im, wm_im, 270.0, 405.0, 230.0, 230.0, 0.0)
        # Stamp symmetrical crisp official suit pips
        pip_size = 94.0 if rank in ("7", "8") else 84.0
        for (px, py, rot) in PIP_LAYOUTS[rank]:
            paste_centered(out_im, emblem, px, py, pip_size, pip_size, rot)

    for (cx, cy, rot) in small_pips:
        paste_centered(out_im, emblem, cx, cy, 42.0, 42.0, rot)

    out_im.save(src_path, "PNG")


def main() -> None:
    emblems = load_official_emblems()
    update_lobby_title(emblems)
    rng = np.random.default_rng(42026)
    for sid in SUITS:
        for rank in (NUM_RANKS + COURT_RANKS):
            process_card(sid, rank, emblems[sid], rng)
            print(f"OK: {sid}_{rank}.png")
    print("ALL 32 STANDARD CARDS + LOBBY WORDMARK UPDATED CLEANLY!")


if __name__ == "__main__":
    main()
