#!/usr/bin/env python3
"""LIALO v0.5.0 Visual Renaissance — Production Asset Audit & Contact-Sheet Tool.

Scans all assets under ``assets/``, inspects image geometry/alpha/bottom-span invariants,
maps script/scene references (including dynamic path prefixes), optionally writes a JSON
report (``--json``), and renders 5 checkerboard-backed visual contact sheets
(``--contact-sheets``) for mandatory human/agent visual review.

Usage:
    python tools/v050_asset_audit.py --json out.json --contact-sheets out_dir/
"""

from __future__ import annotations

import argparse
import hashlib
import json
import math
import os
import re
import sys
from collections import defaultdict
from pathlib import Path
from typing import Any

from PIL import Image, ImageDraw, ImageFont

REPO_ROOT = Path(__file__).resolve().parent.parent
ASSETS_DIR = REPO_ROOT / "assets"
CODE_DIRS = [REPO_ROOT / "scripts", REPO_ROOT / "scenes", REPO_ROOT / "shaders"]
EXTRA_SCAN_FILES = [REPO_ROOT / "project.godot", REPO_ROOT / "export_presets.cfg"]

RES_PATH_RE = re.compile(r"res://assets/[A-Za-z0-9_./%-]+")
# Dynamic directory/pattern prefixes referenced by string formatting in scripts
DYNAMIC_PREFIXES = (
    "res://assets/cards/",
    "res://assets/characters/25d/",
    "res://assets/characters/25d_multi/",
    "res://assets/story/",
    "res://assets/relics/",
    "res://assets/audio/",
    "res://assets/maps/",
    "res://assets/map/",
    "res://assets/i18n/",
    "res://assets/vfx/",
    "res://assets/ui/",
)

CARD_SUITS = ("CERVEN", "GULA", "ZELEN", "ZALUD")
CARD_RANKS_KEY = ("7", "H", "K", "E")


def collect_code_references() -> tuple[set[str], list[str]]:
    """Collect exact res://assets/... hits and raw script text blobs for basename matching."""
    exact_refs: set[str] = set()
    blobs: list[str] = []
    scan_paths: list[Path] = []
    for d in CODE_DIRS:
        if d.exists():
            scan_paths.extend(p for p in d.rglob("*") if p.is_file() and p.suffix in {".gd", ".tscn", ".tres", ".gdshader"})
    for f in EXTRA_SCAN_FILES:
        if f.exists():
            scan_paths.append(f)

    for path in scan_paths:
        try:
            text = path.read_text(encoding="utf-8", errors="ignore")
        except OSError:
            continue
        blobs.append(text)
        for m in RES_PATH_RE.findall(text):
            exact_refs.add(m.rstrip("/"))
    return exact_refs, blobs


def classify_reference(rel_posix: str, exact_refs: set[str], combined_blob: str) -> str:
    """Classify asset usage as DIRECT_REF, STEM_OR_DYNAMIC_REF, or UNREFERENCED."""
    res_path = f"res://assets/{rel_posix}"
    if res_path in exact_refs:
        return "DIRECT_REF"

    stem = Path(rel_posix).stem
    parent_name = Path(rel_posix).parent.name

    # Check if dynamic directory pattern + stem (or character folder name) appears in code
    if any(res_path.startswith(pfx) for pfx in DYNAMIC_PREFIXES):
        if rel_posix.startswith("characters/25d_multi/"):
            if f'"{parent_name}"' in combined_blob or f"'{parent_name}'" in combined_blob or parent_name in combined_blob:
                return "STEM_OR_DYNAMIC_REF"
        if rel_posix.startswith("characters/25d/") and stem.endswith("_body"):
            char_id = stem[:-5]
            if char_id in combined_blob:
                return "STEM_OR_DYNAMIC_REF"
        if rel_posix.startswith("audio/sfx_") or rel_posix.startswith("audio/bgm_") or rel_posix.startswith("audio/amb_"):
            short_key = stem.replace("sfx_", "").replace("bgm_", "").replace("amb_", "")
            if stem in combined_blob or short_key in combined_blob:
                return "STEM_OR_DYNAMIC_REF"
        if rel_posix.startswith("cards/") and (stem in combined_blob or any(s in stem for s in ("CERVEN", "KULE", "GULA", "ZELEN", "ZALUD"))):
            return "STEM_OR_DYNAMIC_REF"
        if rel_posix.startswith("ui/icons/") and stem.startswith("icon_") and (stem.replace("icon_", "") in combined_blob or "ui/icons/" in combined_blob):
            return "STEM_OR_DYNAMIC_REF"
        if rel_posix.startswith("ui/charge_tier_") and "charge_tier_" in combined_blob:
            return "STEM_OR_DYNAMIC_REF"
        if rel_posix.startswith("story/"):
            return "STEM_OR_DYNAMIC_REF"
        if stem in combined_blob:
            return "STEM_OR_DYNAMIC_REF"

    if stem in combined_blob:
        return "STEM_OR_DYNAMIC_REF"
    return "UNREFERENCED"


