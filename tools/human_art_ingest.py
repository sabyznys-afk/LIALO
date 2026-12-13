#!/usr/bin/env python3
"""Deterministic Pillow + NumPy Human Art Processing & GitHub Review Gallery Generator.

- Reads untouched private sketches from assets_raw_human/suits/
- Reads production assets strictly read-only from assets/
- Writes GitHub-safe review assets & manifest under docs/art_review/
- Zero AI redraws; zero modifications to production assets/.
"""

from __future__ import annotations

import hashlib
import json
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageOps

REPO_ROOT = Path(__file__).resolve().parent.parent
RAW_SUITS_DIR = REPO_ROOT / "assets_raw_human" / "suits"
GALLERY_ROOT = REPO_ROOT / "docs" / "art_review"
ASSETS_OUT = GALLERY_ROOT / "assets"
META_OUT = GALLERY_ROOT / "metadata" / "asset_manifest.json"

INK_RGB = (18, 13, 8)        # #120D08 LIALO carved ink
PARCHMENT_RGB = (240, 228, 203)  # #F0E4CB warm rag parchment
WALNUT_RGB = (23, 17, 12)    # #17110C dark walnut
GOLD_RGB = (214, 168, 76)    # #D6A84C antique gold

SUIT_SPECS = [
    {
        "id": "zalud",
        "name_en": "Acorn (Zaluď)",
        "raw": "zalud_raw.jpg",
        "current": REPO_ROOT / "assets" / "ui" / "suits" / "suit_zalud.png",
        "wash_rgb": (122, 82, 48),   # Hand-tinted walnut brown wash
        "accent_rgb": (196, 148, 78),
    },
    {
        "id": "zelen",
        "name_en": "Leaves (Zeleň)",
        "raw": "zelen_raw.jpg",
        "current": REPO_ROOT / "assets" / "ui" / "suits" / "suit_zelen.png",
        "wash_rgb": (46, 110, 70),   # Muted botanical sage-emerald wash
        "accent_rgb": (118, 168, 108),
    },
    {
        "id": "cerven",
        "name_en": "Hearts (Červeň)",
        "raw": "cerven_raw.jpg",
        "current": REPO_ROOT / "assets" / "ui" / "suits" / "suit_cerven.png",
        "wash_rgb": (166, 44, 43),   # Muted cinnabar crimson wash
        "accent_rgb": (208, 92, 76),
    },
    {
        "id": "gula",
        "name_en": "Bells (Guľa)",
        "raw": "gula_raw.jpg",
        "current": REPO_ROOT / "assets" / "ui" / "suits" / "suit_gula.png",
        "wash_rgb": (200, 155, 60),  # Burnished antique brass-gold wash
        "accent_rgb": (232, 198, 112),
    },
]

EXP_CHARACTERS = [
    ("exp_zdislava", "Artist Paint-Over / Redraw", "High", "Stiff 2D silhouette & painterly gradients; split into 4-layer 2.5D candidate"),
    ("exp_tommy_twohats", "Artist Paint-Over", "High", "Prohibition mobster proportions & AI-smooth shading; lacks woodcut cross-hatching"),
    ("exp_vexillus", "Artist Paint-Over", "High", "Roman standard-bearer gloss; brass/plume detail reads synthetic at close camera"),
    ("exp_ptolemos", "Further Review", "Medium", "Egyptian astronomer geometry is readable but drapery transitions too smooth"),
    ("exp_vaelen", "Further Review", "Medium", "Face contour & hand tinting benefit from firmer sepia ink hatching"),
    ("exp_barnabas", "Further Review", "Medium", "Tavern/guild details hold silhouette well; highlight speculars slightly plastic"),
    ("exp_barnacle_bob", "Minor Cleanup / Review", "Low-Medium", "Strong nautical silhouette; trim beard/coat halo artifacts"),
    ("exp_unnamed_scribe", "Further Review", "Medium", "Act-level scribe motif works well; parchment/robe folds can take sharper ink"),
]

MAP_SPECS = [
    {
        "id": "region_stredovek",
        "title": "Medieval Europe (Stredovek)",
        "path": REPO_ROOT / "assets" / "maps" / "region_stredovek.png",
        "boxes": [
            (0.06, 0.14, 0.34, 0.44, "Empty NW parchment quadrant - needs woodcut forest/heraldic frame"),
            (0.62, 0.56, 0.92, 0.88, "Sparse SE border - add trade routes & cartographic ornaments"),
        ],
    },
    {
        "id": "region_rim",
        "title": "Imperial Rome (Řím)",
        "path": REPO_ROOT / "assets" / "maps" / "region_rim.png",
        "boxes": [
            (0.56, 0.16, 0.86, 0.54, "Anachronistic dome/minaret silhouette - replace with Classical basilica/aqueduct"),
            (0.18, 0.46, 0.52, 0.82, "Improve Roman road network hierarchy & landmark scale consistency"),
        ],
    },
    {
        "id": "region_antika",
        "title": "Ancient Egypt & Mediterranean (Antika)",
        "path": REPO_ROOT / "assets" / "maps" / "region_antika.png",
        "boxes": [
            (0.06, 0.32, 0.36, 0.82, "Low-density Western Desert - add oasis cartography, stippling & dunes"),
            (0.42, 0.14, 0.72, 0.42, "Preserve Nile delta / Pharos pin clarity during polish"),
        ],
    },
]


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as fh:
        while chunk := fh.read(65536):
            h.update(chunk)
    return h.hexdigest()


