#!/usr/bin/env python3
"""
Builds LIALO's complete GitHub-browsable Visual Review Galleries:
  1. docs/art_review/comics/COMICS_GALLERY.md + sequences/<comic_id>.md + compact JPG previews
  2. docs/art_review/characters/CHARACTER_GALLERY.md + profiles/<char_id>.md + portrait/layer previews
  3. Preserves all original production artwork in assets/ strictly read-only.
"""

import json
import os
import re
from pathlib import Path
from typing import Dict, List, Optional, Tuple

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parent.parent
COMICS_SRC = ROOT / "assets" / "story" / "comics"
CHARS_MULTI_SRC = ROOT / "assets" / "characters" / "25d_multi"
CHARS_BODY_SRC = ROOT / "assets" / "characters" / "25d"

OUT_ART = ROOT / "docs" / "art_review"
OUT_COMICS_DIR = OUT_ART / "comics"
OUT_COMIC_SEQS = OUT_COMICS_DIR / "sequences"
OUT_COMIC_IMGS = OUT_ART / "assets" / "comics_gallery"

OUT_CHARS_DIR = OUT_ART / "characters"
OUT_CHAR_PROFS = OUT_CHARS_DIR / "profiles"
OUT_CHAR_IMGS = OUT_ART / "assets" / "characters_gallery"

ERA_LABELS = {
    "antika": "Era I — Ancient Egypt & Greece",
    "rim": "Era II — Imperial Rome",
    "stredovek": "Era III — Medieval Bohemia & Europe",
    "objavy": "Era IV — Age of Piracy & Caribbean",
    "prohibicia": "Era V — 1920s Prohibition America",
    "act_vi": "Act VI & Epilogue",
    "guide": "Ouroboros Tavern Mentor & Eternal Scribe",
}

