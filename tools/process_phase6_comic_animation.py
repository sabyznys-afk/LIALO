"""Phase 8 opening comic processor & seamless integrated full-frame loop generator.

Implements:
  - P8-22: Character-free environmental woodcut redesign for P2, P3, P4, P5
           (pure neutral B&W 1920x1080 composites + L0_bg + clean highlight masks;
            preserves P1, P6, P7, P8 bit-identically; removes obsolete p5_L1_mid/p5_L2_fg
            cutouts that held the old bearded man).
  - P8-06: Replaces P8 falling snow loop with a seamless 24-frame monochrome
           breeze/wind animation (ZERO snow dots, tapered sweeping wind streamlines,
           drifting valley mist wisps, subtle cloth/grass micro-breeze warp, and
           localized valley campfire shimmer).
  - Regenerates P4 (12 frames @ 9 fps) and P5 (16 frames @ 10 fps) loops directly
    from the NEW character-free artwork.
  - Writes anim_layers/p{4,5,8}_loop_meta.json and comic_redesign_manifest.json.
"""

from __future__ import annotations

import hashlib
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(r"D:\downpour-godot")
COMIC_DIR = ROOT / "assets" / "story" / "comics" / "COMIC_GLOBAL_OPENING"
ANIM_DIR = COMIC_DIR / "anim_layers"
ART_DIR = Path(r"C:\Users\arnos\.gemini\antigravity\brain\85da17a7-5b03-4235-b509-53383ae5856d")

NEW_PANELS: dict[int, Path] = {
    2: ART_DIR / "panel2_time_travel_idea_engraving_1798051076252.jpg",
    3: ART_DIR / "panel3_mountain_ridge_observatory_1798051071640.jpg",
    4: ART_DIR / "panel_4_observatory_activation_v2_1798051104859.jpg",
    5: ART_DIR / "panel_5_historical_shockwave_1798051077757.jpg",
}

OBSOLETE_FILES = [
    COMIC_DIR / "p5_L1_mid.png",
    COMIC_DIR / "p5_L2_fg.png",
    COMIC_DIR / "p5_L1_mid.png.import",
    COMIC_DIR / "p5_L2_fg.png.import",
]


def to_pure_bw(img: Image.Image, size: tuple[int, int] | None = None) -> Image.Image:
    g = img.convert("L")
    if size is not None and g.size != size:
        g = g.resize(size, Image.Resampling.LANCZOS)
    arr = np.array(g, dtype=np.uint8)
    return Image.fromarray(np.stack([arr, arr, arr], axis=-1), mode="RGB")


