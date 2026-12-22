"""Post-process LIALO Phase 5 COMIC_GLOBAL_OPENING assets (P5-03, P5-04, P5-05).

- Preserves p1, p6, p7, p8 untouched.
- Converts p2_gen, p3_gen, p4_gen to exact 1920x1080 pure neutral B&W (max_chroma == 0).
- Matches p5 chiaroscuro night sky tone to p4 and builds:
  - p5_L1_mid.png (1920x1080 seamless tileable nocturnal engraved sky/clouds/stars)
  - p5_L2_fg.png  (1920x1080 RGBA foreground mask with clean dome-slit sky cutout)
- Generates 5 hand-inked pure B&W RGBA electrical FX frames each for P4 and P5:
  - anim_layers/p4_ink_spark_0..4.png
  - anim_layers/p5_ink_arc_0..4.png
- Writes 4x2 8-panel contact sheet: reports/phase5_perf/comic_8panel_contact_sheet.png
- Enables mipmaps/generate=true on comic background .import files.
"""
from __future__ import annotations

import glob
import math
import os
import random
import re
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(r"D:\downpour-godot")
COMIC_DIR = ROOT / "assets" / "story" / "comics" / "COMIC_GLOBAL_OPENING"
ANIM_DIR = COMIC_DIR / "anim_layers"
REPORT_DIR = ROOT / "reports" / "phase5_perf"

ART_DIR = Path(r"C:\Users\arnos\.gemini\antigravity\brain\85da17a7-5b03-4235-b509-53383ae5856d")
GEN_SOURCES = {
    2: ART_DIR / "p2_gen_1797967405207.jpg",
    3: ART_DIR / "p3_gen_1797967352500.jpg",
    4: ART_DIR / "p4_gen_1797967361885.jpg",
}

TARGET_W, TARGET_H = 1920, 1080


def to_pure_bw_1080(src_path: Path, gamma: float = 1.0, black_clip: int = 4, white_clip: int = 250) -> Image.Image:
    im = Image.open(src_path).convert("L")
    if im.size != (TARGET_W, TARGET_H):
        # Aspect-safe cover crop to 16:9 before high-quality Lanczos resize
        sw, sh = im.size
        target_ratio = TARGET_W / TARGET_H
        cur_ratio = sw / sh
        if cur_ratio > target_ratio:
            nw = int(sh * target_ratio)
            x0 = (sw - nw) // 2
            im = im.crop((x0, 0, x0 + nw, sh))
        elif cur_ratio < target_ratio:
            nh = int(sw / target_ratio)
            y0 = (sh - nh) // 2
            im = im.crop((0, y0, sw, y0 + nh))
        im = im.resize((TARGET_W, TARGET_H), Image.Resampling.LANCZOS)

    arr = np.asarray(im, dtype=np.float32)
    arr = (arr - float(black_clip)) / max(1.0, float(white_clip - black_clip))
    arr = np.clip(arr, 0.0, 1.0)
    if abs(gamma - 1.0) > 1e-4:
        arr = np.power(arr, gamma)
    gray = np.clip(np.round(arr * 255.0), 0, 255).astype(np.uint8)
    rgb = np.stack([gray, gray, gray], axis=-1)
    return Image.fromarray(rgb, mode="RGB")


def make_localized_emissive(bw_rgb: Image.Image, hot_pts: list[tuple[float, float, float]], threshold: int = 200, gain: float = 0.72) -> Image.Image:
    """Pure neutral B&W emissive map strictly masked around real light sources."""
    gray = np.asarray(bw_rgb.convert("L"), dtype=np.float32)
    mask = np.zeros((TARGET_H, TARGET_W), dtype=np.float32)
    yy, xx = np.mgrid[0:TARGET_H, 0:TARGET_W]
    xn = xx / float(TARGET_W)
    yn = yy / float(TARGET_H)
    for cx, cy, rad in hot_pts:
        d2 = ((xn - cx) / rad) ** 2 + ((yn - cy) / (rad * 1.45)) ** 2
        blob = np.clip(1.0 - d2, 0.0, 1.0) ** 2.0
        mask = np.maximum(mask, blob)
    hi = np.clip((gray - float(threshold)) / max(1.0, 255.0 - float(threshold)), 0.0, 1.0)
    out = np.clip(hi * mask * gain * 255.0, 0.0, 255.0).astype(np.uint8)
    return Image.fromarray(np.stack([out, out, out], axis=-1), mode="RGB")


