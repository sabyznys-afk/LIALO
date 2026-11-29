"""Build the 1:1 miniature game logo & app icon for LIALO (icon.png + lialo_logo_miniature.png).

Composites LIALO's existing hand-inked woodcut assets (Ouroboros serpent ring biting
its tail, Royal Crowned Heart, and crossed medieval cards) into an iconic 512x512
high-contrast emblem legible down to 32x32 px taskbar icons.
"""

from __future__ import annotations

import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter


ROOT = Path(r"d:\downpour-godot")
ASSETS_UI = ROOT / "assets" / "ui"
ASSETS_CARDS = ROOT / "assets" / "cards"
OUT_ICON = ROOT / "icon.png"
OUT_MINI = ASSETS_UI / "lialo_logo_miniature.png"
OUT_QA = Path(
    r"C:\Users\arnos\.gemini\antigravity\brain\7f5a7ecb-3428-465f-896a-bb95771f2800\v0205_logo_miniature_qa.png"
)


def rounded_mask(size: int, pad: int, radius: int) -> Image.Image:
    m = Image.new("L", (size, size), 0)
    d = ImageDraw.Draw(m)
    d.rounded_rectangle([pad, pad, size - 1 - pad, size - 1 - pad], radius=radius, fill=255)
    return m


def make_badge_background(size: int = 512) -> Image.Image:
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    cx = (size - 1) * 0.5
    cy = (size - 1) * 0.5
    dx = (xx - cx) / (size * 0.5)
    dy = (yy - cy) / (size * 0.5)
    r = np.sqrt(dx * dx + dy * dy)
    ang = np.arctan2(dy, dx)

    # Radial dark obsidian-crimson engraving burst
    burst = 0.5 + 0.5 * np.cos(ang * 24.0)
    ring_glow = np.exp(-((r - 0.62) ** 2) / 0.045)
    core_glow = np.exp(-(r ** 2) / 0.24)

    base_r = np.clip(0.08 + 0.28 * core_glow + 0.14 * ring_glow + 0.055 * burst * (1.0 - np.clip(r, 0, 1)), 0.0, 1.0)
    base_g = np.clip(0.03 + 0.11 * core_glow + 0.08 * ring_glow + 0.025 * burst * (1.0 - np.clip(r, 0, 1)), 0.0, 1.0)
    base_b = np.clip(0.035 + 0.05 * core_glow + 0.03 * ring_glow, 0.0, 1.0)

    # Fine woodcut hatch texture
    hatch = 0.94 + 0.06 * np.sin((xx + yy) * 0.42) * np.sin((xx - yy) * 0.35)
    rgb = np.dstack([base_r, base_g, base_b]) * hatch[:, :, None]
    rgb = np.clip(rgb * 255.0, 0, 255).astype(np.uint8)
    img = Image.fromarray(rgb, mode="RGB").convert("RGBA")

    # Apply rounded emblem silhouette
    mask = rounded_mask(size, pad=8, radius=92)
    img.putalpha(mask)
    return img


def warp_strip_arc(
    strip_tex: Image.Image,
    size: int,
    cx: float,
    cy: float,
    r_mid: float,
    half_width: float,
    start_deg: float,
    end_deg: float,
    repeats: float,
) -> Image.Image:
    """Polar-warp any horizontal serpent strip counter-clockwise/clockwise along an arc."""
    src = np.asarray(strip_tex.convert("RGBA"), dtype=np.float32)
    sh, sw, _ = src.shape
    if sh > sw * 1.1:
        src = np.rot90(src, k=1)
        sh, sw, _ = src.shape

    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    dx = xx - cx
    dy = yy - cy
    rad = np.sqrt(dx * dx + dy * dy)
    theta_deg = np.degrees(np.arctan2(dy, dx))

    rel_deg = (theta_deg - start_deg) % 360.0
    arc_span = (end_deg - start_deg) % 360.0
    if arc_span < 1.0:
        arc_span = 360.0

    v_norm = (rad - (r_mid - half_width)) / (2.0 * half_width)
    valid = (v_norm >= 0.0) & (v_norm <= 1.0) & (rel_deg <= arc_span)

    t_arc = np.clip(rel_deg / arc_span, 0.0, 0.9999)
    if repeats > 1.01:
        u_norm = np.mod(t_arc * repeats, 1.0)
    else:
        u_norm = t_arc
    sx = np.clip((u_norm * (sw - 1)).astype(np.int32), 0, sw - 1)
    sy = np.clip((v_norm * (sh - 1)).astype(np.int32), 0, sh - 1)

    out = np.zeros((size, size, 4), dtype=np.uint8)
    out[valid] = np.clip(src[sy[valid], sx[valid]], 0, 255).astype(np.uint8)
    return Image.fromarray(out, mode="RGBA")


