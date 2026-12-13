"""LIALO Pre-Merge Comic Clarity & Non-Destructive Brightness Candidate Generator.

Evaluates:
- Top 8 darkest reviewed comic panels (including all 7 HIGH-severity panels)
- 5 historical era representative panels (Eras I-V)

Generates under docs/art_review/assets/comics_corrected/ & docs/art_review/comics/shader_free_comparison.md:
- Never modifies original files inside res://assets/story/comics/.
- Produces non-destructive gamma/midtone-lift candidates keeping #120D08 ink strokes intact.
- Produces 3-column comparison cards (Original / Shader-Graded Preview / Corrected Candidate).
"""

from __future__ import annotations

import json
from pathlib import Path
from typing import Any

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(r"D:\downpour-godot")
BASELINE_JSON = ROOT / "reports" / "campaign_overhaul" / "baseline_audit.json"
OUT_ASSETS = ROOT / "docs" / "art_review" / "assets" / "comics_corrected"
OUT_MD = ROOT / "docs" / "art_review" / "comics" / "shader_free_comparison.md"
META_JSON = ROOT / "docs" / "art_review" / "metadata" / "comic_clarity_metrics.json"


def smoothstep(e0: float, e1: float, x: np.ndarray) -> np.ndarray:
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def apply_shader_preview(img: Image.Image, lift: float) -> Image.Image:
    rgb = img.convert("RGB")
    arr = np.asarray(rgb, dtype=np.float32) / 255.0
    lum = 0.299 * arr[:, :, 0] + 0.587 * arr[:, :, 1] + 0.114 * arr[:, :, 2]
    band = smoothstep(0.035, 0.12, lum) * (1.0 - smoothstep(0.24, 0.48, lum))
    lifted = np.clip(arr + np.array([lift * 0.42, lift * 0.38, lift * 0.31])[None, None, :], 0.0, 1.0)
    c = arr * (1.0 - band[:, :, None]) + lifted * band[:, :, None]
    l2 = 0.299 * c[:, :, 0] + 0.587 * c[:, :, 1] + 0.114 * c[:, :, 2]
    c = c * 0.94 + l2[:, :, None] * 0.06
    ink = np.array([0.071, 0.051, 0.031], dtype=np.float32)
    crush = 0.03 * (1.0 - smoothstep(0.0, 0.32, l2))
    c = c * (1.0 - crush[:, :, None]) + ink[None, None, :] * crush[:, :, None]
    return Image.fromarray((np.clip(c, 0.0, 1.0) * 255.0).astype(np.uint8), mode="RGB")


def apply_source_brightness_candidate(img: Image.Image, is_foreground: bool = False) -> Image.Image:
    """Non-destructive woodcut tonal recovery: protects deepest ink (<12/255) while lifting muddy shadow midtones."""
    rgba = img.convert("RGBA")
    arr = np.asarray(rgba, dtype=np.float32) / 255.0
    rgb = arr[:, :, :3]
    alpha = arr[:, :, 3]
    lum = 0.299 * rgb[:, :, 0] + 0.587 * rgb[:, :, 1] + 0.114 * rgb[:, :, 2]

    # Protect ink strokes (lum < 0.045) while applying gamma curve (gamma = 0.62 bg / 0.56 mid) + soft highlight knee
    gamma = 0.56 if is_foreground else 0.62
    stroke_mask = smoothstep(0.035, 0.11, lum)
    lifted_rgb = np.power(np.clip(rgb, 0.0001, 1.0), gamma)
    # Warm parchment highlight whisper so lifted colors integrate with rag paper
    lifted_rgb = np.clip(lifted_rgb * np.array([1.03, 1.01, 0.96])[None, None, :] + 0.015, 0.0, 1.0)
    out_rgb = rgb * (1.0 - stroke_mask[:, :, None]) + lifted_rgb * stroke_mask[:, :, None]
    out_rgba = np.dstack([np.clip(out_rgb, 0.0, 1.0), alpha])
    return Image.fromarray((out_rgba * 255.0).astype(np.uint8), mode="RGBA")