def build_p5_nocturnal_layers() -> None:
    """Darken p5 into nocturnal chiaroscuro matching p4, extract upper-right dome sky cutout
    into p5_L2_fg.png (RGBA), and synthesize seamless tileable engraved sky/clouds/stars p5_L1_mid.png.
    """
    p5_src = ROOT / "art_src" / "backup_phase5_pre_comic" / "p5_L0_bg.png"
    if not p5_src.exists():
        p5_src = COMIC_DIR / "p5_L0_bg.png"
    p5_bw = to_pure_bw_1080(p5_src, gamma=1.18, black_clip=6, white_clip=248)
    arr = np.asarray(p5_bw.convert("L"), dtype=np.float32) / 255.0

    # Deepen vignette/vault shadow gently so p4 -> p5 cut feels seamless while preserving console & lightning crispness
    yy, xx = np.mgrid[0:TARGET_H, 0:TARGET_W]
    xn = xx / float(TARGET_W)
    yn = yy / float(TARGET_H)
    dist_center = np.sqrt(((xn - 0.50) / 0.62) ** 2 + ((yn - 0.44) / 0.62) ** 2)
    vig = 1.0 - 0.34 * np.clip((dist_center - 0.35) / 0.85, 0.0, 1.0) ** 1.4
    arr_dark = np.clip(arr * vig, 0.0, 1.0)
    p5_u8 = np.clip(np.round(arr_dark * 255.0), 0, 255).astype(np.uint8)
    p5_dark_rgb = Image.fromarray(np.stack([p5_u8, p5_u8, p5_u8], axis=-1), mode="RGB")

    # Detect the bright daylight sky region inside the upper-right arched dome opening ONLY:
    # Polygon bounding the window opening above the mountains inside the dome arch in p5_L0_bg.png
    win_poly = [
        (int(0.650 * TARGET_W), int(0.000 * TARGET_H)),
        (int(0.875 * TARGET_W), int(0.000 * TARGET_H)),
        (int(0.840 * TARGET_W), int(0.115 * TARGET_H)),
        (int(0.760 * TARGET_W), int(0.175 * TARGET_H)),
        (int(0.695 * TARGET_W), int(0.185 * TARGET_H)),
        (int(0.665 * TARGET_W), int(0.120 * TARGET_H)),
    ]
    poly_img = Image.new("L", (TARGET_W, TARGET_H), 0)
    ImageDraw.Draw(poly_img).polygon(win_poly, fill=255)
    # Only replace pixels that are genuinely bright sky inside that arch (keeps dark dome ribs & mountain ridges razor-sharp!)
    poly_mask = np.asarray(poly_img, dtype=np.float32) / 255.0
    raw_gray = np.asarray(p5_bw.convert("L"), dtype=np.float32)
    sky_bright = np.clip((raw_gray - 165.0) / 55.0, 0.0, 1.0)
    sky_cutout = np.clip(poly_mask * sky_bright, 0.0, 1.0)
    # Smooth tiny 1.2px edge feather so there is zero jagged halo
    sky_cutout_img = Image.fromarray((sky_cutout * 255.0).astype(np.uint8), mode="L").filter(ImageFilter.GaussianBlur(radius=1.1))
    sky_alpha = np.asarray(sky_cutout_img, dtype=np.float32) / 255.0

    # 1. Build seamless horizontally-tileable engraved B&W nocturnal sky/cloud-band/starlight plate (p5_L1_mid.png)
    rng = random.Random(5051)
    sky = np.full((TARGET_H, TARGET_W), 9.0, dtype=np.float32)
    # Periodic horizontal waves (exact integer frequencies -> 100% seamless wrap!)
    u = (xx / float(TARGET_W)) * (2.0 * math.pi)
    v = yn
    cloud_band = (
        0.5
        + 0.24 * np.sin(u * 2.0 + v * 9.0)
        + 0.16 * np.sin(u * 3.0 - v * 14.0 + 1.2)
        + 0.12 * np.cos(u * 5.0 + v * 21.0 + 0.4)
        + 0.08 * np.sin(u * 7.0 + v * 6.0 + 2.3)
    )
    # Subtle woodcut cross-hatch engraving lines inside cloud crests
    hatch = 0.5 + 0.5 * np.sin((xx + yy * 0.55) * 0.85)
    cloud_lum = np.clip((cloud_band - 0.48) * 1.9, 0.0, 1.0) * (0.45 + 0.55 * hatch)
    # Soft glow band toward lower arch horizon
    horizon_glow = np.clip(1.0 - np.abs(yn - 0.16) / 0.26, 0.0, 1.0) ** 1.8 * 24.0
    sky += cloud_lum * 62.0 + horizon_glow
    sky_img = Image.fromarray(np.clip(sky, 0, 255).astype(np.uint8), mode="L")
    sd = ImageDraw.Draw(sky_img)
    # Crisp engraved stars (more dense in upper sky)
    for _ in range(420):
        sx = rng.randint(0, TARGET_W - 1)
        sy = rng.randint(0, int(TARGET_H * 0.48))
        r = 1 if rng.random() < 0.82 else 2
        val = rng.randint(180, 255)
        if r == 1:
            sd.ellipse((sx, sy, sx + 1, sy + 1), fill=val)
        else:
            sd.line((sx - 3, sy, sx + 3, sy), fill=val, width=1)
            sd.line((sx, sy - 3, sx, sy + 3), fill=val, width=1)
            sd.ellipse((sx - 1, sy - 1, sx + 1, sy + 1), fill=255)
    sky_u8 = np.asarray(sky_img, dtype=np.uint8)
    sky_rgb = Image.fromarray(np.stack([sky_u8, sky_u8, sky_u8], axis=-1), mode="RGB")
    sky_rgb.save(COMIC_DIR / "p5_L1_mid.png", "PNG", optimize=True)

    # 2. Composite dark nocturnal sky behind p5 cutout for static p5_L0_bg.png / p5_composite.png fallback
    p5_fg_rgb = np.asarray(p5_dark_rgb, dtype=np.float32)
    sky_f = np.asarray(sky_rgb, dtype=np.float32)
    comp_f = p5_fg_rgb * (1.0 - sky_alpha[..., None]) + sky_f * sky_alpha[..., None]
    comp_u8 = np.clip(np.round(comp_f), 0, 255).astype(np.uint8)
    Image.fromarray(comp_u8, mode="RGB").save(COMIC_DIR / "p5_L0_bg.png", "PNG", optimize=True)
    Image.fromarray(comp_u8, mode="RGB").save(COMIC_DIR / "p5_composite.png", "PNG", optimize=True)

    # 3. Save RGBA foreground cutout mask (transparent ONLY in upper-right dome sky opening)
    fg_alpha_u8 = np.clip(np.round((1.0 - sky_alpha) * 255.0), 0, 255).astype(np.uint8)
    p5_fg_rgba = np.dstack([p5_u8, p5_u8, p5_u8, fg_alpha_u8])
    Image.fromarray(p5_fg_rgba, mode="RGBA").save(COMIC_DIR / "p5_L2_fg.png", "PNG", optimize=True)

    # 4. Also clear old p5_L2_fx.png blank/stale to genuine small clean transparent PNG so no patchy overlay conflicts
    empty_rgba = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    empty_rgba.save(COMIC_DIR / "p5_L2_fx.png", "PNG", optimize=True)

    # 5. Restrained pure B&W localized emissive centered strictly on p5 dial & lamps
    p5_em = make_localized_emissive(
        Image.fromarray(comp_u8, mode="RGB"),
        [(0.48, 0.31, 0.16), (0.435, 0.67, 0.05), (0.525, 0.65, 0.05)],
        threshold=215,
        gain=0.62,
    )
    p5_em.save(COMIC_DIR / "p5_emissive.png", "PNG", optimize=True)