def sha256_file(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def save_loop_meta(pnum: int, frame_names: list[str], fps: float, extra: dict | None = None) -> None:
    meta: dict = {
        "panel": pnum,
        "fps": fps,
        "loop": True,
        "frames": frame_names,
    }
    if extra:
        meta.update(extra)
    (ANIM_DIR / f"p{pnum}_loop_meta.json").write_text(
        json.dumps(meta, indent=2), encoding="utf-8"
    )


def make_emissive_mask(bw_1080: Image.Image, threshold: float = 195.0) -> Image.Image:
    arr = np.array(bw_1080.convert("L"), dtype=np.float32)
    mask = np.clip((arr - threshold) / max(1.0, 255.0 - threshold), 0.0, 1.0)
    mask = np.power(mask, 1.35) * 255.0
    m_img = Image.fromarray(mask.astype(np.uint8), mode="L").filter(ImageFilter.GaussianBlur(radius=1.5))
    m_arr = np.array(m_img, dtype=np.uint8)
    return Image.fromarray(np.stack([m_arr, m_arr, m_arr], axis=-1), mode="RGB")


def process_redesigned_panels() -> dict[int, Image.Image]:
    out: dict[int, Image.Image] = {}
    for pnum, src_path in NEW_PANELS.items():
        if not src_path.exists():
            raise FileNotFoundError(f"Missing approved panel {pnum} source: {src_path}")
        src = Image.open(src_path)
        bw = to_pure_bw(src, (1920, 1080))
        # Crisp engraving levels matching P1/P6/P7/P8 pure black ink & stark highlights
        arr = np.array(bw.convert("L"), dtype=np.float32)
        arr = np.clip((arr - 5.0) * (255.0 / 245.0), 0.0, 255.0).astype(np.uint8)
        plate = Image.fromarray(np.stack([arr, arr, arr], axis=-1), mode="RGB")
        plate.save(COMIC_DIR / f"p{pnum}_composite.png", optimize=True)
        plate.save(COMIC_DIR / f"p{pnum}_L0_bg.png", optimize=True)
        make_emissive_mask(plate, 200.0).save(COMIC_DIR / f"p{pnum}_emissive.png", optimize=True)
        out[pnum] = plate
        print(f"[P8-22] Wrote pure B&W p{pnum}_composite.png, p{pnum}_L0_bg.png & p{pnum}_emissive.png (1920x1080)")

    # Remove obsolete old-character layer files so old bearded man can never render
    for obs in OBSOLETE_FILES:
        if obs.exists():
            obs.unlink()
            print(f"[P8-22] Removed obsolete legacy layer: {obs.name}")
    return out


def _sample_bilinear(img: np.ndarray, sx: np.ndarray, sy: np.ndarray) -> np.ndarray:
    h, w = img.shape
    sx_c = np.clip(sx, 0.0, w - 1.001)
    sy_c = np.clip(sy, 0.0, h - 1.001)
    x0 = np.floor(sx_c).astype(np.int32)
    y0 = np.floor(sy_c).astype(np.int32)
    x1 = np.minimum(x0 + 1, w - 1)
    y1 = np.minimum(y0 + 1, h - 1)
    fx = sx_c - x0
    fy = sy_c - y0
    top = img[y0, x0] * (1.0 - fx) + img[y0, x1] * fx
    bot = img[y1, x0] * (1.0 - fx) + img[y1, x1] * fx
    return top * (1.0 - fy) + bot * fy


def build_p8_wind_loop() -> None:
    """P8-06: Seamless 24-frame monochrome breeze/wind loop — ZERO snow particles/dots."""
    base_rgb = to_pure_bw(Image.open(COMIC_DIR / "p8_composite.png"), (1600, 900))
    base_l = np.array(base_rgb.convert("L"), dtype=np.float32)
    h, w = base_l.shape
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)

    # Soft depth mask for foreground traveler (far breeze & mist drift BEHIND him; near wisps gently pass in front)
    trav_poly = [
        (int(w * 0.240), int(h * 0.300)),
        (int(w * 0.345), int(h * 0.300)),
        (int(w * 0.375), int(h * 0.440)),
        (int(w * 0.402), int(h * 0.625)),
        (int(w * 0.360), int(h * 0.835)),
        (int(w * 0.235), int(h * 0.835)),
        (int(w * 0.230), int(h * 0.560)),
    ]
    pm = Image.new("L", (w, h), 0)
    ImageDraw.Draw(pm).polygon(trav_poly, fill=255)
    pm_arr = np.array(pm.filter(ImageFilter.GaussianBlur(radius=6)), dtype=np.float32) / 255.0
    ink_fg = np.clip((120.0 - base_l) / 72.0, 0.0, 1.0)
    trav_mask = np.clip(pm_arr * ink_fg * 1.15, 0.0, 1.0)

    # Gentle localized warp masks for scarf tail, fluttering coat hem & foreground steppe grass tips
    cloth_poly = [
        (int(w * 0.315), int(h * 0.380)),
        (int(w * 0.408), int(h * 0.405)),
        (int(w * 0.415), int(h * 0.475)),
        (int(w * 0.335), int(h * 0.460)),
    ]
    hem_poly = [
        (int(w * 0.320), int(h * 0.565)),
        (int(w * 0.415), int(h * 0.600)),
        (int(w * 0.408), int(h * 0.720)),
        (int(w * 0.305), int(h * 0.710)),
    ]
    cm = Image.new("L", (w, h), 0)
    cd = ImageDraw.Draw(cm)
    cd.polygon(cloth_poly, fill=255)
    cd.polygon(hem_poly, fill=255)
    cloth_mask = np.array(cm.filter(ImageFilter.GaussianBlur(radius=8)), dtype=np.float32) / 255.0

    # Grass tuft band along the lower-left and lower-center rocky outcrop ridge
    gm = Image.new("L", (w, h), 0)
    gd = ImageDraw.Draw(gm)
    gd.polygon([
        (int(w * 0.00), int(h * 0.63)),
        (int(w * 0.25), int(h * 0.64)),
        (int(w * 0.50), int(h * 0.73)),
        (int(w * 0.56), int(h * 0.92)),
        (int(w * 0.00), int(h * 0.92)),
    ], fill=255)
    grass_mask = np.array(gm.filter(ImageFilter.GaussianBlur(radius=14)), dtype=np.float32) / 255.0
    grass_ink = np.clip((105.0 - base_l) / 70.0, 0.0, 1.0)
    grass_warp_mask = grass_mask * grass_ink

    # Periodic drifting atmospheric haze / steppe wind-current band texture (strictly tileable)
    cw, ch = 800, 450
    yy_c, xx_c = np.mgrid[0:ch, 0:cw].astype(np.float32)
    mist_band = (
        np.sin(xx_c * math.tau / cw * 2.0 + np.sin(yy_c * math.tau / ch * 3.0) * 1.4) * 0.45
        + np.cos(xx_c * math.tau / cw * 4.0 - yy_c * math.tau / ch * 2.0) * 0.30
        + np.sin(xx_c * math.tau / cw * 6.0 + yy_c * math.tau / ch * 5.0) * 0.25
    )
    mist_band = np.clip((mist_band - 0.15) * 0.85, 0.0, 1.0)
    # Confine mist currents gently to middle valley & sky breeze zone
    y_norm = yy / float(h)
    valley_band = np.exp(-((y_norm - 0.54) ** 2) / (2.0 * (0.18 ** 2)))
    sky_band = np.exp(-((y_norm - 0.26) ** 2) / (2.0 * (0.16 ** 2)))
    mist_zone = np.clip(valley_band * 0.90 + sky_band * 0.55, 0.0, 1.0)

    # Hand-inked sweeping monochrome breeze ribbons (long smooth curved streamlines — ZERO dots!)
    rng = np.random.default_rng(80608)
    ribbons = []
    for ri in range(18):
        behind = ri < 12
        ribbons.append({
            "x0": float(rng.uniform(0.0, w)),
            "y0": float(rng.uniform(h * 0.14, h * 0.82)),
            "len": float(rng.uniform(210.0, 440.0)),
            "slope": float(rng.uniform(0.07, 0.18)),  # gentle descending left->right matching drawn p8 lines
            "amp": float(rng.uniform(6.0, 18.0)),
            "freq": float(rng.uniform(1.4, 2.8)),
            "phase": float(rng.uniform(0.0, math.tau)),
            "alpha": float(rng.uniform(0.28, 0.58) if behind else rng.uniform(0.22, 0.46)),
            "width": 2 if ri % 3 == 0 else 1,
            "cycles": 1 if ri % 2 == 0 else 2,
            "behind": behind,
            "dark_ink": bool(ri % 5 == 4),  # occasional fine dark engraving wind curl over bright sky
        })

    # Valley campfire coordinates for subtle localized pulse
    fires = [
        (0.695, 0.708, 22.0),
        (0.665, 0.658, 16.0),
        (0.558, 0.680, 15.0),
        (0.492, 0.640, 12.0),
    ]

    n_frames = 24
    frame_names: list[str] = []
    for fi in range(n_frames):
        t = fi / float(n_frames)
        ang = t * math.tau

        # Subtle periodic cloth & grass horizontal sway (<= 2.2px, crisp linework preserved)
        cloth_dx = np.sin(ang * 2.0 + yy * 0.045) * 2.2 * cloth_mask
        cloth_dy = np.cos(ang * 2.0 + xx * 0.030) * 0.9 * cloth_mask
        grass_dx = np.sin(ang + xx * 0.025) * 1.4 * grass_warp_mask
        warped = _sample_bilinear(base_l, xx - cloth_dx - grass_dx, yy - cloth_dy)
        out = warped.copy()

        # Subtle valley campfire warm pulse
        for fxi, fyi, fr in fires:
            fcx, fcy = fxi * w, fyi * h
            d2 = (xx - fcx) ** 2 + (yy - fcy) ** 2
            glow = np.exp(-d2 / (2.0 * (fr ** 2)))
            pulse = math.sin(ang * 2.0 + fxi * 19.0) * 10.0 + math.sin(ang * 3.0 + fyi * 13.0) * 5.0
            out += glow * pulse

        # Drifting atmospheric steppe air currents (strictly periodic wrap)
        shift_x = int(round(t * cw)) % cw
        m_roll = np.roll(mist_band, shift_x, axis=1)
        m_full = np.array(
            Image.fromarray((m_roll * 255.0).astype(np.uint8), mode="L").resize((w, h), Image.Resampling.BILINEAR),
            dtype=np.float32,
        ) / 255.0
        mist_eff = m_full * mist_zone * (1.0 - trav_mask * 0.92)
        out = out + (238.0 - out) * np.clip(mist_eff * 0.14, 0.0, 0.16)

        # Sweeping tapered hand-inked wind streamlines (NO dots / NO snowflakes!)
        w_b_light = Image.new("L", (w, h), 0)
        w_f_light = Image.new("L", (w, h), 0)
        w_dark = Image.new("L", (w, h), 0)
        db_l = ImageDraw.Draw(w_b_light)
        df_l = ImageDraw.Draw(w_f_light)
        dd_k = ImageDraw.Draw(w_dark)

        for rb in ribbons:
            head_x = (rb["x0"] + t * rb["cycles"] * w) % w
            # Periodic fade envelope so streaks materialize & dissolve organically across the loop
            env = 0.5 + 0.5 * math.sin(ang * rb["cycles"] + rb["phase"])
            env = max(0.0, env) ** 0.7
            if env < 0.05:
                continue
            rlen = rb["len"]
            segs = 22
            for ox in (0.0, -w, w):
                hx = head_x + ox
                if hx + 40 < 0 or hx - rlen - 40 > w:
                    continue
                pts = []
                for si in range(segs + 1):
                    u = si / float(segs)  # 0=tail, 1=head
                    px = hx - (1.0 - u) * rlen
                    py = (
                        rb["y0"]
                        + (px - rb["x0"]) * rb["slope"] * 0.25
                        + math.sin(u * math.pi * rb["freq"] + ang * rb["cycles"] + rb["phase"]) * rb["amp"]
                    )
                    # Wrap gently into frame vertically if needed
                    if -20 <= py <= h + 20:
                        pts.append((px, py))
                if len(pts) < 4:
                    continue
                # Tapered opacity along the ribbon length (smooth head & tail, brightest near middle)
                for si in range(len(pts) - 1):
                    u = (si + 0.5) / float(len(pts) - 1)
                    taper = math.sin(u * math.pi)
                    val = int(round(rb["alpha"] * env * taper * 255.0))
                    if val <= 4:
                        continue
                    target = dd_k if rb["dark_ink"] else (db_l if rb["behind"] else df_l)
                    target.line((pts[si], pts[si + 1]), fill=val, width=rb["width"])

        wbl = np.array(w_b_light.filter(ImageFilter.GaussianBlur(radius=0.8)), dtype=np.float32) / 255.0
        wfl = np.array(w_f_light.filter(ImageFilter.GaussianBlur(radius=0.65)), dtype=np.float32) / 255.0
        wdk = np.array(w_dark.filter(ImageFilter.GaussianBlur(radius=0.6)), dtype=np.float32) / 255.0

        # Behind-traveler breeze occluded cleanly by foreground silhouette
        wbl_eff = wbl * (1.0 - trav_mask * 0.94)
        out = out + (248.0 - out) * np.clip(wbl_eff * 0.68, 0.0, 0.68)
        out = out + (252.0 - out) * np.clip(wfl * 0.55, 0.0, 0.55)
        out = out * (1.0 - np.clip(wdk * 0.35, 0.0, 0.35))

        u8 = np.clip(out, 0.0, 255.0).astype(np.uint8)
        fname = f"p8_loop_{fi:02d}.png"
        Image.fromarray(np.stack([u8, u8, u8], axis=-1), mode="RGB").save(ANIM_DIR / fname, optimize=True)
        frame_names.append(fname)

    save_loop_meta(8, frame_names, 14.0, {"fx_type": "wind", "snow_removed": True})
    print(f"[P8-06] Generated {len(frame_names)} seamless monochrome wind loop frames @ 14.0 fps (ZERO snow)")


