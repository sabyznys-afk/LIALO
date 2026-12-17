#!/usr/bin/env python
"""Assemble all 21 redesigned LIALO Power Cards (NB3 full-bleed tinted botanical border,
top suit seal emblem, rich atmospheric artwork composition, bottom dark walnut points cartouche,
NO title ribbon) directly into assets/cards/SPEC_*.png, plus optional review sheets.

Usage:
  python tools/composite_power_card_art.py --build-all
  python tools/composite_power_card_art.py --review-v2
  python tools/composite_power_card_art.py SPEC_ORACLE art_src/krea_samples/SPEC_ORACLE_nb3.png ZELEN
"""
from __future__ import annotations

import sys
from collections import deque
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
SAMPLES = ROOT / "art_src" / "krea_samples"
BACKDROPS = SAMPLES / "backdrops"
BACKUP_ORIG = ROOT / "art_src" / "backup_power_cards_orig"
MASTER_V2_PATH = SAMPLES / "power_card_master_frame_v2_nb3.png"
ASSETS_CARDS = ROOT / "assets" / "cards"
SHEET_V6_OUT = Path(
    r"C:/Users/arnos/.gemini/antigravity/brain/2dfb1f47-7254-440b-8a3a-a95a5b513ecd/previews/v7_power_cards_all_21_sheet.png"
)
CARD_W, CARD_H = 540, 810
WORK_W, WORK_H = 1080, 1620  # 2x supersampled workspace

# Suit parchment undertone tint for the outer botanical frame ("podbarvení okrajů")
SUIT_BORDER_TINTS: dict[str, tuple[int, int, int]] = {
    "CERVEN": (232, 198, 190),  # Antique rose-crimson wash
    "ZELEN": (206, 224, 198),   # Antique sage-emerald wash
    "GULA": (240, 218, 172),    # Warm sunlit amber-gold wash
    "ZALUD": (222, 200, 172),   # Roasted walnut-ochre wash
}

# All 21 Power Cards from scripts/lialo_catalog.gd (suits, pts & atmospheric backdrop gradients preserved)
ALL_POWER_CARDS: dict[str, dict] = {
    "SPEC_VAMPIRE": {"suit": "CERVEN", "pts": 22, "top": (62, 24, 34), "bot": (132, 72, 68), "mix_amt": 0.44, "bg": "bg_gothic_castle.png"},
    "SPEC_STORM": {"suit": "ZELEN", "pts": 25, "top": (198, 212, 218), "bot": (162, 184, 194), "mix_amt": 0.04, "full_scene": True},
    "SPEC_MIRROR": {"suit": "CERVEN", "pts": 18, "top": (154, 178, 214), "bot": (198, 176, 152), "mix_amt": 0.36, "bg": "bg_mystic_sanctuary.png"},
    "SPEC_ALCHEMIST": {"suit": "ZALUD", "pts": 20, "top": (184, 138, 78), "bot": (136, 94, 52), "mix_amt": 0.34, "bg": "bg_alchemist_tavern.png"},
    "SPEC_ORACLE": {"suit": "ZELEN", "pts": 18, "top": (124, 168, 154), "bot": (198, 180, 136), "mix_amt": 0.05, "full_scene": True},
    "SPEC_PHOENIX": {"suit": "CERVEN", "pts": 30, "top": (196, 112, 58), "bot": (124, 52, 34), "mix_amt": 0.36, "bg": "bg_solar_citadel.png"},
    "SPEC_MIDAS": {"suit": "GULA", "pts": 20, "top": (226, 188, 98), "bot": (156, 112, 46), "mix_amt": 0.32, "bg": "bg_alchemist_tavern.png"},
    "SPEC_CHRONOS": {"suit": "GULA", "pts": 25, "top": (118, 134, 172), "bot": (204, 172, 108), "mix_amt": 0.36, "bg": "bg_mystic_sanctuary.png"},
    "SPEC_JESTER": {"suit": "GULA", "pts": 20, "top": (176, 98, 146), "bot": (192, 148, 86), "mix_amt": 0.32, "bg": "bg_alchemist_tavern.png"},
    "SPEC_HEX": {"suit": "ZALUD", "pts": 15, "top": (106, 78, 148), "bot": (144, 114, 128), "mix_amt": 0.05, "full_scene": True},
    "SPEC_MAGNET": {"suit": "GULA", "pts": 18, "top": (118, 166, 206), "bot": (176, 152, 118), "mix_amt": 0.34, "bg": "bg_mystic_sanctuary.png"},
    "SPEC_SHIELD": {"suit": "ZALUD", "pts": 22, "top": (152, 166, 178), "bot": (164, 136, 102), "mix_amt": 0.34, "bg": "bg_gothic_castle.png"},
    "SPEC_GAMBLER": {"suit": "ZALUD", "pts": 15, "top": (192, 132, 74), "bot": (128, 86, 54), "mix_amt": 0.34, "bg": "bg_alchemist_tavern.png"},
    "SPEC_PLAGUE": {"suit": "ZELEN", "pts": 24, "top": (124, 182, 196), "bot": (154, 172, 152), "mix_amt": 0.38, "bg": "bg_gothic_castle.png"},
    "SPEC_CROWN": {"suit": "GULA", "pts": 26, "top": (214, 172, 92), "bot": (152, 96, 58), "mix_amt": 0.34, "bg": "bg_solar_citadel.png"},
    "SPEC_PRISM": {"suit": "CERVEN", "pts": 20, "top": (156, 176, 212), "bot": (208, 176, 148), "mix_amt": 0.34, "bg": "bg_mystic_sanctuary.png"},
    "SPEC_ERA_RA": {"suit": "GULA", "pts": 35, "top": (228, 176, 86), "bot": (168, 108, 54), "mix_amt": 0.14, "bg": "bg_solar_citadel.png"},
    "SPEC_ERA_AQUILA": {"suit": "ZALUD", "pts": 28, "top": (204, 152, 96), "bot": (148, 88, 58), "mix_amt": 0.18, "bg": "bg_imperial_forum_prague.png"},
    "SPEC_ERA_GOLEM": {"suit": "CERVEN", "pts": 24, "top": (176, 136, 98), "bot": (122, 86, 62), "mix_amt": 0.18, "bg": "bg_imperial_forum_prague.png"},
    "SPEC_ERA_KRAKEN": {"suit": "ZELEN", "pts": 26, "top": (108, 168, 164), "bot": (142, 158, 136), "mix_amt": 0.22, "bg": "bg_harbor_noir_1929.png"},
    "SPEC_ERA_TOMMY": {"suit": "GULA", "pts": 30, "top": (142, 128, 118), "bot": (178, 142, 94), "mix_amt": 0.22, "bg": "bg_harbor_noir_1929.png"},
}