def _draw_ink_bolt(draw: ImageDraw.ImageDraw, p0: tuple[float, float], p1: tuple[float, float], rng: random.Random, jitter: float = 18.0, width: int = 3, branches: int = 1) -> None:
    """Draw a carved woodcut jagged B&W bolt: black ink outer halo + bone-white sharp inner stroke."""
    segs = 7
    pts: list[tuple[float, float]] = []
    dx = p1[0] - p0[0]
    dy = p1[1] - p0[1]
    length = max(1.0, math.hypot(dx, dy))
    nx, ny = -dy / length, dx / length
    for k in range(segs + 1):
        t = k / float(segs)
        bx = p0[0] + dx * t
        by = p0[1] + dy * t
        if 0 < k < segs:
            off = rng.uniform(-jitter, jitter)
            bx += nx * off
            by += ny * off
        pts.append((bx, by))
    # Black ink carved border halo (no neon glow!)
    draw.line(pts, fill=(8, 8, 8, 235), width=width + 5, joint="curve")
    # Crisp ivory-white woodcut highlight stroke
    draw.line(pts, fill=(248, 248, 248, 245), width=width, joint="curve")
    for b in range(branches):
        if len(pts) < 4:
            continue
        anchor = pts[rng.randint(1, len(pts) - 2)]
        ang = math.atan2(dy, dx) + rng.uniform(-0.95, 0.95)
        blen = length * rng.uniform(0.22, 0.44)
        b_end = (anchor[0] + math.cos(ang) * blen, anchor[1] + math.sin(ang) * blen)
        _draw_ink_bolt(draw, anchor, b_end, rng, jitter=jitter * 0.55, width=max(1, width - 1), branches=0)


