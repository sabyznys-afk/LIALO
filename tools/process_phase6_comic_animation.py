"""Phase 6 comic post-processor & seamless integrated full-frame loop generator.

1. Upgrades Panel 5 (p5_composite.png / p5_L0_bg.png) from the verified pure B&W
   woodcut illustration candidate A (p5_woodcut_final_a_1797970498880.jpg).
2. Generates seamless, composited full-frame B&W loop sequences (zero detached
   overlay seams, pure neutral R == G == B) for:
   - P8 (24 frames @ 14 fps): 3-depth falling & drifting snow with foreground
     traveler depth masking + subtle valley campfire shimmer.
   - P5 (16 frames @ 10 fps): drifting starry sky inside the dome slit + organic
     baked clock-dial lightning crackles & synchronized rim-light flicker.
   - P4 (12 frames @ 9 fps): subtle baked cage-lamp breathing & dial spark ticks.
3. Writes anim_layers/p{4,5,8}_loop_meta.json.
"""

from __future__ import annotations

import json
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(r"D:\downpour-godot")
COMIC_DIR = ROOT / "assets" / "story" / "comics" / "COMIC_GLOBAL_OPENING"
ANIM_DIR = COMIC_DIR / "anim_layers"
P5_CANDIDATE = Path(
    r"C:\Users\arnos\.gemini\antigravity\brain\85da17a7-5b03-4235-b509-53383ae5856d\p5_woodcut_final_a_1797970498880.jpg"
)


def to_pure_bw(img: Image.Image, size: tuple[int, int] | None = None) -> Image.Image:
    g = img.convert("L")
    if size is not None and g.size != size:
        g = g.resize(size, Image.Resampling.LANCZOS)
    arr = np.array(g, dtype=np.uint8)
    return Image.fromarray(np.stack([arr, arr, arr], axis=-1), mode="RGB")


def save_loop_meta(pnum: int, frame_names: list[str], fps: float) -> None:
    meta = {
        "panel": pnum,
        "fps": fps,
        "loop": True,
        "frames": frame_names,
    }
    (ANIM_DIR / f"p{pnum}_loop_meta.json").write_text(
        json.dumps(meta, indent=2), encoding="utf-8"
    )


def process_p5_master() -> Image.Image:
    src = Image.open(P5_CANDIDATE)
    p5_1080 = to_pure_bw(src, (1920, 1080))
    # Subtle levels polish to match p1/p8 deep engraving blacks & crisp highlights
    arr = np.array(p5_1080.convert("L"), dtype=np.float32)
    arr = np.clip((arr - 6.0) * (255.0 / 243.0), 0.0, 255.0).astype(np.uint8)
    p5_1080 = Image.fromarray(np.stack([arr, arr, arr], axis=-1), mode="RGB")
    p5_1080.save(COMIC_DIR / "p5_composite.png", optimize=True)
    p5_1080.save(COMIC_DIR / "p5_L0_bg.png", optimize=True)
    print(f"[P5] Wrote upgraded p5_composite.png & p5_L0_bg.png ({p5_1080.size})")
    return p5_1080