def tile(img: Image.Image, title: str, w: int = 340, h: int = 280) -> Image.Image:
    t = Image.new("RGB", (w, h), (23, 17, 12))
    fit = img.convert("RGB")
    fit.thumbnail((w - 12, h - 34), Image.Resampling.LANCZOS)
    t.paste(fit, ((w - fit.width) // 2, 28 + (h - 34 - fit.height) // 2))
    d = ImageDraw.Draw(t)
    d.rectangle([0, 0, w, 24], fill=(18, 13, 8))
    d.text((8, 6), title, fill=(240, 228, 203), font=ImageFont.load_default())
    d.rectangle([0, 0, w - 1, h - 1], outline=(160, 125, 62), width=1)
    return t


def lum_stats(img: Image.Image) -> tuple[float, float]:
    arr = np.asarray(img.convert("RGB"), dtype=np.float32)
    lum = 0.299 * arr[:, :, 0] + 0.587 * arr[:, :, 1] + 0.114 * arr[:, :, 2]
    return round(float(lum.mean()), 1), round(float((lum < 30.0).mean() * 100.0), 1)


def main() -> int:
    OUT_ASSETS.mkdir(parents=True, exist_ok=True)
    baseline = json.loads(BASELINE_JSON.read_text(encoding="utf-8"))
    panels: list[dict[str, Any]] = baseline.get("comics", {}).get("panels", [])

    # 8 darkest (includes all 7 HIGH severity) + 5 era reps
    darkest = sorted(
        panels,
        key=lambda p: (0 if p.get("severity") == "HIGH" else 1 if p.get("severity") == "MEDIUM" else 2, float(p.get("bg_mean") or 999.0)),
    )[:8]

    era_reps_ids = ["COMIC_ERA1_INTRO", "COMIC_ERA2_INTRO", "COMIC_ERA3_INTRO", "COMIC_ERA4_INTRO", "COMIC_ERA5_INTRO"]
    selected_keys = {(str(p["comic"]), str(p["panel"])) for p in darkest}
    selected = list(darkest)
    for eid in era_reps_ids:
        match = next((p for p in panels if str(p.get("comic")) == eid and str(p.get("panel")) == "p1"), None)
        if match and (str(match["comic"]), str(match["panel"])) not in selected_keys:
            selected.append(match)
            selected_keys.add((str(match["comic"]), str(match["panel"])))

    rows: list[dict[str, Any]] = []
    sheet_rows: list[Image.Image] = []

    for p in selected:
        cid = str(p["comic"])
        pstr = str(p["panel"])
        cdir = ROOT / "assets" / "story" / "comics" / cid
        bg_p = cdir / f"{pstr}_L0_bg.png"
        if not bg_p.exists():
            bg_p = cdir / f"{pstr}.png"
        mid_p = cdir / f"{pstr}_L1_mid.png"
        if not bg_p.exists():
            continue

        bg_orig = Image.open(bg_p).convert("RGBA")
        comp_orig = bg_orig.copy()
        comp_shader = apply_shader_preview(bg_orig, 0.14).convert("RGBA")

        bg_corr = apply_source_brightness_candidate(bg_orig, is_foreground=False)
        bg_corr.save(OUT_ASSETS / f"{cid}_{pstr}_L0_bg_corrected.png", compress_level=3)
        comp_corr = bg_corr.copy()

        if mid_p.exists():
            mid_orig = Image.open(mid_p).convert("RGBA").resize(comp_orig.size, Image.Resampling.LANCZOS)
            comp_orig = Image.alpha_composite(comp_orig, mid_orig)
            a_m = mid_orig.split()[3]
            mid_s = Image.merge("RGBA", (*apply_shader_preview(mid_orig, 0.24).split(), a_m))
            comp_shader = Image.alpha_composite(comp_shader, mid_s)
            mid_corr = apply_source_brightness_candidate(mid_orig, is_foreground=True)
            mid_corr.save(OUT_ASSETS / f"{cid}_{pstr}_L1_mid_corrected.png", compress_level=3)
            comp_corr = Image.alpha_composite(comp_corr, mid_corr)

        o_mean, o_dark = lum_stats(comp_orig)
        c_mean, c_dark = lum_stats(comp_corr)
        needs_artist = o_mean < 38.0 or p.get("severity") == "HIGH"

        strip = Image.new("RGB", (1040, 290), (18, 13, 8))
        strip.paste(tile(comp_orig, f"{cid} {pstr} ORIG (lum={o_mean}, <30={o_dark}%)"), (4, 4))
        strip.paste(tile(comp_shader, "Shader-Graded Preview"), (348, 4))
        strip.paste(tile(comp_corr, f"Corrected Source (lum={c_mean}, <30={c_dark}%)"), (692, 4))
        out_cmp = f"{cid}_{pstr}_3col_compare.png"
        strip.save(OUT_ASSETS / out_cmp, compress_level=3)
        if len(sheet_rows) < 8:
            sheet_rows.append(strip)

        rows.append({
            "comic": cid,
            "panel": pstr,
            "severity": p.get("severity", "OK"),
            "orig_mean": o_mean,
            "orig_dark_pct": o_dark,
            "corrected_mean": c_mean,
            "corrected_dark_pct": c_dark,
            "recommendation": "Shader-Free + Corrected Source + Artist Paintover" if needs_artist else "Shader-Free Candidate",
            "compare_img": f"../assets/comics_corrected/{out_cmp}",
        })

    if sheet_rows:
        ov = Image.new("RGB", (1040, 290 * len(sheet_rows)), (18, 13, 8))
        for idx, sr in enumerate(sheet_rows):
            ov.paste(sr, (0, idx * 290))
        ov.save(OUT_ASSETS / "darkest_8_three_way_overview.png", compress_level=3)

    META_JSON.write_text(json.dumps(rows, indent=2), encoding="utf-8")

    md = [
        "# Comic Clarity: Shader-Free Presentation & Source Correction Candidates",
        "",
        "Compares original plates vs. legacy shader grading vs. non-destructive gamma/midtone-lifted candidates (source files under `assets/story/comics/` remain untouched).",
        "",
        "![3-Way Darkest 8 Panels Comparison](../assets/comics_corrected/darkest_8_three_way_overview.png)",
        "",
        "| Comic | Panel | Severity | Orig Mean Lum (<30%) | Corrected Mean Lum (<30%) | Recommendation | 3-Way Compare |",
        "|---|---|---|---|---|---|---|",
    ]
    for r in rows:
        md.append(
            f"| `{r['comic']}` | {r['panel']} | **{r['severity']}** | {r['orig_mean']} ({r['orig_dark_pct']}%) | {r['corrected_mean']} ({r['corrected_dark_pct']}%) | {r['recommendation']} | [View]({r['compare_img']}) |"
        )
    OUT_MD.write_text("\n".join(md) + "\n", encoding="utf-8")
    print(f"COMIC_AUDIT_DONE: evaluated={len(rows)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