def _draw_ink_spark_burst(draw: ImageDraw.ImageDraw, cx: float, cy: float, rng: random.Random, count: int, r_min: float, r_max: float) -> None:
    for _ in range(count):
        ang = rng.uniform(0.0, math.tau)
        r0 = rng.uniform(r_min * 0.25, r_min)
        r1 = rng.uniform(r_min * 1.15, r_max)
        p0 = (cx + math.cos(ang) * r0, cy + math.sin(ang) * r0)
        p1 = (cx + math.cos(ang) * r1, cy + math.sin(ang) * r1)
        draw.line([p0, p1], fill=(10, 10, 10, 220), width=5)
        draw.line([p0, p1], fill=(246, 246, 246, 240), width=2)


def generate_ink_fx_frames() -> None:
    ANIM_DIR.mkdir(parents=True, exist_ok=True)
    # P4: Restrained activation sparks & hairline arcs around console dial & lever (NO giant explosion yet)
    p4_dial = (0.482 * TARGET_W, 0.305 * TARGET_H)
    p4_lever = (0.545 * TARGET_W, 0.525 * TARGET_H)
    p4_lamp_l = (0.435 * TARGET_W, 0.675 * TARGET_H)
    p4_lamp_r = (0.525 * TARGET_W, 0.655 * TARGET_H)
    for fi in range(5):
        rng = random.Random(4100 + fi * 131)
        im = Image.new("RGBA", (TARGET_W, TARGET_H), (0, 0, 0, 0))
        d = ImageDraw.Draw(im)
        # Short carved sparks around dial rim
        for _ in range(3):
            a = rng.uniform(0.0, math.tau)
            s0 = (p4_dial[0] + math.cos(a) * 105.0, p4_dial[1] + math.sin(a) * 105.0)
            s1 = (p4_dial[0] + math.cos(a + rng.uniform(-0.3, 0.3)) * rng.uniform(145.0, 200.0),
                  p4_dial[1] + math.sin(a + rng.uniform(-0.3, 0.3)) * rng.uniform(135.0, 190.0))
            _draw_ink_bolt(d, s0, s1, rng, jitter=10.0, width=2, branches=0)
        # Micro-arc snapping from switch/lever housing
        if fi in (1, 3, 4):
            _draw_ink_spark_burst(d, p4_lever[0], p4_lever[1], rng, 5, 10.0, 34.0)
        if fi % 2 == 0:
            _draw_ink_spark_burst(d, p4_lamp_l[0], p4_lamp_l[1], rng, 3, 6.0, 22.0)
            _draw_ink_spark_burst(d, p4_lamp_r[0], p4_lamp_r[1], rng, 3, 6.0, 22.0)
        im.save(ANIM_DIR / f"p4_ink_spark_{fi}.png", "PNG", optimize=True)

    # P5: Dramatic hand-inked B&W lightning arcs radiating from console clock dial toward dome & flywheel
    p5_dial = (0.482 * TARGET_W, 0.312 * TARGET_H)
    p5_targets = [
        (0.320 * TARGET_W, 0.250 * TARGET_H),
        (0.355 * TARGET_W, 0.455 * TARGET_H),
        (0.455 * TARGET_W, 0.045 * TARGET_H),
        (0.615 * TARGET_W, 0.205 * TARGET_H),
        (0.585 * TARGET_W, 0.440 * TARGET_H),
        (0.675 * TARGET_W, 0.095 * TARGET_H),
    ]
    for fi in range(5):
        rng = random.Random(5200 + fi * 173)
        im = Image.new("RGBA", (TARGET_W, TARGET_H), (0, 0, 0, 0))
        d = ImageDraw.Draw(im)
        chosen = rng.sample(p5_targets, 4)
        for tgt in chosen:
            ang = math.atan2(tgt[1] - p5_dial[1], tgt[0] - p5_dial[0])
            p0 = (p5_dial[0] + math.cos(ang) * 92.0, p5_dial[1] + math.sin(ang) * 92.0)
            t_jit = (tgt[0] + rng.uniform(-24.0, 24.0), tgt[1] + rng.uniform(-18.0, 18.0))
            _draw_ink_bolt(d, p0, t_jit, rng, jitter=22.0, width=3, branches=1)
        _draw_ink_spark_burst(d, p5_dial[0], p5_dial[1], rng, 6, 86.0, 138.0)
        im.save(ANIM_DIR / f"p5_ink_arc_{fi}.png", "PNG", optimize=True)