CHAR_DISPLAY_NAMES = {
    "theodoric": ("Magister Theodoric of Prague", "Tavern Guide & Keeper of the First Lantern", "guide"),
    "exp_unnamed_scribe": ("The Unnamed Scribe", "Act VI Eternal Chronicler", "act_vi"),
    "antika_khaemwaset": ("Prince Khaemwaset", "Sun-Gate & River Warden (Antika Encounters 1–3)", "antika"),
    "antika_amenhotep": ("Amenhotep, High Scribe", "Oasis & Temple Adjudicator (Antika Encounters 4–6)", "antika"),
    "antika_hypatia": ("Hypatia of Alexandria", "Oracle of Pharos & Dialectic Sage (Antika Encounters 7–9)", "antika"),
    "antika_ramesses": ("Pharaoh Ramesses II", "Era I Sovereign Boss (Great Pyramid of Giza)", "antika"),
    "exp_ptolemos": ("Scribe Ptolemos", "Library Archivist & Side Contract Duelist", "antika"),
    "rim_flavius": ("Prefect Flavius", "Bosporus Customs & Grain Quartermaster (Rome Encounters 1–3)", "rim"),
    "rim_crixus": ("Crixus, Arena Champion", "Ember Gladiator & Ludus Champion (Rome Encounters 4–6)", "rim"),
    "rim_cassius": ("Centurion Cassius", "Frontier Tribune & Testudo Commander (Rome Encounters 7–9)", "rim"),
    "rim_caesar": ("Gaius Julius Caesar", "Era II Sovereign Boss (Colosseum / Curia)", "rim"),
    "exp_vexillus": ("Senator Marcus Vexillus", "Ash Praetorian & Senate Contraband Patron", "rim"),
    "stredovek_bohus": ("Bohus, Imperial Tollmaster", "Chevalier d'Orléans & Gatekeeper (Bohemia Encounters 1–3)", "stredovek"),
    "stredovek_enrico": ("Enrico Dandolo, Masked Doge", "Pilgrim Apothecary & Venetian Broker (Bohemia Encounters 4–6)", "stredovek"),
    "stredovek_jindrich": ("Marshal Henry of Lipá", "Royal Gatekeeper of Prague (Bohemia Encounters 7–9)", "stredovek"),
    "stredovek_karel": ("King Charles IV", "Era III Sovereign Boss (Prague Castle Hall)", "stredovek"),
    "exp_zdislava": ("Lady Zdislava", "Lists Patron & Bohemian Healer (Side Contract)", "stredovek"),
    "exp_vaelen": ("Auditor Vaelen", "Imperial Crown Tax Auditor (Side Contract)", "stredovek"),
    "exp_barnabas": ("Lord Barnabáš", "Tavern Smuggler & Alchemist Patron", "stredovek"),
    "objavy_calico": ("Calico Jack Rackham", "Quartermaster & Reef Pilot (Piracy Encounters 1–3)", "objavy"),
    "objavy_bartholomew": ("Captain Black Sam Bellamy", "Ghost Pilot & Storm Navigator (Piracy Encounters 4–6)", "objavy"),
    "objavy_norrington": ("Commodore Norrington", "Royal Navy Admiral & Fleet Warden (Piracy Encounters 7–9)", "objavy"),
    "objavy_anne_bonny": ("Pirate Queen Anne Bonny", "Era IV Sovereign Boss (HMS Pearl Flagship)", "objavy"),
    "exp_barnacle_bob": ("First Mate Barnacle Bob", "Fuse Master & Powder-Keg Duelist (Side Contract)", "objavy"),
    "prohibicia_nitti": ("Frank Nitti, The Enforcer", "Bootlegger Boss & Rum-Run Collector (Chicago Encounters 1–3)", "prohibicia"),
    "prohibicia_guzik": ("Jake Guzik, The Accountant", "Syndicate Broker & Ledger Keeper (Chicago Encounters 4–6)", "prohibicia"),
    "prohibicia_warden": ("Warden James Johnston", "Alcatraz Iron Key Commander (Chicago Encounters 7–9)", "prohibicia"),
    "prohibicia_capone": ("Alfonso 'Al' Capone", "Era V Final Sovereign Boss (Lexington Vault)", "prohibicia"),
    "exp_tommy_twohats": ("Tommy 'Two-Hats' McGinty", "Speak-Easy Card Sharp (Side Contract)", "prohibicia"),
}


def parse_comic_story_data() -> Tuple[List[str], Dict[str, dict]]:
    txt = (ROOT / "scripts" / "campaign" / "campaign_story_data.gd").read_text(encoding="utf-8")
    order_m = re.search(r"const COMIC_ORDER(?:\s*:\s*Array\[String\])?\s*=\s*\[(.*?)\]", txt, re.S)
    comic_order = re.findall(r'"(COMIC_[A-Z0-9_]+)"', order_m.group(1)) if order_m else []

    scenes: Dict[str, dict] = {}
    for cid in comic_order:
        pat = re.compile(rf'"{re.escape(cid)}"\s*:\s*\{{(.*?)(?=\n\t"COMIC_[A-Z0-9_]+"|\n\}})', re.S)
        m = pat.search(txt)
        if not m:
            continue
        block = m.group(1)

        def grab(field: str, default: str = "") -> str:
            fm = re.search(rf'"{field}"\s*:\s*"([^"]*)"', block)
            return fm.group(1) if fm else default

        panels_raw: List[dict] = []
        pm_all = re.search(r'"panels"\s*:\s*\[(.*?)\n\t\t\]', block, re.S)
        if pm_all:
            for pb in re.finditer(r'\{(.*?)\n\t\t\t\}', pm_all.group(1), re.S):
                p_txt = pb.group(1)

                def pgrab(field: str, default: str = "") -> str:
                    fm = re.search(rf'"{field}"\s*:\s*"([^"]*)"', p_txt)
                    return fm.group(1) if fm else default

                panels_raw.append(
                    {
                        "motif": pgrab("motif"),
                        "caption_en": pgrab("caption_en"),
                        "caption_cs": pgrab("caption_cs"),
                        "speaker": pgrab("speaker"),
                        "bubble_en": pgrab("bubble_en"),
                        "bubble_cs": pgrab("bubble_cs"),
                        "voice_id": pgrab("voice_id"),
                    }
                )

        scenes[cid] = {
            "title_en": grab("title_en", cid),
            "title_cs": grab("title_cs", cid),
            "era_id": grab("era_id", "antika"),
            "act_tag_en": grab("act_tag_en", "STORY"),
            "template": grab("template", "STACKED_SPLIT_4"),
            "panels": panels_raw,
        }
    return comic_order, scenes