def build_p5_loop(p5_1080: Image.Image) -> None:
    """P8-22: 16-frame seamless shockwave & storm cloud loop built from NEW character-free P5."""
    base_rgb = to_pure_bw(p5_1080, (1600, 900))
    base_l = np.array(base_rgb.convert("L"), dtype=np.float32)
    h, w = base_l.shape
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)

    # Center of cracking observatory dome crown in new P5
    cx, cy = w * 0.642, h * 0.355
    dist = np.sqrt(((xx - cx) * 0.72) ** 2 + ((yy - cy) * 1.15) ** 2)
    crown_glow = np.exp(-((xx - cx) ** 2 + (yy - cy) ** 2) / (2.0 * (165.0 ** 2)))
    sky_mask = np.clip((0.52 - (yy / h)) / 0.22, 0.0, 1.0) * np.clip((110.0 - base_l) / 90.0, 0.0, 1.0)

    # Horizontal storm-smoke drift texture across ridge
    cw, ch = 512, 256
    yc, xc = np.mgrid[0:ch, 0:cw].astype(np.float32)
    smoke_tex = np.clip(
        0.5 + 0.3 * np.sin(xc * math.tau / cw * 2.0 + np.sin(yc * math.tau / ch * 2.0) * 1.3)
        + 0.2 * np.cos(xc * math.tau / cw * 4.0 - yc * math.tau / ch * 3.0),
        0.0, 1.0,
    )

    n_frames = 16
    frame_names: list[str] = []
    for fi in range(n_frames):
        t = fi / float(n_frames)
        ang = t * math.tau
        out = base_l.copy()

        # Subtle outward-traveling shockwave ring shimmer radiating across sky (pure B&W)
        ring_wave = np.sin(dist * 0.048 - ang * 2.0) * 0.5 + 0.5
        ring_mask = (np.power(ring_wave, 5.0)) * np.clip(1.0 - dist / 900.0, 0.0, 1.0) * np.clip((dist - 55.0) / 60.0, 0.0, 1.0)
        sky_only = np.clip((0.46 - (yy / h)) / 0.14, 0.0, 1.0)
        out = out + (252.0 - out) * np.clip(ring_mask * sky_only * 0.22, 0.0, 0.24)

        # Gentle dome crown crack energy pulse
        flick = math.sin(ang * 2.0) * 0.48 + math.sin(ang * 4.0 + 0.9) * 0.30 + math.cos(ang * 3.0) * 0.22
        out += crown_glow * (flick * 16.0)

        # Drifting storm cloud glow inside dark upper sky
        shift_x = int(round(t * cw)) % cw
        s_full = np.array(
            Image.fromarray((np.roll(smoke_tex, shift_x, axis=1) * 255).astype(np.uint8), mode="L").resize((w, h), Image.Resampling.BILINEAR),
            dtype=np.float32,
        ) / 255.0
        out += sky_mask * (s_full * 18.0 - 6.0)

        u8 = np.clip(out, 0.0, 255.0).astype(np.uint8)
        fname = f"p5_loop_{fi:02d}.png"
        Image.fromarray(np.stack([u8, u8, u8], axis=-1), mode="RGB").save(ANIM_DIR / fname, optimize=True)
        frame_names.append(fname)

    save_loop_meta(5, frame_names, 10.0, {"fx_type": "observatory_shockwave", "character_free": True})
    print(f"[P8-22] Generated {len(frame_names)} seamless P5 shockwave loop frames @ 10.0 fps")


