import subprocess
from pathlib import Path
from typing import List

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path("d:/downpour-godot")
RAW_DIR = ROOT / "social_output" / "raw_frames"
CLIPS_DIR = ROOT / "social_output" / "invideo_assets" / "clips"
CLIPS_DIR.mkdir(parents=True, exist_ok=True)
FFMPEG = "C:/Users/arnos/scoop/shims/ffmpeg.exe"
LOGO_PATH = ROOT / "assets" / "ui" / "lialo_logo_miniature.png"
FONT_DISP = str(ROOT / "assets" / "fonts" / "LialoDisplay.ttf")
FONT_SANS = "C:/Windows/Fonts/segoeuib.ttf"

CLIPS_TO_PACK: List[str] = [
    "gp_battle_table",
    "gp_comics_story",
    "gp_relics_table",
    "pwr_vampire",
    "pwr_mirror",
    "pwr_hex",
    "pwr_storm",
    "pwr_plague",
    "pwr_jester",
    "boss_theodoric",
    "boss_ramesses",
    "boss_caesar",
    "boss_charles",
    "boss_anne",
    "boss_capone",
    "map_antika",
    "map_rim",
    "map_stredovek",
    "map_objavy",
    "map_prohibicia",
    "lobby_01_rose",
    "lobby_02_maelstrom",
    "lobby_04_clockwork",
    "lobby_05_ouroboros",
]


def pack_clip(clip_id: str) -> None:
    src_dir = RAW_DIR / clip_id
    out_mp4 = CLIPS_DIR / f"{clip_id}.mp4"
    cmd = [
        FFMPEG,
        "-y",
        "-framerate",
        "30",
        "-i",
        str(src_dir / "frame_%04d.jpg"),
        "-vf",
        "scale=1080:1920:flags=lanczos",
        "-c:v",
        "libx264",
        "-preset",
        "fast",
        "-crf",
        "19",
        "-pix_fmt",
        "yuv420p",
        "-movflags",
        "+faststart",
        str(out_mp4),
    ]
    subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print(f"OK clip {out_mp4.name} ({out_mp4.stat().st_size // 1024} KB)")


def build_logo_end_clip() -> None:
    out_mp4 = CLIPS_DIR / "lialo_logo_end.mp4"
    W, H, FPS = 1080, 1920, 30
    total_f = int(3.0 * FPS)
    logo = Image.open(LOGO_PATH).convert("RGBA").resize((360, 360), Image.Resampling.LANCZOS)
    f_xl = ImageFont.truetype(FONT_DISP, 94)
    f_sub = ImageFont.truetype(FONT_SANS, 34)

    glow_base = Image.new("RGBA", (480, 480), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow_base, "RGBA")
    gd.ellipse((15, 15, 465, 465), fill=(215, 148, 42, 95))
    glow_base = glow_base.filter(ImageFilter.GaussianBlur(44))

    cmd = [
        FFMPEG,
        "-y",
        "-loglevel",
        "error",
        "-f",
        "rawvideo",
        "-vcodec",
        "rawvideo",
        "-pix_fmt",
        "rgb24",
        "-s",
        f"{W}x{H}",
        "-r",
        str(FPS),
        "-i",
        "-",
        "-c:v",
        "libx264",
        "-preset",
        "fast",
        "-crf",
        "19",
        "-pix_fmt",
        "yuv420p",
        "-movflags",
        "+faststart",
        str(out_mp4),
    ]
    proc = subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    assert proc.stdin is not None
    try:
        for fi in range(total_f):
            u = fi / float(total_f - 1)
            fade = min(1.0, u * 5.0)
            a = int(round(255 * fade))
            canvas = Image.new("RGBA", (W, H), (14, 10, 9, 255))
            canvas.alpha_composite(glow_base, (W // 2 - 240, 620 - 240))
            canvas.alpha_composite(logo, (W // 2 - 180, 620 - 180))
            dr = ImageDraw.Draw(canvas, "RGBA")
            dr.text((W // 2, 895), "LIALO", font=f_xl, fill=(255, 220, 118, a), anchor="mm", stroke_width=8, stroke_fill=(10, 6, 4, a))
            dr.text((W // 2, 975), "Dark Woodcut Tavern Roguelike", font=f_sub, fill=(224, 212, 192, a), anchor="mm")
            proc.stdin.write(np.asarray(canvas.convert("RGB"), dtype=np.uint8).tobytes())
        proc.stdin.close()
    finally:
        proc.wait()
    print(f"OK clip {out_mp4.name} ({out_mp4.stat().st_size // 1024} KB)")


if __name__ == "__main__":
    for cid in CLIPS_TO_PACK:
        pack_clip(cid)
    build_logo_end_clip()
    print("ALL SOURCE CLIPS PACKED")