CARD_META = {
    k: {"suit": v["suit"], "pts": v["pts"], "label": f"{k} (+{v['pts']} pts)"}
    for k, v in ALL_POWER_CARDS.items()
}


_FRAME_TINT_CACHE: dict[str, Image.Image] = {}


def _load_master_v2_tinted(suit_id: str) -> Image.Image:
    if suit_id in _FRAME_TINT_CACHE:
        return _FRAME_TINT_CACHE[suit_id].copy()
    im = Image.open(MASTER_V2_PATH).convert("RGBA")
    mx, my = int(im.width * 0.026), int(im.height * 0.024)
    im = im.crop((mx, my, im.width - mx, im.height - my)).resize((WORK_W, WORK_H), Image.LANCZOS)

    # Punch transparent central art window BEFORE suit tinting so warm GULA tint never blocks the flood-fill
    px = im.load()
    visited = bytearray(WORK_W * WORK_H)
    q: deque[tuple[int, int]] = deque([(540, 760)])
    visited[760 * WORK_W + 540] = 1
    while q:
        x, y = q.popleft()
        for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
            if 185 <= nx < WORK_W - 185 and 230 <= ny < 1360:
                idx = ny * WORK_W + nx
                if not visited[idx]:
                    pr, pg, pb = px[nx, ny][:3]
                    if pr > 152 and pg > 136 and pb > 110 and (pr - pb) < 76:
                        visited[idx] = 1
                        q.append((nx, ny))

    arr = np.asarray(im, dtype=np.float32)
    rgb = arr[:, :, :3]
    r, g, b = rgb[:, :, 0], rgb[:, :, 1], rgb[:, :, 2]

    # Identify cream parchment paper ground inside botanical border without muting red roses or green leaves
    is_parch = (r > 175.0) & (g > 158.0) & (b > 125.0) & ((r - b) < 62.0) & (np.abs(r - g) < 34.0)
    tint = np.array(SUIT_BORDER_TINTS.get(suit_id, (226, 208, 178)), dtype=np.float32) / 255.0
    # Slight radial richness outside inner rectangle
    yy, xx = np.mgrid[0:WORK_H, 0:WORK_W].astype(np.float32)
    edge_d = np.maximum(np.abs(xx - WORK_W * 0.5) / (WORK_W * 0.5), np.abs(yy - WORK_H * 0.5) / (WORK_H * 0.5))
    wash_strength = np.clip(0.55 + 0.45 * edge_d, 0.55, 1.0)[:, :, None]

    tinted_rgb = np.where(
        is_parch[:, :, None],
        rgb * ((1.0 - wash_strength * 0.85) + wash_strength * 0.85 * tint[None, None, :]),
        rgb,
    )
    arr[:, :, :3] = np.clip(tinted_rgb, 0.0, 255.0)
    out = Image.fromarray(arr.astype(np.uint8), mode="RGBA")

    frame_alpha = Image.new("L", (WORK_W, WORK_H), 255)
    apx = frame_alpha.load()
    for y in range(230, 1360):
        for x in range(185, WORK_W - 185):
            if visited[y * WORK_W + x]:
                apx[x, y] = 0
    frame_alpha = frame_alpha.filter(ImageFilter.GaussianBlur(1.1))
    out.putalpha(frame_alpha)
    _FRAME_TINT_CACHE[suit_id] = out
    return out.copy()