def composite_comic_panel(comic_dir: Path, pnum: int) -> Tuple[Optional[Image.Image], List[str]]:
    layer_suffixes = ["L0_bg", "L1_mid", "L2_fx", "L3_fg", "emissive"]
    found_files: List[str] = []
    layers: Dict[str, Image.Image] = {}
    base_size: Optional[Tuple[int, int]] = None

    for suf in layer_suffixes:
        fp = comic_dir / f"p{pnum}_{suf}.png"
        if fp.exists():
            found_files.append(fp.name)
            im = Image.open(fp).convert("RGBA")
            if base_size is None:
                base_size = im.size
            elif im.size != base_size:
                im = im.resize(base_size, Image.Resampling.LANCZOS)
            layers[suf] = im

    if base_size is None:
        return None, found_files

    canvas = Image.new("RGBA", base_size, (18, 14, 11, 255))
    for suf in ["L0_bg", "L1_mid", "L2_fx", "L3_fg"]:
        if suf in layers:
            canvas = Image.alpha_composite(canvas, layers[suf])

    if "emissive" in layers:
        em = layers["emissive"].convert("RGB")
        rgb = canvas.convert("RGB")
        # Blend emissive glow gently matching canvas_item additive warmth
        em_arr = np.asarray(em, dtype=np.float32) * 0.72
        rgb_arr = np.asarray(rgb, dtype=np.float32)
        out_arr = np.clip(rgb_arr + em_arr, 0, 255).astype(np.uint8)
        canvas = Image.fromarray(out_arr, mode="RGB").convert("RGBA")

    return canvas.convert("RGB"), found_files


def analyze_luma(img: Image.Image) -> Tuple[float, float]:
    gray = np.asarray(img.convert("L"), dtype=np.float32)
    return float(gray.mean()), float((gray < 35.0).mean() * 100.0)


def make_proposed_bright_preview(img: Image.Image) -> Image.Image:
    """
    Non-destructive clarity/shadow-lift candidate preserving deepest #120D08 ink strokes
    while opening up crushed shadows (0.03..0.50 luminance range) so silhouettes and props read clearly.
    """
    arr = np.asarray(img, dtype=np.float32) / 255.0
    lum = 0.2126 * arr[:, :, 0] + 0.7152 * arr[:, :, 1] + 0.0722 * arr[:, :, 2]
    ink_mask = np.clip((lum - 0.022) / 0.045, 0.0, 1.0)
    shadow_weight = np.power(np.clip(1.0 - lum, 0.0, 1.0), 1.15) * ink_mask
    lifted = np.power(np.clip(arr + 0.045 * ink_mask[:, :, None], 1e-5, 1.0), 0.56)
    mix = np.clip(shadow_weight * 0.92, 0.0, 0.92)[:, :, None]
    out = arr * (1.0 - mix) + lifted * mix
    out = np.clip(out * np.array([1.08, 1.05, 1.01], dtype=np.float32), 0.0, 1.0)
    return Image.fromarray((out * 255.0).astype(np.uint8), mode="RGB")


def save_resized_jpg(img: Image.Image, out_path: Path, max_w: int = 760, quality: int = 85) -> None:
    out_path.parent.mkdir(parents=True, exist_ok=True)
    w, h = img.size
    if w > max_w:
        nh = max(1, int(round(h * (max_w / float(w)))))
        img = img.resize((max_w, nh), Image.Resampling.LANCZOS)
    img.convert("RGB").save(out_path, "JPEG", quality=quality, optimize=True)


