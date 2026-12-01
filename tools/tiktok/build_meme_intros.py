import math
import subprocess
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path("d:/downpour-godot")
CLIPS_DIR = ROOT / "social_output" / "invideo_assets" / "clips"
CLIPS_DIR.mkdir(parents=True, exist_ok=True)
FFMPEG = "C:/Users/arnos/scoop/shims/ffmpeg.exe"
CARDS_DIR = ROOT / "assets" / "cards"
FONT_SANS = "C:/Windows/Fonts/segoeuib.ttf"
FONT_MONO = "C:/Windows/Fonts/consola.ttf"

W, H, FPS = 1080, 1920, 30


def _encode_clip(out_path: Path, total_frames: int, frame_fn) -> None:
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
        str(out_path),
    ]
    proc = subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    assert proc.stdin is not None
    try:
        for fi in range(total_frames):
            t = fi / float(FPS)
            arr = frame_fn(fi, t)
            proc.stdin.write(arr.tobytes())
        proc.stdin.close()
    finally:
        rc = proc.wait()
        if rc != 0:
            raise RuntimeError(f"ffmpeg failed for {out_path.name}")
    print(f"OK meme intro {out_path.name} ({out_path.stat().st_size // 1024} KB)")


def build_cozy_bait() -> None:
    """Warm, sunny pastel 'cozy cafe tabletop card game' 4.8s setup before horror drop."""
    f_lg = ImageFont.truetype(FONT_SANS, 56)
    f_md = ImageFont.truetype(FONT_SANS, 38)
    c1 = Image.open(CARDS_DIR / "CERVEN_7.png").convert("RGBA").resize((240, 340), Image.Resampling.LANCZOS)
    c2 = Image.open(CARDS_DIR / "ZELEN_K.png").convert("RGBA").resize((240, 340), Image.Resampling.LANCZOS)
    c3 = Image.open(CARDS_DIR / "GULA_9.png").convert("RGBA").resize((240, 340), Image.Resampling.LANCZOS)

    def frame_fn(fi: int, t: float) -> np.ndarray:
        canvas = Image.new("RGBA", (W, H), (244, 228, 202, 255))
        dr = ImageDraw.Draw(canvas, "RGBA")
        # Soft warm cafe sunlit bands
        for i in range(5):
            y0 = 260 + i * 260 + int(math.sin(t * 0.8 + i) * 18)
            dr.polygon([(0, y0), (W, y0 - 180), (W, y0 - 60), (0, y0 + 120)], fill=(255, 245, 224, 95))

        # Cozy pastel oak table bottom half
        dr.rounded_rectangle((40, 860, W - 40, 1520), radius=52, fill=(214, 174, 130, 255), outline=(176, 134, 92, 255), width=6)

        # Floating pastel cards gently bobbing
        for idx, (card_im, bx, by, ang) in enumerate([(c1, 310, 1140, -14), (c2, 540, 1080, 2), (c3, 770, 1150, 16)]):
            bob = int(math.sin(t * 2.1 + idx * 1.4) * 16)
            rc = card_im.rotate(ang + math.sin(t * 1.3 + idx) * 3.0, expand=True, resample=Image.Resampling.BILINEAR)
            canvas.alpha_composite(rc, (bx - rc.width // 2, by + bob - rc.height // 2))

        # Warm steaming tea cup in upper table corner
        dr.ellipse((780, 890, 910, 980), fill=(252, 248, 242, 255), outline=(198, 178, 156, 255), width=4)
        dr.ellipse((800, 905, 890, 960), fill=(192, 138, 88, 255))
        for si in range(3):
            sx = 830 + si * 18 + int(math.sin(t * 3.0 + si) * 8)
            sy = 875 - int(((t * 45 + si * 25) % 65))
            dr.ellipse((sx - 8, sy - 8, sx + 8, sy + 8), fill=(255, 255, 255, 130))

        # Cozy UI badge (deliberate comedic contrast to dark gothic drop)
        dr.rounded_rectangle((110, 520, W - 110, 680), radius=34, fill=(255, 250, 242, 240), outline=(222, 184, 132, 255), width=5)
        dr.text((W // 2, 578), "Cozy Indie Card Game", font=f_lg, fill=(84, 58, 42, 255), anchor="mm")
        dr.text((W // 2, 634), "Just chill Sunday tavern vibes", font=f_md, fill=(142, 102, 74, 255), anchor="mm")
        return np.asarray(canvas.convert("RGB"), dtype=np.uint8)

    _encode_clip(CLIPS_DIR / "meme_cozy_bait.mp4", int(4.8 * FPS), frame_fn)


def build_dev_3am_hook() -> None:
    """Relatable 03:14 AM Godot dark-editor parody screen before scope creep spiral."""
    f_hdr = ImageFont.truetype(FONT_MONO, 40)
    f_code = ImageFont.truetype(FONT_MONO, 34)
    f_big = ImageFont.truetype(FONT_SANS, 54)
    f_sm = ImageFont.truetype(FONT_MONO, 28)

    def frame_fn(fi: int, t: float) -> np.ndarray:
        canvas = Image.new("RGBA", (W, H), (18, 21, 28, 255))
        dr = ImageDraw.Draw(canvas, "RGBA")
        # Subtle blue monitor glow in center
        dr.ellipse((140, 380, W - 140, 1480), fill=(26, 36, 56, 120))

        # Editor window inside TikTok safe zone
        x0, y0, x1, y1 = 80, 480, W - 80, 1380
        dr.rounded_rectangle((x0, y0, x1, y1), radius=24, fill=(25, 29, 39, 255), outline=(72, 92, 128, 255), width=4)
        # Title bar
        dr.rounded_rectangle((x0, y0, x1, y0 + 72), radius=24, fill=(36, 42, 56, 255))
        dr.ellipse((x0 + 28, y0 + 24, x0 + 50, y0 + 46), fill=(242, 95, 92, 255))
        dr.ellipse((x0 + 66, y0 + 24, x0 + 88, y0 + 46), fill=(248, 198, 72, 255))
        dr.ellipse((x0 + 104, y0 + 24, x0 + 126, y0 + 46), fill=(96, 206, 126, 255))
        dr.text((x0 + 165, y0 + 36), "03:14 AM  |  scope_plan.gd", font=f_sm, fill=(182, 204, 236, 255), anchor="lm")

        # Typing reveal + blinking cursor
        lines = [
            ("# GOAL: KEEP IT SMALL", (118, 214, 152), 0.1),
            ("var menu_anims := 1", (232, 238, 248), 1.0),
            ("var card_art := \"simple_2D\"", (232, 238, 248), 2.0),
            ("var bosses := 1", (232, 238, 248), 3.0),
            ("var story := \"none\"", (232, 238, 248), 3.8),
            ("# Ship in 2 weeks lol", (255, 198, 98), 4.7),
        ]
        yy = y0 + 150
        for txt, col, t_start in lines:
            if t >= t_start:
                chars = min(len(txt), int((t - t_start) * 28.0) + 1)
                shown = txt[:chars]
                dr.text((x0 + 48, yy), shown, font=f_code, fill=(col[0], col[1], col[2], 255))
            yy += 86

        # Blinking status badge bottom of window
        blink = (int(t * 2.5) % 2) == 0
        dr.rounded_rectangle((x0 + 40, y1 - 150, x1 - 40, y1 - 42), radius=16, fill=(38, 44, 62, 255), outline=(104, 178, 255, 200), width=2)
        dr.text((W // 2, y1 - 96), "Coffee left: 0%   |   Sanity: CRITICAL" + (" _" if blink else ""), font=f_sm, fill=(255, 156, 132, 255), anchor="mm")

        # Top big clock stamp
        dr.text((W // 2, 340), "03:14 AM", font=f_big, fill=(142, 206, 255, 255), anchor="mm")
        return np.asarray(canvas.convert("RGB"), dtype=np.uint8)

    _encode_clip(CLIPS_DIR / "meme_dev3am_hook.mp4", int(6.6 * FPS), frame_fn)


if __name__ == "__main__":
    build_cozy_bait()
    build_dev_3am_hook()
