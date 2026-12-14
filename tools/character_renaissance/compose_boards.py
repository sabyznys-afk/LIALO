"""
LIALO Character Renaissance — Visual Review Sheet Composer (PIL)

Composites labeled studio comparison boards, character sheets,
Original 2.5D vs New 3D side-by-side boards, animation strips, and
in-game battle-table comparisons in LIALO's Dark Walnut & Antique Gold palette.
"""
from __future__ import annotations

import pathlib
import sys
from typing import List, Optional, Tuple

from PIL import Image, ImageDraw, ImageFont

ROOT = pathlib.Path(r"D:\downpour-godot")
DOCS_DIR = ROOT / "docs" / "character_renaissance"

BG_WALNUT = (18, 13, 10)
PANEL_BG = (28, 21, 16)
GOLD = (214, 168, 76)
GOLD_BRIGHT = (255, 224, 118)
IVORY = (240, 228, 203)
MUTED = (175, 162, 140)
TEAL = (68, 216, 198)


def _font(size: int) -> ImageFont.ImageFont:
    for p in (
        r"C:\Windows\Fonts\georgia.ttf",
        r"C:\Windows\Fonts\georgiab.ttf",
        r"C:\Windows\Fonts\times.ttf",
        r"C:\Windows\Fonts\arial.ttf",
    ):
        if pathlib.Path(p).exists():
            try:
                return ImageFont.truetype(p, size)
            except Exception:
                pass
    return ImageFont.load_default()


def _fit_contain(img: Image.Image, target_w: int, target_h: int, bg: Tuple[int, int, int] = PANEL_BG) -> Image.Image:
    canvas = Image.new("RGB", (target_w, target_h), bg)
    if img.mode == "RGBA":
        # Composite onto dark walnut/parchment neutral
        bg_rgba = Image.new("RGBA", img.size, (*bg, 255))
        img = Image.alpha_composite(bg_rgba, img).convert("RGB")
    else:
        img = img.convert("RGB")
    scale = min(target_w / img.width, target_h / img.height)
    nw = max(1, int(round(img.width * scale)))
    nh = max(1, int(round(img.height * scale)))
    resized = img.resize((nw, nh), Image.Resampling.LANCZOS)
    ox = (target_w - nw) // 2
    oy = (target_h - nh) // 2
    canvas.paste(resized, (ox, oy))
    return canvas