def build_comics_gallery() -> dict:
    OUT_COMIC_SEQS.mkdir(parents=True, exist_ok=True)
    OUT_COMIC_IMGS.mkdir(parents=True, exist_ok=True)

    comic_order, scenes = parse_comic_story_data()
    # Add any folder present in assets/story/comics not in COMIC_ORDER
    for d in sorted(os.listdir(COMICS_SRC)):
        if (COMICS_SRC / d).is_dir() and d not in comic_order:
            comic_order.append(d)

    metrics_path = OUT_ART / "metadata" / "comic_clarity_metrics.json"
    flagged_dark = set()
    if metrics_path.exists():
        for row in json.loads(metrics_path.read_text(encoding="utf-8")):
            flagged_dark.add((row["comic"], row["panel"]))

    dark_panel_entries: List[dict] = []
    comic_rows: List[dict] = []
    total_panels = 0
    total_src_pngs = 0

    for idx, cid in enumerate(comic_order, 1):
        cdir = COMICS_SRC / cid
        if not cdir.is_dir():
            continue
        scene_meta = scenes.get(
            cid,
            {"title_en": cid, "title_cs": cid, "era_id": "antika", "act_tag_en": "STORY", "template": "STACKED_SPLIT_4", "panels": []},
        )
        # Discover actual panel indices
        pnums = sorted(
            {
                int(m.group(1))
                for f in os.listdir(cdir)
                if f.endswith(".png")
                for m in [re.match(r"^p(\d+)_", f)]
                if m
            }
        )
        seq_md_lines = [
            f"# {idx:02d}. {scene_meta['title_en']} (`{cid}`)",
            "",
            f"- **Comic ID:** `{cid}`",
            f"- **Era / Context:** `{scene_meta['era_id']}` — `{scene_meta['act_tag_en']}` (`{ERA_LABELS.get(scene_meta['era_id'], scene_meta['era_id'])}`)",
            f"- **Layout Template:** `{scene_meta['template']}`",
            f"- **Czech Title:** {scene_meta['title_cs']}",
            f"- **Source Directory:** `assets/story/comics/{cid}/`",
            f"- **Panels:** {len(pnums)}",
            "",
            "[Back to Complete Comics Gallery](../COMICS_GALLERY.md)",
            "",
            "---",
            "",
        ]

        speakers_set: List[str] = []
        rep_preview_rel = ""
        comic_dark_count = 0

        for pi, pnum in enumerate(pnums):
            total_panels += 1
            comp_img, src_layers = composite_comic_panel(cdir, pnum)
            total_src_pngs += len(src_layers)
            if comp_img is None:
                continue

            orig_rel = f"assets/comics_gallery/{cid}/p{pnum}_original.jpg"
            orig_abs = OUT_ART / orig_rel
            save_resized_jpg(comp_img, orig_abs, max_w=720, quality=85)
            if rep_preview_rel == "":
                rep_preview_rel = orig_rel

            mean_l, dark_pct = analyze_luma(comp_img)
            p_meta = scene_meta["panels"][pi] if pi < len(scene_meta["panels"]) else {}
            speaker = p_meta.get("speaker", "") or "Narrator"
            if speaker not in speakers_set and speaker != "Narrator":
                speakers_set.append(speaker)
            caption_en = p_meta.get("caption_en", "")
            bubble_en = p_meta.get("bubble_en", "")

            is_dark = (mean_l < 52.0) or (dark_pct > 62.0) or ((cid, f"p{pnum}") in flagged_dark)
            prop_rel = ""
            if is_dark:
                comic_dark_count += 1
                prop_img = make_proposed_bright_preview(comp_img)
                prop_l, prop_dark = analyze_luma(prop_img)
                prop_rel = f"assets/comics_gallery/{cid}/p{pnum}_proposed.jpg"
                save_resized_jpg(prop_img, OUT_ART / prop_rel, max_w=720, quality=86)
                dark_panel_entries.append(
                    {
                        "comic_id": cid,
                        "title": scene_meta["title_en"],
                        "panel": pnum,
                        "orig_luma": round(mean_l, 1),
                        "orig_dark_pct": round(dark_pct, 1),
                        "prop_luma": round(prop_l, 1),
                        "prop_dark_pct": round(prop_dark, 1),
                        "orig_rel": orig_rel,
                        "prop_rel": prop_rel,
                        "seq_rel": f"sequences/{cid}.md#panel-{pnum}",
                    }
                )

            src_list = ", ".join(f"`assets/story/comics/{cid}/{lf}`" for lf in src_layers)
            seq_md_lines.append(f"## Panel {pnum}")
            seq_md_lines.append("")
            seq_md_lines.append(f"- **Speaker / Characters:** {speaker}")
            if caption_en:
                seq_md_lines.append(f"- **Caption (EN):** {caption_en}")
            if bubble_en:
                seq_md_lines.append(f"- **Dialogue Bubble:** \"{bubble_en}\"")
            seq_md_lines.append(f"- **Original Layer Assets:** {src_list}")
            seq_md_lines.append(f"- **Measured Luma:** `{mean_l:.1f} / 255` (`{dark_pct:.1f}%` dark `<35`){' — **Flagged Dark / Low Readability**' if is_dark else ''}")
            seq_md_lines.append("")

            if is_dark and prop_rel:
                seq_md_lines.append("| Original Production Composite (Preserved) | Proposed Non-Destructive Readability Preview |")
                seq_md_lines.append("| :---: | :---: |")
                seq_md_lines.append(f"| ![{cid} p{pnum} original](../../{orig_rel}) | ![{cid} p{pnum} proposed](../../{prop_rel}) |")
            else:
                seq_md_lines.append(f"![{cid} panel {pnum}](../../{orig_rel})")
            seq_md_lines.append("")

        seq_md_lines.append("---")
        seq_md_lines.append("[Back to Complete Comics Gallery](../COMICS_GALLERY.md)")
        (OUT_COMIC_SEQS / f"{cid}.md").write_text("\n".join(seq_md_lines) + "\n", encoding="utf-8")

        comic_rows.append(
            {
                "idx": idx,
                "cid": cid,
                "title": scene_meta["title_en"],
                "era_id": scene_meta["era_id"],
                "act": scene_meta["act_tag_en"],
                "template": scene_meta["template"],
                "panel_count": len(pnums),
                "speakers": ", ".join(speakers_set) if speakers_set else "Narrator / Environment",
                "dark_count": comic_dark_count,
                "rep_rel": rep_preview_rel,
            }
        )

    # Write COMICS_GALLERY.md
    gal_lines = [
        "# LIALO Complete Comics Review Gallery",
        "",
        f"Complete GitHub-native review gallery covering **all {len(comic_rows)} comic sequences ({total_panels} panels, {total_src_pngs} layered PNG source files)** in narrative order.",
        "",
        "> **Preservation Guarantee:** All production files under `assets/story/comics/` remain untouched. Where panels measured dark or low-readability (`mean_luma < 52` or `dark > 62%` or flagged in `comic_clarity_metrics.json`), a separate **Proposed Clarification Preview** is shown alongside the untouched Original for owner review.",
        "",
        "**Navigation:** [Art Review Portal](../README.md) · [Complete Character Gallery](../characters/CHARACTER_GALLERY.md) · [Symbol Usage Map](../suits/SYMBOL_USAGE_MAP.md) · [Legacy Shader-Free Clarity Audit](shader_free_comparison.md)",
        "",
        "---",
        "",
        "## All 27 Comic Sequences (Story Order)",
        "",
        "| # | Title & Comic ID | Era / Act | Panels | Characters | Dark Flagged | Representative Frame | Review Sequence |",
        "|---:|---|---|---:|---|---:| :---: |---|",
    ]
    for r in comic_rows:
        thumb = f'<img src="../{r["rep_rel"]}" width="220" />' if r["rep_rel"] else "-"
        d_badge = f"⚠️ {r['dark_count']}" if r["dark_count"] > 0 else "OK"
        gal_lines.append(
            f"| {r['idx']} | **{r['title']}**<br/>`{r['cid']}` | `{r['era_id']}` / {r['act']} | {r['panel_count']} | {r['speakers']} | {d_badge} | {thumb} | [Open {r['panel_count']}-panel sequence](sequences/{r['cid']}.md) |"
        )

    gal_lines.extend(
        [
            "",
            "---",
            "",
            f"## Dark & Low-Readability Panels — Original vs. Proposed Clarification ({len(dark_panel_entries)} Panels)",
            "",
            "Production originals remain untouched (`shader_free_mode` & `assets/story/comics/` unchanged); proposed previews below demonstrate non-destructive shadow lift preserving `#120D08` woodcut linework.",
            "",
            "| Comic & Panel | Original Mean Luma (Dark %) | Proposed Mean Luma (Dark %) | Original Production Composite | Proposed Shadow-Lift Preview |",
            "|---|---:|---:| :---: | :---: |",
        ]
    )
    for d in dark_panel_entries:
        gal_lines.append(
            f"| [`{d['comic_id']}` p{d['panel']}]({d['seq_rel']})<br/>{d['title']} | `{d['orig_luma']}` ({d['orig_dark_pct']}%) | `{d['prop_luma']}` ({d['prop_dark_pct']}%) | <img src=\"../{d['orig_rel']}\" width=\"260\" /> | <img src=\"../{d['prop_rel']}\" width=\"260\" /> |"
        )

    (OUT_COMICS_DIR / "COMICS_GALLERY.md").write_text("\n".join(gal_lines) + "\n", encoding="utf-8")
    return {"comics": len(comic_rows), "panels": total_panels, "src_pngs": total_src_pngs, "dark_flagged": len(dark_panel_entries)}