def _paste_suit_seal(canvas_2x: Image.Image, suit_id: str) -> None:
    suit_path = ROOT / "assets" / "ui" / "suits" / f"suit_{suit_id.lower()}.png"
    if not suit_path.exists():
        return
    icon = Image.open(suit_path).convert("RGBA")
    px = icon.load()
    w, h = icon.size
    visited = bytearray(w * h)
    q: deque[tuple[int, int]] = deque()
    for sx in (0, w - 1):
        for sy in (0, h - 1):
            r, g, b, a = px[sx, sy]
            if a > 0 and r > 235 and g > 235 and b > 235:
                visited[sy * w + sx] = 1
                q.append((sx, sy))
    while q:
        x, y = q.popleft()
        px[x, y] = (0, 0, 0, 0)
        for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
            if 0 <= nx < w and 0 <= ny < h:
                idx = ny * w + nx
                if not visited[idx]:
                    r, g, b, a = px[nx, ny]
                    if r > 232 and g > 232 and b > 232:
                        visited[idx] = 1
                        q.append((nx, ny))
    bbox = icon.getbbox()
    if bbox:
        icon = icon.crop(bbox)
    # Prominent enlarged suit medallion icon so suit reads crisply at any inspect/board size
    seal_sz = 144
    scale = min(seal_sz / icon.width, seal_sz / icon.height)
    icon = icon.resize((round(icon.width * scale), round(icon.height * scale)), Image.LANCZOS)
    ix = 540 - icon.width // 2
    iy = 134 - icon.height // 2
    shadow = Image.new("RGBA", icon.size, (18, 10, 6, 255))
    shadow.putalpha(icon.getchannel("A").point(lambda v: int(v * 0.55)))
    shadow = shadow.filter(ImageFilter.GaussianBlur(2.5))
    canvas_2x.paste(shadow, (ix + 2, iy + 4), shadow)
    canvas_2x.paste(icon, (ix, iy), icon)


