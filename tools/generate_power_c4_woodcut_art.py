"""Procedural hand-inked woodcut & gouache 2.5D hero sprites for LIALO Wave C (C4)."""
import math
import random
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "assets" / "textures" / "power_c4"
SZ = 768

INK = (16, 11, 10, 255)
INK_SOFT = (32, 22, 18, 220)


def _wobbly_poly(draw: ImageDraw.ImageDraw, pts: list[tuple[float, float]], fill, outline=INK, width: int = 5, seed: int = 1, wobble: float = 2.2):
    rng = random.Random(seed)
    wpts = [(x + rng.uniform(-wobble, wobble), y + rng.uniform(-wobble, wobble)) for (x, y) in pts]
    if fill is not None:
        draw.polygon(wpts, fill=fill)
    if outline is not None and width > 0:
        for i in range(len(wpts)):
            p0 = wpts[i]
            p1 = wpts[(i + 1) % len(wpts)]
            draw.line([p0, p1], fill=outline, width=max(2, width + rng.randint(-1, 2)))


def _hatch_rect(draw: ImageDraw.ImageDraw, box: tuple[int, int, int, int], step: int = 11, col=(20, 14, 12, 130), angle_deg: float = 42.0, seed: int = 7):
    rng = random.Random(seed)
    x0, y0, x1, y1 = box
    rad = math.radians(angle_deg)
    dx, dy = math.cos(rad), math.sin(rad)
    cx, cy = (x0 + x1) * 0.5, (y0 + y1) * 0.5
    span = int(math.hypot(x1 - x0, y1 - y0))
    for off in range(-span, span, step):
        px = cx + (-dy) * off
        py = cy + dx * off
        lx0 = px - dx * span * 0.5 + rng.uniform(-2, 2)
        ly0 = py - dy * span * 0.5 + rng.uniform(-2, 2)
        lx1 = px + dx * span * 0.5 + rng.uniform(-2, 2)
        ly1 = py + dy * span * 0.5 + rng.uniform(-2, 2)
        draw.line([(lx0, ly0), (lx1, ly1)], fill=col, width=rng.choice([1, 2]))


def _draw_woodcut_ellipse(draw: ImageDraw.ImageDraw, box, fill, outline=INK, width=5):
    if fill is not None:
        draw.ellipse(box, fill=fill)
    if outline is not None:
        draw.ellipse(box, outline=outline, width=width)


