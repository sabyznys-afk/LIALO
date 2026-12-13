"""LIALO Full 29-Character AI-Symmetry & Visual Authenticity Audit.

Evaluates all 8 exp_* priority rigs + all 21 core 25d_multi rigs deterministically:
- Never modifies or overwrites res://assets/characters/ production PNGs.
- Never applies fake asymmetry filters to claim hand-drawn status.
- Produces full bust + 2x face close-up + left-right mirror heatmap contact sheets
  for independent visual inspection via read_file.
"""

from __future__ import annotations

import json
from pathlib import Path
from typing import Any

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(r"D:\downpour-godot")
BASELINE_JSON = ROOT / "reports" / "campaign_overhaul" / "baseline_audit.json"
CHAR_DIR = ROOT / "assets" / "characters" / "25d"
OUT_DIR = ROOT / "docs" / "art_review" / "assets" / "characters" / "asymmetry"
META_JSON = ROOT / "docs" / "art_review" / "metadata" / "character_asymmetry_metrics.json"

PRIORITY_EXP = [
    "exp_zdislava",
    "exp_tommy_twohats",
    "exp_vexillus",
    "exp_ptolemos",
    "exp_vaelen",
    "exp_barnabas",
    "exp_barnacle_bob",
    "exp_unnamed_scribe",
]


def load_composite(cid: str) -> tuple[Image.Image | None, int]:
    """Composites 25d_multi (subdir or flat 3 layers) or _body PNG cleanly."""
    multi_dir = ROOT / "assets" / "characters" / "25d_multi" / cid
    layers = [
        CHAR_DIR / f"{cid}_L1_torso.png",
        CHAR_DIR / f"{cid}_L2_head.png",
        CHAR_DIR / f"{cid}_L3_prop.png",
    ]
    if not layers[0].exists() and multi_dir.is_dir():
        layers = [
            multi_dir / "L1_torso.png",
            multi_dir / "L2_head.png",
            multi_dir / "L3_prop.png",
        ]
    canvas: Image.Image | None = None
    cnt = 0
    for p in layers:
        if p.exists():
            im = Image.open(p).convert("RGBA")
            if canvas is None:
                canvas = Image.new("RGBA", im.size, (0, 0, 0, 0))
            elif im.size != canvas.size:
                im = im.resize(canvas.size, Image.Resampling.LANCZOS)
            canvas = Image.alpha_composite(canvas, im)
            cnt += 1
    if canvas is None:
        body = CHAR_DIR / f"{cid}_body.png"
        if body.exists():
            canvas = Image.open(body).convert("RGBA")
            cnt = 1
    return canvas, cnt


def pearson_mirror(patch: np.ndarray, alpha_patch: np.ndarray) -> float:
    mask = alpha_patch > 40
    mask_lr = np.fliplr(mask)
    both = mask & mask_lr
    if both.sum() < 120:
        return 0.0
    gray = 0.299 * patch[:, :, 0] + 0.587 * patch[:, :, 1] + 0.114 * patch[:, :, 2]
    gray_lr = np.fliplr(gray)
    a = gray[both].astype(np.float32)
    b = gray_lr[both].astype(np.float32)
    sa, sb = a.std(), b.std()
    if sa < 1e-4 or sb < 1e-4:
        return 0.0
    return float(np.clip(np.mean((a - a.mean()) * (b - b.mean())) / (sa * sb), -1.0, 1.0))