def upgrade_import_mipmaps() -> None:
    count = 0
    for imp_path in sorted(COMIC_DIR.glob("p*_L0_bg.png.import")) + sorted(COMIC_DIR.glob("p*_composite.png.import")):
        txt = imp_path.read_text(encoding="utf-8")
        new_txt = re.sub(r"mipmaps/generate=false", "mipmaps/generate=true", txt)
        new_txt = re.sub(r"compress/high_quality=false", "compress/high_quality=true", new_txt)
        if new_txt != txt:
            imp_path.write_text(new_txt, encoding="utf-8")
            count += 1
    print(f"Updated mipmaps/high_quality on {count} comic .import files.")


def build_contact_sheet() -> None:
    REPORT_DIR.mkdir(parents=True, exist_ok=True)
    tw, th = 640, 360
    sheet = Image.new("RGB", (tw * 4, th * 2), (10, 10, 10))
    for i in range(1, 9):
        p = COMIC_DIR / f"p{i}_L0_bg.png"
        if not p.exists():
            continue
        im = Image.open(p).convert("RGB")
        arr = np.asarray(im, dtype=np.int16)
        max_chroma = int(np.max(np.abs(arr[:, :, 0] - arr[:, :, 1])) + np.max(np.abs(arr[:, :, 1] - arr[:, :, 2])))
        mean_l = float(np.mean(arr[:, :, 0]))
        print(f"Panel {i}: size={im.size} mean_luma={mean_l:.1f} max_chroma={max_chroma}")
        tile = im.resize((tw, th), Image.Resampling.LANCZOS)
        gx = ((i - 1) % 4) * tw
        gy = ((i - 1) // 4) * th
        sheet.paste(tile, (gx, gy))
    out_p = REPORT_DIR / "comic_8panel_contact_sheet.png"
    sheet.save(out_p, "PNG", optimize=True)
    print(f"Saved contact sheet: {out_p}")


def main() -> None:
    # P2, P3, P4 from generated woodcut artwork (preserve p1, p6, p7, p8 untouched!)
    emissive_map = {
        2: [(0.545, 0.42, 0.14), (0.64, 0.30, 0.08)],   # candle flame & clock face accent
        3: [(0.62, 0.39, 0.14), (0.55, 0.50, 0.12)],    # distant glowing temple lancet windows
        4: [(0.482, 0.305, 0.15), (0.435, 0.675, 0.05), (0.525, 0.655, 0.05)],  # dial & lamps
    }
    gammas = {2: 1.02, 3: 1.02, 4: 1.04}
    for idx, src in GEN_SOURCES.items():
        if not src.exists():
            raise FileNotFoundError(f"Missing generated source for P{idx}: {src}")
        bw = to_pure_bw_1080(src, gamma=gammas[idx], black_clip=4, white_clip=250)
        bw.save(COMIC_DIR / f"p{idx}_L0_bg.png", "PNG", optimize=True)
        bw.save(COMIC_DIR / f"p{idx}_composite.png", "PNG", optimize=True)
        em = make_localized_emissive(bw, emissive_map[idx], threshold=210, gain=0.65)
        em.save(COMIC_DIR / f"p{idx}_emissive.png", "PNG", optimize=True)
        # Ensure blank placeholder mid/fx files on P2/P4 don't corrupt layering
        empty_rgba = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
        if idx in (2, 4):
            empty_rgba.save(COMIC_DIR / f"p{idx}_L1_mid.png", "PNG", optimize=True)
            empty_rgba.save(COMIC_DIR / f"p{idx}_L2_fx.png", "PNG", optimize=True)
        else:
            empty_rgba.save(COMIC_DIR / f"p{idx}_L2_fx.png", "PNG", optimize=True)

    build_p5_nocturnal_layers()
    generate_ink_fx_frames()
    upgrade_import_mipmaps()
    build_contact_sheet()
    print("PHASE5_COMIC_PROCESSING_DONE")


if __name__ == "__main__":
    main()