def _prepare_atmospheric_art(
    art_path: Path,
    ww: int,
    wh: int,
    from_backup_orig: bool,
    top_rgb: tuple[int, int, int],
    bot_rgb: tuple[int, int, int],
    mix_amt: float,
    bg_name: str = "",
    full_scene: bool = False,
) -> Image.Image:
    raw = Image.open(art_path).convert("RGBA")
    if from_backup_orig:
        rw, rh = raw.size
        crop_box = (round(rw * 0.175), round(rh * 0.220), round(rw * 0.825), round(rh * 0.615))
        art = raw.crop(crop_box)
        art = art.resize((ww, wh), Image.Resampling.LANCZOS).filter(ImageFilter.UnsharpMask(radius=1.1, percent=65, threshold=2))
    else:
        m = int(raw.width * 0.03) if full_scene else int(raw.width * 0.05)
        art = raw.crop((m, m, raw.width - m, raw.height - m))
        scale = max(ww / art.width, wh / art.height)
        art = art.resize((round(art.width * scale), round(art.height * scale)), Image.Resampling.LANCZOS)
        ax = (art.width - ww) // 2
        ay = max(0, int((art.height - wh) * (0.50 if full_scene else 0.30)))
        art = art.crop((ax, ay, ax + ww, ay + wh))

    if full_scene:
        return art

    arr = np.asarray(art, dtype=np.float32)
    rgb = arr[:, :, :3]
    lum = (0.299 * rgb[:, :, 0] + 0.587 * rgb[:, :, 1] + 0.114 * rgb[:, :, 2]) / 255.0
    sat = (np.max(rgb, axis=2) - np.min(rgb, axis=2)) / 255.0

    # Flood-fill outer parchment background from perimeter + interior rim seeds, plus large enclosed parchment pockets
    bg_cand = ((lum > 0.46) & (sat < 0.38)) if from_backup_orig else ((lum > 0.52) & (sat < 0.32))
    visited = np.zeros((wh, ww), dtype=np.uint8)
    q: deque[tuple[int, int]] = deque()
    seed_rows = (0, 12, 28, 46, wh - 47, wh - 29, wh - 13, wh - 1)
    seed_cols = (0, 12, 28, 46, ww - 47, ww - 29, ww - 13, ww - 1)
    for x in range(ww):
        for y in seed_rows:
            if 0 <= y < wh and bg_cand[y, x] and not visited[y, x]:
                visited[y, x] = 1
                q.append((x, y))
    for y in range(wh):
        for x in seed_cols:
            if 0 <= x < ww and bg_cand[y, x] and not visited[y, x]:
                visited[y, x] = 1
                q.append((x, y))
    while q:
        cx, cy = q.popleft()
        for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
            if 0 <= nx < ww and 0 <= ny < wh and not visited[ny, nx] and bg_cand[ny, nx]:
                visited[ny, nx] = 1
                q.append((nx, ny))

    # Second pass: catch large enclosed cream-parchment pockets (e.g. between spokes/horns/arms) on legacy cards
    if from_backup_orig:
        pocket_cand = (lum > 0.64) & (sat < 0.24) & (visited == 0)
        seen_p = np.zeros((wh, ww), dtype=np.uint8)
        for sy in range(0, wh, 4):
            for sx in range(0, ww, 4):
                if pocket_cand[sy, sx] and not seen_p[sy, sx]:
                    comp: list[tuple[int, int]] = []
                    pq: deque[tuple[int, int]] = deque([(sx, sy)])
                    seen_p[sy, sx] = 1
                    while pq:
                        px_i, py_i = pq.popleft()
                        comp.append((px_i, py_i))
                        for nx, ny in ((px_i - 1, py_i), (px_i + 1, py_i), (px_i, py_i - 1), (px_i, py_i + 1)):
                            if 0 <= nx < ww and 0 <= ny < wh and not seen_p[ny, nx] and pocket_cand[ny, nx]:
                                seen_p[ny, nx] = 1
                                pq.append((nx, ny))
                    if len(comp) >= 1600:
                        for px_i, py_i in comp:
                            visited[py_i, px_i] = 1

    fg_mask = Image.fromarray(np.where(visited > 0, 0, 255).astype(np.uint8), mode="L")
    fg_alpha = np.asarray(fg_mask.filter(ImageFilter.GaussianBlur(2.2)), dtype=np.float32) / 255.0
    # Dark engraved ink strokes inside background zone still stay softly visible (e.g. subtle ground cast shadow)
    fg_alpha = np.clip(fg_alpha + (1.0 - lum) * 0.18, 0.0, 1.0)

    yy = np.linspace(0.0, 1.0, wh, dtype=np.float32)[:, None]
    xx = np.linspace(-1.0, 1.0, ww, dtype=np.float32)[None, :]
    radial_center = np.exp(-(xx * xx * 1.4 + (yy - 0.42) ** 2 * 2.2))

    bg_path = (BACKDROPS / bg_name) if bg_name else None
    if bg_path is not None and bg_path.exists():
        bg_raw = Image.open(bg_path).convert("RGB")
        bg_scale = max(ww / bg_raw.width, wh / bg_raw.height)
        bg_rs = bg_raw.resize((round(bg_raw.width * bg_scale), round(bg_raw.height * bg_scale)), Image.Resampling.LANCZOS)
        bx = (bg_rs.width - ww) // 2
        by = (bg_rs.height - wh) // 2
        bg_arr = np.asarray(bg_rs.crop((bx, by, bx + ww, by + wh)), dtype=np.float32)
        top_c = np.array(top_rgb, dtype=np.float32)
        bot_c = np.array(bot_rgb, dtype=np.float32)
        grad = top_c[None, None, :] * (1.0 - yy[:, :, None]) + bot_c[None, None, :] * yy[:, :, None]
        bg_tinted = bg_arr * 0.78 + (bg_arr * (grad / 215.0)) * 0.22
        bg_tinted *= (0.86 + 0.18 * radial_center[:, :, None])
        # Soft drop halo behind foreground hero silhouette so foreground ink engraving pops crisply
        halo_blur = np.asarray(fg_mask.filter(ImageFilter.GaussianBlur(14.0)), dtype=np.float32) / 255.0
        bg_shaded = bg_tinted * (1.0 - halo_blur[:, :, None] * 0.24)
        out_rgb = bg_shaded * (1.0 - fg_alpha[:, :, None]) + rgb * fg_alpha[:, :, None]
        arr[:, :, :3] = np.clip(out_rgb, 0.0, 255.0)
        return Image.fromarray(arr.astype(np.uint8), mode="RGBA")

    if mix_amt <= 0.01:
        return art

    top_c = np.array(top_rgb, dtype=np.float32)
    bot_c = np.array(bot_rgb, dtype=np.float32)
    grad = top_c[None, None, :] * (1.0 - yy[:, :, None]) + bot_c[None, None, :] * yy[:, :, None]
    glow = np.clip(grad * (0.86 + 0.28 * radial_center[:, :, None]), 0.0, 255.0)
    bg_mask = np.clip((lum - 0.42) / 0.45, 0.0, 1.0) * np.clip(1.0 - sat * 2.1, 0.15, 1.0)
    edge_v = np.clip((np.maximum(np.abs(xx), np.abs(yy * 2.0 - 1.0)) - 0.65) * 1.2, 0.0, 0.35)
    w = np.clip(bg_mask * mix_amt + edge_v * 0.25, 0.0, 0.72)[:, :, None]
    multiplied = rgb * (glow / 225.0)
    blended = rgb * (1.0 - w) + multiplied * w
    arr[:, :, :3] = np.clip(blended, 0.0, 255.0)
    return Image.fromarray(arr.astype(np.uint8), mode="RGBA")