def compose_direction_comparisons() -> None:
    out_dir = DOCS_DIR / "01_direction_comparison"
    raw_dir = out_dir / "raw"
    f_title = _font(30)
    f_sub = _font(19)
    f_lbl = _font(17)
    f_small = _font(14)

    options = [
        ("A", "OPTION A — PREMIUM STYLIZED 3D", "Smooth sculpted PBR, warm studio lighting, zero ink hatching"),
        ("B", "OPTION B — SCULPTURAL / FACETED 3D", "Chiseled planar geometry, faceted shadows, matte gouache"),
        ("C", "OPTION C — 3D WOODCUT RENAISSANCE [WIN]", "Sculpted form + baked AO hatching + ink contour + 2700K candlelight"),
    ]

    for char_key, char_title in (("theodoric", "MAGISTER THEODORIC (theodoric)"), ("capone", "AL CAPONE (prohibicia_capone)")):
        col_w, cell_h = 560, 340
        pad = 24
        top_h = 84
        total_w = pad * 4 + col_w * 3
        total_h = top_h + pad + (cell_h * 2 + 78) + pad

        board = Image.new("RGB", (total_w, total_h), BG_WALNUT)
        draw = ImageDraw.Draw(board)
        draw.text((pad, 18), f"LIALO CHARACTER RENAISSANCE — {char_title}", fill=GOLD_BRIGHT, font=f_title)
        draw.text((pad, 54), "Three Art-Direction Explorations (Real 3D Blender Cycles Renders: 3/4 Hero + Front)", fill=MUTED, font=f_sub)

        for idx, (opt_code, opt_head, opt_desc) in enumerate(options):
            x0 = pad + idx * (col_w + pad)
            y0 = top_h + pad
            border_col = TEAL if opt_code == "C" else GOLD
            bw = 3 if opt_code == "C" else 1
            draw.rectangle([x0 - 2, y0 - 2, x0 + col_w + 2, y0 + cell_h * 2 + 72], outline=border_col, width=bw, fill=PANEL_BG)
            draw.text((x0 + 12, y0 + 10), opt_head, fill=GOLD_BRIGHT if opt_code == "C" else IVORY, font=f_lbl)
            draw.text((x0 + 12, y0 + 34), opt_desc, fill=MUTED, font=f_small)

            p_3q = raw_dir / f"{char_key}_{opt_code}_3q.png"
            p_fr = raw_dir / f"{char_key}_{opt_code}_front.png"
            if p_3q.exists():
                im = _fit_contain(Image.open(p_3q), col_w - 16, cell_h - 8)
                board.paste(im, (x0 + 8, y0 + 62))
                draw.text((x0 + 16, y0 + 68), "3/4 VIEW", fill=GOLD, font=f_small)
            if p_fr.exists():
                im = _fit_contain(Image.open(p_fr), col_w - 16, cell_h - 8)
                board.paste(im, (x0 + 8, y0 + 62 + cell_h))
                draw.text((x0 + 16, y0 + 68 + cell_h), "FRONT VIEW", fill=GOLD, font=f_small)

        out_path = out_dir / f"direction_comparison_{char_key}.png"
        board.save(out_path)
        print(f"Saved {out_path}")

    # Combined 6-panel executive comparison board (3/4 Hero shots side-by-side)
    cw, ch = 460, 540
    pad = 20
    top_h = 84
    bw_tot = pad * 4 + cw * 3
    bh_tot = top_h + pad * 3 + (ch + 58) * 2
    comb = Image.new("RGB", (bw_tot, bh_tot), BG_WALNUT)
    cd = ImageDraw.Draw(comb)
    cd.text((pad, 18), "LIALO CHARACTER RENAISSANCE — ART DIRECTION MATRIX (OPTIONS A vs B vs C)", fill=GOLD_BRIGHT, font=f_title)
    cd.text((pad, 54), "Production Benchmark Evaluation: Theodoric & Al Capone", fill=MUTED, font=f_sub)

    for row_i, (char_key, c_lbl) in enumerate((("theodoric", "THEODORIC"), ("capone", "AL CAPONE"))):
        for col_i, (opt_code, opt_head, _) in enumerate(options):
            x0 = pad + col_i * (cw + pad)
            y0 = top_h + pad + row_i * (ch + 58 + pad)
            border_col = TEAL if opt_code == "C" else GOLD
            cd.rectangle([x0 - 2, y0 - 2, x0 + cw + 2, y0 + ch + 52], outline=border_col, width=3 if opt_code == "C" else 1, fill=PANEL_BG)
            cd.text((x0 + 10, y0 + 8), f"{c_lbl} — {opt_head}", fill=GOLD_BRIGHT if opt_code == "C" else IVORY, font=f_small)
            p_3q = raw_dir / f"{char_key}_{opt_code}_3q.png"
            if p_3q.exists():
                comb.paste(_fit_contain(Image.open(p_3q), cw - 12, ch), (x0 + 6, y0 + 42))
    comb_path = out_dir / "direction_comparison_board.png"
    comb.save(comb_path)
    print(f"Saved {comb_path}")