def build_p8_snow_loop() -> None:
    base_rgb = to_pure_bw(Image.open(COMIC_DIR / "p8_composite.png"), (1600, 900))
    base_l = np.array(base_rgb.convert("L"), dtype=np.float32)
    h, w = base_l.shape

    # Soft depth mask for foreground traveler (so far/mid snow passes behind him, near gusts pass in front)
    trav_region = np.zeros((h, w), dtype=np.float32)
    # Approximate polygon around the standing traveler silhouette on the left outcrop
    poly = [
        (int(w * 0.255), int(h * 0.305)),
        (int(w * 0.345), int(h * 0.305)),
        (int(w * 0.375), int(h * 0.440)),
        (int(w * 0.390), int(h * 0.620)),
        (int(w * 0.355), int(h * 0.835)),
        (int(w * 0.240), int(h * 0.835)),
        (int(w * 0.235), int(h * 0.560)),
    ]
    pm = Image.new("L", (w, h), 0)
    ImageDraw.Draw(pm).polygon(poly, fill=255)
    pm_arr = np.array(pm.filter(ImageFilter.GaussianBlur(radius=6)), dtype=np.float32) / 255.0
    # Dark ink pixels inside the traveler bounding polygon belong to the foreground silhouette
    ink_fg = np.clip((115.0 - base_l) / 70.0, 0.0, 1.0)
    trav_mask = np.clip(pm_arr * ink_fg * 1.15, 0.0, 1.0)

    # Pre-seed 3 periodic snow layers (exact integer cycles per loop => 100% seamless!)
    rng = np.random.default_rng(60808)
    n_frames = 24
    layers_cfg = [
        # (count, vx_cycles, vy_cycles, radius_range, alpha_range, streak_len, behind_traveler)
        (110, 1, 1, (0.9, 1.6), (0.30, 0.52), 2.5, True),    # far fine snow
        (85, 2, 1, (1.4, 2.5), (0.46, 0.72), 5.5, True),     # mid drifting flakes
        (42, 3, 2, (1.9, 3.2), (0.58, 0.86), 11.0, False),   # near wind-swept snow streaks
    ]
    flakes = []
    for count, vx_c, vy_c, r_rng, a_rng, s_len, behind in layers_cfg:
        for _ in range(count):
            flakes.append({
                "x0": float(rng.uniform(0.0, w)),
                "y0": float(rng.uniform(0.0, h)),
                "vx_c": vx_c,
                "vy_c": vy_c,
                "r": float(rng.uniform(*r_rng)),
                "a": float(rng.uniform(*a_rng)),
                "s_len": s_len * float(rng.uniform(0.65, 1.35)),
                "phase": float(rng.uniform(0.0, math.tau)),
                "sway": float(rng.uniform(4.0, 16.0)),
                "behind": behind,
                "tuft": bool(rng.random() < 0.45),
            })

    # Valley campfire coordinates (normalized) for subtle localized flicker
    fires = [
        (0.695, 0.708, 22.0),
        (0.665, 0.658, 16.0),
        (0.558, 0.680, 15.0),
        (0.492, 0.640, 12.0),
    ]
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)

    frame_names: list[str] = []
    for fi in range(n_frames):
        t = fi / float(n_frames)
        ang = t * math.tau
        snow_behind = Image.new("L", (w, h), 0)
        snow_front = Image.new("L", (w, h), 0)
        d_b = ImageDraw.Draw(snow_behind)
        d_f = ImageDraw.Draw(snow_front)

        for fl in flakes:
            # Periodic wrap across width & height with gentle sinusoidal wind sway
            x = (fl["x0"] + t * fl["vx_c"] * w + math.sin(ang + fl["phase"]) * fl["sway"]) % w
            y = (fl["y0"] + t * fl["vy_c"] * h + math.cos(ang * 2.0 + fl["phase"]) * 3.0) % h
            r = fl["r"]
            val = int(round(fl["a"] * 255.0))
            draw = d_b if fl["behind"] else d_f
            # Subtle diagonal wind direction matching p8 wind streamlines (left-top -> right-bottom)
            dx = fl["s_len"] * 0.85
            dy = fl["s_len"] * 0.42
            for ox in (0.0, -w, w):
                for oy in (0.0, -h, h):
                    px = x + ox
                    py = y + oy
                    if -24 <= px <= w + 24 and -24 <= py <= h + 24:
                        if fl["s_len"] >= 6.0:
                            draw.line((px - dx, py - dy, px, py), fill=int(val * 0.52), width=max(1, int(r * 0.75)))
                        draw.ellipse((px - r, py - r, px + r, py + r), fill=val)
                        if fl["tuft"] and r >= 1.6:
                            draw.ellipse((px - r * 0.65 + 1.2, py - r * 0.55 - 0.8, px + r * 0.7 + 1.2, py + r * 0.6 - 0.8), fill=int(val * 0.82))

        sb_arr = np.array(snow_behind.filter(ImageFilter.GaussianBlur(radius=0.65)), dtype=np.float32) / 255.0
        sf_arr = np.array(snow_front.filter(ImageFilter.GaussianBlur(radius=0.45)), dtype=np.float32) / 255.0

        # Screen-like organic ink blending (snow stays brighter in dark sky & subtle on white snow ground)
        out = base_l.copy()
        # Subtle valley campfire warm pulse
        for fxi, fyi, fr in fires:
            fcx, fcy = fxi * w, fyi * h
            d2 = (xx - fcx) ** 2 + (yy - fcy) ** 2
            glow = np.exp(-d2 / (2.0 * (fr ** 2)))
            pulse = math.sin(ang * 2.0 + fxi * 19.0) * 10.0 + math.sin(ang * 3.0 + fyi * 13.0) * 6.0
            out += glow * pulse

        # Behind-traveler snow occluded cleanly by foreground traveler mask
        sb_eff = sb_arr * (1.0 - trav_mask * 0.94)
        out = out + (250.0 - out) * np.clip(sb_eff * 0.90, 0.0, 0.88)
        out = out + (255.0 - out) * np.clip(sf_arr * 0.92, 0.0, 0.92)
        u8 = np.clip(out, 0.0, 255.0).astype(np.uint8)
        fname = f"p8_loop_{fi:02d}.png"
        Image.fromarray(np.stack([u8, u8, u8], axis=-1), mode="RGB").save(ANIM_DIR / fname, optimize=True)
        frame_names.append(fname)

    save_loop_meta(8, frame_names, 14.0)
    print(f"[P8] Generated {len(frame_names)} seamless snow loop frames @ 14.0 fps")


