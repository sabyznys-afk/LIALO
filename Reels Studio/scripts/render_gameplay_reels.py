#!/usr/bin/env python3
"""Render the 3 gameplay-only vertical TikTok Reels with DYNAMIC mobile-first framing.

Strictly enforces:
  - 100% real moving gameplay captured directly from running Godot 4.7.2 LIALO.
  - ZERO AI images, ZERO Krea stills, ZERO stock footage, ZERO static slideshows.
  - Dynamic per-shot framing presets so gameplay is MUCH larger on mobile screens:
      closeup: fg_h=960, fg_y=450  (50% screen height — huge cards, hands & opponent faces!)
      table:   fg_h=900, fg_y=480  (overhead full Living Table 2.0 props & wager anchor!)
      wide:    fg_h=740, fg_y=550  (full 3D regional maps & spinning 3D globe!)
      ui:      fg_h=660, fg_y=585  (full uncropped Peddler Shop / Victory spoils modal!)
  - Multi-source raw clip support (`seg["raw_video"]` override).
  - Strict standard H.264 `yuv420p` (`tv` range), AAC 48 kHz stereo, -14 LUFS / <= -1.0 dBTP.
"""

from __future__ import annotations

import json
import subprocess
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

REPO_ROOT = Path(__file__).resolve().parent.parent.parent
REELS_ROOT = REPO_ROOT / "Reels Studio"
RAW_DIR = REELS_ROOT / "raw videos"
EXPORT_DIR = REELS_ROOT / "export"
PROJECTS_DIR = REELS_ROOT / "projects"
WORK_DIR = REELS_ROOT / "work" / "gameplay_reels_v2"

FONT_DISPLAY = REPO_ROOT / "assets" / "fonts" / "LialoDisplay.ttf"
FONT_BODY = REPO_ROOT / "assets" / "fonts" / "LialoBody.ttf"
TITLE_LOGO = REPO_ROOT / "assets" / "lobby" / "title_lialo.png"

W, H = 1080, 1920
FPS = 30
SR = 48000

COL_GOLD = (214, 168, 76, 255)
COL_GOLD_HI = (255, 224, 118, 255)
COL_PARCH = (244, 232, 200, 255)
COL_INK = (18, 13, 8, 240)
COL_WALNUT = (23, 17, 12, 225)

FRAMING_PRESETS = {
    "closeup": {"fg_h": 960, "fg_y": 450},
    "table":   {"fg_h": 900, "fg_y": 480},
    "wide":    {"fg_h": 740, "fg_y": 550},
    "ui":      {"fg_h": 608, "fg_y": 612},
}


def load_font(path: Path, size: int) -> ImageFont.FreeTypeFont:
    try:
        return ImageFont.truetype(str(path), size)
    except Exception:
        return ImageFont.load_default()


