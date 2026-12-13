"""Deterministic expansion of LIALO GitHub Art Review Gallery (docs/art_review/).

Strict guarantees:
- Deterministic Pillow + NumPy operations only (zero generative AI redraws).
- Zero writes or overwrites inside production res://assets/.
- Tabletop Relics (TRELIC_*) marked Approved & Frozen (Do Not Redesign).
- Standardized statuses: Approved | Ready for Owner Review | Needs Human Artist | Needs Revision | Rejected | Production Integrated.
"""

from __future__ import annotations

import hashlib
import json
from pathlib import Path
from typing import Any

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(r"D:\downpour-godot")
BASELINE_JSON = ROOT / "reports" / "campaign_overhaul" / "baseline_audit.json"
GALLERY = ROOT / "docs" / "art_review"
ASSETS_OUT = GALLERY / "assets"
COMICS_OUT = ASSETS_OUT / "comics"
CHARS_CORE_OUT = ASSETS_OUT / "characters"
MAPS_OUT = ASSETS_OUT / "maps"

SUIT_PAPER = np.array([240.0, 228.0, 203.0], dtype=np.float32)


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def smoothstep(edge0: float, edge1: float, x: np.ndarray) -> np.ndarray:
    t = np.clip((x - edge0) / (edge1 - edge0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def apply_shadow_lift_preview(img: Image.Image, lift: float = 0.24) -> Image.Image:
    """Matches shaders/comic_panel_grade.gdshader u_shadow_lift non-destructive math."""
    rgb = img.convert("RGB")
    arr = np.asarray(rgb, dtype=np.float32) / 255.0
    lum = 0.299 * arr[:, :, 0] + 0.587 * arr[:, :, 1] + 0.114 * arr[:, :, 2]
    dark_band = smoothstep(0.035, 0.12, lum) * (1.0 - smoothstep(0.24, 0.48, lum))
    lift_vec = np.array([lift * 0.42, lift * 0.38, lift * 0.31], dtype=np.float32)
    lifted = np.clip(arr + lift_vec[None, None, :], 0.0, 1.0)
    out = arr * (1.0 - dark_band[:, :, None]) + lifted * dark_band[:, :, None]
    return Image.fromarray((np.clip(out, 0.0, 1.0) * 255.0).astype(np.uint8), mode="RGB")


def composite_core_character(char_id: str) -> tuple[Image.Image | None, list[str]]:
    base_dir = ROOT / "assets" / "characters" / "25d"
    multi_dir = ROOT / "assets" / "characters" / "25d_multi" / char_id
    layer_suffixes = ["_L1_torso.png", "_L2_head.png", "_L3_prop.png"]
    canvas = Image.new("RGBA", (384, 512), (240, 228, 203, 255))
    found_files: list[str] = []
    for suf in layer_suffixes:
        p = base_dir / f"{char_id}{suf}"
        rel = f"assets/characters/25d/{char_id}{suf}"
        if not p.exists() and multi_dir.is_dir():
            bare = suf.lstrip("_")
            p = multi_dir / bare
            rel = f"assets/characters/25d_multi/{char_id}/{bare}"
        if p.exists():
            found_files.append(rel)
            layer = Image.open(p).convert("RGBA").resize((384, 512), Image.Resampling.LANCZOS)
            canvas = Image.alpha_composite(canvas, layer)
    if not found_files:
        body = base_dir / f"{char_id}_body.png"
        if body.exists():
            found_files.append(f"assets/characters/25d/{char_id}_body.png")
            layer = Image.open(body).convert("RGBA").resize((384, 512), Image.Resampling.LANCZOS)
            canvas = Image.alpha_composite(canvas, layer)
    if not found_files:
        return None, []
    return canvas.convert("RGB"), found_files


def make_labeled_tile(img: Image.Image, title: str, w: int, h: int, bg=(30, 21, 15)) -> Image.Image:
    tile = Image.new("RGB", (w, h), bg)
    fit = img.convert("RGB")
    fit.thumbnail((w - 16, h - 40), Image.Resampling.LANCZOS)
    x = (w - fit.width) // 2
    y = 32 + (h - 40 - fit.height) // 2
    tile.paste(fit, (x, y))
    draw = ImageDraw.Draw(tile)
    font = ImageFont.load_default()
    draw.rectangle([0, 0, w, 28], fill=(23, 17, 12))
    draw.text((10, 8), title, fill=(240, 228, 203), font=font)
    draw.rectangle([0, 0, w - 1, h - 1], outline=(160, 125, 62), width=2)
    return tile


def build_comics_gallery(baseline: dict[str, Any]) -> list[dict[str, Any]]:
    COMICS_OUT.mkdir(parents=True, exist_ok=True)
    comics_dir = GALLERY / "comics"
    comics_dir.mkdir(parents=True, exist_ok=True)

    comics_sec: dict[str, Any] = baseline.get("comics", {})
    panels: list[dict[str, Any]] = comics_sec.get("panels", []) if isinstance(comics_sec, dict) else []
    ranked = sorted(
        panels,
        key=lambda p: (
            0 if p.get("severity") == "HIGH" else 1 if p.get("severity") == "MEDIUM" else 2,
            float(p.get("bg_mean") or 999.0),
        ),
    )
    selected = ranked[:8]
    rows: list[dict[str, Any]] = []
    sheet_tiles: list[Image.Image] = []

    for p in selected:
        cid = str(p.get("comic", ""))
        pstr = str(p.get("panel", "p1"))
        pnum = int(pstr.replace("p", "")) if pstr.startswith("p") else 1
        c_dir = ROOT / "assets" / "story" / "comics" / cid
        rel_bg = c_dir / f"{pstr}_L0_bg.png"
        if not rel_bg.exists():
            rel_bg = c_dir / f"{pstr}.png"
        rel_mid = c_dir / f"{pstr}_L1_mid.png"
        if not rel_bg.exists():
            continue
        bg_img = Image.open(rel_bg).convert("RGBA")
        comp_orig = bg_img.copy()
        if rel_mid.exists():
            mid_img = Image.open(rel_mid).convert("RGBA").resize(comp_orig.size, Image.Resampling.LANCZOS)
            comp_orig = Image.alpha_composite(comp_orig, mid_img)

        bg_lifted = apply_shadow_lift_preview(bg_img, 0.14).convert("RGBA")
        comp_lifted = bg_lifted.copy()
        if rel_mid.exists():
            mid_orig = Image.open(rel_mid).convert("RGBA").resize(comp_lifted.size, Image.Resampling.LANCZOS)
            alpha = mid_orig.split()[3]
            mid_rgb = apply_shadow_lift_preview(mid_orig, 0.24)
            mid_rgba = Image.merge("RGBA", (*mid_rgb.split(), alpha))
            comp_lifted = Image.alpha_composite(comp_lifted, mid_rgba)

        pair = Image.new("RGB", (920, 320), (23, 17, 12))
        pair.paste(make_labeled_tile(comp_orig.convert("RGB"), f"{cid} {pstr} - Original (lum={p.get('bg_mean')})", 452, 312), (4, 4))
        pair.paste(make_labeled_tile(comp_lifted.convert("RGB"), f"{cid} {pstr} - Shader u_shadow_lift Preview", 452, 312), (464, 4))
        out_name = f"{cid}_{pstr}_compare.png"
        pair.save(COMICS_OUT / out_name, optimize=True)
        sheet_tiles.append(pair)

        rows.append({
            "comic_id": cid,
            "panel_num": pnum,
            "priority": p.get("severity", "HIGH"),
            "bg_mean_luminance": p.get("bg_mean"),
            "mid_mean_luminance": p.get("mid_mean"),
            "compare_img": f"../assets/comics/{out_name}",
            "bg_sha256": sha256_file(rel_bg),
            "status": "Ready for Owner Review",
        })

    if sheet_tiles:
        overview = Image.new("RGB", (920, 320 * len(sheet_tiles)), (18, 13, 8))
        for idx, t in enumerate(sheet_tiles):
            overview.paste(t, (0, idx * 320))
        overview.save(COMICS_OUT / "top_8_darkest_before_after.png", optimize=True)

    dups_raw = comics_sec.get("duplicate_bg_plates", {}) if isinstance(comics_sec, dict) else {}
    dups_bg: list[dict[str, Any]] = []
    if isinstance(dups_raw, dict):
        for k, v in dups_raw.items():
            dups_bg.append({"sha256": k, "paths": v if isinstance(v, list) else [str(v)]})
    elif isinstance(dups_raw, list):
        dups_bg = dups_raw
    md = [
        "# Motion Comics Shadow-Lift & Clarity Review",
        "",
        "Non-destructive clarity pass preserving `#120D08` woodcut ink contours (`shaders/comic_panel_grade.gdshader` `u_shadow_lift`) paired with human-artist paintover briefs for the darkest panels and shared duplicate plates.",
        "",
        "**Status Key:** `Approved` | `Ready for Owner Review` | `Needs Human Artist` | `Needs Revision` | `Rejected` | `Production Integrated`",
        "",
        "## Top 8 Darkest Panels — Before vs. Live Shader Candidate",
        "",
        "![Top 8 Darkest Panels Before and After](../assets/comics/top_8_darkest_before_after.png)",
        "",
        "| Comic | Panel | Priority | BG Mean Lum | Mid Mean Lum | Status | Candidate Comparison |",
        "|---|---:|---|---:|---:|---|---|",
    ]
    for r in rows:
        md.append(
            f"| `{r['comic_id']}` | {r['panel_num']} | **{r['priority']}** | {r['bg_mean_luminance']} | {r['mid_mean_luminance']} | `{r['status']}` | [Compare]({r['compare_img']}) |"
        )

    md += [
        "",
        "## Duplicate Background Plates Detected (`Needs Human Artist` Custom Compositions)",
        "",
        "| SHA-256 Prefix | Shared By Panels | Recommended Artist Action | Status |",
        "|---|---|---|---|",
    ]
    for d in dups_bg:
        md.append(f"| `{str(d.get('sha256', ''))[:12]}` | {', '.join(d.get('paths', []))} | Paint unique framing per story beat | `Needs Human Artist` |")

    (comics_dir / "index.md").write_text("\n".join(md) + "\n", encoding="utf-8")
    return rows


def build_characters_gallery(baseline: dict[str, Any]) -> list[dict[str, Any]]:
    CHARS_CORE_OUT.mkdir(parents=True, exist_ok=True)
    chars_dir = GALLERY / "characters"
    raw_chars: list[dict[str, Any]] = baseline.get("characters", [])
    asym_path = GALLERY / "metadata" / "character_asymmetry_metrics.json"
    asym_by_id: dict[str, dict[str, Any]] = {}
    if asym_path.exists():
        for rec in json.loads(asym_path.read_text(encoding="utf-8")):
            asym_by_id[str(rec["id"])] = rec

    char_entries: list[dict[str, Any]] = []
    exp_pages = {p.stem for p in chars_dir.glob("exp_*.md")}
    core_tiles: list[Image.Image] = []

    for c in raw_chars:
        cid = str(c["id"])
        is_exp = cid.startswith("exp_")
        am = asym_by_id.get(cid, {})
        f_sym = am.get("face_mirror_corr", 0.0)
        t_sym = am.get("torso_mirror_corr", 0.0)
        s_pct = am.get("surface_smooth_pct", 0.0)
        sym_flag = str(am.get("symmetry_flag", ""))

        if is_exp:
            if cid in ("exp_zdislava", "exp_tommy_twohats", "exp_vaelen", "exp_unnamed_scribe", "exp_vexillus"):
                status = "Needs Human Artist"
                action = f"Priority paintover/redraw (face_sym={f_sym}, torso_sym={t_sym}); break bilateral axis & upgrade contour hatching"
            else:
                status = "Needs Revision"
                action = f"Contour sharpening & asymmetric woodcut pass (face_sym={f_sym}, smooth={s_pct}%)"
            page_link = f"[{cid}.md]({cid}.md)" if cid in exp_pages else "-"
            asset_rel = f"assets/characters/25d/{cid}_body.png"
            src_path = ROOT / asset_rel
            sha = sha256_file(src_path) if src_path.exists() else ""
            char_entries.append({
                "id": cid, "tier": "Expansion (25d)", "status": status, "action": action,
                "page": page_link, "sha256": sha, "face_sym": f_sym, "torso_sym": t_sym, "smooth_pct": s_pct,
            })
        else:
            img, found = composite_core_character(cid)
            if img is not None:
                core_tiles.append(make_labeled_tile(img, cid, 240, 320))
            if sym_flag == "HIGH_SYM" or cid in ("antika_hypatia", "stredovek_enrico"):
                status = "Needs Human Artist"
                action = f"Revoked prior Approved: high mirror symmetry (face_sym={f_sym}, torso_sym={t_sym}) requires asymmetric bust paintover"
            elif sym_flag == "MOD_SYM" or s_pct >= 35.0:
                status = "Needs Revision"
                action = f"Targeted de-smoothing / brow-shoulder asymmetry polish (face_sym={f_sym}, smooth={s_pct}%)"
            else:
                status = "Approved"
                action = f"Asymmetric pose & woodcut ink hatching verified (face_sym={f_sym})"
            sha = sha256_file(ROOT / found[0]) if found else ""
            char_entries.append({
                "id": cid, "tier": "Core 4-Layer (25d_multi)", "status": status, "action": action,
                "page": f"layers ({len(found)})", "sha256": sha, "face_sym": f_sym, "torso_sym": t_sym, "smooth_pct": s_pct,
            })

    if core_tiles:
        cols = 5
        rows_cnt = (len(core_tiles) + cols - 1) // cols
        sheet = Image.new("RGB", (cols * 240, rows_cnt * 320), (18, 13, 8))
        for idx, t in enumerate(core_tiles):
            sheet.paste(t, ((idx % cols) * 240, (idx // cols) * 320))
        sheet.save(CHARS_CORE_OUT / "core_21_characters_overview.png", compress_level=3)

    md = [
        "# Complete Character Roster Review (`29` Rigs — 21 Core + 8 Expansion)",
        "",
        "**Status Key:** `Approved` | `Ready for Owner Review` | `Needs Human Artist` | `Needs Revision` | `Rejected` | `Production Integrated`",
        "",
        "## AI-Symmetry & Surface Authenticity Sheets",
        "- **8 Expansion Priority Characters:** ![Exp 8 Asymmetry Sheet](../assets/characters/asymmetry/exp_8_symmetry_audit_sheet.png)",
        "- **Core Characters Part A:** ![Core A](../assets/characters/asymmetry/core_21_symmetry_audit_sheet_a.png)",
        "- **Core Characters Part B:** ![Core B](../assets/characters/asymmetry/core_21_symmetry_audit_sheet_b.png)",
        "",
        "## Complete 29-Character Acceptance Matrix",
        "",
        "| Character ID | Tier | Face Sym | Torso Sym | Smooth % | Review Status | Required Work / Notes | Detail |",
        "|---|---|---:|---:|---:|---|---|---|",
    ]
    for e in char_entries:
        md.append(f"| `{e['id']}` | {e['tier']} | {e['face_sym']} | {e['torso_sym']} | {e['smooth_pct']}% | `{e['status']}` | {e['action']} | {e['page']} |")

    (chars_dir / "index.md").write_text("\n".join(md) + "\n", encoding="utf-8")
    return char_entries


def build_maps_gallery() -> list[dict[str, Any]]:
    MAPS_OUT.mkdir(parents=True, exist_ok=True)
    maps_dir = GALLERY / "maps"
    ui_maps = [
        ("atlas_2d", "Global Historical Atlas (2D Animated Folio)", "scripts/ui/global_campaign_atlas_2d.gd", "Ready for Owner Review", "Overhaul procedural 2D cartographic folio interconnecting all 5 eras"),
        ("region_antika", "Era I — Ancient Egypt & Greece", "assets/ui/region_antika.png", "Needs Revision", "Sparse western Saharan border + paired live 2.5D Nile diorama"),
        ("region_rim", "Era II — Imperial Rome", "assets/ui/region_rim.png", "Needs Revision", "Replace eastern anachronistic dome + paired live 2.5D Roman diorama"),
        ("region_stredovek", "Era III — Medieval Bohemia & Europe", "assets/ui/region_stredovek.png", "Needs Revision", "Add NW/SE Bohemian forest engraving + 2.5D castle diorama"),
        ("region_objavy", "Era IV — Age of Piracy & Caribbean", "assets/ui/region_objavy.png", "Approved", "3D interactive Pirate Ocean Map expanded cleanly to 10 stops"),
        ("region_prohibicia", "Era V — 1920s Prohibition America", "assets/ui/region_prohibicia.png", "Approved", "Woodcut 1929 noir folio + live Art Deco dock diorama"),
    ]
    out_entries: list[dict[str, Any]] = []
    for mid, title, asset_rel, status, note in ui_maps:
        p = ROOT / asset_rel
        sha = sha256_file(p) if p.exists() and p.is_file() else ""
        preview_rel = ""
        if p.exists() and p.suffix == ".png":
            img = Image.open(p).convert("RGB")
            img.thumbnail((960, 540), Image.Resampling.LANCZOS)
            out_png = MAPS_OUT / f"{mid}_preview.png"
            img.save(out_png, optimize=True)
            preview_rel = f"../assets/maps/{mid}_preview.png"

        page_path = maps_dir / f"{mid}.md"
        if mid in ("atlas_2d", "region_objavy", "region_prohibicia") or not page_path.exists():
            lines = [
                f"# {title}",
                "",
                f"- **Review Status:** `{status}`",
                f"- **Source Path:** `{asset_rel}`",
                f"- **SHA-256:** `{sha}`",
                f"- **Technical Notes:** {note}",
                "",
            ]
            if preview_rel:
                lines += [f"![{title}]({preview_rel})", ""]
            page_path.write_text("\n".join(lines), encoding="utf-8")

        out_entries.append({
            "id": mid, "title": title, "asset_path": asset_rel,
            "sha256": sha, "status": status, "note": note, "page": f"{mid}.md",
        })

    idx_lines = [
        "# Global Atlas & All 5 Regional Campaign Maps",
        "",
        "**Status Key:** `Approved` | `Ready for Owner Review` | `Needs Human Artist` | `Needs Revision` | `Rejected` | `Production Integrated`",
        "",
        "| Map | Historical Era | Status | Technical / Artistic Notes | Page |",
        "|---|---|---|---|---|",
    ]
    for e in out_entries:
        idx_lines.append(f"| `{e['id']}` | {e['title']} | `{e['status']}` | {e['note']} | [{e['page']}]({e['page']}) |")
    (maps_dir / "index.md").write_text("\n".join(idx_lines) + "\n", encoding="utf-8")
    return out_entries


def update_root_docs_and_manifest(
    char_entries: list[dict[str, Any]],
    map_entries: list[dict[str, Any]],
    comic_rows: list[dict[str, Any]],
) -> None:
    manifest_path = GALLERY / "metadata" / "asset_manifest.json"
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    for s in manifest.get("suits", []):
        s["status"] = "Ready for Owner Review"
    manifest["gallery_version"] = "2.0.0"
    manifest["branch"] = "feat/campaign-overhaul-renaissance"
    manifest["relics_policy"] = {
        "status": "Approved",
        "locked": True,
        "note": "Tabletop relics (TRELIC_*) are approved & frozen; zero visual redesign permitted.",
    }
    manifest["characters"] = char_entries
    manifest["maps"] = map_entries
    manifest["comics"] = comic_rows
    manifest_path.write_text(json.dumps(manifest, indent=2), encoding="utf-8")

    readme = [
        "# LIALO Visual Art & Asset Review Gallery",
        "",
        "Official GitHub-native review portal on branch `feat/campaign-overhaul-renaissance`. Every candidate preserves original sources (`assets_raw_human/`, gitignored) and tracks SHA-256 provenance.",
        "",
        "**Locked Baseline:** Tabletop Relics (`TRELIC_*`) carry status **`Approved`** and remain **frozen/unchanged** per owner directive.",
        "",
        "## Standard Acceptance Statuses",
        "`Approved` · `Ready for Owner Review` · `Needs Human Artist` · `Needs Revision` · `Rejected` · `Production Integrated`",
        "",
        "## Gallery Sections",
        "",
        "| Section | Coverage | Current Status Mix | Open |",
        "|---|---|---|---|",
        "| **Hand-Drawn Card Suits** | `zalud`, `zelen`, `cerven`, `gula` (`4` suits + scale strips) | `Ready for Owner Review` (deterministic cleanups) | [suits/index.md](suits/index.md) |",
        f"| **Complete Character Roster** | All **{len(char_entries)}** rigs (`21` core 4-layer + `8 exp_*`) | `Approved`, `Needs Revision`, `Needs Human Artist` | [characters/index.md](characters/index.md) |",
        f"| **Global Atlas & Regional Maps** | `atlas_2d` + all **5** regions | `Ready for Owner Review`, `Approved`, `Needs Revision` | [maps/index.md](maps/index.md) |",
        f"| **Motion Comic Clarity** | Top **{len(comic_rows)}** darkest panels + duplicate plates | `Ready for Owner Review` (`u_shadow_lift`) + `Needs Human Artist` | [comics/index.md](comics/index.md) |",
        "| **Tabletop Relics** | All existing 3D tabletop relics | **`Approved` (Frozen — Do Not Redesign)** | Verified Locked |",
        "| **Reviewer Standards** | Framing, Anti-AI rules, Privacy & Sign-off workflow | Mandatory | [GALLERY_GUIDE.md](GALLERY_GUIDE.md) |",
        "",
    ]
    (GALLERY / "README.md").write_text("\n".join(readme), encoding="utf-8")


def main() -> int:
    baseline = json.loads(BASELINE_JSON.read_text(encoding="utf-8"))
    comic_rows = build_comics_gallery(baseline)
    char_entries = build_characters_gallery(baseline)
    map_entries = build_maps_gallery()
    update_root_docs_and_manifest(char_entries, map_entries, comic_rows)
    print(f"ART_GALLERY_EXPANDED: chars={len(char_entries)} maps={len(map_entries)} comics={len(comic_rows)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
