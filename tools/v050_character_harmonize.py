"""LIALO v0.5.0 Art Renaissance — character art harmonization.

Brings the 8 bespoke expansion rigs (exp_*) onto the core woodcut look of the
21 campaign rigs, and removes the neon ruby halos on rim_caesar / rim_cassius.

One transform is computed per character from its L1 torso and applied
identically to L1_torso, L2_head and L3_prop, so the head, body and props of a
character stay matched. Alpha is never modified. glow.png is left alone except
for the two ring fixes.

NOT idempotent: run it on the original art only. Originals are in git at commit
7879cfa (release/v0.5.0-visual-renaissance); restore with
  git checkout 7879cfa -- assets/characters/25d_multi assets/story/comics
Usage:  python tools/v050_character_harmonize.py [--dry-run] [--report out.json] [--comics-only]
"""
from __future__ import annotations

import argparse
import json
import os
import sys

import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
RIG_DIR = os.path.join(ROOT, "assets", "characters", "25d_multi")
LAYERS = ("L1_torso.png", "L2_head.png", "L3_prop.png")
EXPANSION = (
    "exp_barnabas", "exp_barnacle_bob", "exp_ptolemos", "exp_tommy_twohats",
    "exp_unnamed_scribe", "exp_vaelen", "exp_vexillus", "exp_zdislava",
)
# Core-rig reference (21 campaign rigs, Theodoric excluded): mean opaque luminance
# ~0.24, 90th percentile ~0.57, mean saturation ~0.32.
TARGET_LUM = 0.265
TARGET_P90 = 0.62
TARGET_SAT = 0.33
INK = np.array([0.071, 0.051, 0.031])
PAPER_WASH = np.array([1.0, 0.94, 0.82])
# Ruby rings: (character, layer centre x, y, gem radius, halo radius)
RINGS = (
    ("rim_caesar", 457, 716, 15, 46),
    ("rim_cassius", 438, 931, 11, 28),
)
# Comic cut-outs of Caesar reuse the rig art, ring included:
# (file, search box x0,y0,x1,y1, gem radius, halo radius).
COMIC_DIR = os.path.join(ROOT, "assets", "story", "comics")
COMIC_RINGS = (
    ("COMIC_BOSS2_PHASE2/p1_L1_mid.png", (520, 860, 680, 1020), 13, 44),
    ("COMIC_ERA2_INTRO/p2_L1_mid.png", (560, 860, 720, 1020), 13, 44),
    ("COMIC_ERA2_WIN/p2_L1_mid.png", (0, 0, 1024, 1280), 6, 20),
)


def ring_centre(arr: np.ndarray, box: tuple) -> tuple | None:
    x0, y0, x1, y1 = box
    sub = arr[y0:y1, x0:x1]
    red = sub[..., 0] - np.maximum(sub[..., 1], sub[..., 2])
    m = (red > 0.35) & (sub[..., 0] > 0.55) & (sub[..., 3] > 0.5)
    if m.sum() < 8:
        return None
    ys, xs = np.nonzero(m)
    r = max(6, int(0.5 * max(np.ptp(xs), np.ptp(ys))))
    return int(xs.mean()) + x0, int(ys.mean()) + y0, r


def lum(rgb: np.ndarray) -> np.ndarray:
    return rgb @ np.array([0.299, 0.587, 0.114])


def load(path: str) -> np.ndarray:
    return np.asarray(Image.open(path).convert("RGBA")).astype(np.float64) / 255.0


def save(path: str, arr: np.ndarray) -> None:
    out = (np.clip(arr, 0.0, 1.0) * 255.0 + 0.5).astype(np.uint8)
    Image.fromarray(out, "RGBA").save(path, optimize=True)


def stats(arr: np.ndarray) -> dict:
    m = arr[..., 3] > 0.5
    rgb = arr[..., :3][m]
    l = lum(rgb)
    mx, mn = rgb.max(1), rgb.min(1)
    return {
        "lum": float(l.mean()),
        "p90": float(np.percentile(l, 90)),
        "sat": float(((mx - mn) / (mx + 1e-6)).mean()),
    }