def compose_character_sheets_and_comparisons() -> None:
    f_title = _font(28)
    f_sub = _font(18)
    f_lbl = _font(16)
    f_small = _font(14)

    raw_sheet = DOCS_DIR / "02_character_sheets" / "raw"
    raw_turn = DOCS_DIR / "04_turntables_and_animations" / "raw"
    out_sheets = DOCS_DIR / "02_character_sheets"
    out_sbs = DOCS_DIR / "03_side_by_side_comparisons"
    out_anim = DOCS_DIR / "04_turntables_and_animations"

    orig_paths = {
        "theodoric": ROOT / "assets" / "story" / "sheets" / "theodoric_25d_body.png",
        "capone": ROOT / "assets" / "characters" / "25d" / "prohibicia_capone_body.png",
    }
    titles = {
        "theodoric": "MAGISTER THEODORIC (theodoric) — 3D WOODCUT RENAISSANCE",
        "capone": "AL CAPONE (prohibicia_capone) — 3D WOODCUT RENAISSANCE",
    }

    for char_key in ("theodoric", "capone"):
        # 1. Character Sheet (Front, 3/4, Side, Back, Face Close-up, Wireframe) -> 3x2 grid
        cw, ch = 500, 560
        pad = 20
        top_h = 84
        board = Image.new("RGB", (pad * 4 + cw * 3, top_h + pad * 3 + (ch + 38) * 2), BG_WALNUT)
        d = ImageDraw.Draw(board)
        d.text((pad, 16), f"CHARACTER SHEET — {titles[char_key]}", fill=GOLD_BRIGHT, font=f_title)
        d.text((pad, 52), "Blender 5.3 Cycles Reference (Multi-View, Face Close-Up & Topology Wireframe)", fill=MUTED, font=f_sub)

        views = [
            ("front", "FRONT VIEW"),
            ("3q", "THREE-QUARTER HERO"),
            ("side", "SIDE PROFILE"),
            ("back", "BACK VIEW"),
            ("closeup", "FACE & EYE CLOSE-UP"),
            ("wireframe", "CLEAN TOPOLOGY WIREFRAME"),
        ]
        for idx, (v_id, v_lbl) in enumerate(views):
            r, c = divmod(idx, 3)
            x0 = pad + c * (cw + pad)
            y0 = top_h + pad + r * (ch + 38 + pad)
            d.rectangle([x0 - 2, y0 - 2, x0 + cw + 2, y0 + ch + 34], outline=GOLD, width=1, fill=PANEL_BG)
            d.text((x0 + 10, y0 + 6), v_lbl, fill=GOLD_BRIGHT, font=f_lbl)
            vp = raw_sheet / f"{char_key}_{v_id}.png"
            if vp.exists():
                board.paste(_fit_contain(Image.open(vp), cw - 8, ch - 4), (x0 + 4, y0 + 30))

        sheet_out = out_sheets / f"{char_key}_character_sheet.png"
        board.save(sheet_out)
        print(f"Saved {sheet_out}")

        # 2. Original 2.5D vs New 3D Side-by-Side
        sw, sh = 660, 740
        sbs = Image.new("RGB", (pad * 3 + sw * 2, top_h + pad * 2 + sh + 46), BG_WALNUT)
        sd = ImageDraw.Draw(sbs)
        sd.text((pad, 16), f"ORIGINAL 2.5D vs NEW 3D — {titles[char_key]}", fill=GOLD_BRIGHT, font=f_title)
        sd.text((pad, 52), "Direct Quality Benchmark: Existing LIALO 2.5D Cutout vs Handcrafted 3D Woodcut Renaissance Prototype", fill=MUTED, font=f_sub)

        cards = [
            (orig_paths[char_key], "ORIGINAL 2.5D CUTOUT (EXISTING PRODUCTION)", GOLD),
            (raw_sheet / f"{char_key}_3q.png", "NEW 3D PROTOTYPE (OPTION C — HANDCRAFTED)", TEAL),
        ]
        for ci, (im_p, lbl, bcol) in enumerate(cards):
            x0 = pad + ci * (sw + pad)
            y0 = top_h + pad
            sd.rectangle([x0 - 2, y0 - 2, x0 + sw + 2, y0 + sh + 40], outline=bcol, width=2 if ci == 1 else 1, fill=PANEL_BG)
            sd.text((x0 + 12, y0 + 8), lbl, fill=GOLD_BRIGHT if ci == 1 else IVORY, font=f_lbl)
            if im_p.exists():
                sbs.paste(_fit_contain(Image.open(im_p), sw - 12, sh - 8), (x0 + 6, y0 + 36))
        sbs_out = out_sbs / f"{char_key}_original_vs_3d.png"
        sbs.save(sbs_out)
        print(f"Saved {sbs_out}")

        # 3. Multiview Sheet (Front, 3/4, Side, Close-Up)
        mw, mh = 430, 520
        mv = Image.new("RGB", (pad * 5 + mw * 4, top_h + pad * 2 + mh + 40), BG_WALNUT)
        md = ImageDraw.Draw(mv)
        md.text((pad, 16), f"MULTI-VIEW TURNAROUND — {titles[char_key]}", fill=GOLD_BRIGHT, font=f_title)
        md.text((pad, 52), "Front, 3/4 Hero, Side Profile, and Facial Anatomy Close-Up", fill=MUTED, font=f_sub)
        for ci, (v_id, lbl) in enumerate(views[:3] + [views[4]]):
            x0 = pad + ci * (mw + pad)
            y0 = top_h + pad
            md.rectangle([x0 - 2, y0 - 2, x0 + mw + 2, y0 + mh + 34], outline=GOLD, width=1, fill=PANEL_BG)
            md.text((x0 + 10, y0 + 8), lbl, fill=GOLD_BRIGHT, font=f_small)
            vp = raw_sheet / f"{char_key}_{v_id}.png"
            if vp.exists():
                mv.paste(_fit_contain(Image.open(vp), mw - 8, mh - 6), (x0 + 4, y0 + 30))
        mv_out = out_sbs / f"{char_key}_multiview_sheet.png"
        mv.save(mv_out)
        print(f"Saved {mv_out}")

        # 4. Animation Keyframe Strip (6 poses)
        aw, ah = 360, 420
        strip = Image.new("RGB", (pad * 7 + aw * 6, top_h + pad * 2 + ah + 38), BG_WALNUT)
        ad = ImageDraw.Draw(strip)
        ad.text((pad, 16), f"ANIMATION KEYFRAMES — {titles[char_key]}", fill=GOLD_BRIGHT, font=f_title)
        ad.text((pad, 52), "Skeletal + Facial Shape-Key Performances (Idle, Thinking, Attack, Hit Recoil, Victory, Defeat)", fill=MUTED, font=f_sub)
        poses = [
            (0, "idle", "IDLE"),
            (1, "thinking", "THINKING"),
            (2, "attack_dramatic", "ATTACK"),
            (3, "hit_reaction", "HIT RECOIL"),
            (4, "victory", "VICTORY"),
            (5, "defeat", "DEFEAT"),
        ]
        for idx, tr_name, lbl in poses:
            x0 = pad + idx * (aw + pad)
            y0 = top_h + pad
            ad.rectangle([x0 - 2, y0 - 2, x0 + aw + 2, y0 + ah + 34], outline=GOLD, width=1, fill=PANEL_BG)
            ad.text((x0 + 10, y0 + 8), lbl, fill=GOLD_BRIGHT, font=f_small)
            pp = raw_turn / f"{char_key}_strip" / f"pose_{idx}_{tr_name}.png"
            if pp.exists():
                strip.paste(_fit_contain(Image.open(pp), aw - 8, ah - 6), (x0 + 4, y0 + 30))
        strip_out = out_anim / f"{char_key}_anim_strip.png"
        strip.save(strip_out)
        print(f"Saved {strip_out}")