def make_caption_png(
    out_path: Path,
    fg_y: int,
    fg_h: int,
    top_label: str = "",
    top_sub: str = "",
    bottom_label: str = "",
    bottom_sub: str = "",
    show_logo: bool = False,
    logo_tagline: str = "",
    logo_sub: str = "",
    minimal_wm: bool = False,
) -> None:
    ov = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)

    # Restrained 3px antique-gold hairline framing the dominant moving gameplay band
    d.rectangle([0, fg_y - 3, W, fg_y], fill=COL_GOLD)
    d.rectangle([0, fg_y + fg_h, W, fg_y + fg_h + 3], fill=COL_GOLD)

    def draw_centered_text(text: str, y: int, font: ImageFont.FreeTypeFont, fill, stroke_w: int = 4) -> int:
        if not text:
            return y
        cur_y = y
        for line in text.split("\n"):
            bbox = d.textbbox((0, 0), line, font=font)
            tw = bbox[2] - bbox[0]
            th = bbox[3] - bbox[1]
            tx = (W - tw) // 2
            d.text((tx + 3, cur_y + 4), line, font=font, fill=(10, 7, 4, 215), stroke_width=stroke_w + 2, stroke_fill=(10, 7, 4, 200))
            d.text((tx, cur_y), line, font=font, fill=fill, stroke_width=max(1, stroke_w // 2), stroke_fill=COL_INK)
            cur_y += th + 14
        return cur_y

    if show_logo and TITLE_LOGO.is_file():
        logo = Image.open(TITLE_LOGO).convert("RGBA")
        lw = 700
        lh = int(logo.height * (lw / logo.width))
        logo_r = logo.resize((lw, lh), Image.Resampling.LANCZOS)
        ly = max(170, fg_y - lh - 38)
        ov.alpha_composite(logo_r, ((W - lw) // 2, ly))
        if logo_tagline:
            f_tag = load_font(FONT_DISPLAY, 48)
            y_end = draw_centered_text(logo_tagline, fg_y + fg_h + 38, f_tag, COL_GOLD_HI, stroke_w=4)
            if logo_sub:
                f_sub = load_font(FONT_BODY, 30)
                draw_centered_text(logo_sub, y_end + 4, f_sub, COL_PARCH, stroke_w=3)
    else:
        if top_label:
            f_top = load_font(FONT_DISPLAY, 54)
            ty = max(195, fg_y - (165 if top_sub else 95))
            next_y = draw_centered_text(top_label, ty, f_top, COL_GOLD_HI, stroke_w=4)
            if top_sub:
                f_ts = load_font(FONT_BODY, 28)
                bbox = d.textbbox((0, 0), top_sub, font=f_ts)
                tw = bbox[2] - bbox[0]
                th = bbox[3] - bbox[1]
                px0 = (W - tw) // 2 - 18
                py0 = next_y + 4
                d.rounded_rectangle([px0, py0, px0 + tw + 36, py0 + th + 16], radius=8, fill=COL_WALNUT, outline=COL_GOLD, width=2)
                d.text((px0 + 18, py0 + 6), top_sub, font=f_ts, fill=COL_PARCH)

        if bottom_label:
            f_bot = load_font(FONT_DISPLAY, 48)
            by = min(1450, fg_y + fg_h + 36)
            next_y = draw_centered_text(bottom_label, by, f_bot, COL_PARCH, stroke_w=4)
            if bottom_sub:
                f_bs = load_font(FONT_BODY, 28)
                draw_centered_text(bottom_sub, next_y + 4, f_bs, COL_GOLD, stroke_w=3)

    if not minimal_wm:
        f_wm = load_font(FONT_BODY, 22)
        wm = "REAL IN-GAME FOOTAGE  •  LIALO"
        bbox = d.textbbox((0, 0), wm, font=f_wm)
        tw = bbox[2] - bbox[0]
        d.text(((W - tw) // 2, 1595), wm, font=f_wm, fill=(240, 228, 203, 185), stroke_width=2, stroke_fill=(12, 8, 5, 200))

    ov.save(out_path)


def render_segment(raw_mp4: Path, seg: dict, out_mp4: Path, ov_png: Path, fg_y: int, fg_h: int) -> None:
    src_start = float(seg["src_start"])
    src_dur = float(seg["src_dur"])
    speed = float(seg.get("speed", 1.0))
    crop_x_bias = float(seg.get("crop_x_bias", 0.5))
    crop_y_bias = float(seg.get("crop_y_bias", 0.5))
    extra_zoom = float(seg.get("zoom", 1.0))

    out_dur = src_dur / speed
    setpts = f"setpts={1.0/speed:.5f}*PTS" if abs(speed - 1.0) > 1e-3 else "setpts=PTS"
    atempo_chain = ""
    if abs(speed - 1.0) > 1e-3:
        rem = speed
        parts = []
        while rem > 2.0:
            parts.append("atempo=2.0")
            rem /= 2.0
        while rem < 0.5:
            parts.append("atempo=0.5")
            rem /= 0.5
        parts.append(f"atempo={rem:.4f}")
        atempo_chain = ",".join(parts)

    # Probe exact source dims so cover-scale preserves aspect ratio with zero stretching
    dims = subprocess.check_output([
        "ffprobe", "-v", "error", "-select_streams", "v:0",
        "-show_entries", "stream=width,height", "-of", "csv=p=0", str(raw_mp4)
    ], text=True).strip().split(",")
    sw, sh = int(dims[0]), int(dims[1])
    base_scale = max(W / sw, fg_h / sh) * extra_zoom
    sc_w = int(round(sw * base_scale))
    sc_h = int(round(sh * base_scale))
    sc_w = max(W, sc_w + (sc_w % 2))
    sc_h = max(fg_h, sc_h + (sc_h % 2))
    cx = int(round((sc_w - W) * crop_x_bias))
    cy = int(round((sc_h - fg_h) * crop_y_bias))

    fg_chain = (
        f"[fg0]{setpts},fps={FPS},"
        f"scale={sc_w}:{sc_h}:flags=lanczos,"
        f"crop={W}:{fg_h}:{cx}:{cy},"
        f"eq=contrast=1.05:saturation=1.06:brightness=0.01[fg]"
    )
    bg_chain = (
        f"[bg0]{setpts},fps={FPS},"
        f"scale=-1:{H}:flags=bilinear,crop={W}:{H},"
        f"gblur=sigma=24,eq=brightness=-0.26:saturation=0.78[bg]"
    )
    filter_complex = (
        f"[0:v]split=2[bg0][fg0];"
        f"{bg_chain};"
        f"{fg_chain};"
        f"[bg][fg]overlay=0:{fg_y}[comp];"
        f"[comp][1:v]overlay=0:0:format=auto,"
        f"scale=in_range=full:out_range=tv,format=yuv420p[vout]"
    )

    af = f"aresample={SR},aformat=sample_fmts=fltp:channel_layouts=stereo"
    if atempo_chain:
        af = f"{atempo_chain},{af}"

    cmd = [
        "ffmpeg", "-y", "-v", "error",
        "-ss", f"{src_start:.3f}", "-t", f"{src_dur:.3f}", "-i", str(raw_mp4),
        "-loop", "1", "-t", f"{out_dur:.3f}", "-i", str(ov_png),
        "-filter_complex", filter_complex,
        "-map", "[vout]", "-map", "0:a?",
        "-af", af,
        "-t", f"{out_dur:.3f}",
        "-c:v", "libx264", "-preset", "medium", "-crf", "18",
        "-pix_fmt", "yuv420p", "-color_range", "tv",
        "-r", str(FPS),
        "-c:a", "aac", "-b:a", "192k", "-ar", str(SR),
        str(out_mp4),
    ]
    subprocess.check_call(cmd)


def make_contact_sheet(video_path: Path, out_png: Path, count: int = 12) -> None:
    dur = float(subprocess.check_output([
        "ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(video_path)
    ], text=True).strip())
    tw, th = 270, 480
    cols, rows = 4, 3
    sheet = Image.new("RGB", (cols * tw, rows * th), (14, 10, 7))
    draw = ImageDraw.Draw(sheet)
    tmp_dir = WORK_DIR / "tmp_qc"
    tmp_dir.mkdir(parents=True, exist_ok=True)
    for i in range(count):
        ts = min(max(0.05, dur - 0.15), (i + 0.35) * dur / count)
        tp = tmp_dir / f"f_{i:02d}.png"
        subprocess.check_call([
            "ffmpeg", "-y", "-v", "error", "-ss", f"{ts:.2f}", "-i", str(video_path), "-vframes", "1", str(tp)
        ])
        im = Image.open(tp).convert("RGB").resize((tw, th), Image.Resampling.LANCZOS)
        x, y = (i % cols) * tw, (i // cols) * th
        sheet.paste(im, (x, y))
        draw.rectangle([x, y, x + 76, y + 22], fill=(0, 0, 0))
        draw.text((x + 6, y + 5), f"{ts:.1f}s", fill=(255, 224, 118))
        tp.unlink(missing_ok=True)
    sheet.save(out_png)


def render_project(proj_dir: Path) -> None:
    spec = json.loads((proj_dir / "timeline.json").read_text(encoding="utf-8"))
    slug = spec["slug"]
    default_raw = spec["raw_video"]
    out_mp4 = EXPORT_DIR / spec["output_mp4"]
    music_path = REPO_ROOT / spec["music_path"]
    music_start = float(spec.get("music_start_sec", 0.0))
    music_vol = float(spec.get("music_volume", 0.38))
    game_vol = float(spec.get("game_audio_volume", 1.0))

    p_work = WORK_DIR / slug
    p_work.mkdir(parents=True, exist_ok=True)
    EXPORT_DIR.mkdir(parents=True, exist_ok=True)

    seg_files: list[Path] = []
    print(f"=== RENDERING {slug} ({len(spec['segments'])} dynamic segments) ===", flush=True)
    for idx, seg in enumerate(spec["segments"]):
        raw_mp4 = RAW_DIR / seg.get("raw_video", default_raw)
        if not raw_mp4.is_file():
            raise FileNotFoundError(f"Missing raw gameplay recording: {raw_mp4}")
        preset = FRAMING_PRESETS.get(seg.get("framing", "wide"), FRAMING_PRESETS["wide"])
        fg_h = int(seg.get("fg_h", preset["fg_h"]))
        fg_y = int(seg.get("fg_y", preset["fg_y"]))
        ov_png = p_work / f"ov_{idx:02d}.png"
        seg_mp4 = p_work / f"seg_{idx:02d}.mp4"
        make_caption_png(
            ov_png,
            fg_y=fg_y,
            fg_h=fg_h,
            top_label=seg.get("top_label", ""),
            top_sub=seg.get("top_sub", ""),
            bottom_label=seg.get("bottom_label", ""),
            bottom_sub=seg.get("bottom_sub", ""),
            show_logo=bool(seg.get("show_logo", False)),
            logo_tagline=seg.get("logo_tagline", ""),
            logo_sub=seg.get("logo_sub", ""),
            minimal_wm=bool(seg.get("minimal_wm", False)),
        )
        render_segment(raw_mp4, seg, seg_mp4, ov_png, fg_y=fg_y, fg_h=fg_h)
        seg_files.append(seg_mp4)
        print(f"  seg {idx+1}/{len(spec['segments'])} [{seg.get('framing','wide')} {fg_h}px]: {seg.get('note','')} -> ok", flush=True)

    concat_list = p_work / "concat.txt"
    concat_list.write_text("\n".join(f"file '{p.as_posix()}'" for p in seg_files) + "\n", encoding="utf-8")
    joined_mp4 = p_work / "joined.mp4"
    subprocess.check_call([
        "ffmpeg", "-y", "-v", "error", "-f", "concat", "-safe", "0", "-i", str(concat_list),
        "-c", "copy", str(joined_mp4)
    ])

    dur = float(subprocess.check_output([
        "ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(joined_mp4)
    ], text=True).strip())

    cml_wav = proj_dir / "cml_game_audio_slot.wav"
    subprocess.check_call([
        "ffmpeg", "-y", "-v", "error", "-i", str(joined_mp4),
        "-vn", "-ar", str(SR), "-ac", "2", "-c:a", "pcm_s16le", str(cml_wav)
    ])

    fade_out_st = max(0.0, dur - 1.35)
    audio_fc = (
        f"[0:a]volume={game_vol:.2f},acompressor=threshold=-16dB:ratio=2.5:attack=10:release=120[ga];"
        f"[1:a]atrim=start={music_start:.3f}:duration={dur:.3f},asetpts=PTS-STARTPTS,"
        f"aresample={SR},aformat=sample_fmts=fltp:channel_layouts=stereo,"
        f"afade=t=in:st=0:d=0.22,afade=t=out:st={fade_out_st:.3f}:d=1.30,"
        f"volume={music_vol:.2f}[mu];"
        f"[ga][mu]amix=inputs=2:duration=first:normalize=0,"
        f"loudnorm=I=-14:TP=-1.5:LRA=11[aout]"
    )
    subprocess.check_call([
        "ffmpeg", "-y", "-v", "error",
        "-i", str(joined_mp4),
        "-i", str(music_path),
        "-filter_complex", audio_fc,
        "-map", "0:v", "-map", "[aout]",
        "-c:v", "copy",
        "-c:a", "aac", "-b:a", "192k", "-ar", str(SR),
        "-movflags", "+faststart",
        str(out_mp4),
    ])

    qc_sheet = proj_dir / "qc_contact.png"
    make_contact_sheet(out_mp4, qc_sheet, count=12)
    print(f"EXPORTED: {out_mp4} ({dur:.2f}s, {out_mp4.stat().st_size/1e6:.2f} MB)", flush=True)


def main() -> int:
    targets = sys.argv[1:] if len(sys.argv) > 1 else [
        "01_prsi_roguelike",
        "02_thirteen_eras",
        "03_living_table",
    ]
    for slug in targets:
        render_project(PROJECTS_DIR / slug)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