def analyze_image(path: Path, check_bottom_span: bool = False) -> dict[str, Any]:
    """Read image metadata, corner transparency, and optional bottom-row span."""
    info: dict[str, Any] = {}
    try:
        with Image.open(path) as img:
            w, h = img.size
            info["width"] = w
            info["height"] = h
            info["mode"] = img.mode
            has_alpha = img.mode in ("RGBA", "LA") or (img.mode == "P" and "transparency" in img.info)
            info["has_alpha"] = has_alpha
            if has_alpha:
                rgba = img.convert("RGBA")
                px = rgba.load()
                corners = [px[0, 0][3], px[w - 1, 0][3], px[0, h - 1][3], px[w - 1, h - 1][3]]
                info["corner_alphas"] = corners
                info["corners_transparent"] = all(a <= 8 for a in corners)
                if check_bottom_span and h >= 40:
                    y_start = max(0, h - 34)
                    min_x, max_x = w, -1
                    opaque_px = 0
                    for y in range(y_start, h):
                        for x in range(w):
                            if px[x, y][3] > 16:
                                opaque_px += 1
                                if x < min_x:
                                    min_x = x
                                if x > max_x:
                                    max_x = x
                    span = (max_x - min_x + 1) if max_x >= min_x else 0
                    info["bottom_strip_span_px"] = span
                    info["bottom_strip_opaque_px"] = opaque_px
                    info["bottom_wing_flag"] = span > int(w * 0.68)
    except Exception as exc:
        info["image_error"] = str(exc)
    return info