def composite_full_card_v2(card_id: str, art_path: Path, out_dir: Path, suit_id: str = "CERVEN", from_backup_orig: bool = False) -> Path:
    meta = ALL_POWER_CARDS.get(card_id, {"suit": suit_id, "pts": 20, "top": (196, 174, 134), "bot": (152, 126, 92), "mix_amt": 0.30})
    wf = _load_master_v2_tinted(suit_id)

    win_x0, win_y0, win_x1, win_y1 = 204, 240, 876, 1330
    ww, wh = win_x1 - win_x0, win_y1 - win_y0
    art = _prepare_atmospheric_art(
        art_path,
        ww,
        wh,
        from_backup_orig,
        tuple(meta["top"]),
        tuple(meta["bot"]),
        float(meta["mix_amt"]),
        str(meta.get("bg", "")),
        bool(meta.get("full_scene", False)),
    )

    canvas = Image.new("RGBA", (WORK_W, WORK_H), (240, 228, 203, 255))
    canvas.paste(art, (win_x0, win_y0), art)
    canvas = Image.alpha_composite(canvas, wf)
    _paste_suit_seal(canvas, suit_id)

    final_img = canvas.resize((CARD_W, CARD_H), Image.Resampling.LANCZOS)
    out_dir.mkdir(parents=True, exist_ok=True)
    out_path = out_dir / f"{card_id}.png"
    final_img.save(out_path)
    return out_path


