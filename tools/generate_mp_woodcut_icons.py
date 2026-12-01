import math
import os
from PIL import Image, ImageDraw, ImageFilter

ICON_OUT = r"d:\downpour-godot\assets\ui\icons"
UI_OUT = r"d:\downpour-godot\assets\ui"
INK = (24, 16, 12, 255)
INK_SOFT = (46, 30, 20, 220)
GOLD_HI = (252, 224, 128, 255)
GOLD_MID = (218, 164, 62, 255)
GOLD_DK = (138, 92, 28, 255)
STEEL_HI = (232, 240, 248, 255)
STEEL_MID = (158, 174, 192, 255)
STEEL_DK = (88, 102, 120, 255)
CRIMSON_HI = (246, 92, 92, 255)
CRIMSON_DK = (152, 28, 34, 255)
CYAN_HI = (118, 242, 255, 255)
CYAN_DK = (34, 146, 178, 255)
EMERALD_HI = (122, 245, 162, 255)
EMERALD_DK = (36, 142, 76, 255)
WOOD_MID = (134, 82, 42, 255)
PARCH_HI = (246, 232, 198, 255)
PARCH_DK = (196, 172, 126, 255)


def make_canvas(sz=512):
    img = Image.new("RGBA", (sz, sz), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


def add_hatch(d: ImageDraw.ImageDraw, cx, cy, r, step=16, col=INK_SOFT, width=3):
    for o in range(-r, r, step):
        d.line([(cx - r, cy + o), (cx + o, cy - r)], fill=col, width=width)


def finish_icon(img: Image.Image, name: str, out_sz=128):
    # Add crisp subtle dark drop outline for maximum UI contrast over any wood/velvet background
    alpha = img.split()[3]
    sil = Image.new("RGBA", img.size, INK)
    dil = alpha.filter(ImageFilter.MaxFilter(9))
    sil.putalpha(dil)
    comp = Image.alpha_composite(sil, img)
    out = comp.resize((out_sz, out_sz), Image.Resampling.LANCZOS)
    path = os.path.join(ICON_OUT, f"icon_{name}.png")
    out.save(path)
    return path


def draw_poly_shaded(d, pts, fill, outline=INK, width=10):
    d.polygon(pts, fill=fill)
    d.line(pts + [pts[0]], fill=outline, width=width, joint="curve")


def gen_mp_parry():
    img, d = make_canvas()
    # Two crossed curved sabers + fiery parry spark at center
    for sign in (-1, 1):
        # Blade
        pts = [
            (256 - sign * 155, 390),
            (256 - sign * 125, 360),
            (256 + sign * 138, 108),
            (256 + sign * 172, 92),
            (256 + sign * 156, 134),
            (256 - sign * 105, 382),
        ]
        draw_poly_shaded(d, pts, STEEL_HI if sign == 1 else STEEL_MID, INK, 10)
        # Crossguard + grip
        gx, gy = 256 - sign * 136, 372
        d.line([(gx - sign * 42, gy - 44), (gx + sign * 42, gy + 44)], fill=INK, width=26)
        d.line([(gx - sign * 38, gy - 40), (gx + sign * 38, gy + 40)], fill=GOLD_MID, width=14)
        d.line([(gx, gy), (gx - sign * 58, gy + 58)], fill=INK, width=24)
        d.line([(gx, gy), (gx - sign * 52, gy + 52)], fill=WOOD_MID, width=14)
        d.ellipse([gx - sign * 68 - 16, gy + 68 - 16, gx - sign * 68 + 16, gy + 68 + 16], fill=GOLD_HI, outline=INK, width=6)
    # 8-point collision spark at crossing
    spark = []
    for k in range(16):
        a = k * math.pi / 8.0
        r = 74 if k % 2 == 0 else 24
        spark.append((256 + math.cos(a) * r, 232 + math.sin(a) * r))
    draw_poly_shaded(d, spark, GOLD_HI, INK, 8)
    return finish_icon(img, "mp_parry")


def gen_mp_overdrive():
    img, d = make_canvas()
    # Radiant sunburst crown + twin jagged lightning bolts
    crown = [(110, 310), (140, 175), (200, 238), (256, 128), (312, 238), (372, 175), (402, 310), (382, 360), (130, 360)]
    draw_poly_shaded(d, crown, GOLD_MID, INK, 11)
    d.rectangle([136, 322, 376, 356], fill=GOLD_HI, outline=INK, width=7)
    # Twin lightning bolts flanking crown
    for sign in (-1, 1):
        bx = 256 + sign * 116
        bolt = [(bx + sign * 18, 86), (bx - sign * 38, 224), (bx + sign * 10, 224), (bx - sign * 28, 396), (bx + sign * 48, 206), (bx - sign * 4, 206)]
        draw_poly_shaded(d, bolt, EMERALD_HI, INK, 8)
    d.ellipse([236, 236, 276, 276], fill=CRIMSON_HI, outline=INK, width=7)
    return finish_icon(img, "mp_overdrive")


def gen_mp_ghost():
    img, d = make_canvas()
    # Hooded Theodoric-style spectral cloak + glowing cyan lantern
    cloak = [(116, 430), (134, 210), (190, 96), (256, 66), (322, 96), (378, 210), (396, 430), (320, 392), (256, 436), (192, 392)]
    draw_poly_shaded(d, cloak, STEEL_DK, INK, 11)
    # Hood void + piercing glowing eyes
    hood = [(186, 148), (256, 102), (326, 148), (314, 246), (256, 272), (198, 246)]
    draw_poly_shaded(d, hood, INK, INK, 6)
    d.ellipse([214, 178, 244, 202], fill=CYAN_HI)
    d.ellipse([268, 178, 298, 202], fill=CYAN_HI)
    # Spectral brass lantern held at side
    d.rectangle([308, 266, 392, 364], fill=GOLD_MID, outline=INK, width=9)
    d.rectangle([324, 282, 376, 348], fill=CYAN_HI, outline=INK, width=6)
    d.polygon([(300, 266), (350, 226), (400, 266)], fill=GOLD_DK, outline=INK, width=8)
    return finish_icon(img, "mp_ghost")


def gen_mp_blood_draw():
    img, d = make_canvas()
    # Two splayed cursed parchment cards + heavy crimson drop
    for ang, dx, col in [(-14, -36, PARCH_DK), (10, 28, PARCH_HI)]:
        # Simple tilted card poly
        c = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
        cd = ImageDraw.Draw(c)
        cd.rounded_rectangle([168, 102, 344, 348], radius=22, fill=col, outline=INK, width=12)
        cd.rounded_rectangle([188, 122, 324, 328], radius=12, outline=CRIMSON_DK, width=5)
        c = c.rotate(ang, resample=Image.Resampling.BICUBIC, center=(256, 240))
        img = Image.alpha_composite(img, c)
    d = ImageDraw.Draw(img)
    # Heavy crimson blood drop in foreground
    drop = [(256, 186), (320, 294), (326, 344), (296, 394), (256, 414), (216, 394), (186, 344), (192, 294)]
    draw_poly_shaded(d, drop, CRIMSON_HI, INK, 11)
    d.ellipse([226, 304, 250, 342], fill=(255, 198, 198, 230))
    return finish_icon(img, "mp_blood_draw")


def gen_mp_execution():
    img, d = make_canvas()
    # Guillotine diagonal axe blade + bloodied crimson edge
    frame = [(116, 410), (144, 96), (368, 96), (396, 410), (356, 410), (336, 134), (176, 134), (156, 410)]
    draw_poly_shaded(d, frame, WOOD_MID, INK, 10)
    blade = [(158, 150), (354, 150), (354, 286), (158, 354)]
    draw_poly_shaded(d, blade, STEEL_HI, INK, 11)
    edge = [(158, 328), (354, 260), (354, 286), (158, 354)]
    draw_poly_shaded(d, edge, CRIMSON_HI, INK, 6)
    # Crosshair notch at bottom
    d.ellipse([216, 354, 296, 424], fill=CRIMSON_DK, outline=INK, width=9)
    return finish_icon(img, "mp_execution")


def gen_mp_grand_seal():
    img, d = make_canvas()
    # Sacred double concentric gold circle + 4 suit-diamond rune arms
    d.ellipse([86, 86, 426, 426], outline=INK, width=24)
    d.ellipse([90, 90, 422, 422], outline=GOLD_MID, width=12)
    d.ellipse([142, 142, 370, 370], outline=INK, width=16)
    d.ellipse([146, 146, 366, 366], outline=CYAN_HI, width=8)
    star = []
    for k in range(8):
        a = k * math.pi / 4.0
        r = 198 if k % 2 == 0 else 72
        star.append((256 + math.cos(a) * r, 256 + math.sin(a) * r))
    draw_poly_shaded(d, star, GOLD_HI, INK, 9)
    d.ellipse([214, 214, 298, 298], fill=CYAN_HI, outline=INK, width=9)
    return finish_icon(img, "mp_grand_seal")


def gen_mp_shield_reflect():
    img, d = make_canvas()
    # Gothic iron kite shield + rebounding golden shock arc
    sh = [(126, 110), (326, 110), (326, 264), (226, 412), (126, 264)]
    draw_poly_shaded(d, sh, STEEL_MID, INK, 11)
    inner = [(152, 136), (300, 136), (300, 254), (226, 370), (152, 254)]
    draw_poly_shaded(d, inner, STEEL_HI, GOLD_MID, 7)
    d.line([(226, 136), (226, 370)], fill=INK, width=8)
    # Rebound chevron arrows shooting right-upward
    arr = [(288, 252), (402, 134), (356, 128), (434, 98), (416, 178), (398, 142), (306, 276)]
    draw_poly_shaded(d, arr, CYAN_HI, INK, 9)
    return finish_icon(img, "mp_shield_reflect")


def gen_mp_target():
    img, d = make_canvas()
    # Brass duelist compass crosshair + crimson ruby center
    d.ellipse([112, 112, 400, 400], outline=INK, width=26)
    d.ellipse([116, 116, 396, 396], outline=GOLD_MID, width=14)
    d.ellipse([176, 176, 336, 336], outline=INK, width=18)
    d.ellipse([180, 180, 332, 332], outline=GOLD_HI, width=8)
    for dx, dy in [(1, 0), (-1, 0), (0, 1), (0, -1)]:
        d.line([(256 + dx * 66, 256 + dy * 66), (256 + dx * 184, 256 + dy * 184)], fill=INK, width=24)
        d.line([(256 + dx * 68, 256 + dy * 68), (256 + dx * 180, 256 + dy * 180)], fill=GOLD_HI, width=10)
    d.ellipse([228, 228, 284, 284], fill=CRIMSON_HI, outline=INK, width=8)
    return finish_icon(img, "mp_target")


def gen_mp_combo_clash():
    img, d = make_canvas()
    # Colliding left & right tilted cards + starburst shockwave
    for ang, cx, col in [(-18, 182, CRIMSON_HI), (18, 330, CYAN_HI)]:
        c = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
        cd = ImageDraw.Draw(c)
        cd.rounded_rectangle([cx - 82, 134, cx + 82, 378], radius=20, fill=PARCH_HI, outline=INK, width=11)
        cd.rounded_rectangle([cx - 64, 154, cx + 64, 358], radius=10, fill=col, outline=INK, width=6)
        c = c.rotate(ang, resample=Image.Resampling.BICUBIC, center=(cx, 256))
        img = Image.alpha_composite(img, c)
    d = ImageDraw.Draw(img)
    star = []
    for k in range(12):
        a = k * math.pi / 6.0
        r = 92 if k % 2 == 0 else 32
        star.append((256 + math.cos(a) * r, 256 + math.sin(a) * r))
    draw_poly_shaded(d, star, GOLD_HI, INK, 9)
    return finish_icon(img, "mp_combo_clash")


def gen_mp_round_bell():
    img, d = make_canvas()
    # Ornate bronze tournament bell + sound wave arcs
    bell = [(178, 138), (256, 108), (334, 138), (364, 304), (402, 352), (110, 352), (148, 304)]
    draw_poly_shaded(d, bell, GOLD_MID, INK, 11)
    d.ellipse([228, 80, 284, 126], fill=GOLD_DK, outline=INK, width=8)
    d.ellipse([224, 344, 288, 404], fill=GOLD_HI, outline=INK, width=9)
    # Clapper + wave arcs
    d.arc([64, 150, 136, 330], 120, 240, fill=GOLD_HI, width=12)
    d.arc([376, 150, 448, 330], -60, 60, fill=GOLD_HI, width=12)
    return finish_icon(img, "mp_round_bell")


def gen_mp_chronos():
    img, d = make_canvas()
    # Winged bronze pocket watch + rewind arrow arc
    d.ellipse([136, 136, 376, 376], fill=PARCH_HI, outline=INK, width=18)
    d.ellipse([144, 144, 368, 368], outline=GOLD_MID, width=12)
    d.rectangle([232, 82, 280, 140], fill=GOLD_MID, outline=INK, width=8)
    d.ellipse([218, 56, 294, 102], outline=INK, width=10)
    # Hands
    d.line([(256, 256), (256, 184)], fill=INK, width=14)
    d.line([(256, 256), (314, 284)], fill=CRIMSON_DK, width=12)
    # Counter-clockwise cyan rewind arc
    d.arc([94, 94, 418, 418], 40, 290, fill=CYAN_HI, width=14)
    draw_poly_shaded(d, [(94, 232), (138, 178), (168, 246)], CYAN_HI, INK, 7)
    return finish_icon(img, "mp_chronos")


def gen_mp_vortex():
    img, d = make_canvas()
    # Four spiraling suit-colored vortex arms around central rune core
    cols = [CRIMSON_HI, EMERALD_HI, GOLD_HI, CYAN_HI]
    for arm in range(4):
        base_a = arm * math.pi * 0.5
        pts = []
        for s in range(10):
            u = s / 9.0
            a = base_a + u * 1.9
            r = 38 + u * 155
            pts.append((256 + math.cos(a) * r, 256 + math.sin(a) * r))
        for s in range(len(pts) - 1):
            d.line([pts[s], pts[s + 1]], fill=INK, width=30 - s * 2)
            d.line([pts[s], pts[s + 1]], fill=cols[arm], width=18 - s)
    d.ellipse([212, 212, 300, 300], fill=GOLD_HI, outline=INK, width=10)
    return finish_icon(img, "mp_vortex")


def gen_arena_clash_ring():
    sz = 512
    img = Image.new("RGBA", (sz, sz), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = 256
    d.ellipse([26, 26, sz - 26, sz - 26], outline=(245, 206, 98, 225), width=12)
    d.ellipse([54, 54, sz - 54, sz - 54], outline=(255, 234, 152, 180), width=5)
    d.ellipse([96, 96, sz - 96, sz - 96], outline=(215, 162, 58, 150), width=4)
    # Engraved radial runic ticks & diamond points
    for k in range(24):
        a = k * (math.tau / 24.0)
        r1 = 198 if (k % 3 == 0) else 206
        r2 = 228
        p1 = (c + math.cos(a) * r1, c + math.sin(a) * r1)
        p2 = (c + math.cos(a) * r2, c + math.sin(a) * r2)
        d.line([p1, p2], fill=(255, 228, 134, 220), width=7 if k % 3 == 0 else 3)
        if k % 6 == 0:
            rm = 180
            pts = [
                (c + math.cos(a) * (rm + 16), c + math.sin(a) * (rm + 16)),
                (c + math.cos(a + 0.06) * rm, c + math.sin(a + 0.06) * rm),
                (c + math.cos(a) * (rm - 16), c + math.sin(a) * (rm - 16)),
                (c + math.cos(a - 0.06) * rm, c + math.sin(a - 0.06) * rm),
            ]
            d.polygon(pts, fill=(255, 236, 162, 235))
    out = img.resize((256, 256), Image.Resampling.LANCZOS)
    p = os.path.join(UI_OUT, "mp_card_clash_ring.png")
    out.save(p)
    return p


def main():
    os.makedirs(ICON_OUT, exist_ok=True)
    paths = [
        gen_mp_parry(),
        gen_mp_overdrive(),
        gen_mp_ghost(),
        gen_mp_blood_draw(),
        gen_mp_execution(),
        gen_mp_grand_seal(),
        gen_mp_shield_reflect(),
        gen_mp_target(),
        gen_mp_combo_clash(),
        gen_mp_round_bell(),
        gen_mp_chronos(),
        gen_mp_vortex(),
        gen_arena_clash_ring(),
    ]
    for p in paths:
        print("GENERATED:", p)
    print(f"DONE: {len(paths)} MP assets generated cleanly.")


if __name__ == "__main__":
    main()