def build_p5_loop(p5_1080: Image.Image) -> None:
    base_rgb = to_pure_bw(p5_1080, (1600, 900))
    base_l = np.array(base_rgb.convert("L"), dtype=np.float32)
    h, w = base_l.shape

    # Sky slit mask in upper-right dome opening (dark starry sky above snowy ridge)
    sky_poly = [
        (int(w * 0.675), int(h * 0.000)),
        (int(w * 0.875), int(h * 0.000)),
        (int(w * 0.875), int(h * 0.145)),
        (int(w * 0.785), int(h * 0.195)),
        (int(w * 0.715), int(h * 0.255)),
        (int(w * 0.670), int(h * 0.170)),
    ]
    sm = Image.new("L", (w, h), 0)
    ImageDraw.Draw(sm).polygon(sky_poly, fill=255)
    sm_arr = np.array(sm.filter(ImageFilter.GaussianBlur(radius=4)), dtype=np.float32) / 255.0
    # Only animate dark night-sky pixels inside the opening (preserve white mountain peaks & dome ribs!)
    dark_sky = np.clip((48.0 - base_l) / 34.0, 0.0, 1.0)
    sky_mask = sm_arr * dark_sky

    # Tileable subtle night-cloud wisp texture
    rng = np.random.default_rng(60505)
    cw, ch = 512, 256
    yy_c, xx_c = np.mgrid[0:ch, 0:cw].astype(np.float32)
    cloud = (
        np.sin(xx_c * math.tau / cw * 2.0 + np.sin(yy_c * math.tau / ch * 2.0) * 1.1) * 0.5
        + np.cos(xx_c * math.tau / cw * 3.0 - yy_c * math.tau / ch * 2.0) * 0.35
        + np.sin(xx_c * math.tau / cw * 5.0 + yy_c * math.tau / ch * 3.0) * 0.15
    )
    cloud = np.clip((cloud + 0.15) * 0.55, 0.0, 1.0)

    # Dial center & lightning arc specs (baked directly into each frame!)
    dial_cx, dial_cy = w * 0.455, h * 0.305
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    dist_dial = np.sqrt((xx - dial_cx) ** 2 + (yy - dial_cy) ** 2)
    rim_halo = np.exp(-(dist_dial ** 2) / (2.0 * (230.0 ** 2)))

    n_frames = 16
    frame_names: list[str] = []
    for fi in range(n_frames):
        t = fi / float(n_frames)
        ang = t * math.tau
        out = base_l.copy()

        # Subtle drifting clouds inside dark dome slit
        shift_x = int(round(t * cw)) % cw
        c_roll = np.roll(cloud, shift_x, axis=1)
        c_full = np.array(
            Image.fromarray((c_roll * 255).astype(np.uint8), mode="L").resize((w, h), Image.Resampling.BILINEAR),
            dtype=np.float32,
        )
        out = out + sky_mask * (c_full * 0.24)

        # Synchronized subtle electrical flicker on dial halo & rim light (never washes out image)
        flick = (
            math.sin(ang * 2.0) * 0.45
            + math.sin(ang * 5.0 + 1.1) * 0.35
            + math.cos(ang * 3.0 + 0.4) * 0.20
        )
        out = out + rim_halo * (flick * 14.0)

        # Integrated hand-inked spark/crackling forks emanating from the dial crack (subtle crisp B&W)
        arc_img = Image.new("L", (w, h), 0)
        ad = ImageDraw.Draw(arc_img)
        bolt_count = 3 if (fi % 3 != 0) else 5
        for bi in range(bolt_count):
            b_ang = float(rng.uniform(-math.pi * 0.92, math.pi * 0.55))
            length = float(rng.uniform(42.0, 128.0))
            segs = 6
            pts = []
            r_start = float(rng.uniform(36.0, 62.0))
            for si in range(segs + 1):
                u = si / float(segs)
                rr = r_start + u * length
                jitter = float(rng.uniform(-0.14, 0.14)) * (0.3 + u * 0.9)
                px = dial_cx + math.cos(b_ang + jitter) * rr
                py = dial_cy + math.sin(b_ang + jitter) * rr
                pts.append((px, py))
            ad.line(pts, fill=int(rng.uniform(165, 240)), width=2 if bi < 2 else 1)
        arc_arr = np.array(arc_img.filter(ImageFilter.GaussianBlur(radius=0.5)), dtype=np.float32) / 255.0
        out = out + (255.0 - out) * np.clip(arc_arr * 0.65, 0.0, 0.72)

        u8 = np.clip(out, 0.0, 255.0).astype(np.uint8)
        fname = f"p5_loop_{fi:02d}.png"
        Image.fromarray(np.stack([u8, u8, u8], axis=-1), mode="RGB").save(ANIM_DIR / fname, optimize=True)
        frame_names.append(fname)

    save_loop_meta(5, frame_names, 10.0)
    print(f"[P5] Generated {len(frame_names)} seamless loop frames @ 10.0 fps")