def load_font(size: int) -> ImageFont.ImageFont:
    for candidate in [
        r"C:\Windows\Fonts\georgia.ttf",
        r"C:\Windows\Fonts\arial.ttf",
        r"C:\Windows\Fonts\segoeui.ttf",
    ]:
        if Path(candidate).exists():
            try:
                return ImageFont.truetype(candidate, size=size)
            except Exception:
                pass
    return ImageFont.load_default()


def normalize_pencil_sketch(img_path: Path, out_size: int = 512) -> tuple[Image.Image, Image.Image, dict]:
    """Remove camera-phone shadows via local morphological paper estimation and extract crisp #120D08 ink."""
    raw = ImageOps.exif_transpose(Image.open(img_path)).convert("L")
    w, h = raw.size
    # Work at standardized working resolution so filter kernel size matches pencil stroke width cleanly
    work_scale = 768.0 / max(w, h)
    if work_scale != 1.0:
        ww, wh = max(64, int(round(w * work_scale))), max(64, int(round(h * work_scale)))
        raw_w = raw.resize((ww, wh), Image.Resampling.LANCZOS)
    else:
        ww, wh = w, h
        raw_w = raw
    arr = np.asarray(raw_w, dtype=np.float32)

    # High-pass local reflectance at pencil-stroke scale (radius=5.0px):
    # A 15-20px camera shadow penumbra varies slowly over r=5px so arr/bg stays ~0.95-1.02 even across the shadow edge,
    # whereas 2-5px pencil strokes drop sharply to <= 0.86 everywhere (both in light and deep inside the shadow).
    bg_blur = raw_w.filter(ImageFilter.GaussianBlur(radius=5.0))
    bg_max = raw_w.filter(ImageFilter.MaxFilter(13)).filter(ImageFilter.GaussianBlur(radius=1.5))
    bg = np.minimum(np.asarray(bg_max, dtype=np.float32), np.asarray(bg_blur, dtype=np.float32) * 1.08)
    bg = np.maximum(bg, 20.0)

    ratio = arr / bg
    bx = max(8, int(ww * 0.04))
    by_top = max(8, int(wh * 0.03))
    by_bot = max(12, int(wh * 0.06))

    # Extract pencil darkness cleanly against local reflectance without picking up broad phone shadow ramps
    raw_ink = np.clip((0.915 - ratio) / 0.20, 0.0, 1.0)
    ink_strength = np.zeros_like(raw_ink)
    ink_strength[by_top : wh - by_bot, bx : ww - bx] = raw_ink[by_top : wh - by_bot, bx : ww - bx]
    ink_strength = np.where(ink_strength < 0.16, 0.0, np.clip((ink_strength - 0.16) / 0.72, 0.0, 1.0))
    ink_strength = np.power(ink_strength, 0.78)
    # Suppress faint (~15-35%) camera-phone shadow boundary inflection hairlines in outer margins while preserving ink strokes
    edge_zone = np.zeros_like(ink_strength, dtype=bool)
    edge_zone[int(wh * 0.84) :, :] = True
    edge_zone[: int(wh * 0.08), :] = True
    edge_zone[:, : int(ww * 0.08)] = True
    edge_zone[:, int(ww * 0.92) :] = True
    faint_shadow_edge = edge_zone & (ratio > 0.84) & (ink_strength < 0.36)
    ink_strength = np.where(faint_shadow_edge, 0.0, ink_strength)

    # Crop tightly around actual ink bounding box
    mask_core = ink_strength > 0.28
    ys, xs = np.where(mask_core)
    if len(xs) > 20 and len(ys) > 20:
        x0, x1 = int(xs.min()), int(xs.max())
        y0, y1 = int(ys.min()), int(ys.max())
        pad = int(max(x1 - x0, y1 - y0) * 0.09)
        x0 = max(0, x0 - pad)
        y0 = max(0, y0 - pad)
        x1 = min(ww, x1 + pad)
        y1 = min(wh, y1 + pad)
    else:
        x0, y0, x1, y1 = 0, 0, ww, wh

    # Center in a square canvas keeping original aspect ratio untouched
    cw, ch = x1 - x0, y1 - y0
    side = max(cw, ch)
    crop_alpha = (ink_strength[y0:y1, x0:x1] * 255.0).astype(np.uint8)
    sq_alpha = Image.new("L", (side, side), 0)
    sq_alpha.paste(Image.fromarray(crop_alpha, mode="L"), ((side - cw) // 2, (side - ch) // 2))
    inner = int(out_size * 0.84)
    sq_resized = sq_alpha.resize((inner, inner), Image.Resampling.LANCZOS)

    canvas_alpha = Image.new("L", (out_size, out_size), 0)
    off = (out_size - inner) // 2
    canvas_alpha.paste(sq_resized, (off, off))

    # Build clean RGBA ink sprite (#120D08)
    alpha_np = np.asarray(canvas_alpha, dtype=np.uint8)
    rgba = np.zeros((out_size, out_size, 4), dtype=np.uint8)
    rgba[..., 0] = INK_RGB[0]
    rgba[..., 1] = INK_RGB[1]
    rgba[..., 2] = INK_RGB[2]
    rgba[..., 3] = alpha_np
    ink_rgba = Image.fromarray(rgba, mode="RGBA")

    # Original square review thumbnail (with shadow visible for honest before/after comparison)
    orig_crop = raw_w.convert("RGB").crop((x0, y0, x1, y1))
    orig_sq = Image.new("RGB", (side, side), (180, 170, 155))
    orig_sq.paste(orig_crop, ((side - cw) // 2, (side - ch) // 2))
    orig_rev = orig_sq.resize((out_size, out_size), Image.Resampling.LANCZOS)

    stats = {
        "source_w": w,
        "source_h": h,
        "work_w": ww,
        "work_h": wh,
        "crop_box": [x0, y0, x1, y1],
        "method": "MaxFilter(25)+GaussianBlur(4.5) reflectance division",
    }
    return ink_rgba, orig_rev, stats


def build_enclosed_interior_mask(ink_rgba: Image.Image) -> np.ndarray:
    """Detect closed interior regions of the hand-drawn outline for restrained LIALO watercolor washes."""
    alpha = np.asarray(ink_rgba.getchannel("A"), dtype=np.uint8)
    h, w = alpha.shape
    # Close up to ~14px pencil hairline gaps (e.g. cerven upper lobes & gula bell crown) ONLY for exterior flood-fill barrier
    closed_img = Image.fromarray(alpha, mode="L").filter(ImageFilter.MaxFilter(15))
    barrier = np.asarray(closed_img, dtype=np.uint8) > 56

    visited = np.zeros((h, w), dtype=bool)
    q: deque[tuple[int, int]] = deque()
    for x in range(w):
        if not barrier[0, x]:
            visited[0, x] = True
            q.append((0, x))
        if not barrier[h - 1, x]:
            visited[h - 1, x] = True
            q.append((h - 1, x))
    for y in range(h):
        if not barrier[y, 0] and not visited[y, 0]:
            visited[y, 0] = True
            q.append((y, 0))
        if not barrier[y, w - 1] and not visited[y, w - 1]:
            visited[y, w - 1] = True
            q.append((y, w - 1))

    while q:
        cy, cx = q.popleft()
        for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
            if 0 <= ny < h and 0 <= nx < w and not visited[ny, nx] and not barrier[ny, nx]:
                visited[ny, nx] = True
                q.append((ny, nx))

    raw_interior = ((~visited).astype(np.uint8)) * 255
    # Isotropic circular expansion toward inner edge of ink contour (zero square MaxFilter corners!)
    smooth_grow = np.asarray(Image.fromarray(raw_interior, mode="L").filter(ImageFilter.GaussianBlur(radius=4.2)), dtype=np.float32)
    interior = (smooth_grow > 68.0) & (alpha < 96)
    # Remove tiny isolated exterior curl pockets (< 80 px) so only main enclosed body chambers carry wash
    ih, iw = interior.shape
    comp_vis = np.zeros((ih, iw), dtype=bool)
    clean_interior = np.zeros((ih, iw), dtype=bool)
    ys_i, xs_i = np.where(interior)
    for sy, sx in zip(ys_i, xs_i):
        if comp_vis[sy, sx]:
            continue
        comp_vis[sy, sx] = True
        cq: deque[tuple[int, int]] = deque([(sy, sx)])
        comp: list[tuple[int, int]] = []
        while cq:
            cy, cx = cq.popleft()
            comp.append((cy, cx))
            for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
                if 0 <= ny < ih and 0 <= nx < iw and interior[ny, nx] and not comp_vis[ny, nx]:
                    comp_vis[ny, nx] = True
                    cq.append((ny, nx))
        if len(comp) >= 80:
            for py, px in comp:
                clean_interior[py, px] = True
    interior_u8 = (clean_interior.astype(np.uint8)) * 255
    feathered = Image.fromarray(interior_u8, mode="L").filter(ImageFilter.GaussianBlur(radius=1.6))
    return np.asarray(feathered, dtype=np.float32) / 255.0


def render_parchment_card_badge(size: int) -> Image.Image:
    im = Image.new("RGBA", (size, size), PARCHMENT_RGB + (255,))
    # Subtle radial vignette edge on parchment
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    nx = (xx - size * 0.5) / (size * 0.5)
    ny = (yy - size * 0.5) / (size * 0.5)
    r = np.sqrt(nx * nx + ny * ny)
    vign = np.clip(1.0 - np.maximum(0.0, r - 0.55) * 0.25, 0.78, 1.0)
    arr = np.asarray(im, dtype=np.float32)
    arr[..., 0] *= vign
    arr[..., 1] *= vign
    arr[..., 2] *= vign
    out = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGBA")
    d = ImageDraw.Draw(out)
    d.rectangle([6, 6, size - 7, size - 7], outline=GOLD_RGB + (210,), width=3)
    d.rectangle([12, 12, size - 13, size - 13], outline=INK_RGB + (140,), width=1)
    return out


def process_suits() -> list[dict]:
    out_dir = ASSETS_OUT / "suits"
    out_dir.mkdir(parents=True, exist_ok=True)
    font_sm = load_font(16)
    font_xs = load_font(12)
    manifest_suits: list[dict] = []

    for spec in SUIT_SPECS:
        sid = spec["id"]
        raw_path = RAW_SUITS_DIR / spec["raw"]
        cur_path = spec["current"]
        if raw_path.exists():
            ink_rgba, orig_rev, stats = normalize_pencil_sketch(raw_path, 512)
            raw_sha = sha256_file(raw_path)
        else:
            clean_fb = out_dir / f"{sid}_cleaned_transparent.png"
            ink_rgba = Image.open(clean_fb).convert("RGBA").resize((512, 512), Image.Resampling.LANCZOS)
            orig_fb = out_dir / f"{sid}_original_review.jpg"
            orig_rev = Image.open(orig_fb).convert("RGB").resize((512, 512), Image.Resampling.LANCZOS) if orig_fb.exists() else Image.new("RGB", (512, 512), PARCHMENT_RGB)
            stats = {"source_w": 512, "source_h": 512, "method": "fallback from existing cleaned_transparent (raw missing)"}
            raw_sha = "RAW_NOT_PRESENT_LOCAL"

        # A. Current production asset (resized fairly to 512x512 on walnut+parchment-neutral frame)
        cur_src = Image.open(cur_path).convert("RGBA")
        cur_pad = Image.new("RGBA", (512, 512), PARCHMENT_RGB + (255,))
        cur_sq = cur_src.resize((420, 420), Image.Resampling.LANCZOS)
        cur_pad.alpha_composite(cur_sq, (46, 46))
        cur_out = out_dir / f"{sid}_current.png"
        cur_pad.save(cur_out)

        # B. Original human drawing review copy (watermarked review JPEG, NOT raw full-res master)
        orig_labeled = orig_rev.copy()
        odraw = ImageDraw.Draw(orig_labeled)
        odraw.rectangle([8, 476, 305, 504], fill=(23, 17, 12))
        odraw.text((14, 481), "HUMAN ARTIST SKETCH (REVIEW COPY)", fill=(240, 228, 203), font=font_xs)
        orig_out = out_dir / f"{sid}_original_review.jpg"
        orig_labeled.save(orig_out, quality=88)

        # C. Cleaned Ink on parchment (+ transparent RGBA master asset preview)
        clean_trans_out = out_dir / f"{sid}_cleaned_transparent.png"
        ink_rgba.save(clean_trans_out)
        clean_parch = render_parchment_card_badge(512)
        clean_parch.alpha_composite(ink_rgba)
        clean_out = out_dir / f"{sid}_cleaned_ink.png"
        clean_parch.save(clean_out)

        # D. Game-Ready Candidate: restrained LIALO color wash under crisp #120D08 ink on parchment
        wash_mask = build_enclosed_interior_mask(ink_rgba)
        wash_rgba = np.zeros((512, 512, 4), dtype=np.uint8)
        wr, wg, wb = spec["wash_rgb"]
        wash_rgba[..., 0] = wr
        wash_rgba[..., 1] = wg
        wash_rgba[..., 2] = wb
        wash_rgba[..., 3] = np.clip(wash_mask * 195.0, 0, 205).astype(np.uint8)
        cand_parch = render_parchment_card_badge(512)
        cand_parch.alpha_composite(Image.fromarray(wash_rgba, mode="RGBA"))
        cand_parch.alpha_composite(ink_rgba)
        cand_out = out_dir / f"{sid}_candidate_wash.png"
        cand_parch.save(cand_out)

        # D2. Transparent color-washed game sprite (for compositing directly on cards/UI)
        cand_sprite = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
        cand_sprite.alpha_composite(Image.fromarray(wash_rgba, mode="RGBA"))
        cand_sprite.alpha_composite(ink_rgba)
        cand_sprite_out = out_dir / f"{sid}_candidate_transparent.png"
        cand_sprite.save(cand_sprite_out)

        # E. Alternative Gilt & Walnut Engraved Variant
        gilt_bg = Image.new("RGBA", (512, 512), WALNUT_RGB + (255,))
        gdraw = ImageDraw.Draw(gilt_bg)
        gdraw.rectangle([8, 8, 503, 503], outline=GOLD_RGB + (230,), width=4)
        # Tint ink lines antique gold with subtle fill wash
        ink_a = np.asarray(ink_rgba.getchannel("A"), dtype=np.uint8)
        gilt_ink = np.zeros((512, 512, 4), dtype=np.uint8)
        gilt_ink[..., 0] = spec["accent_rgb"][0]
        gilt_ink[..., 1] = spec["accent_rgb"][1]
        gilt_ink[..., 2] = spec["accent_rgb"][2]
        gilt_ink[..., 3] = ink_a
        fill_gilt = np.zeros((512, 512, 4), dtype=np.uint8)
        fill_gilt[..., 0] = wr
        fill_gilt[..., 1] = wg
        fill_gilt[..., 2] = wb
        fill_gilt[..., 3] = np.clip(wash_mask * 95.0, 0, 110).astype(np.uint8)
        gilt_bg.alpha_composite(Image.fromarray(fill_gilt, mode="RGBA"))
        gilt_bg.alpha_composite(Image.fromarray(gilt_ink, mode="RGBA"))
        alt_out = out_dir / f"{sid}_alt_gilt.png"
        gilt_bg.save(alt_out)

        # Scale Strip: 128px | 64px | 32px real-size HUD previews (Current vs Candidate Wash)
        strip = Image.new("RGB", (680, 220), (32, 24, 18))
        sd = ImageDraw.Draw(strip)
        sd.text((16, 10), f"{spec['name_en']} - Real In-Game Scale Comparison (128 / 64 / 32 px)", fill=PARCHMENT_RGB, font=font_sm)
        sd.text((16, 36), "Top Row: Current UI Suit | Bottom Row: Human-Drawn Wash Candidate", fill=GOLD_RGB, font=font_xs)
        cur_p_thumb = cur_pad.convert("RGB")
        cand_p_thumb = cand_parch.convert("RGB")
        x_cursor = 24
        for sz in (128, 64, 32):
            c_top = cur_p_thumb.resize((sz, sz), Image.Resampling.LANCZOS)
            c_bot = cand_p_thumb.resize((sz, sz), Image.Resampling.LANCZOS)
            strip.paste(c_top, (x_cursor, 62))
            sd.text((x_cursor + sz + 8, 64), f"{sz}px Current", fill=(210, 200, 185), font=font_xs)
            strip.paste(c_bot, (x_cursor + 260, 62))
            sd.text((x_cursor + 260 + sz + 8, 64), f"{sz}px Human", fill=GOLD_RGB, font=font_xs)
            if sz == 128:
                x_cursor += 20
            else:
                x_cursor += 10
        # Build clear 2-row grid instead of cramped overlap
        strip2 = Image.new("RGB", (720, 320), (28, 21, 16))
        s2 = ImageDraw.Draw(strip2)
        s2.text((18, 12), f"{spec['name_en']} - Realistic UI Scale Check (Current vs Human Wash Candidate)", fill=PARCHMENT_RGB, font=font_sm)
        cols = [(24, 128, "128px HUD"), (200, 64, "64px Card"), (320, 32, "32px Corner")]
        s2.text((430, 58), "Row A (top): Current Production Suit", fill=(210, 200, 185), font=font_xs)
        s2.text((430, 198), "Row B (bot): Cleaned Human Wash", fill=GOLD_RGB, font=font_xs)
        for bx, sz, lbl in cols:
            strip2.paste(cur_p_thumb.resize((sz, sz), Image.Resampling.LANCZOS), (bx, 50))
            s2.text((bx, 50 + sz + 4), lbl, fill=(195, 185, 170), font=font_xs)
            strip2.paste(cand_p_thumb.resize((sz, sz), Image.Resampling.LANCZOS), (bx, 195))
            s2.text((bx, 195 + sz + 4), lbl, fill=GOLD_RGB, font=font_xs)
        strip_out = out_dir / f"{sid}_scale_strip.png"
        strip2.save(strip_out)

        # F. 32px-Stabilized Candidate (subtle 1px contour reinforcement + high-contrast fill before LANCZOS 32x32)
        ink_a_512 = ink_rgba.getchannel("A")
        bold_a = ink_a_512.filter(ImageFilter.MaxFilter(3))
        bold_ink = np.zeros((512, 512, 4), dtype=np.uint8)
        bold_ink[..., 0] = INK_RGB[0]
        bold_ink[..., 1] = INK_RGB[1]
        bold_ink[..., 2] = INK_RGB[2]
        bold_ink[..., 3] = np.asarray(bold_a, dtype=np.uint8)
        bold_wash = np.zeros((512, 512, 4), dtype=np.uint8)
        bold_wash[..., 0] = wr
        bold_wash[..., 1] = wg
        bold_wash[..., 2] = wb
        bold_wash[..., 3] = np.clip(wash_mask * 235.0, 0, 235).astype(np.uint8)
        cand32_full = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
        cand32_full.alpha_composite(Image.fromarray(bold_wash, mode="RGBA"))
        cand32_full.alpha_composite(Image.fromarray(bold_ink, mode="RGBA"))
        cand32_sprite = cand32_full.resize((32, 32), Image.Resampling.LANCZOS)
        cand32_out = out_dir / f"{sid}_candidate_32px.png"
        cand32_sprite.save(cand32_out)

        # G. Comprehensive 128px / 64px / 32px + Simulated LIALO Card Corner Comparison Sheet
        chk = Image.new("RGB", (820, 410), (24, 18, 13))
        cd = ImageDraw.Draw(chk)
        cd.rectangle([2, 2, 817, 407], outline=GOLD_RGB, width=2)
        cd.text((18, 12), f"{spec['name_en']} - 128px / 64px / 32px & Simulated Card Corner Check", fill=PARCHMENT_RGB, font=font_sm)
        cd.text((22, 46), "Row 1: Current Production | Row 2: Human Wash | Row 3: 32px-Reinforced Corner Candidate", fill=GOLD_RGB, font=font_xs)
        cand32_parch = render_parchment_card_badge(512)
        cand32_parch.alpha_composite(cand32_full)
        cand32_thumb = cand32_parch.convert("RGB")
        for col_i, (sz, lbl) in enumerate([(128, "128px HUD"), (64, "64px Card"), (32, "32px Corner")]):
            bx = 24 + col_i * 155
            chk.paste(cur_p_thumb.resize((sz, sz), Image.Resampling.LANCZOS), (bx, 74))
            chk.paste(cand_p_thumb.resize((sz, sz), Image.Resampling.LANCZOS), (bx, 224))
            cd.text((bx, 224 + sz + 3), lbl, fill=(215, 205, 188), font=font_xs)
        # Highlighted 32px native vs upscaled 64px inspect boxes
        cd.rectangle([330, 315, 495, 392], fill=(34, 25, 19), outline=GOLD_RGB)
        cd.text((338, 320), "32px Native (1:1)", fill=PARCHMENT_RGB, font=font_xs)
        chk.paste(cand32_parch.resize((32, 32), Image.Resampling.LANCZOS).convert("RGB"), (348, 344))
        cd.text((390, 352), "Crisp Corner", fill=GOLD_RGB, font=font_xs)

        # Simulated parchment card top-left corner mockups (132x196 cards)
        for card_i, (title_c, sprite_im, cx_off) in enumerate([
            ("Current Corner", cur_sq.resize((32, 32), Image.Resampling.LANCZOS), 500),
            ("Human 32px", cand32_sprite, 660),
        ]):
            card_bg = Image.new("RGBA", (140, 204), PARCHMENT_RGB + (255,))
            cb = ImageDraw.Draw(card_bg)
            cb.rectangle([3, 3, 136, 200], outline=INK_RGB + (255,), width=3)
            cb.rectangle([8, 8, 131, 195], outline=GOLD_RGB + (220,), width=1)
            cb.text((14, 12), "VII", fill=INK_RGB, font=font_sm)
            card_bg.alpha_composite(sprite_im, (14, 34))
            center_pip = cand32_full.resize((68, 68), Image.Resampling.LANCZOS) if card_i == 1 else cur_src.resize((68, 68), Image.Resampling.LANCZOS)
            card_bg.alpha_composite(center_pip, (36, 76))
            chk.paste(card_bg.convert("RGB"), (cx_off, 80))
            cd.text((cx_off + 14, 290), title_c, fill=GOLD_RGB if card_i == 1 else (210, 200, 185), font=font_xs)

        scale_card_out = out_dir / f"{sid}_scale_card_check.png"
        chk.save(scale_card_out)

        manifest_suits.append({
            "id": sid,
            "name_en": spec["name_en"],
            "private_raw_path": f"assets_raw_human/suits/{spec['raw']}",
            "private_raw_sha256": raw_sha,
            "processing_stats": stats,
            "current_asset": str(cur_path.relative_to(REPO_ROOT)).replace("\\", "/"),
            "gallery_files": {
                "current": str(cur_out.relative_to(GALLERY_ROOT)).replace("\\", "/"),
                "original_review": str(orig_out.relative_to(GALLERY_ROOT)).replace("\\", "/"),
                "cleaned_ink": str(clean_out.relative_to(GALLERY_ROOT)).replace("\\", "/"),
                "cleaned_transparent": str(clean_trans_out.relative_to(GALLERY_ROOT)).replace("\\", "/"),
                "candidate_wash": str(cand_out.relative_to(GALLERY_ROOT)).replace("\\", "/"),
                "candidate_transparent": str(cand_sprite_out.relative_to(GALLERY_ROOT)).replace("\\", "/"),
                "candidate_32px": str(cand32_out.relative_to(GALLERY_ROOT)).replace("\\", "/"),
                "alt_gilt": str(alt_out.relative_to(GALLERY_ROOT)).replace("\\", "/"),
                "scale_strip": str(strip_out.relative_to(GALLERY_ROOT)).replace("\\", "/"),
                "scale_card_check": str(scale_card_out.relative_to(GALLERY_ROOT)).replace("\\", "/"),
            },
            "status": "AWAITING_OWNER_REVIEW",
        })
    return manifest_suits


def process_characters() -> list[dict]:
    out_dir = ASSETS_OUT / "characters"
    out_dir.mkdir(parents=True, exist_ok=True)
    font_title = load_font(18)
    font_sm = load_font(13)
    manifest_chars: list[dict] = []
    overview_tiles: list[Image.Image] = []

    for cid, action, risk, notes in EXP_CHARACTERS:
        body_p = REPO_ROOT / "assets" / "characters" / "25d" / f"{cid}_body.png"
        glow_p = REPO_ROOT / "assets" / "characters" / "25d" / f"{cid}_glow.png"
        body_im = Image.open(body_p).convert("RGBA")
        bw, bh = body_im.size

        sheet = Image.new("RGB", (900, 440), WALNUT_RGB)
        sd = ImageDraw.Draw(sheet)
        sd.rectangle([2, 2, 897, 437], outline=GOLD_RGB, width=2)
        sd.text((16, 10), f"{cid}   |   Recommendation: {action}   |   AI Risk: {risk}", fill=PARCHMENT_RGB, font=font_title)
        sd.text((16, 34), f"Source geometry: 25d/ ({bw}x{bh} body+glow cutout) - {notes}", fill=(215, 200, 175), font=font_sm)

        # Panel 1: Body Layer on Walnut
        p_w, p_h = 260, 340
        p1 = Image.new("RGBA", (p_w, p_h), (34, 25, 19, 255))
        body_fit = ImageOps.contain(body_im, (p_w - 16, p_h - 16), Image.Resampling.LANCZOS)
        p1.alpha_composite(body_fit, ((p_w - body_fit.width) // 2, (p_h - body_fit.height) // 2))
        sheet.paste(p1.convert("RGB"), (18, 66))
        sd.text((18, 412), "1. Current _body.png", fill=GOLD_RGB, font=font_sm)

        # Panel 2: Glow Mask
        p2 = Image.new("RGBA", (p_w, p_h), (20, 18, 24, 255))
        if glow_p.exists():
            glow_im = Image.open(glow_p).convert("RGBA")
            glow_fit = ImageOps.contain(glow_im, (p_w - 16, p_h - 16), Image.Resampling.LANCZOS)
            p2.alpha_composite(glow_fit, ((p_w - glow_fit.width) // 2, (p_h - glow_fit.height) // 2))
        sheet.paste(p2.convert("RGB"), (304, 66))
        sd.text((304, 412), "2. Current _glow.png", fill=GOLD_RGB, font=font_sm)

        # Panel 3: Composite Preview + In-Game Small Scale Thumbnail
        p3 = Image.new("RGBA", (p_w, p_h), (34, 25, 19, 255))
        p3.alpha_composite(body_fit, ((p_w - body_fit.width) // 2, (p_h - body_fit.height) // 2))
        if glow_p.exists():
            glow_tint = ImageOps.contain(Image.open(glow_p).convert("RGBA"), (p_w - 16, p_h - 16), Image.Resampling.LANCZOS)
            # Soft opacity preview of glow overlay
            ga = glow_tint.getchannel("A").point(lambda a: int(a * 0.45))
            glow_tint.putalpha(ga)
            p3.alpha_composite(glow_tint, ((p_w - glow_tint.width) // 2, (p_h - glow_tint.height) // 2))
        sheet.paste(p3.convert("RGB"), (590, 66))
        sd.text((590, 412), "3. In-Game Composite + Awaiting Human Art", fill=GOLD_RGB, font=font_sm)

        out_p = out_dir / f"{cid}_review_sheet.png"
        sheet.save(out_p)

        tile = p3.convert("RGB").resize((220, 288), Image.Resampling.LANCZOS)
        tile_full = Image.new("RGB", (240, 340), (28, 20, 15))
        td = ImageDraw.Draw(tile_full)
        tile_full.paste(tile, (10, 8))
        td.text((10, 300), f"{cid}", fill=PARCHMENT_RGB, font=font_sm)
        td.text((10, 318), f"{action}", fill=GOLD_RGB, font=font_sm)
        overview_tiles.append(tile_full)

        manifest_chars.append({
            "id": cid,
            "source_body": f"assets/characters/25d/{cid}_body.png",
            "dimensions": [bw, bh],
            "ai_feel_risk": risk,
            "recommended_action": action,
            "gallery_sheet": str(out_p.relative_to(GALLERY_ROOT)).replace("\\", "/"),
            "status": "BASELINE_FOR_ARTIST_BRIEF",
        })

    # Build 4x2 contact overview
    ov = Image.new("RGB", (1020, 710), WALNUT_RGB)
    od = ImageDraw.Draw(ov)
    od.text((20, 10), "LIALO Visual Review: 8 Expansion Characters Flagged for Paint-Over / Review", fill=PARCHMENT_RGB, font=font_title)
    for idx, t in enumerate(overview_tiles):
        col = idx % 4
        row = idx // 4
        ov.paste(t, (20 + col * 250, 42 + row * 340))
    ov_path = out_dir / "exp_characters_overview.png"
    ov.save(ov_path)
    return manifest_chars


def process_maps() -> list[dict]:
    out_dir = ASSETS_OUT / "maps"
    out_dir.mkdir(parents=True, exist_ok=True)
    font_md = load_font(18)
    font_sm = load_font(14)
    manifest_maps: list[dict] = []

    for m in MAP_SPECS:
        mid = m["id"]
        src = Image.open(m["path"]).convert("RGB")
        sw, sh = src.size
        rev = src.resize((1024, int(1024 * sh / sw)), Image.Resampling.LANCZOS)
        rw, rh = rev.size
        cur_p = out_dir / f"{mid}_current.jpg"
        rev.save(cur_p, quality=88)

        overlay = rev.copy()
        od = ImageDraw.Draw(overlay)
        for bx0, by0, bx1, by1, label in m["boxes"]:
            x0, y0, x1, y1 = int(bx0 * rw), int(by0 * rh), int(bx1 * rw), int(by1 * rh)
            tx = min(x0, rw - 548)
            od.rectangle([x0, y0, x1, y1], outline=(235, 76, 60), width=4)
            od.rectangle([max(0, tx), max(0, y0 - 24), min(rw, max(0, tx) + 544), y0], fill=(23, 17, 12))
            od.text((max(4, tx + 6), max(2, y0 - 20)), label, fill=(255, 224, 118), font=font_sm)
        od.rectangle([8, 8, 520, 40], fill=(23, 17, 12))
        od.text((14, 13), f"AUDIT OVERLAY: {m['title']} ({sw}x{sh})", fill=PARCHMENT_RGB, font=font_md)
        ov_p = out_dir / f"{mid}_audit_overlay.jpg"
        overlay.save(ov_p, quality=88)

        manifest_maps.append({
            "id": mid,
            "title": m["title"],
            "source_asset": f"assets/maps/{mid}.png",
            "dimensions": [sw, sh],
            "current_review": str(cur_p.relative_to(GALLERY_ROOT)).replace("\\", "/"),
            "audit_overlay": str(ov_p.relative_to(GALLERY_ROOT)).replace("\\", "/"),
            "status": "POLISH_CANDIDATE_PIN_ALIGNED",
        })
    return manifest_maps


def process_relics() -> dict:
    out_dir = ASSETS_OUT / "relics"
    out_dir.mkdir(parents=True, exist_ok=True)
    font_title = load_font(18)
    font_sm = load_font(13)
    relic_paths = sorted((REPO_ROOT / "assets" / "relics").glob("TRELIC_*.png"))
    cols = 5
    rows = max(1, (len(relic_paths) + cols - 1) // cols)
    sheet = Image.new("RGB", (cols * 210 + 30, rows * 230 + 60), WALNUT_RGB)
    sd = ImageDraw.Draw(sheet)
    sd.text((16, 14), f"Tabletop Relics Audit Sheet ({len(relic_paths)} icons - clay/render finish review)", fill=PARCHMENT_RGB, font=font_title)

    items = []
    for idx, rp in enumerate(relic_paths):
        im = Image.open(rp).convert("RGBA")
        bg = Image.new("RGBA", (180, 180), PARCHMENT_RGB + (255,))
        bg.alpha_composite(ImageOps.contain(im, (164, 164), Image.Resampling.LANCZOS), (8, 8))
        c = idx % cols
        r = idx // cols
        x = 20 + c * 210
        y = 54 + r * 230
        sheet.paste(bg.convert("RGB"), (x, y))
        sd.text((x, y + 186), rp.stem, fill=GOLD_RGB, font=font_sm)
        items.append({"id": rp.stem, "source_asset": f"assets/relics/{rp.name}", "dimensions": list(im.size)})

    out_p = out_dir / "relics_contact_sheet.png"
    sheet.save(out_p)
    return {
        "count": len(items),
        "contact_sheet": str(out_p.relative_to(GALLERY_ROOT)).replace("\\", "/"),
        "items": items,
    }


def main() -> int:
    suits = process_suits()
    chars = process_characters()
    maps = process_maps()
    relics = process_relics()

    manifest = {}
    if META_OUT.exists():
        try:
            manifest = json.loads(META_OUT.read_text(encoding="utf-8"))
        except Exception:
            manifest = {}
    manifest.update({
        "gallery_version": "1.1.0",
        "pipeline_policy": "Deterministic Pillow+NumPy only; zero AI redraws; untouched raws in private gitignored assets_raw_human/",
        "suits": suits,
        "characters_exp": chars,
        "maps": maps,
        "relics": relics,
    })
    META_OUT.parent.mkdir(parents=True, exist_ok=True)
    with META_OUT.open("w", encoding="utf-8") as fh:
        json.dump(manifest, fh, indent=2)
    print(f"HUMAN_ART_INGEST_DONE suits={len(suits)} chars={len(chars)} maps={len(maps)} relics={relics['count']}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