def fit_params(l1: np.ndarray) -> dict:
    s = stats(l1)
    # Highlight knee: compress whites so p90 lands near the core rigs.
    knee = 0.50
    p90 = s["p90"]
    slope = 1.0 if p90 <= TARGET_P90 else max(0.35, (TARGET_P90 - knee) / max(1e-3, p90 - knee))
    # Midtone gamma solved numerically for the mean.
    m = l1[..., 3] > 0.5
    lv = lum(l1[..., :3][m])
    def tone(x, g):
        y = np.power(np.clip(x, 0, 1), g)
        return np.where(y > knee, knee + (y - knee) * slope, y)
    lo, hi = 0.6, 2.4
    for _ in range(40):
        g = 0.5 * (lo + hi)
        if tone(lv, g).mean() > TARGET_LUM:
            lo = g
        else:
            hi = g
    # Cap the midtone shift so skin tones keep each character's identity.
    gamma = min(1.6, max(1.0, 0.5 * (lo + hi)))
    chroma = min(1.0, TARGET_SAT / max(1e-3, s["sat"]))
    return {"gamma": gamma, "knee": knee, "slope": slope, "chroma": chroma, "before": s}


def grain_field(h: int, w: int, seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    coarse = rng.random((h // 16 + 2, w // 16 + 2))
    coarse = np.asarray(Image.fromarray((coarse * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)).astype(np.float64) / 255.0
    fine = rng.random((h, w))
    return (coarse - 0.5) * 0.10 + (fine - 0.5) * 0.05


def sobel(l: np.ndarray) -> np.ndarray:
    p = np.pad(l, 1, mode="edge")
    gx = (p[:-2, 2:] + 2 * p[1:-1, 2:] + p[2:, 2:]) - (p[:-2, :-2] + 2 * p[1:-1, :-2] + p[2:, :-2])
    gy = (p[2:, :-2] + 2 * p[2:, 1:-1] + p[2:, 2:]) - (p[:-2, :-2] + 2 * p[:-2, 1:-1] + p[:-2, 2:])
    return np.sqrt(gx * gx + gy * gy)


def harmonize(arr: np.ndarray, prm: dict, seed: int) -> np.ndarray:
    out = arr.copy()
    rgb = arr[..., :3]
    a = arr[..., 3]
    h, w = a.shape
    l = lum(rgb)[..., None]
    # 1. Chroma toward the core rigs' muted hand-tinted washes.
    rgb = l + (rgb - l) * prm["chroma"]
    # 2. Tone: midtone gamma + highlight knee, applied as a luminance ratio (keeps hue).
    l0 = np.clip(lum(rgb), 1e-4, 1.0)
    y = np.power(l0, prm["gamma"])
    y = np.where(y > prm["knee"], prm["knee"] + (y - prm["knee"]) * prm["slope"], y)
    rgb = rgb * (y / l0)[..., None]
    # 3. Warm parchment wash on lights, walnut ink in the deep shadows.
    ln = lum(rgb)[..., None]
    wash = np.clip((ln - 0.30) / 0.45, 0.0, 1.0) * 0.55
    rgb = rgb * (1.0 - wash) + rgb * PAPER_WASH * wash
    deep = np.clip((0.16 - ln) / 0.16, 0.0, 1.0) * 0.35
    rgb = rgb * (1.0 - deep) + INK * deep
    # 4. Heavier carved contour: darken along strong luminance edges.
    edge = np.clip((sobel(lum(rgb)) - 0.18) / 0.55, 0.0, 1.0)[..., None]
    rgb = rgb * (1.0 - 0.32 * edge)
    # 5. Printed tooth: low-frequency mottling + fine grain, like the core rigs' wash.
    rgb = rgb * (1.0 + grain_field(h, w, seed)[..., None])
    # 6. Lower body settles into shadow (core rigs darken toward the table line).
    yy = np.linspace(0.0, 1.0, h)[:, None, None]
    rgb = rgb * (1.0 - 0.28 * np.clip((yy - 0.70) / 0.30, 0.0, 1.0))
    out[..., :3] = np.clip(rgb, 0.0, 1.0)
    out[..., 3] = a
    return out


def fix_ring(arr: np.ndarray, cx: int, cy: int, r_gem: int, r_halo: int, is_glow: bool) -> int:
    h, w = arr.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    d = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2)
    rgb = arr[..., :3]
    redness = rgb[..., 0] - np.maximum(rgb[..., 1], rgb[..., 2])
    touched = 0
    if is_glow:
        m = (d < r_halo * 1.6) & (redness > 0.08)
        arr[..., 3][m] *= np.clip((d[m] / (r_halo * 1.6)) ** 2, 0.0, 1.0) * 0.25
        return int(m.sum())
    gem = (d <= r_gem) & (redness > 0.12)
    # Deep garnet stone with its own small catch-light, not a lamp.
    g_rgb = rgb[gem]
    g_l = lum(g_rgb)[..., None]
    rgb[gem] = np.clip(np.array([0.42, 0.06, 0.07]) * (0.45 + g_l) + (g_l > 0.85) * 0.25, 0, 1)
    touched += int(gem.sum())
    halo = (d > r_gem) & (d < r_halo) & (redness > 0.06)
    if halo.any():
        # Pull the red cast on the skin back toward neutral flesh.
        h_rgb = rgb[halo]
        neutral = lum(h_rgb)[..., None] * np.array([1.08, 0.94, 0.82])
        k = np.clip(1.0 - (d[halo] - r_gem) / (r_halo - r_gem), 0.0, 1.0)[..., None]
        k = 0.55 + 0.45 * k
        rgb[halo] = h_rgb * (1.0 - k) + neutral * k
        touched += int(halo.sum())
    arr[..., :3] = rgb
    return touched


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--report", default="")
    ap.add_argument("--comics-only", action="store_true", help="only the comic cut-out ring fixes")
    args = ap.parse_args()
    report = {"expansion": {}, "rings": {}}
    for i, cid in enumerate(() if args.comics_only else EXPANSION):
        d = os.path.join(RIG_DIR, cid)
        l1 = load(os.path.join(d, LAYERS[0]))
        prm = fit_params(l1)
        entry = {k: (round(v, 4) if isinstance(v, float) else v) for k, v in prm.items() if k != "before"}
        entry["before"] = {k: round(v, 4) for k, v in prm["before"].items()}
        for li, layer in enumerate(LAYERS):
            p = os.path.join(d, layer)
            src = load(p)
            res = harmonize(src, prm, seed=1000 + i * 10 + li)
            assert np.array_equal(src[..., 3], res[..., 3]), "alpha must be untouched"
            if layer == LAYERS[0]:
                entry["after"] = {k: round(v, 4) for k, v in stats(res).items()}
            if not args.dry_run:
                save(p, res)
        report["expansion"][cid] = entry
        print(f"{cid:22s} before {entry['before']}  after {entry['after']}  gamma={entry['gamma']} chroma={entry['chroma']}")
    for cid, cx, cy, rg, rh in (() if args.comics_only else RINGS):
        d = os.path.join(RIG_DIR, cid)
        n = {}
        for layer, is_glow in (("L1_torso.png", False), ("glow.png", True)):
            p = os.path.join(d, layer)
            src = load(p)
            res = src.copy()
            n[layer] = fix_ring(res, cx, cy, rg, rh, is_glow)
            if not is_glow:
                assert np.array_equal(src[..., 3], res[..., 3])
            if not args.dry_run:
                save(p, res)
        report["rings"][cid] = n
        print(f"{cid:22s} ring pixels adjusted {n}")
    for rel, box, r_gem, r_halo in COMIC_RINGS:
        p = os.path.join(COMIC_DIR, rel)
        src = load(p)
        c = ring_centre(src, box)
        if c is None:
            print(f"{rel:40s} no ring found")
            continue
        cx, cy, r = c
        res = src.copy()
        n = fix_ring(res, cx, cy, r_gem, r_halo, False)
        assert np.array_equal(src[..., 3], res[..., 3])
        if not args.dry_run:
            save(p, res)
        report["rings"][rel] = {"centre": [cx, cy], "radius": r, "pixels": n}
        print(f"{rel:40s} ring at {cx},{cy} r={r} pixels adjusted {n}")
    if args.report:
        with open(args.report, "w", encoding="utf-8") as f:
            json.dump(report, f, indent=2)
    return 0


if __name__ == "__main__":
    sys.exit(main())