def build_p4_loop() -> None:
    base_rgb = to_pure_bw(Image.open(COMIC_DIR / "p4_composite.png"), (1600, 900))
    base_l = np.array(base_rgb.convert("L"), dtype=np.float32)
    h, w = base_l.shape
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)

    # Twin cage-lamp glow regions + dial subtle pulse
    lamps = [
        (0.422, 0.640, 62.0),
        (0.515, 0.640, 62.0),
        (0.455, 0.310, 115.0),
    ]
    glows = [np.exp(-(((xx - lx * w) ** 2 + (yy - ly * h) ** 2) / (2.0 * (lr ** 2)))) for lx, ly, lr in lamps]

    rng = np.random.default_rng(60404)
    n_frames = 12
    frame_names: list[str] = []
    for fi in range(n_frames):
        t = fi / float(n_frames)
        ang = t * math.tau
        out = base_l.copy()
        out += glows[0] * (math.sin(ang) * 11.0 + 4.0)
        out += glows[1] * (math.sin(ang + 0.8) * 11.0 + 4.0)
        out += glows[2] * (math.sin(ang * 2.0) * 8.0)

        # Occasional tiny crisp spark fleck right along the dial rim
        sp = Image.new("L", (w, h), 0)
        sd = ImageDraw.Draw(sp)
        for _ in range(3):
            sa = float(rng.uniform(0.0, math.tau))
            sr = float(rng.uniform(48.0, 98.0))
            px = 0.455 * w + math.cos(sa) * sr
            py = 0.310 * h + math.sin(sa) * sr
            dx = math.cos(sa) * float(rng.uniform(8.0, 18.0))
            dy = math.sin(sa) * float(rng.uniform(8.0, 18.0))
            sd.line((px, py, px + dx, py + dy), fill=220, width=1)
        sp_arr = np.array(sp, dtype=np.float32) / 255.0
        out = out + (255.0 - out) * (sp_arr * 0.58)

        u8 = np.clip(out, 0.0, 255.0).astype(np.uint8)
        fname = f"p4_loop_{fi:02d}.png"
        Image.fromarray(np.stack([u8, u8, u8], axis=-1), mode="RGB").save(ANIM_DIR / fname, optimize=True)
        frame_names.append(fname)

    save_loop_meta(4, frame_names, 9.0)
    print(f"[P4] Generated {len(frame_names)} seamless loop frames @ 9.0 fps")


def main() -> None:
    ANIM_DIR.mkdir(parents=True, exist_ok=True)
    p5_1080 = process_p5_master()
    build_p8_snow_loop()
    build_p5_loop(p5_1080)
    build_p4_loop()
    print("[DONE] Phase 6 comic artwork & integrated full-frame animation loops ready.")


if __name__ == "__main__":
    main()