def build_audit() -> dict[str, Any]:
    """Walk assets/ and compile full production metrics."""
    exact_refs, blobs = collect_code_references()
    combined_blob = "\n".join(blobs)

    categories: dict[str, dict[str, Any]] = defaultdict(
        lambda: {"file_count": 0, "total_bytes": 0, "unreferenced": [], "extensions": defaultdict(int)}
    )
    characters_25d: list[dict[str, Any]] = []
    characters_25d_multi: dict[str, dict[str, Any]] = {}
    cards: list[dict[str, Any]] = []
    maps_and_backdrops: list[dict[str, Any]] = []
    relics: list[dict[str, Any]] = []
    ui_and_shop: list[dict[str, Any]] = []
    audio_hashes: dict[str, list[str]] = defaultdict(list)

    all_assets: list[Path] = []
    import_count = 0
    for p in sorted(ASSETS_DIR.rglob("*")):
        if not p.is_file():
            continue
        if p.suffix == ".import":
            import_count += 1
            continue
        all_assets.append(p)

    for p in all_assets:
        rel = p.relative_to(ASSETS_DIR)
        rel_posix = rel.as_posix()
        cat = rel.parts[0] if len(rel.parts) > 1 else "root"
        size_b = p.stat().st_size
        ref_state = classify_reference(rel_posix, exact_refs, combined_blob)

        c = categories[cat]
        c["file_count"] += 1
        c["total_bytes"] += size_b
        c["extensions"][p.suffix.lower() or "(none)"] += 1
        if ref_state == "UNREFERENCED":
            c["unreferenced"].append(rel_posix)

        is_img = p.suffix.lower() in {".png", ".jpg", ".jpeg", ".webp"}

        if rel_posix.startswith("characters/25d/") and is_img:
            meta = analyze_image(p, check_bottom_span=True)
            characters_25d.append({"path": rel_posix, "name": p.name, "bytes": size_b, "ref": ref_state, **meta})
        elif rel_posix.startswith("characters/25d_multi/") and len(rel.parts) == 4 and is_img:
            char_id = rel.parts[2]
            layer_map = characters_25d_multi.setdefault(
                char_id, {"char_id": char_id, "layers": {}, "ref": ref_state, "total_bytes": 0}
            )
            layer_map["total_bytes"] += size_b
            check_bot = p.name == "L1_torso.png"
            layer_map["layers"][p.name] = analyze_image(p, check_bottom_span=check_bot)
            if ref_state != "UNREFERENCED":
                layer_map["ref"] = ref_state
        elif cat == "cards" and is_img:
            meta = analyze_image(p, check_bottom_span=False)
            cards.append({"path": rel_posix, "name": p.name, "bytes": size_b, "ref": ref_state, **meta})
        elif cat in {"maps", "map", "lobby"} and is_img:
            meta = analyze_image(p, check_bottom_span=False)
            maps_and_backdrops.append({"path": rel_posix, "name": p.name, "bytes": size_b, "ref": ref_state, **meta})
        elif cat == "relics" and is_img:
            meta = analyze_image(p, check_bottom_span=False)
            relics.append({"path": rel_posix, "name": p.name, "bytes": size_b, "ref": ref_state, **meta})
        elif cat in {"ui", "shop", "table"} and is_img:
            meta = analyze_image(p, check_bottom_span=False)
            if p.name == "mp_arena_bg.png":
                maps_and_backdrops.append({"path": rel_posix, "name": p.name, "bytes": size_b, "ref": ref_state, **meta})
            ui_and_shop.append({"path": rel_posix, "name": p.name, "bytes": size_b, "ref": ref_state, **meta})
        elif cat == "audio" and p.suffix.lower() in {".wav", ".ogg", ".mp3"}:
            digest = hashlib.sha256(p.read_bytes()).hexdigest()[:16]
            audio_hashes[digest].append(rel_posix)

    dup_audio = [paths for paths in audio_hashes.values() if len(paths) > 1]

    cat_summary = {}
    for k, v in sorted(categories.items()):
        cat_summary[k] = {
            "file_count": v["file_count"],
            "total_mb": round(v["total_bytes"] / (1024 * 1024), 2),
            "extensions": dict(sorted(v["extensions"].items())),
            "unreferenced_count": len(v["unreferenced"]),
            "unreferenced_sample": v["unreferenced"][:25],
        }

    return {
        "total_non_import_files": len(all_assets),
        "total_import_sidecars": import_count,
        "total_asset_mb": round(sum(p.stat().st_size for p in all_assets) / (1024 * 1024), 2),
        "categories": cat_summary,
        "characters_25d_count": len(characters_25d),
        "characters_25d_wing_flags": [c["name"] for c in characters_25d if c.get("bottom_wing_flag")],
        "characters_25d_bad_dims": [
            c["name"] for c in characters_25d if (c.get("width"), c.get("height")) != (768, 1024)
        ],
        "characters_25d": characters_25d,
        "characters_25d_multi_count": len(characters_25d_multi),
        "characters_25d_multi_incomplete": [
            cid
            for cid, d in sorted(characters_25d_multi.items())
            if not {"L1_torso.png", "L2_head.png", "L3_prop.png", "glow.png"}.issubset(d["layers"].keys())
        ],
        "characters_25d_multi": list(sorted(characters_25d_multi.values(), key=lambda x: x["char_id"])),
        "cards_count": len(cards),
        "cards_bad_dims": [c["name"] for c in cards if (c.get("width"), c.get("height")) != (540, 810)],
        "cards": cards,
        "maps_and_backdrops": maps_and_backdrops,
        "relics_count": len(relics),
        "relics": relics,
        "ui_and_shop_count": len(ui_and_shop),
        "ui_and_shop": ui_and_shop,
        "audio_duplicate_sha256_groups": len(dup_audio),
        "audio_duplicate_groups_sample": dup_audio[:10],
    }