def compose_ingame_comparisons() -> None:
    f_title = _font(28)
    f_sub = _font(18)
    f_lbl = _font(15)
    f_small = _font(14)

    out_dir = DOCS_DIR / "05_ingame_battle_table"
    raw_dir = out_dir / "raw"
    pad = 18
    top_h = 84

    # Optional f091382 baseline screenshots (captured prior to detail & scale pass)
    baseline_dir = pathlib.Path(r"C:\Users\arnos\.gemini\antigravity\brain\7c696cd8-1af2-4277-8b91-6da3644ee79e\scratch\f091382_baseline")

    for char_key, c_title in (("theodoric", "THEODORIC (Tutorial / Practice Duel)"), ("capone", "AL CAPONE (Era V Final Boss)")):
        has_base = (baseline_dir / f"{char_key}_new3d_1920.png").exists()
        if has_base:
            cw, ch = 580, 326
            cols = 3
            board = Image.new("RGB", (pad * 4 + cw * 3, top_h + pad * 3 + (ch + 36) * 2), BG_WALNUT)
            d = ImageDraw.Draw(board)
            d.text((pad, 16), f"BEFORE vs AFTER (OPENGL 3.3 BATTLE TABLE) — {c_title}", fill=GOLD_BRIGHT, font=f_title)
            d.text((pad, 52), "Original 2.5D vs Option C Baseline (f091382) vs Enriched & Scaled Option C Final (1920x1080 & 1366x768)", fill=MUTED, font=f_sub)
            panels = [
                (raw_dir / f"{char_key}_orig_1920.png", "ORIGINAL 2.5D — 1920x1080", GOLD, False),
                (baseline_dir / f"{char_key}_new3d_1920.png", "BASELINE OPTION C (f091382) — 1920x1080", GOLD, False),
                (raw_dir / f"{char_key}_new3d_1920.png", "FINAL OPTION C (+DETAIL & SCALE) — 1920x1080", TEAL, True),
                (raw_dir / f"{char_key}_orig_1366.png", "ORIGINAL 2.5D — 1366x768", GOLD, False),
                (baseline_dir / f"{char_key}_new3d_1366.png", "BASELINE OPTION C (f091382) — 1366x768", GOLD, False),
                (raw_dir / f"{char_key}_new3d_1366.png", "FINAL OPTION C (+DETAIL & SCALE) — 1366x768", TEAL, True),
            ]
        else:
            cw, ch = 840, 472
            cols = 2
            board = Image.new("RGB", (pad * 3 + cw * 2, top_h + pad * 3 + (ch + 38) * 2), BG_WALNUT)
            d = ImageDraw.Draw(board)
            d.text((pad, 16), f"LIVE GODOT 4.7.2 OPENGL 3.3 BATTLE TABLE — {c_title}", fill=GOLD_BRIGHT, font=f_title)
            d.text((pad, 52), "Original 2.5D Rig vs New 3D Woodcut Renaissance Prototype (1920x1080 & 1366x768)", fill=MUTED, font=f_sub)
            panels = [
                (raw_dir / f"{char_key}_orig_1920.png", "ORIGINAL 2.5D — 1920x1080", GOLD, False),
                (raw_dir / f"{char_key}_new3d_1920.png", "FINAL OPTION C (+DETAIL & SCALE) — 1920x1080", TEAL, True),
                (raw_dir / f"{char_key}_orig_1366.png", "ORIGINAL 2.5D — 1366x768", GOLD, False),
                (raw_dir / f"{char_key}_new3d_1366.png", "FINAL OPTION C (+DETAIL & SCALE) — 1366x768", TEAL, True),
            ]

        for idx, (fp, lbl, bcol, is_hl) in enumerate(panels):
            r, c = divmod(idx, cols)
            x0 = pad + c * (cw + pad)
            y0 = top_h + pad + r * (ch + 36 + pad)
            d.rectangle([x0 - 2, y0 - 2, x0 + cw + 2, y0 + ch + 32], outline=bcol, width=2 if is_hl else 1, fill=PANEL_BG)
            d.text((x0 + 10, y0 + 6), lbl, fill=GOLD_BRIGHT if is_hl else IVORY, font=f_lbl)
            if fp.exists():
                board.paste(_fit_contain(Image.open(fp), cw - 8, ch - 4), (x0 + 4, y0 + 28))
        out_p = out_dir / f"ingame_{char_key}_comparison.png"
        board.save(out_p)
        print(f"Saved {out_p}")

    # Reactions + Close-Up Sheet (Idle, Thinking, Attack, Hit, Victory, Defeat, Close-Up in BattleTable3D)
    rw, rh = 384, 216
    specs = [
        ("react_idle", "IDLE"),
        ("react_thinking", "THINKING"),
        ("react_attack", "ATTACK"),
        ("react_hit", "HIT REACTION"),
        ("react_victory", "VICTORY"),
        ("react_defeat", "DEFEAT"),
        ("closeup_1920", "CLOSE-UP"),
    ]
    rboard = Image.new("RGB", (pad * 8 + rw * 7, top_h + pad * 3 + (rh + 34) * 2), BG_WALNUT)
    rd = ImageDraw.Draw(rboard)
    rd.text((pad, 16), "IN-GAME REACTIONS & CLOSE-UP (GODOT 4.7.2 OPENGL 3.3)", fill=GOLD_BRIGHT, font=f_title)
    rd.text((pad, 52), "Live BattleTable3D Captures: Idle, Thinking, Attack, Hit, Victory, Defeat & Close-Up (1920x1080)", fill=MUTED, font=f_sub)
    for row_i, char_key in enumerate(("theodoric", "capone")):
        for col_i, (st_id, st_lbl) in enumerate(specs):
            x0 = pad + col_i * (rw + pad)
            y0 = top_h + pad + row_i * (rh + 34 + pad)
            is_cu = (st_id == "closeup_1920")
            rd.rectangle([x0 - 2, y0 - 2, x0 + rw + 2, y0 + rh + 30], outline=GOLD_BRIGHT if is_cu else TEAL, width=2 if is_cu else 1, fill=PANEL_BG)
            rd.text((x0 + 8, y0 + 5), f"{char_key.upper()} — {st_lbl}", fill=GOLD_BRIGHT, font=f_small)
            fp = raw_dir / f"{char_key}_{st_id}.png"
            if fp.exists():
                rboard.paste(_fit_contain(Image.open(fp), rw - 6, rh - 4), (x0 + 3, y0 + 26))
    rout_p = out_dir / "ingame_reactions_sheet.png"
    rboard.save(rout_p)
    print(f"Saved {rout_p}")

    # LOD0 vs LOD1 vs Close-Up Parity Board (1920x1080 OpenGL 3.3)
    lw, lh = 580, 326
    lboard = Image.new("RGB", (pad * 4 + lw * 3, top_h + pad * 3 + (lh + 36) * 2), BG_WALNUT)
    ld = ImageDraw.Draw(lboard)
    ld.text((pad, 16), "OPENGL 3.3 LOD0 vs LOD1 & CLOSE-UP DETAIL PARITY", fill=GOLD_BRIGHT, font=f_title)
    ld.text((pad, 52), "Direct BattleTable3D Renders Verifying Zero Silhouetting/Detail Popping (1920x1080)", fill=MUTED, font=f_sub)
    for row_i, char_key in enumerate(("theodoric", "capone")):
        lspecs = [
            (f"{char_key}_new3d_1920.png", f"{char_key.upper()} — LOD0 IN-GAME TABLE", TEAL),
            (f"{char_key}_lod1_1920.png", f"{char_key.upper()} — LOD1 IN-GAME TABLE (~47% TRIS)", GOLD),
            (f"{char_key}_closeup_1920.png", f"{char_key.upper()} — IN-GAME FACE & PROP CLOSE-UP", GOLD_BRIGHT),
        ]
        for col_i, (fname, lbl, bcol) in enumerate(lspecs):
            x0 = pad + col_i * (lw + pad)
            y0 = top_h + pad + row_i * (lh + 36 + pad)
            ld.rectangle([x0 - 2, y0 - 2, x0 + lw + 2, y0 + lh + 32], outline=bcol, width=1, fill=PANEL_BG)
            ld.text((x0 + 10, y0 + 6), lbl, fill=GOLD_BRIGHT, font=f_small)
            fp = raw_dir / fname
            if fp.exists():
                lboard.paste(_fit_contain(Image.open(fp), lw - 8, lh - 4), (x0 + 4, y0 + 28))
    lout_p = out_dir / "ingame_lod_comparison.png"
    lboard.save(lout_p)
    print(f"Saved {lout_p}")


if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "directions"
    if mode == "directions":
        compose_direction_comparisons()
    elif mode == "sheets":
        compose_character_sheets_and_comparisons()
    elif mode == "ingame":
        compose_ingame_comparisons()