def build_heatmap_and_metrics(comp: Image.Image) -> tuple[dict[str, float], Image.Image, Image.Image]:
    arr = np.asarray(comp, dtype=np.float32)
    rgb = arr[:, :, :3]
    alpha = arr[:, :, 3]
    ys, xs = np.where(alpha > 32)
    if len(ys) < 50:
        return {"face_mirror_corr": 0.0, "torso_mirror_corr": 0.0, "smooth_pct": 0.0}, comp.convert("RGB"), comp.convert("RGB")

    y0, y1 = int(ys.min()), int(ys.max())
    x0, x1 = int(xs.min()), int(xs.max())
    h_box = max(16, y1 - y0)

    # Head/face zone (top 34% of character height), Torso zone (34%-82%)
    hy0, hy1 = y0, min(y1, y0 + int(h_box * 0.34))
    ty0, ty1 = hy1, min(y1, y0 + int(h_box * 0.82))

    face_corr = pearson_mirror(rgb[hy0:hy1, x0:x1], alpha[hy0:hy1, x0:x1])
    torso_corr = pearson_mirror(rgb[ty0:ty1, x0:x1], alpha[ty0:ty1, x0:x1])

    # Surface smoothness (low gradient ratio across interior opaque pixels -> flags airbrushed smoothness)
    gray = 0.299 * rgb[:, :, 0] + 0.587 * rgb[:, :, 1] + 0.114 * rgb[:, :, 2]
    gx = np.abs(np.diff(gray, axis=1, prepend=gray[:, :1]))
    gy = np.abs(np.diff(gray, axis=0, prepend=gray[:1, :]))
    grad = gx + gy
    opaque = alpha > 128
    smooth_pct = float((grad[opaque] < 4.5).mean() * 100.0) if opaque.sum() > 50 else 0.0

    # Mirror diff visualization centered on bbox x-center
    crop_rgba = comp.crop((x0, y0, x1 + 1, y1 + 1))
    c_arr = np.asarray(crop_rgba, dtype=np.float32)
    c_gray = 0.299 * c_arr[:, :, 0] + 0.587 * c_arr[:, :, 1] + 0.114 * c_arr[:, :, 2]
    diff = np.abs(c_gray - np.fliplr(c_gray))
    diff_norm = np.clip(diff / 90.0, 0.0, 1.0)
    # Dark blue = nearly identical mirror symmetry; Bright orange/yellow = authentic asymmetry
    hm = np.zeros((c_gray.shape[0], c_gray.shape[1], 3), dtype=np.uint8)
    mask_c = c_arr[:, :, 3] > 32
    hm[mask_c, 0] = np.clip(diff_norm[mask_c] * 255.0, 20, 255).astype(np.uint8)
    hm[mask_c, 1] = np.clip((diff_norm[mask_c] ** 0.7) * 190.0, 18, 220).astype(np.uint8)
    hm[mask_c, 2] = np.clip((1.0 - diff_norm[mask_c]) * 160.0, 12, 180).astype(np.uint8)
    hm[~mask_c] = [28, 22, 17]

    face_crop = comp.crop((x0, hy0, x1 + 1, min(comp.height, hy1 + int(h_box * 0.08))))
    parch_bg = Image.new("RGBA", face_crop.size, (240, 228, 203, 255))
    face_rgb = Image.alpha_composite(parch_bg, face_crop).convert("RGB")
    return (
        {
            "face_mirror_corr": round(face_corr, 3),
            "torso_mirror_corr": round(torso_corr, 3),
            "smooth_pct": round(smooth_pct, 1),
        },
        face_rgb,
        Image.fromarray(hm, mode="RGB"),
    )