def build_mirror_artifact() -> Image.Image:
    im = Image.new("RGBA", (SZ, SZ), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    cx, cy = SZ // 2, SZ // 2
    # Gothic pointed obsidian & silver frame
    outer_pts = []
    for i in range(24):
        a = (i / 24.0) * math.tau
        rx = 225 + (14 if i % 2 == 0 else 0)
        ry = 305 + (28 if math.sin(a) < -0.7 else 0)
        outer_pts.append((cx + math.cos(a) * rx, cy + math.sin(a) * ry))
    _wobbly_poly(d, outer_pts, fill=(44, 48, 62, 255), outline=INK, width=8, seed=11)
    # Silver filigree inner rim
    _draw_woodcut_ellipse(d, (cx - 185, cy - 255, cx + 185, cy + 255), fill=(175, 192, 212, 255), outline=INK, width=6)
    # Swirling astral glass portal
    _draw_woodcut_ellipse(d, (cx - 160, cy - 228, cx + 160, cy + 228), fill=(26, 68, 98, 255), outline=INK, width=5)
    for r_i, col in [(135, (48, 128, 175, 220)), (102, (88, 196, 232, 210)), (64, (168, 242, 255, 230))]:
        _draw_woodcut_ellipse(d, (cx - r_i, cy - int(r_i * 1.32), cx + r_i, cy + int(r_i * 1.32)), fill=col, outline=INK_SOFT, width=3)
    # Hand-inked glass reflection streaks & rune ticks
    for k in range(-3, 4):
        d.line([(cx - 95 + k * 28, cy - 165), (cx - 140 + k * 28, cy + 120)], fill=(225, 250, 255, 120), width=4)
    for k in range(12):
        a = k * (math.tau / 12.0)
        rx0, ry0 = cx + math.cos(a) * 172, cy + math.sin(a) * 240
        rx1, ry1 = cx + math.cos(a) * 195, cy + math.sin(a) * 270
        d.line([(rx0, ry0), (rx1, ry1)], fill=(120, 235, 255, 235), width=4)
    # Top gothic crest & side spikes
    _wobbly_poly(d, [(cx, 32), (cx - 34, 98), (cx + 34, 98)], fill=(214, 178, 96, 255), outline=INK, width=5, seed=12)
    return im


def build_oracle_astrolabe() -> Image.Image:
    im = Image.new("RGBA", (SZ, SZ), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    cx, cy = SZ // 2, SZ // 2
    # Outer brass astrolabe rings
    _draw_woodcut_ellipse(d, (cx - 295, cy - 295, cx + 295, cy + 295), fill=None, outline=(196, 152, 62, 255), width=20)
    _draw_woodcut_ellipse(d, (cx - 305, cy - 305, cx + 305, cy + 305), fill=None, outline=INK, width=6)
    _draw_woodcut_ellipse(d, (cx - 285, cy - 285, cx + 285, cy + 285), fill=None, outline=INK, width=5)
    for k in range(16):
        a = k * (math.tau / 16.0)
        d.line([(cx + math.cos(a) * 240, cy + math.sin(a) * 240), (cx + math.cos(a) * 320, cy + math.sin(a) * 320)], fill=(224, 180, 74, 255), width=6)
    # Inner tilted ring
    _draw_woodcut_ellipse(d, (cx - 220, cy - 170, cx + 220, cy + 170), fill=None, outline=(218, 174, 78, 255), width=14)
    _draw_woodcut_ellipse(d, (cx - 226, cy - 176, cx + 226, cy + 176), fill=None, outline=INK, width=4)
    # Hand-inked mystic crystal orb
    _draw_woodcut_ellipse(d, (cx - 155, cy - 155, cx + 155, cy + 155), fill=(32, 88, 96, 255), outline=INK, width=7)
    _draw_woodcut_ellipse(d, (cx - 130, cy - 130, cx + 130, cy + 130), fill=(68, 198, 178, 255), outline=INK_SOFT, width=4)
    # Inked prophetic iris & vertical pupil
    _draw_woodcut_ellipse(d, (cx - 72, cy - 72, cx + 72, cy + 72), fill=(152, 252, 224, 255), outline=INK, width=5)
    _wobbly_poly(d, [(cx, cy - 58), (cx + 18, cy), (cx, cy + 58), (cx - 18, cy)], fill=(18, 12, 26, 255), outline=INK, width=3, seed=21)
    _draw_woodcut_ellipse(d, (cx - 48, cy - 95, cx - 12, cy - 60), fill=(245, 255, 252, 210), outline=None)
    return im


def build_phoenix_woodcut() -> Image.Image:
    im = Image.new("RGBA", (SZ, SZ), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    cx, cy = SZ // 2, SZ // 2
    # Sweeping hand-inked left & right layered feathers
    for side in (-1, 1):
        for fi in range(7):
            ang = math.radians(15 + fi * 14) * side
            len_f = 285 - fi * 22
            x1 = cx + math.sin(ang) * len_f + side * 40
            y1 = cy - 45 - math.cos(ang) * (135 - fi * 16) + fi * 28
            col = (242, 134, 34, 255) if fi % 2 == 0 else (255, 206, 72, 255)
            _wobbly_poly(d, [(cx + side * 24, cy - 10 + fi * 10), (x1, y1), (x1 - side * 38, y1 + 48), (cx + side * 18, cy + 28 + fi * 10)], fill=col, outline=INK, width=5, seed=30 + fi + (10 if side > 0 else 0))
    # Tail flames
    for ti in range(5):
        tx = cx + (ti - 2) * 34
        _wobbly_poly(d, [(cx, cy + 40), (tx - 18, cy + 240), (tx, cy + 310 - abs(ti - 2) * 28), (tx + 18, cy + 240)], fill=(224, 72, 28, 255), outline=INK, width=5, seed=40 + ti)
    # Central chest & crested head
    _wobbly_poly(d, [(cx - 48, cy - 70), (cx + 48, cy - 70), (cx + 34, cy + 88), (cx - 34, cy + 88)], fill=(255, 178, 52, 255), outline=INK, width=6, seed=48)
    _wobbly_poly(d, [(cx - 32, cy - 165), (cx + 12, cy - 230), (cx + 38, cy - 135), (cx + 22, cy - 75), (cx - 26, cy - 75)], fill=(255, 224, 98, 255), outline=INK, width=6, seed=49)
    _draw_woodcut_ellipse(d, (cx - 12, cy - 145, cx + 6, cy - 128), fill=(255, 255, 220, 255), outline=INK, width=3)
    return im


def build_jester_chaos() -> Image.Image:
    im = Image.new("RGBA", (SZ, SZ), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    cx, cy = SZ // 2, SZ // 2 + 30
    # 3-horn asymmetrical jester cap
    horns = [
        ([(cx - 45, cy - 90), (cx - 210, cy - 270), (cx - 120, cy - 120)], (188, 44, 152, 255)),
        ([(cx - 15, cy - 110), (cx + 15, cy - 310), (cx + 55, cy - 110)], (232, 182, 46, 255)),
        ([(cx + 45, cy - 90), (cx + 225, cy - 245), (cx + 125, cy - 105)], (134, 42, 168, 255)),
    ]
    for idx, (pts, col) in enumerate(horns):
        _wobbly_poly(d, pts, fill=col, outline=INK, width=6, seed=60 + idx)
        bx, by = pts[1]
        _draw_woodcut_ellipse(d, (bx - 22, by - 22, bx + 22, by + 22), fill=(250, 210, 74, 255), outline=INK, width=5)
    # Split asymmetric Venetian mask face
    _wobbly_poly(d, [(cx - 130, cy - 95), (cx, cy - 115), (cx, cy + 165), (cx - 95, cy + 115)], fill=(238, 224, 198, 255), outline=INK, width=6, seed=65)
    _wobbly_poly(d, [(cx, cy - 115), (cx + 135, cy - 88), (cx + 102, cy + 122), (cx, cy + 165)], fill=(54, 24, 68, 255), outline=INK, width=6, seed=66)
    # Crooked glowing eyes & sinister stitched grin
    _wobbly_poly(d, [(cx - 95, cy - 32), (cx - 35, cy - 52), (cx - 45, cy - 8)], fill=(255, 224, 72, 255), outline=INK, width=4, seed=67)
    _wobbly_poly(d, [(cx + 35, cy - 48), (cx + 98, cy - 24), (cx + 48, cy - 4)], fill=(255, 86, 224, 255), outline=INK, width=4, seed=68)
    _wobbly_poly(d, [(cx - 88, cy + 45), (cx, cy + 88), (cx + 94, cy + 36), (cx + 14, cy + 112)], fill=(216, 48, 92, 255), outline=INK, width=5, seed=69)
    return im


def build_hex_grimoire() -> Image.Image:
    im = Image.new("RGBA", (SZ, SZ), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    cx, cy = SZ // 2, SZ // 2
    # Heavy open iron-bound cursed grimoire
    _wobbly_poly(d, [(cx - 285, cy - 210), (cx - 14, cy - 175), (cx - 14, cy + 215), (cx - 270, cy + 195)], fill=(38, 26, 46, 255), outline=INK, width=8, seed=70)
    _wobbly_poly(d, [(cx + 14, cy - 175), (cx + 285, cy - 210), (cx + 270, cy + 195), (cx + 14, cy + 215)], fill=(38, 26, 46, 255), outline=INK, width=8, seed=71)
    # Torn yellowed parchment pages
    _wobbly_poly(d, [(cx - 255, cy - 182), (cx - 20, cy - 154), (cx - 20, cy + 188), (cx - 245, cy + 168)], fill=(224, 206, 172, 255), outline=INK, width=5, seed=72)
    _wobbly_poly(d, [(cx + 20, cy - 154), (cx + 255, cy - 182), (cx + 245, cy + 168), (cx + 20, cy + 188)], fill=(214, 196, 162, 255), outline=INK, width=5, seed=73)
    # Iron corner clasps & spine
    for sx, sy in [(cx - 285, cy - 210), (cx + 250, cy - 210), (cx - 270, cy + 155), (cx + 235, cy + 155)]:
        d.rectangle((sx, sy, sx + 38, sy + 38), fill=(118, 124, 138, 255), outline=INK, width=4)
    # Glowing violet occult sigil across pages
    _draw_woodcut_ellipse(d, (cx - 110, cy - 95, cx + 110, cy + 125), fill=None, outline=(168, 72, 255, 255), width=8)
    _wobbly_poly(d, [(cx, cy - 88), (cx + 95, cy + 75), (cx - 95, cy + 75)], fill=None, outline=(212, 132, 255, 255), width=6, seed=74)
    # Iron chains binding diagonally
    for k in range(-2, 3):
        d.line([(cx - 270, cy + k * 42 - 30), (cx + 270, cy - k * 34 + 30)], fill=(96, 102, 118, 235), width=10)
    return im


def build_magnet_lodestone() -> Image.Image:
    im = Image.new("RGBA", (SZ, SZ), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    cx, cy = SZ // 2, SZ // 2
    # Heavy forged horseshoe U-magnet with asymmetrical hand-inked chamfers
    _draw_woodcut_ellipse(d, (cx - 240, cy - 210, cx + 240, cy + 250), fill=(58, 66, 82, 255), outline=INK, width=8)
    _draw_woodcut_ellipse(d, (cx - 125, cy - 115, cx + 125, cy + 135), fill=(0, 0, 0, 0), outline=INK, width=7)
    d.rectangle((cx - 255, cy - 250, cx + 255, cy - 30), fill=(0, 0, 0, 0))
    # Two vertical prongs (Left = Crimson North, Right = Cyan South) + copper coils
    _wobbly_poly(d, [(cx - 240, cy - 10), (cx - 125, cy - 10), (cx - 125, cy - 230), (cx - 240, cy - 230)], fill=(62, 70, 86, 255), outline=INK, width=7, seed=80)
    _wobbly_poly(d, [(cx + 125, cy - 10), (cx + 240, cy - 10), (cx + 240, cy - 230), (cx + 125, cy - 230)], fill=(62, 70, 86, 255), outline=INK, width=7, seed=81)
    _wobbly_poly(d, [(cx - 242, cy - 155), (cx - 123, cy - 155), (cx - 123, cy - 245), (cx - 242, cy - 245)], fill=(224, 48, 62, 255), outline=INK, width=6, seed=82)
    _wobbly_poly(d, [(cx + 123, cy - 155), (cx + 242, cy - 155), (cx + 242, cy - 245), (cx + 123, cy - 245)], fill=(46, 206, 242, 255), outline=INK, width=6, seed=83)
    # Copper coil windings
    for ci in range(4):
        yc = cy - 135 + ci * 28
        d.rectangle((cx - 248, yc, cx - 118, yc + 16), fill=(198, 118, 56, 255), outline=INK, width=4)
        d.rectangle((cx + 118, yc, cx + 248, yc + 16), fill=(198, 118, 56, 255), outline=INK, width=4)
    # Crackling electric rune arc between poles
    pts_arc = [(cx - 140, cy - 210), (cx - 65, cy - 245), (cx - 10, cy - 185), (cx + 55, cy - 252), (cx + 140, cy - 205)]
    d.line(pts_arc, fill=(145, 245, 255, 255), width=9)
    return im


def build_shield_pavise() -> Image.Image:
    im = Image.new("RGBA", (SZ, SZ), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    cx, cy = SZ // 2, SZ // 2
    # Tall medieval riveted iron-bound pavise shield
    pts = [
        (cx - 210, cy - 265), (cx, cy - 305), (cx + 210, cy - 265),
        (cx + 230, cy + 40), (cx + 150, cy + 225), (cx, cy + 315),
        (cx - 150, cy + 225), (cx - 230, cy + 40),
    ]
    _wobbly_poly(d, pts, fill=(76, 92, 112, 255), outline=INK, width=9, seed=90)
    # Central vertical steel ridge & golden heraldic cross
    _wobbly_poly(d, [(cx - 24, cy - 285), (cx + 24, cy - 285), (cx + 18, cy + 290), (cx - 18, cy + 290)], fill=(214, 174, 68, 255), outline=INK, width=5, seed=91)
    _wobbly_poly(d, [(cx - 195, cy - 45), (cx + 195, cy - 45), (cx + 195, cy - 5), (cx - 195, cy - 5)], fill=(214, 174, 68, 255), outline=INK, width=5, seed=92)
    _hatch_rect(d, (cx - 180, cy + 20, cx - 35, cy + 200), step=14, col=(18, 22, 28, 120), seed=93)
    # Rivets around perimeter
    for px, py in pts:
        _draw_woodcut_ellipse(d, (px - 10, py - 10, px + 10, py + 10), fill=(235, 205, 115, 255), outline=INK, width=3)
    return im


def build_crown_decree() -> Image.Image:
    im = Image.new("RGBA", (SZ, SZ), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    cx, cy = SZ // 2, SZ // 2
    # Unfurling royal parchment scroll with rolled woodcut ends
    _wobbly_poly(d, [(cx - 230, cy - 245), (cx + 230, cy - 245), (cx + 215, cy + 235), (cx - 215, cy + 235)], fill=(232, 212, 168, 255), outline=INK, width=7, seed=100)
    d.rectangle((cx - 265, cy - 280, cx + 265, cy - 225), fill=(176, 134, 64, 255), outline=INK, width=6)
    d.rectangle((cx - 255, cy + 215, cx + 255, cy + 270), fill=(176, 134, 64, 255), outline=INK, width=6)
    # Inked decree lines & gilded crest
    _wobbly_poly(d, [(cx - 110, cy - 110), (cx - 65, cy - 185), (cx, cy - 140), (cx + 65, cy - 185), (cx + 110, cy - 110)], fill=(238, 192, 54, 255), outline=INK, width=5, seed=101)
    for li in range(5):
        y_l = cy - 65 + li * 34
        d.line([(cx - 155, y_l), (cx + 155 - (li % 2) * 35, y_l)], fill=INK_SOFT, width=5)
    # Massive crimson wax seal at bottom center
    _draw_woodcut_ellipse(d, (cx - 64, cy + 88, cx + 64, cy + 216), fill=(184, 24, 34, 255), outline=INK, width=6)
    _draw_woodcut_ellipse(d, (cx - 44, cy + 108, cx + 44, cy + 196), fill=(218, 42, 48, 255), outline=(248, 204, 82, 255), width=4)
    return im


def build_plague_ice_flower() -> Image.Image:
    im = Image.new("RGBA", (SZ, SZ), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    cx, cy = SZ // 2, SZ // 2
    # Hitsugaya Daiguren Hyorinmaru 4-petal + 8-ray crystalline ice lotus
    for k in range(4):
        a = k * (math.pi * 0.5) + math.pi * 0.25
        px, py = cx + math.cos(a) * 290, cy + math.sin(a) * 290
        lx, ly = cx + math.cos(a - 0.35) * 145, cy + math.sin(a - 0.35) * 145
        rx, ry = cx + math.cos(a + 0.35) * 145, cy + math.sin(a + 0.35) * 145
        _wobbly_poly(d, [(cx, cy), (lx, ly), (px, py), (rx, ry)], fill=(94, 212, 248, 225), outline=(218, 250, 255, 255), width=5, seed=110 + k, wobble=1.5)
    for k in range(8):
        a = k * (math.tau / 8.0)
        d.line([(cx, cy), (cx + math.cos(a) * 330, cy + math.sin(a) * 330)], fill=(210, 248, 255, 240), width=6)
    _draw_woodcut_ellipse(d, (cx - 64, cy - 64, cx + 64, cy + 64), fill=(186, 244, 255, 245), outline=INK, width=5)
    return im


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    builders = {
        "mirror_artifact_25d.png": build_mirror_artifact,
        "oracle_astrolabe_25d.png": build_oracle_astrolabe,
        "phoenix_woodcut_25d.png": build_phoenix_woodcut,
        "jester_chaos_25d.png": build_jester_chaos,
        "hex_grimoire_25d.png": build_hex_grimoire,
        "magnet_lodestone_25d.png": build_magnet_lodestone,
        "shield_pavise_25d.png": build_shield_pavise,
        "crown_decree_25d.png": build_crown_decree,
        "plague_ice_flower_25d.png": build_plague_ice_flower,
    }
    sheet = Image.new("RGBA", (3 * 340, 3 * 340), (24, 18, 16, 255))
    for idx, (fname, fn) in enumerate(builders.items()):
        im = fn()
        im.save(OUT_DIR / fname)
        thumb = im.resize((320, 320), Image.Resampling.LANCZOS)
        gx, gy = (idx % 3) * 340 + 10, (idx // 3) * 340 + 10
        sheet.paste(thumb, (gx, gy), thumb)
        print(f"OK {fname}")
    sheet_path = Path(r"C:\Users\lostv\.gemini\antigravity\brain\bbdbfa05-ae04-40d3-887b-1696a0626a58\scratch\c4_woodcut_sprites_sheet.png")
    sheet_path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(sheet_path)
    print(f"SHEET: {sheet_path}")


if __name__ == "__main__":
    main()