def add_drop_shadow(layer: Image.Image, offset: tuple[int, int] = (0, 6), blur: int = 8, opacity: float = 0.72) -> Image.Image:
    alpha = layer.split()[3]
    sh = Image.new("RGBA", layer.size, (8, 4, 4, 0))
    sh_alpha = alpha.point(lambda a: int(a * opacity))
    sh.putalpha(sh_alpha)
    sh = sh.filter(ImageFilter.GaussianBlur(blur))
    canvas = Image.new("RGBA", layer.size, (0, 0, 0, 0))
    canvas.paste(sh, offset, sh)
    canvas.alpha_composite(layer)
    return canvas


def build_logo() -> None:
    size = 512
    cx = 256.0
    cy = 270.0
    r_mid = 172.0
    half_w = 24.0
    canvas = make_badge_background(size)

    # Crossed subtle medieval card backs behind central heart
    for ang, dx in [(-18.0, -52), (18.0, 52)]:
        card_src = Image.open(ASSETS_CARDS / "CERVEN_E.png").convert("RGBA")
        card = card_src.resize((126, 182), Image.Resampling.LANCZOS)
        card = ImageEnhance.Brightness(card).enhance(0.60)
        card = ImageEnhance.Color(card).enhance(0.68)
        cd = ImageDraw.Draw(card)
        cd.rectangle([0, 0, 125, 181], outline=(18, 10, 8, 255), width=6)
        cd.rectangle([6, 6, 119, 175], outline=(214, 170, 72, 220), width=3)
        rot_card = card.rotate(ang, resample=Image.Resampling.BICUBIC, expand=True)
        card_layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        px = int(cx) + dx - rot_card.width // 2
        py = int(cy) + 10 - rot_card.height // 2
        card_layer.paste(rot_card, (px, py), rot_card)
        card_layer = add_drop_shadow(card_layer, (0, 6), 6, 0.78)
        canvas.alpha_composite(card_layer)

    # Ouroboros circular serpent body & seamlessly curved barbed tail entering 12 o'clock jaw
    body_tex = Image.open(ASSETS_UI / "ouroboros_body_strip.png").convert("RGBA")
    ring = warp_strip_arc(
        body_tex, size=size, cx=cx, cy=cy, r_mid=r_mid, half_width=half_w,
        start_deg=-40.0, end_deg=-108.0, repeats=6.5
    )

    tail_src = Image.open(ASSETS_UI / "ouroboros_tail.png").convert("RGBA")
    tail_layer = warp_strip_arc(
        tail_src, size=size, cx=cx, cy=cy, r_mid=r_mid, half_width=half_w,
        start_deg=-94.0, end_deg=-34.0, repeats=1.0
    )

    ring_glow = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    rg_d = ImageDraw.Draw(ring_glow)
    rg_d.ellipse([cx - r_mid, cy - r_mid, cx + r_mid, cy + r_mid], outline=(228, 166, 56, 115), width=16)
    ring_glow = ring_glow.filter(ImageFilter.GaussianBlur(7))
    canvas.alpha_composite(ring_glow)
    canvas.alpha_composite(add_drop_shadow(ring, (0, 5), 5, 0.78))
    canvas.alpha_composite(add_drop_shadow(tail_layer, (0, 4), 4, 0.75))

    # Head at ~-104 deg biting onto the barbed tail inside top-center frame
    head_src = Image.open(ASSETS_UI / "ouroboros_head_open.png").convert("RGBA")
    if head_src.getbbox():
        head_src = head_src.crop(head_src.getbbox())
    head_resized = head_src.resize((120, 96), Image.Resampling.LANCZOS)
    head_rot = head_resized.rotate(8.0, resample=Image.Resampling.BICUBIC, expand=True)
    head_layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    head_layer.paste(head_rot, (int(cx) - head_rot.width // 2 - 20, int(cy - r_mid) - head_rot.height // 2 + 2), head_rot)
    canvas.alpha_composite(add_drop_shadow(head_layer, (0, 5), 5, 0.85))

    # Front hero silhouette: Royal Crowned Crimson Heart bold & centered
    heart_src = Image.open(ASSETS_UI / "heart_2d_player.png").convert("RGBA")
    if heart_src.getbbox():
        heart_src = heart_src.crop(heart_src.getbbox())
    hw = 224
    hh = int(round(heart_src.height * (hw / max(1, heart_src.width))))
    heart_resized = heart_src.resize((hw, hh), Image.Resampling.LANCZOS)
    heart_resized = ImageEnhance.Contrast(heart_resized).enhance(1.12)
    heart_resized = ImageEnhance.Color(heart_resized).enhance(1.10)

    aura = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    ad = ImageDraw.Draw(aura)
    ad.ellipse([cx - 122, cy - 110, cx + 122, cy + 110], fill=(235, 130, 42, 78))
    aura = aura.filter(ImageFilter.GaussianBlur(18))
    canvas.alpha_composite(aura)

    heart_layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    heart_layer.paste(heart_resized, (int(cx) - hw // 2, int(cy) + 12 - hh // 2), heart_resized)
    canvas.alpha_composite(add_drop_shadow(heart_layer, (0, 8), 8, 0.88))

    # Crisp double engraved gold + black ink border around whole emblem
    draw = ImageDraw.Draw(canvas)
    draw.rounded_rectangle([10, 10, size - 11, size - 11], radius=88, outline=(10, 6, 5, 255), width=8)
    draw.rounded_rectangle([16, 16, size - 17, size - 17], radius=83, outline=(224, 178, 76, 245), width=5)
    draw.rounded_rectangle([23, 23, size - 24, size - 24], radius=76, outline=(16, 8, 6, 235), width=3)

    # Re-apply crisp rounded badge alpha mask & subtle unsharp mask for crisp edges
    final_mask = rounded_mask(size, pad=8, radius=92)
    r, g, b, _ = canvas.split()
    canvas = Image.merge("RGBA", (r, g, b, final_mask))
    canvas = canvas.filter(ImageFilter.UnsharpMask(radius=1.1, percent=115, threshold=2))

    canvas.save(OUT_ICON, "PNG")
    canvas.save(OUT_MINI, "PNG")

    # Build miniature readability contact sheet (512, 128, 64, 32 on dark & light backgrounds)
    sheet = Image.new("RGBA", (960, 560), (20, 16, 15, 255))
    sd = ImageDraw.Draw(sheet)
    # Dark half + light half for small icons
    sd.rectangle([550, 20, 940, 270], fill=(24, 24, 28, 255), outline=(90, 72, 42, 255), width=2)
    sd.rectangle([550, 290, 940, 540], fill=(236, 232, 224, 255), outline=(90, 72, 42, 255), width=2)
    sheet.alpha_composite(canvas, (20, 24))
    x_pos = 585
    for sz in (128, 64, 32):
        small = canvas.resize((sz, sz), Image.Resampling.LANCZOS)
        sheet.alpha_composite(small, (x_pos, 145 - sz // 2))
        sheet.alpha_composite(small, (x_pos, 415 - sz // 2))
        x_pos += sz + 34
    sheet.save(OUT_QA, "PNG")
    print(f"Saved: {OUT_ICON}, {OUT_MINI}, and {OUT_QA}")


if __name__ == "__main__":
    build_logo()