def render_row(cid: str, comp: Image.Image, face: Image.Image, heatmap: Image.Image, m: dict[str, float]) -> Image.Image:
    row = Image.new("RGB", (980, 230), (22, 16, 12))
    parch = Image.new("RGBA", comp.size, (240, 228, 203, 255))
    full_rgb = Image.alpha_composite(parch, comp).convert("RGB")

    for idx, (im, label) in enumerate([
        (full_rgb, f"{cid} (Full Bust)"),
        (face, f"2x Face | face_sym={m['face_mirror_corr']:.2f}"),
        (heatmap, f"Mirror Diff (Blue=Sym) torso={m['torso_mirror_corr']:.2f} smooth={m['smooth_pct']:.0f}%"),
    ]):
        box = Image.new("RGB", (318, 220), (30, 22, 16))
        fit = im.copy()
        fit.thumbnail((306, 186), Image.Resampling.LANCZOS)
        box.paste(fit, ((318 - fit.width) // 2, 28 + (186 - fit.height) // 2))
        d = ImageDraw.Draw(box)
        d.rectangle([0, 0, 318, 24], fill=(18, 13, 8))
        d.text((8, 6), label, fill=(240, 228, 203), font=ImageFont.load_default())
        d.rectangle([0, 0, 317, 219], outline=(160, 125, 62), width=1)
        row.paste(box, (8 + idx * 324, 5))
    return row


def make_paintover_guide(cid: str, comp: Image.Image, face: Image.Image, m: dict[str, float], notes: str) -> None:
    guide = Image.new("RGB", (820, 420), (22, 16, 12))
    parch = Image.new("RGBA", comp.size, (240, 228, 203, 255))
    full_rgb = Image.alpha_composite(parch, comp).convert("RGB")
    full_rgb.thumbnail((280, 370), Image.Resampling.LANCZOS)
    face_fit = face.copy()
    face_fit.thumbnail((280, 280), Image.Resampling.LANCZOS)
    guide.paste(full_rgb, (16, 36))
    guide.paste(face_fit, (316, 36))

    d = ImageDraw.Draw(guide)
    font = ImageFont.load_default()
    d.text((16, 12), f"ARTIST PAINTOVER BRIEF: {cid} (Preserve 768x1024 4-Layer Rig & Alpha)", fill=(255, 224, 118), font=font)
    # Center symmetry axis warning line on 2x face
    cx = 316 + face_fit.width // 2
    d.line([(cx, 36), (cx, 36 + face_fit.height)], fill=(220, 70, 60), width=2)
    d.text((316, 326), f"face_mirror_corr={m['face_mirror_corr']:.2f} | torso_mirror_corr={m['torso_mirror_corr']:.2f}", fill=(240, 228, 203), font=font)
    d.text((316, 344), f"smoothness={m['smooth_pct']:.1f}% | Target: break vertical mirror axis", fill=(214, 168, 76), font=font)
    d.text((316, 364), notes, fill=(240, 228, 203), font=font)
    guide.save(OUT_DIR / f"{cid}_paintover_guide.png", compress_level=3)


def main() -> int:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    baseline = json.loads(BASELINE_JSON.read_text(encoding="utf-8"))
    raw_chars = baseline.get("characters", [])
    all_ids = [str(c["id"]) for c in raw_chars]
    core_ids = [c for c in all_ids if not c.startswith("exp_")]
    ordered_ids = PRIORITY_EXP + [c for c in core_ids]

    exp_rows: list[Image.Image] = []
    core_rows: list[Image.Image] = []
    metrics_out: list[dict[str, Any]] = []

    paintover_targets = {
        "exp_zdislava": "Tilt head -4 deg, unequal eye aperture, break symmetric cloak folds & split L1/L2/L3.",
        "exp_tommy_twohats": "Slouch left shoulder, cocked brim shadow, rugged woodcut suit cross-hatching.",
        "exp_vexillus": "Scarred cheek / squinted left brow, battered Roman phalerae offset, coarse pen ink.",
        "antika_amenhotep": "Asymmetric collar drape, weathered bone cheeks, break twin eye mirror line.",
        "prohibicia_tony": "Tilted fedora shadow, scarred jaw, asymmetric lapel creases & smoky cigarette posture.",
    }

    for cid in ordered_ids:
        comp, lcnt = load_composite(cid)
        if comp is None:
            continue
        m, face, hm = build_heatmap_and_metrics(comp)
        row_img = render_row(cid, comp, face, hm, m)

        sym_flag = "HIGH_SYM" if (m["face_mirror_corr"] >= 0.42 or m["torso_mirror_corr"] >= 0.42) else ("MOD_SYM" if m["face_mirror_corr"] >= 0.25 else "NATURAL")
        rec = {
            "id": cid,
            "tier": "expansion" if cid.startswith("exp_") else "core_25d_multi",
            "layer_count": lcnt,
            "face_mirror_corr": m["face_mirror_corr"],
            "torso_mirror_corr": m["torso_mirror_corr"],
            "surface_smooth_pct": m["smooth_pct"],
            "symmetry_flag": sym_flag,
        }
        metrics_out.append(rec)

        if cid in paintover_targets:
            make_paintover_guide(cid, comp, face, m, paintover_targets[cid])

        if cid.startswith("exp_"):
            exp_rows.append(row_img)
        else:
            core_rows.append(row_img)

    if exp_rows:
        sh = Image.new("RGB", (980, 230 * len(exp_rows)), (18, 13, 8))
        for i, r in enumerate(exp_rows):
            sh.paste(r, (0, i * 230))
        sh.save(OUT_DIR / "exp_8_symmetry_audit_sheet.png", compress_level=3)

    mid = (len(core_rows) + 1) // 2
    for suf, chunk in [("a", core_rows[:mid]), ("b", core_rows[mid:])]:
        if chunk:
            sh = Image.new("RGB", (980, 230 * len(chunk)), (18, 13, 8))
            for i, r in enumerate(chunk):
                sh.paste(r, (0, i * 230))
            sh.save(OUT_DIR / f"core_21_symmetry_audit_sheet_{suf}.png", compress_level=3)

    META_JSON.write_text(json.dumps(metrics_out, indent=2), encoding="utf-8")
    print(f"CHAR_ASYMMETRY_DONE: total={len(metrics_out)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