def make_checkerboard(w: int, h: int, tile: int = 12) -> Image.Image:
    """Create a subtle dark/light checkerboard so PNG alpha fringes and wings pop out."""
    bg = Image.new("RGB", (w, h), (38, 32, 28))
    draw = ImageDraw.Draw(bg)
    c2 = (62, 54, 46)
    for y in range(0, h, tile):
        for x in range(0, w, tile):
            if ((x // tile) + (y // tile)) % 2 == 1:
                draw.rectangle([x, y, min(x + tile - 1, w - 1), min(y + tile - 1, h - 1)], fill=c2)
    return bg


def load_font(size: int = 13) -> ImageFont.ImageFont | ImageFont.FreeTypeFont:
    for cand in ("C:/Windows/Fonts/consola.ttf", "C:/Windows/Fonts/arial.ttf"):
        if os.path.exists(cand):
            try:
                return ImageFont.truetype(cand, size)
            except OSError:
                pass
    return ImageFont.load_default()


def render_contact_sheet(
    items: list[tuple[Path, str, bool]],
    out_path: Path,
    title: str,
    cols: int,
    cell_w: int,
    cell_h: int,
) -> None:
    """Render labelled visual contact sheet with checkerboard transparency."""
    if not items:
        return
    pad = 12
    label_h = 34
    header_h = 44
    rows = math.ceil(len(items) / cols)
    sheet_w = pad + cols * (cell_w + pad)
    sheet_h = header_h + pad + rows * (cell_h + label_h + pad)

    canvas = Image.new("RGB", (sheet_w, sheet_h), (23, 17, 12))
    draw = ImageDraw.Draw(canvas)
    title_font = load_font(20)
    lbl_font = load_font(12)

    draw.text((pad, 10), f"{title} ({len(items)} items)", fill=(214, 168, 76), font=title_font)

    for idx, (img_path, label, warn) in enumerate(items):
        r = idx // cols
        c = idx % cols
        x0 = pad + c * (cell_w + pad)
        y0 = header_h + pad + r * (cell_h + label_h + pad)

        border_col = (220, 75, 65) if warn else (95, 72, 46)
        draw.rectangle([x0 - 2, y0 - 2, x0 + cell_w + 1, y0 + cell_h + label_h + 1], outline=border_col, width=2)

        tile_bg = make_checkerboard(cell_w, cell_h, tile=10)
        try:
            with Image.open(img_path) as im:
                im_rgba = im.convert("RGBA")
                im_rgba.thumbnail((cell_w, cell_h), Image.Resampling.LANCZOS)
                tw, th = im_rgba.size
                ox = (cell_w - tw) // 2
                oy = (cell_h - th) // 2
                tile_bg.paste(im_rgba, (ox, oy), im_rgba)
        except Exception:
            pass

        canvas.paste(tile_bg, (x0, y0))
        lbl_col = (255, 130, 110) if warn else (240, 228, 203)
        draw.text((x0 + 4, y0 + cell_h + 3), label[:34], fill=lbl_col, font=lbl_font)
        if len(label) > 34:
            draw.text((x0 + 4, y0 + cell_h + 17), label[34:68], fill=lbl_col, font=lbl_font)

    out_path.parent.mkdir(parents=True, exist_ok=True)
    canvas.save(out_path, "JPEG", quality=90)


def generate_contact_sheets(audit: dict[str, Any], out_dir: Path) -> list[str]:
    """Create the 5 standardized v0.5.0 Phase 0 inspection contact sheets."""
    out_dir.mkdir(parents=True, exist_ok=True)
    written: list[str] = []

    # Sheet 1: All 29 2.5D multi-layer character rigs (composite L1_torso + L2_head + L3_prop)
    char_items: list[tuple[Path, str, bool]] = []
    # Keep helper list of composited images in memory so we can inspect full rigs
    comp_dir = out_dir / "_tmp_char_comp"
    comp_dir.mkdir(parents=True, exist_ok=True)
    for m in sorted(audit["characters_25d_multi"], key=lambda x: x["char_id"]):
        cid = m["char_id"]
        l1_path = ASSETS_DIR / "characters" / "25d_multi" / cid / "L1_torso.png"
        l2_path = ASSETS_DIR / "characters" / "25d_multi" / cid / "L2_head.png"
        l3_path = ASSETS_DIR / "characters" / "25d_multi" / cid / "L3_prop.png"
        l1_meta = m["layers"].get("L1_torso.png", {})
        span = l1_meta.get("bottom_strip_span_px", -1)
        warn = bool(l1_meta.get("bottom_wing_flag", False))
        comp_path = comp_dir / f"{cid}.png"
        try:
            with Image.open(l1_path) as base_im:
                comp = base_im.convert("RGBA")
                for lp in (l2_path, l3_path):
                    if lp.exists():
                        with Image.open(lp) as ov:
                            ov_rgba = ov.convert("RGBA")
                            if ov_rgba.size != comp.size:
                                ov_rgba = ov_rgba.resize(comp.size, Image.Resampling.LANCZOS)
                            comp.alpha_composite(ov_rgba)
                comp.save(comp_path, "PNG")
        except Exception:
            comp_path = l1_path
        has_25d = any(c["name"] == f"{cid}_body.png" for c in audit["characters_25d"])
        tag = f"{cid} | {l1_meta.get('width')}x{l1_meta.get('height')} bot={span}px"
        if not has_25d:
            tag += " [MULTI]"
        if warn:
            tag += " [WING]"
        char_items.append((comp_path, tag, warn))
    p1 = out_dir / "sheet_01_characters_29.jpg"
    render_contact_sheet(char_items, p1, "Sheet 01 — All 29 2.5D Character Rigs (Composited)", cols=6, cell_w=210, cell_h=280)
    written.append(str(p1))

    # Sheet 2: Power Cards (20 SPEC_*.png)
    power_items: list[tuple[Path, str, bool]] = []
    for c in sorted(audit["cards"], key=lambda x: x["name"]):
        if c["name"].startswith("SPEC_"):
            warn = (c.get("width"), c.get("height")) != (540, 810)
            tag = f"{c['name'].replace('.png', '')} | {c.get('width')}x{c.get('height')} {c['mode']}"
            power_items.append((ASSETS_DIR / c["path"], tag, warn))
    p2 = out_dir / "sheet_02_power_cards_20.jpg"
    render_contact_sheet(power_items, p2, "Sheet 02 — Power Cards", cols=5, cell_w=200, cell_h=300)
    written.append(str(p2))

    # Sheet 3: Core Suit Key Cards (7, H, K, E x 4 suits = 16)
    suit_items: list[tuple[Path, str, bool]] = []
    card_lookup = {c["name"]: c for c in audit["cards"]}
    for suit in CARD_SUITS:
        for rank in CARD_RANKS_KEY:
            fname = f"{suit}_{rank}.png"
            if fname in card_lookup:
                c = card_lookup[fname]
                suit_items.append(
                    (ASSETS_DIR / c["path"], f"{fname.replace('.png', '')} | {c.get('width')}x{c.get('height')}", False)
                )
    p3 = out_dir / "sheet_03_suit_cards_16.jpg"
    render_contact_sheet(suit_items, p3, "Sheet 03 — Core Suit Key Cards (7/H/K/E x 4)", cols=4, cell_w=210, cell_h=315)
    written.append(str(p3))

    # Sheet 4: Maps, World Map & Tavern/Lobby Backdrops
    map_items: list[tuple[Path, str, bool]] = []
    for m in sorted(audit["maps_and_backdrops"], key=lambda x: x["path"]):
        warn = m["ref"] == "UNREFERENCED"
        tag = f"{m['path']} | {m.get('width')}x{m.get('height')} ({m['ref']})"
        map_items.append((ASSETS_DIR / m["path"], tag, warn))
    p4 = out_dir / "sheet_04_maps_and_backdrops.jpg"
    render_contact_sheet(map_items, p4, "Sheet 04 — Maps & Backdrops", cols=4, cell_w=310, cell_h=175)
    written.append(str(p4))

    # Sheet 5: Relics + Selected Shop & Table/UI Visuals
    relic_items: list[tuple[Path, str, bool]] = []
    for r in sorted(audit["relics"], key=lambda x: x["name"]):
        relic_items.append(
            (ASSETS_DIR / r["path"], f"{r['name'].replace('.png', '')} | {r.get('width')}x{r.get('height')}", False)
        )
    for u in sorted(audit["ui_and_shop"], key=lambda x: x["path"]):
        if u["path"].startswith("shop/") or u["path"].startswith("table/card_back"):
            relic_items.append(
                (ASSETS_DIR / u["path"], f"{u['path']} | {u.get('width')}x{u.get('height')}", False)
            )
    p5 = out_dir / "sheet_05_relics_and_ui.jpg"
    render_contact_sheet(relic_items, p5, "Sheet 05 — Relics, Shop & Card Backs", cols=6, cell_w=175, cell_h=175)
    written.append(str(p5))

    return written


def main() -> int:
    parser = argparse.ArgumentParser(description="LIALO v0.5.0 Production Asset Audit")
    parser.add_argument("--json", type=Path, help="Output JSON summary path")
    parser.add_argument("--contact-sheets", type=Path, help="Directory to write 5 inspection contact sheets")
    args = parser.parse_args()

    audit = build_audit()

    if args.json:
        args.json.parent.mkdir(parents=True, exist_ok=True)
        args.json.write_text(json.dumps(audit, indent=2), encoding="utf-8")

    sheets: list[str] = []
    if args.contact_sheets:
        sheets = generate_contact_sheets(audit, args.contact_sheets)

    print("=== LIALO v0.5.0 ASSET AUDIT SUMMARY ===")
    print(f"Non-import asset files: {audit['total_non_import_files']} ({audit['total_asset_mb']} MB)")
    print(f"Import sidecars: {audit['total_import_sidecars']}")
    print(f"2.5D character PNGs: {audit['characters_25d_count']} | wing_flags={audit['characters_25d_wing_flags']} | bad_dims={audit['characters_25d_bad_dims']}")
    print(f"2.5D multi-layer dirs: {audit['characters_25d_multi_count']} | incomplete={audit['characters_25d_multi_incomplete']}")
    print(f"Cards: {audit['cards_count']} | bad_dims={audit['cards_bad_dims']}")
    print(f"Relics: {audit['relics_count']} | Audio SHA-256 duplicate groups: {audit['audio_duplicate_sha256_groups']}")
    if sheets:
        print("Generated contact sheets:")
        for s in sheets:
            print(f"  - {s}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
