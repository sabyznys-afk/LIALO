"""Process Ouroboros serpent artwork into seamless dark-woodcut LIALO assets.

Removes solid white backgrounds cleanly via flood-fill + anti-aliased edge cleanup
(zero white halo), applies the hand-inked comic print pass, makes the body ribbon
tightly vertical & seamlessly tileable horizontally, and aligns heads/tail pivots.
"""

from __future__ import annotations

import argparse
from collections import deque
from pathlib import Path

from PIL import Image, ImageFilter
import numpy as np


def remove_white_bg_floodfill(img: Image.Image, white_thresh: int = 236, sat_thresh: int = 28) -> Image.Image:
    """Flood-fill remove exterior near-white background without punching holes in bright fangs/highlights."""
    rgba = img.convert("RGBA")
    arr = np.asarray(rgba, dtype=np.uint8).copy()
    h, w, _ = arr.shape
    r, g, b = arr[:, :, 0].astype(np.int16), arr[:, :, 1].astype(np.int16), arr[:, :, 2].astype(np.int16)
    luma = (r + g + b) // 3
    chroma = np.maximum(np.maximum(r, g), b) - np.minimum(np.minimum(r, g), b)
    is_bg_candidate = (luma >= white_thresh) & (chroma <= sat_thresh)

    visited = np.zeros((h, w), dtype=bool)
    q: deque[tuple[int, int]] = deque()
    for x in range(w):
        if is_bg_candidate[0, x]:
            visited[0, x] = True
            q.append((0, x))
        if is_bg_candidate[h - 1, x] and not visited[h - 1, x]:
            visited[h - 1, x] = True
            q.append((h - 1, x))
    for y in range(h):
        if is_bg_candidate[y, 0] and not visited[y, 0]:
            visited[y, 0] = True
            q.append((y, 0))
        if is_bg_candidate[y, w - 1] and not visited[y, w - 1]:
            visited[y, w - 1] = True
            q.append((y, w - 1))

    while q:
        cy, cx = q.popleft()
        for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
            if 0 <= ny < h and 0 <= nx < w and not visited[ny, nx] and is_bg_candidate[ny, nx]:
                visited[ny, nx] = True
                q.append((ny, nx))

    alpha = arr[:, :, 3].astype(np.float32)
    alpha[visited] = 0.0

    # Strip any 1px pale halo adjacent to transparent bg
    bg_mask = visited.astype(np.uint8)
    dilated = np.asarray(Image.fromarray(bg_mask * 255, mode="L").filter(ImageFilter.MaxFilter(5))) > 128
    pale_edge = dilated & (~visited) & (luma > 185) & (chroma < 40)
    alpha[pale_edge] *= 0.18
    # Darken surviving semi-transparent fringe so anti-aliasing blends cleanly onto dark background
    fringe = dilated & (~visited) & (alpha > 0) & (luma > 150) & (chroma < 45)
    arr[fringe, 0] = (arr[fringe, 0] * 0.25).astype(np.uint8)
    arr[fringe, 1] = (arr[fringe, 1] * 0.20).astype(np.uint8)
    arr[fringe, 2] = (arr[fringe, 2] * 0.20).astype(np.uint8)

    arr[:, :, 3] = np.clip(alpha, 0, 255).astype(np.uint8)
    return Image.fromarray(arr, mode="RGBA")


def stylize_ink_rgba(rgba: Image.Image) -> Image.Image:
    """Apply crisp woodcut ink contrast and dark contour reinforcement while keeping transparency exact."""
    arr = np.asarray(rgba, dtype=np.float32) / 255.0
    rgb = arr[:, :, :3]
    alpha = arr[:, :, 3]

    flat_rgb = np.asarray(rgba.convert("RGB").filter(ImageFilter.MedianFilter(size=3)), dtype=np.float32) / 255.0
    quant = np.floor(flat_rgb * 7.0 + 0.4) / 7.0
    paint = 0.52 * quant + 0.48 * rgb

    luma = 0.299 * rgb[:, :, 0] + 0.587 * rgb[:, :, 1] + 0.114 * rgb[:, :, 2]
    l_pad = np.pad(luma, 1, mode="edge")
    gx = -l_pad[:-2, :-2] + l_pad[:-2, 2:] - 2.0 * l_pad[1:-1, :-2] + 2.0 * l_pad[1:-1, 2:] - l_pad[2:, :-2] + l_pad[2:, 2:]
    gy = -l_pad[:-2, :-2] - 2.0 * l_pad[:-2, 1:-1] - l_pad[:-2, 2:] + l_pad[2:, :-2] + 2.0 * l_pad[2:, 1:-1] + l_pad[2:, 2:]
    ink = np.clip((np.sqrt(gx * gx + gy * gy) - 0.22) * 3.0, 0.0, 1.0) * (alpha > 0.25)

    ink_col = np.array([0.04, 0.025, 0.025], dtype=np.float32)
    out_rgb = np.clip(paint * (1.0 - ink[:, :, None] * 0.85) + ink_col * (ink[:, :, None] * 0.85), 0.0, 1.0)
    out = np.dstack([out_rgb, alpha])
    return Image.fromarray((out * 255.0).astype(np.uint8), mode="RGBA")