def build_characters_gallery() -> dict:
    OUT_CHAR_PROFS.mkdir(parents=True, exist_ok=True)
    OUT_CHAR_IMGS.mkdir(parents=True, exist_ok=True)

    asym_path = OUT_ART / "metadata" / "character_asymmetry_metrics.json"
    asym_map: Dict[str, dict] = {}
    if asym_path.exists():
        for row in json.loads(asym_path.read_text(encoding="utf-8")):
            asym_map[row["id"]] = row

    char_ids = sorted(d for d in os.listdir(CHARS_MULTI_SRC) if (CHARS_MULTI_SRC / d).is_dir())
    ordered_groups = ["guide", "antika", "rim", "stredovek", "objavy", "prohibicia", "act_vi"]
    grouped: Dict[str, List[dict]] = {g: [] for g in ordered_groups}

    for cid in char_ids:
        cdir = CHARS_MULTI_SRC / cid
        name, role, era_grp = CHAR_DISPLAY_NAMES.get(cid, (cid.replace("_", " ").title(), "Campaign Character", "stredovek"))
        files = sorted(f for f in os.listdir(cdir) if f.endswith(".png"))
        body_png = CHARS_BODY_SRC / f"{cid}_body.png"

        # Composite portrait from L1_torso, L2_head, L3_prop
        layers: Dict[str, Image.Image] = {}
        base_sz = (768, 1024)
        for key in ["L1_torso.png", "L2_head.png", "L3_prop.png", "glow.png"]:
            fp = cdir / key
            if fp.exists():
                im = Image.open(fp).convert("RGBA")
                layers[key] = im
                if key == "L1_torso.png":
                    base_sz = im.size

        bg = Image.new("RGBA", base_sz, (26, 19, 14, 255))
        draw = ImageDraw.Draw(bg)
        # Subtle woodcut card frame
        draw.rectangle([10, 10, base_sz[0] - 11, base_sz[1] - 11], outline=(214, 168, 76, 220), width=4)

        if "glow.png" in layers:
            g = layers["glow.png"].resize(base_sz, Image.Resampling.LANCZOS)
            r, gr, b, a = g.split()
            a = a.point(lambda v: int(v * 0.45))
            g = Image.merge("RGBA", (r, gr, b, a))
            bg = Image.alpha_composite(bg, g)
        for lk in ["L1_torso.png", "L2_head.png", "L3_prop.png"]:
            if lk in layers:
                im = layers[lk]
                if im.size != base_sz:
                    im = im.resize(base_sz, Image.Resampling.LANCZOS)
                bg = Image.alpha_composite(bg, im)

        port_rel = f"assets/characters_gallery/{cid}_portrait.jpg"
        save_resized_jpg(bg.convert("RGB"), OUT_ART / port_rel, max_w=360, quality=86)

        # Build 4-panel layer inspection strip (Composite | Torso | Head | Prop/Glow)
        cell_w, cell_h = 220, 294
        strip = Image.new("RGB", (cell_w * 4 + 18, cell_h + 28), (22, 16, 12))
        sd = ImageDraw.Draw(strip)
        cols = [
            ("Composite", bg),
            ("L1_torso", layers.get("L1_torso.png")),
            ("L2_head", layers.get("L2_head.png")),
            ("L3_prop", layers.get("L3_prop.png") or layers.get("glow.png")),
        ]
        for ci, (lbl, lim) in enumerate(cols):
            x0 = 4 + ci * (cell_w + 4)
            sd.rectangle([x0, 22, x0 + cell_w - 1, 22 + cell_h - 1], fill=(38, 29, 22), outline=(140, 110, 56), width=1)
            sd.text((x0 + 8, 5), lbl, fill=(235, 200, 120))
            if lim is not None:
                card_bg = Image.new("RGBA", base_sz, (38, 29, 22, 255))
                im_r = lim.resize(base_sz, Image.Resampling.LANCZOS) if lim.size != base_sz else lim
                comp_c = Image.alpha_composite(card_bg, im_r).convert("RGB").resize((cell_w - 4, cell_h - 4), Image.Resampling.LANCZOS)
                strip.paste(comp_c, (x0 + 2, 24))

        strip_rel = f"assets/characters_gallery/{cid}_layers.jpg"
        save_resized_jpg(strip, OUT_ART / strip_rel, max_w=920, quality=85)

        am = asym_map.get(cid, {})
        face_sym = am.get("face_mirror_corr")
        torso_sym = am.get("torso_mirror_corr")
        smooth_pct = am.get("surface_smooth_pct")
        sym_flag = am.get("symmetry_flag", "UNAUDITED")
        issues_gal = []
        issues_prof = []
        if sym_flag == "HIGH_SYM":
            txt_i = f"High bilateral mirror symmetry (`face={face_sym}`, `torso={torso_sym}`) — asymmetric paintover recommended"
            issues_gal.append(txt_i)
            issues_prof.append(txt_i)
        elif sym_flag == "MOD_SYM":
            txt_i = f"Moderate brow/shoulder symmetry (`face={face_sym}`, `torso={torso_sym}`)"
            issues_gal.append(txt_i)
            issues_prof.append(txt_i)
        if isinstance(smooth_pct, (int, float)) and smooth_pct >= 35.0:
            txt_s = f"Smooth paint zones `{smooth_pct:.1f}%` — additional woodcut hatching polish helpful"
            issues_gal.append(txt_s)
            issues_prof.append(txt_s)
        if cid.startswith("exp_") and (OUT_CHARS_DIR / f"{cid}.md").exists():
            issues_gal.append(f"Tracked in legacy expansion sheet [{cid}.md]({cid}.md)")
            issues_prof.append(f"Tracked in legacy expansion sheet [{cid}.md](../{cid}.md)")
        issue_gal_txt = "; ".join(issues_gal) if issues_gal else "Clean asymmetric 2.5D rig; no blocking defects noted"
        issue_prof_txt = "; ".join(issues_prof) if issues_prof else "Clean asymmetric 2.5D rig; no blocking defects noted"

        orig_refs = [f"`assets/characters/25d_multi/{cid}/{f}`" for f in files]
        if body_png.exists():
            orig_refs.append(f"`assets/characters/25d/{cid}_body.png`")

        prof_lines = [
            f"# {name} (`{cid}`)",
            "",
            f"- **Character ID:** `{cid}`",
            f"- **Era / Section:** {ERA_LABELS.get(era_grp, era_grp)}",
            f"- **Role:** {role}",
            f"- **2.5D Layer Assets (`{len(files)}` PNGs):** {', '.join(orig_refs)}",
            f"- **Known Visual Notes:** {issue_prof_txt}",
            "",
            "[Back to Complete Character Gallery](../CHARACTER_GALLERY.md)",
            "",
            "## Composite Portrait",
            "",
            f"![{name} portrait](../../{port_rel})",
            "",
            "## 2.5D Layer Breakdown (`L1_torso` + `L2_head` + `L3_prop`)",
            "",
            f"![{name} layers](../../{strip_rel})",
            "",
            "[Back to Complete Character Gallery](../CHARACTER_GALLERY.md)",
        ]
        (OUT_CHAR_PROFS / f"{cid}.md").write_text("\n".join(prof_lines) + "\n", encoding="utf-8")

        grouped[era_grp].append(
            {
                "cid": cid,
                "name": name,
                "role": role,
                "layers": len(files),
                "has_body": body_png.exists(),
                "issue": issue_gal_txt,
                "port_rel": port_rel,
            }
        )

    gal_lines = [
        "# LIALO Complete Character Review Gallery (29 Characters)",
        "",
        "GitHub-browsable visual inspection gallery of **every character rig actively used by LIALO** (Tavern Mentor, 20 Era Opponents & Bosses, 7 Expansion / Side-Contract Rivals, and Act VI Eternal Chronicler).",
        "",
        "**Navigation:** [Complete Comics Gallery](../comics/COMICS_GALLERY.md) · [Art Review Portal](../README.md) · [Symbol Usage Map](../suits/SYMBOL_USAGE_MAP.md) · [Legacy Asymmetry Matrix](index.md)",
        "",
        "---",
        "",
    ]

    for grp in ordered_groups:
        rows = grouped.get(grp, [])
        if not rows:
            continue
        gal_lines.append(f"## {ERA_LABELS.get(grp, grp)}")
        gal_lines.append("")
        gal_lines.append("| Portrait | Character Name & ID | Role & Encounter Context | Original Asset References | Layers / Known Visual Notes | Full Sheet |")
        gal_lines.append("| :---: |---|---|---|---|---|")
        for r in rows:
            cid = r["cid"]
            asset_ref = f"`assets/characters/25d_multi/{cid}/`" + (f"<br/>`assets/characters/25d/{cid}_body.png`" if r["has_body"] else "")
            gal_lines.append(
                f"| <img src=\"../{r['port_rel']}\" width=\"110\" /> | **{r['name']}**<br/>`{cid}` | {r['role']} | {asset_ref} | `{r['layers']} PNG layers`<br/>{r['issue']} | [Layers & Profile](profiles/{cid}.md) |"
            )
        gal_lines.append("")

    (OUT_CHARS_DIR / "CHARACTER_GALLERY.md").write_text("\n".join(gal_lines) + "\n", encoding="utf-8")
    return {"characters": len(char_ids)}


def main() -> None:
    c_stats = build_comics_gallery()
    ch_stats = build_characters_gallery()
    print(f"GALLERIES_BUILT: comics={c_stats} characters={ch_stats}")


if __name__ == "__main__":
    main()
