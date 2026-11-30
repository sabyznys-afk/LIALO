"""Extract clean 2.5D cutout + emissive lantern/eyes layers from sheet_theodoric.png."""
from collections import deque
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

SRC = Path(r"d:\downpour-godot\assets\story\sheets\sheet_theodoric.png")
OUT_BODY = Path(r"d:\downpour-godot\assets\story\sheets\theodoric_25d_body.png")
OUT_GLOW = Path(r"d:\downpour-godot\assets\story\sheets\theodoric_25d_lantern_glow.png")

W_OUT, H_OUT = 768, 1024


def _is_outer_parchment(r: int, g: int, b: int, x: int, y: int, w: int, h: int) -> bool:
    mx = max(r, g, b)
    mn = min(r, g, b)
    # Strong cyan lantern / face glow is always kept!
    if b > r + 14 and g > r + 12 and b > 65:
        return False
    # True black woodcut outline & pitch-black hood shadow inside center band is kept
    # unless it's an outer corner stain
    nx = x / float(w)
    ny = y / float(h)
    # Far outer parchment & left background barrels/wall behind the hood outline
    in_margin = (nx < 0.14 or nx > 0.93 or ny < 0.08)
    if in_margin and mx > 18:
        return True
    if nx < 0.35 and ny < 0.64 and mx > 10 and not (b > r + 10):
        return True
    if ny > 0.86 and (r - b) >= 6 and mx > 35:
        return True
    # Mottled warm brown/olive/khaki paper backdrop (red/green >= blue, dull saturation)
    if mx > 46 and (r - b) >= 8 and (g - b) >= 4:
        # Protect metallic bronze lantern frame & hand/clasp inside central silhouette
        if nx > 0.24 and nx < 0.88 and ny > 0.24 and ny < 0.90:
            return mx > 92 and (r - b) >= 18 and (g - b) >= 14 and b < 85
        return True
    if mx > 105 and (mx - mn) < 32:
        return True
    return False


def build() -> None:
    img = Image.open(SRC).convert("RGBA")
    w, h = img.size
    px = img.load()

    # Step 1: Border-seeded flood-fill to carve away outer mottled parchment background
    bg = bytearray(w * h)
    q: deque[tuple[int, int]] = deque()
    for x in range(w):
        for y in (0, h - 1):
            bg[y * w + x] = 1
            q.append((x, y))
    for y in range(1, h - 1):
        for x in (0, w - 1):
            bg[y * w + x] = 1
            q.append((x, y))

    while q:
        cx, cy = q.popleft()
        for nx, ny in ((cx + 1, cy), (cx - 1, cy), (cx, cy + 1), (cx, cy - 1)):
            if 0 <= nx < w and 0 <= ny < h:
                idx = ny * w + nx
                if not bg[idx]:
                    r, g, b, _ = px[nx, ny]
                    if _is_outer_parchment(r, g, b, nx, ny, w, h):
                        bg[idx] = 1
                        q.append((nx, ny))

    # Step 2: Connected-component filter on foreground -> keep ONLY largest connected body!
    comp_id = [-1] * (w * h)
    best_comp = -1
    best_size = 0
    cur_id = 0
    for y in range(h):
        for x in range(w):
            i0 = y * w + x
            if bg[i0] or comp_id[i0] != -1:
                continue
            comp_id[i0] = cur_id
            cq: deque[int] = deque([i0])
            cnt = 0
            while cq:
                ci = cq.popleft()
                cnt += 1
                cx, cy = ci % w, ci // w
                for nx, ny in ((cx + 1, cy), (cx - 1, cy), (cx, cy + 1), (cx, cy - 1)):
                    if 0 <= nx < w and 0 <= ny < h:
                        ni = ny * w + nx
                        if not bg[ni] and comp_id[ni] == -1:
                            comp_id[ni] = cur_id
                            cq.append(ni)
            if cnt > best_size:
                best_size = cnt
                best_comp = cur_id
            cur_id += 1

    # Also smooth out outer jagged parchment islands via 2px erosion -> dilation (morphological opening)
    alpha_img = Image.new("L", (w, h), 0)
    apx = alpha_img.load()
    for y in range(h):
        off = y * w
        for x in range(w):
            if comp_id[off + x] == best_comp:
                apx[x, y] = 255

    alpha_open = alpha_img.filter(ImageFilter.MinFilter(5)).filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(1.2))
    ac_px = alpha_open.load()

    body = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    bpx = body.load()
    glow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    gpx = glow.load()

    for y in range(h):
        for x in range(w):
            a = ac_px[x, y]
            if a < 12:
                continue
            r, g, b, _ = px[x, y]
            bpx[x, y] = (r, g, b, a)
            cyan_excess = min(b, g) - r
            if (b > r + 15 and g > r + 13 and b > 68) or cyan_excess > 20:
                intensity = min(255, int((cyan_excess * 2.5 + b * 0.45) * (a / 255.0)))
                gpx[x, y] = (min(255, int(r * 0.55 + 55)), min(255, g + 35), min(255, b + 48), intensity)

    # Subtle eerie cyan pinprick pupils inside Theodoric's shadowed eyes (matching sheet_theodoric coords ~0.467, 0.258 & 0.543, 0.258)
    g_draw = ImageDraw.Draw(glow)
    for ex_r, ey_r in ((0.468, 0.264), (0.542, 0.262)):
        ex, ey = int(w * ex_r), int(h * ey_r)
        g_draw.ellipse((ex - 4, ey - 3, ex + 4, ey + 3), fill=(115, 245, 255, 210))

    bbox = body.getbbox()
    if bbox:
        bx0, by0, bx1, by1 = bbox
        cw, ch = bx1 - bx0, by1 - by0
        body_c = body.crop(bbox)
        glow_c = glow.crop(bbox)
        scale = min((W_OUT * 0.94) / max(1, cw), (H_OUT * 0.96) / max(1, ch))
        nw, nh = max(1, int(round(cw * scale))), max(1, int(round(ch * scale)))
        body_r = body_c.resize((nw, nh), Image.Resampling.LANCZOS)
        glow_r = glow_c.resize((nw, nh), Image.Resampling.LANCZOS)

        out_b = Image.new("RGBA", (W_OUT, H_OUT), (0, 0, 0, 0))
        out_g = Image.new("RGBA", (W_OUT, H_OUT), (0, 0, 0, 0))
        ox = (W_OUT - nw) // 2
        oy = H_OUT - nh - 4
        out_b.paste(body_r, (ox, oy))
        out_g.paste(glow_r, (ox, oy))
    else:
        out_b = body.resize((W_OUT, H_OUT), Image.Resampling.LANCZOS)
        out_g = glow.resize((W_OUT, H_OUT), Image.Resampling.LANCZOS)

    out_b.save(OUT_BODY)
    out_g.save(OUT_GLOW)
    print(f"Refined {OUT_BODY} ({out_b.size}) and {OUT_GLOW} ({out_g.size})")


if __name__ == "__main__":
    build()