def trim_and_fit(rgba: Image.Image, target_w: int, target_h: int, pad: int = 8) -> Image.Image:
    bbox = rgba.getbbox()
    if bbox:
        rgba = rgba.crop(bbox)
    cw = max(1, target_w - pad * 2)
    ch = max(1, target_h - pad * 2)
    scale = min(cw / max(1, rgba.width), ch / max(1, rgba.height))
    nw = max(1, int(round(rgba.width * scale)))
    nh = max(1, int(round(rgba.height * scale)))
    resized = rgba.resize((nw, nh), Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    canvas.paste(resized, ((target_w - nw) // 2, (target_h - nh) // 2), resized)
    return canvas


def build_seamless_body_strip(src_img: Image.Image, target_w: int = 1024, target_h: int = 256) -> Image.Image:
    """Crop tightly around horizontal serpent ribbon, make top/bottom crisp, and crossfade horizontally for tiling."""
    rgba = stylize_ink_rgba(remove_white_bg_floodfill(src_img))
    arr = np.asarray(rgba, dtype=np.uint8)
    # Find vertical band spanning central serpent body (ignoring outer white margins)
    alpha_row = arr[:, :, 3].mean(axis=1)
    ys = np.where(alpha_row > 85.0)[0]
    if len(ys) > 20:
        # Trim slightly inset to ensure clean continuous edges across UV v=0..1
        y0 = int(ys[0]) + 4
        y1 = int(ys[-1]) - 4
        if y1 - y0 > 32:
            rgba = rgba.crop((12, y0, max(13, rgba.width - 12), y1))
    strip = rgba.resize((target_w, target_h), Image.Resampling.LANCZOS)
    s_arr = np.asarray(strip, dtype=np.float32)

    # Period-aware subtle seam wrap (18px cosine blend) so diamonds don't ghost across 128px
    blend_w = 20
    u = np.linspace(0.0, 1.0, blend_w, dtype=np.float32)[None, :, None]
    w_blend = 0.5 - 0.5 * np.cos(u * np.pi)
    left_slice = s_arr[:, :blend_w, :].copy()
    right_slice = s_arr[:, target_w - blend_w:, :].copy()
    s_arr[:, :blend_w, :] = right_slice * (1.0 - w_blend) + left_slice * w_blend
    s_arr[:, target_w - blend_w:, :] = left_slice * (1.0 - w_blend) + right_slice * w_blend
    mid_col = 0.5 * (s_arr[:, 0:1, :] + s_arr[:, -1:, :])
    s_arr[:, 0:1, :] = mid_col
    s_arr[:, -1:, :] = mid_col
    s_arr[:, :, 3] = np.maximum(s_arr[:, :, 3], 248.0)
    return Image.fromarray(np.clip(s_arr, 0, 255).astype(np.uint8), mode="RGBA")


def build_straight_tail(im_tail: Image.Image, body_strip: Image.Image, target_w: int = 384, target_h: int = 160) -> Image.Image:
    """Use the straight spear+spined shaft on the left and splice straight crimson scales onto the right join."""
    t_clean = remove_white_bg_floodfill(im_tail).transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    tail_rgba = trim_and_fit(stylize_ink_rgba(t_clean), target_w, target_h, pad=8)
    t_arr = np.asarray(tail_rgba, dtype=np.float32)

    # Crop away the curved hook on the right (>= 56% width) and replace smoothly with straight tapered scales
    join_x = int(target_w * 0.52)
    fade_w = 28
    # Build tapered straight scale tail-base from body_strip
    b_res = body_strip.resize((target_w, 72), Image.Resampling.LANCZOS)
    base_canvas = Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    base_canvas.paste(b_res, (0, (target_h - 72) // 2), b_res)
    b_arr = np.asarray(base_canvas, dtype=np.float32)

    # Slight vertical taper on the base from join_x toward right end (stays centered on spine!)
    out = np.zeros_like(t_arr)
    for x in range(target_w):
        if x < join_x:
            out[:, x, :] = t_arr[:, x, :]
        elif x < join_x + fade_w:
            a = float(x - join_x) / float(fade_w)
            w = 0.5 - 0.5 * np.cos(a * np.pi)
            # Zero any stray hook outside central spine band
            t_col = t_arr[:, x, :].copy()
            out[:, x, :] = t_col * (1.0 - w) + b_arr[:, x, :] * w
        else:
            out[:, x, :] = b_arr[:, x, :]

    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), mode="RGBA")


def main() -> None:
    parser = argparse.ArgumentParser(description="Build seamless Ouroboros serpent loading assets.")
    parser.add_argument("--out-dir", default="d:/downpour-godot/assets/ui")
    parser.add_argument("--head-open", required=True)
    parser.add_argument("--head-closed", required=True)
    parser.add_argument("--body-strip", required=True)
    parser.add_argument("--tail", required=True)
    args = parser.parse_args()

    out_dir = Path(args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)

    with Image.open(args.head_open) as im_ho:
        ho = trim_and_fit(stylize_ink_rgba(remove_white_bg_floodfill(im_ho)), 512, 360, pad=12)
        ho.save(out_dir / "ouroboros_head_open.png", format="PNG", optimize=True)
        print("OK ouroboros_head_open.png")

    with Image.open(args.head_closed) as im_hc:
        hc = trim_and_fit(stylize_ink_rgba(remove_white_bg_floodfill(im_hc)), 512, 360, pad=12)
        hc.save(out_dir / "ouroboros_head_closed.png", format="PNG", optimize=True)
        print("OK ouroboros_head_closed.png")

    with Image.open(args.body_strip) as im_b:
        body = build_seamless_body_strip(im_b, 1024, 256)
        body.save(out_dir / "ouroboros_body_strip.png", format="PNG", optimize=True)
        print("OK ouroboros_body_strip.png")

    with Image.open(args.tail) as im_t:
        tail = build_straight_tail(im_t, body, 384, 160)
        tail.save(out_dir / "ouroboros_tail.png", format="PNG", optimize=True)
        print("OK ouroboros_tail.png")


if __name__ == "__main__":
    main()