def build_all_21_cards() -> Path:
    font_path = ROOT / "assets" / "fonts" / "LialoCampaignTitle.ttf"
    pts_font = ImageFont.truetype(str(font_path), 28) if font_path.exists() else ImageFont.load_default()
    hdr_font = ImageFont.truetype(str(font_path), 16) if font_path.exists() else ImageFont.load_default()

    previews: list[tuple[str, Image.Image]] = []
    for cid, meta in ALL_POWER_CARDS.items():
        nb3_art = SAMPLES / f"{cid}_nb3.png"
        if nb3_art.exists():
            src_path = nb3_art
            from_orig = False
        else:
            src_path = BACKUP_ORIG / f"{cid}.png"
            from_orig = True
        if not src_path.exists():
            raise FileNotFoundError(f"Missing art source for {cid}: {src_path}")

        out_p = composite_full_card_v2(cid, src_path, ASSETS_CARDS, str(meta["suit"]), from_backup_orig=from_orig)
        disp = Image.open(out_p).convert("RGB")
        d = ImageDraw.Draw(disp)
        txt = f"+{meta['pts']} pts"
        bbox = d.textbbox((0, 0), txt, font=pts_font)
        tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
        tx, ty = 270 - tw // 2, 714 - th // 2 - 4
        d.text((tx + 2, ty + 2), txt, font=pts_font, fill=(14, 9, 5))
        d.text((tx, ty), txt, font=pts_font, fill=(255, 232, 138))
        previews.append((f"{cid} (+{meta['pts']})", disp))
        print(f"BUILT {cid} ({'NB3' if not from_orig else 'WOODCUT+NB3FRAME'}) -> {out_p}")

    # 7 columns x 3 rows compact inspection sheet
    cols, rows = 7, 3
    cw, ch = 270, 405
    pad, hdr = 14, 32
    sheet = Image.new("RGB", (pad * (cols + 1) + cols * cw, pad * (rows + 1) + rows * (ch + hdr)), (22, 17, 13))
    draw = ImageDraw.Draw(sheet)
    for idx, (lbl, im) in enumerate(previews):
        r, c = divmod(idx, cols)
        x = pad + c * (cw + pad)
        y = pad + r * (ch + hdr + pad)
        draw.text((x + 2, y + 6), lbl, font=hdr_font, fill=(242, 214, 152))
        sheet.paste(im.resize((cw, ch), Image.Resampling.LANCZOS), (x, y + hdr))

    SHEET_V6_OUT.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(SHEET_V6_OUT)
    return SHEET_V6_OUT


def build_review_v2() -> Path:
    preview_dir = SAMPLES / "preview_v2"
    preview_dir.mkdir(parents=True, exist_ok=True)
    font_path = ROOT / "assets" / "fonts" / "LialoCampaignTitle.ttf"
    pts_font = ImageFont.truetype(str(font_path), 28) if font_path.exists() else ImageFont.load_default()
    hdr_font = ImageFont.truetype(str(font_path), 18) if font_path.exists() else ImageFont.load_default()

    cards_with_pts: list[tuple[str, Image.Image]] = []
    for cid in ("SPEC_ORACLE", "SPEC_VAMPIRE", "SPEC_STORM"):
        meta = ALL_POWER_CARDS[cid]
        art_p = SAMPLES / f"{cid}_nb3.png"
        clean_p = composite_full_card_v2(cid, art_p, preview_dir, str(meta["suit"]), from_backup_orig=False)
        disp = Image.open(clean_p).convert("RGB")
        d = ImageDraw.Draw(disp)
        txt = f"+{meta['pts']} pts"
        bbox = d.textbbox((0, 0), txt, font=pts_font)
        tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
        tx, ty = 270 - tw // 2, 714 - th // 2 - 4
        d.text((tx + 2, ty + 2), txt, font=pts_font, fill=(14, 9, 5))
        d.text((tx, ty), txt, font=pts_font, fill=(255, 232, 138))
        disp.save(preview_dir / f"{cid}_with_pts_preview.png")
        cards_with_pts.append((f"{cid} (+{meta['pts']} pts)", disp))

    pad, hdr = 24, 48
    sheet = Image.new("RGB", (pad * 4 + CARD_W * 3, pad * 2 + hdr + CARD_H), (22, 17, 13))
    draw = ImageDraw.Draw(sheet)
    for col, (lbl, im) in enumerate(cards_with_pts):
        x = pad + col * (CARD_W + pad)
        draw.text((x + 4, pad + 10), lbl, font=hdr_font, fill=(242, 214, 152))
        sheet.paste(im, (x, pad + hdr))

    out_sheet = preview_dir / "power_card_v2_review.png"
    sheet.save(out_sheet)
    return out_sheet


if __name__ == "__main__":
    if "--build-all" in sys.argv:
        print(build_all_21_cards())
    elif "--review-v2" in sys.argv:
        print(build_review_v2())
    else:
        cid, art = sys.argv[1], Path(sys.argv[2])
        suit = sys.argv[3] if len(sys.argv) > 3 else "CERVEN"
        od = Path(sys.argv[4]) if len(sys.argv) > 4 else SAMPLES / "preview_v2"
        print(composite_full_card_v2(cid, art, od, suit))