def build_p4_loop(p4_1080: Image.Image) -> None:
    """P8-22: 12-frame seamless light-shaft & storm-cloud loop built from NEW P4 courtyard art."""
    base_rgb = to_pure_bw(p4_1080, (1600, 900))
    base_l = np.array(base_rgb.convert("L"), dtype=np.float32)
    h, w = base_l.shape
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)

    # Dome aperture vertical light shaft center in new P4
    cx, cy = w * 0.655, h * 0.255
    shaft = np.exp(-((xx - cx) ** 2) / (2.0 * (88.0 ** 2))) * np.clip((0.52 - (yy / h)) / 0.28, 0.0, 1.0)
    halo = np.exp(-((xx - cx) ** 2 + (yy - cy) ** 2) / (2.0 * (220.0 ** 2)))
    cloud_zone = np.clip((0.46 - (yy / h)) / 0.16, 0.0, 1.0) * np.clip((150.0 - base_l) / 110.0, 0.0, 1.0)

    cw, ch = 512, 256
    yc, xc = np.mgrid[0:ch, 0:cw].astype(np.float32)
    clouds = np.clip(0.5 + 0.35 * np.sin(xc * math.tau / cw * 2.0 + yc * 0.05) + 0.15 * np.cos(xc * math.tau / cw * 4.0), 0.0, 1.0)

    n_frames = 12
    frame_names: list[str] = []
    for fi in range(n_frames):
        t = fi / float(n_frames)
        ang = t * math.tau
        out = base_l.copy()

        # Subtle breathing light shaft pulse (never clips or washes out frame)
        pulse = math.sin(ang) * 0.60 + math.sin(ang * 2.0 + 0.5) * 0.40
        out += shaft * (pulse * 14.0)
        out += halo * (pulse * 9.0)

        # Gentle illuminated drifting storm clouds flanking the light shaft
        shift_x = int(round(t * cw)) % cw
        c_full = np.array(
            Image.fromarray((np.roll(clouds, shift_x, axis=1) * 255).astype(np.uint8), mode="L").resize((w, h), Image.Resampling.BILINEAR),
            dtype=np.float32,
        ) / 255.0
        out += cloud_zone * (c_full * 16.0 - 5.0)

        u8 = np.clip(out, 0.0, 255.0).astype(np.uint8)
        fname = f"p4_loop_{fi:02d}.png"
        Image.fromarray(np.stack([u8, u8, u8], axis=-1), mode="RGB").save(ANIM_DIR / fname, optimize=True)
        frame_names.append(fname)

    save_loop_meta(4, frame_names, 9.0, {"fx_type": "observatory_beam", "character_free": True})
    print(f"[P8-22] Generated {len(frame_names)} seamless P4 light-shaft loop frames @ 9.0 fps")


def write_redesign_manifest() -> None:
    hashes = {}
    for i in range(1, 9):
        hashes[f"p{i}_composite.png"] = sha256_file(COMIC_DIR / f"p{i}_composite.png")
    manifest = {
        "task_ids": ["P8-22", "P8-06"],
        "redesign_panels": [2, 3, 4, 5],
        "preserved_panels": [1, 6, 7, 8],
        "character_free_redesign": True,
        "p8_fx_type": "wind",
        "p8_snow_removed": True,
        "removed_legacy_layers": ["p5_L1_mid.png", "p5_L2_fg.png"],
        "composite_sha256": hashes,
    }
    (ANIM_DIR / "comic_redesign_manifest.json").write_text(
        json.dumps(manifest, indent=2), encoding="utf-8"
    )
    print("[MANIFEST] Wrote anim_layers/comic_redesign_manifest.json")


def main() -> None:
    ANIM_DIR.mkdir(parents=True, exist_ok=True)
    plates = process_redesigned_panels()
    build_p4_loop(plates[4])
    build_p5_loop(plates[5])
    build_p8_wind_loop()
    write_redesign_manifest()
    print("[DONE] P8-22 comic redesign & P8-06 seamless wind loop ready.")


if __name__ == "__main__":
    main()
