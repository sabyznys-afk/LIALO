"""Generalized 2.5D cutout + emissive accent layer extractor for all 15 LIALO characters."""
import argparse
import json
from collections import deque
from pathlib import Path
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
W_OUT, H_OUT = 768, 1024


def _corner_bg_color(px, w: int, h: int) -> tuple[float, float, float]:
    samples = []
    for cx, cy in ((4, 4), (w - 5, 4), (4, h - 5), (w - 5, h - 5), (w // 2, 4)):
        r, g, b, _ = px[cx, cy]
        samples.append((r, g, b))
    mr = sum(s[0] for s in samples) / len(samples)
    mg = sum(s[1] for s in samples) / len(samples)
    mb = sum(s[2] for s in samples) / len(samples)
    return (mr, mg, mb)


def _is_bg_pixel(r: int, g: int, b: int, bg_rgb: tuple[float, float, float]) -> bool:
    br, bg_c, bb = bg_rgb
    dist = abs(r - br) + abs(g - bg_c) + abs(b - bb)
    lum = (r + g + b) / 3.0
    sat = max(r, g, b) - min(r, g, b)
    # Uniform light parchment / cream backdrop near sampled corner tone
    if dist < 95 and lum > 155 and sat < 58:
        return True
    if lum > 215 and sat < 42:
        return True
    return False


def _is_pure_interior_bg(r: int, g: int, b: int, bg_rgb: tuple[float, float, float]) -> bool:
    """Strict match for enclosed flat off-white/cream canvas pockets inside props/arms."""
    br, bg_c, bb = bg_rgb
    dist = abs(r - br) + abs(g - bg_c) + abs(b - bb)
    lum = (r + g + b) / 3.0
    sat = max(r, g, b) - min(r, g, b)
    return dist < 26 and lum > 232.0 and sat < 18


def _extract_glow_pixel(r: int, g: int, b: int, a: int, mode: str) -> tuple[int, int, int, int] | None:
    if a < 40:
        return None
    mx = max(r, g, b)
    mn = min(r, g, b)
    sat = mx - mn
    scale = a / 255.0

    if mode == "gold":
        if r > 150 and g > 105 and b < 135 and (r - b) > 55:
            ia = min(255, int(((r - b) * 1.45 + g * 0.35) * scale))
            return (min(255, r + 24), min(255, g + 18), min(255, int(b * 0.6)), ia)
    elif mode == "amber":
        if r > 155 and g > 75 and b < 110 and (r - b) > 70:
            ia = min(255, int(((r - b) * 1.5 + 30) * scale))
            return (min(255, r + 28), min(255, g + 22), min(255, int(b * 0.5)), ia)
    elif mode == "crimson":
        if r > 125 and (r - g) > 42 and (r - b) > 42:
            ia = min(255, int(((r - max(g, b)) * 2.1 + r * 0.35) * scale))
            return (min(255, r + 36), min(255, int(g * 0.55 + 20)), min(255, int(b * 0.55 + 25)), ia)
    elif mode == "cyan":
        if b > r + 18 and g > r + 14 and b > 72:
            ce = min(b, g) - r
            ia = min(255, int((ce * 2.4 + b * 0.42) * scale))
            return (min(255, int(r * 0.55 + 45)), min(255, g + 34), min(255, b + 46), ia)
    elif mode == "emerald":
        if g > r + 20 and g >= b - 10 and g > 72 and sat > 24:
            ia = min(255, int(((g - r) * 2.1 + g * 0.35) * scale))
            return (min(255, int(r * 0.5 + 28)), min(255, g + 42), min(255, b + 28), ia)
    elif mode == "violet":
        if b > g + 16 and r > g + 10 and b > 80:
            ia = min(255, int(((min(r, b) - g) * 2.3 + b * 0.35) * scale))
            return (min(255, r + 35), min(255, int(g * 0.5 + 20)), min(255, b + 42), ia)
    return None


def process_character(src_path: Path, out_dir: Path, char_id: str, glow_mode: str = "gold") -> None:
    out_dir.mkdir(parents=True, exist_ok=True)
    img = Image.open(src_path).convert("RGBA")
    w, h = img.size
    px = img.load()
    bg_rgb = _corner_bg_color(px, w, h)

    # 1. Border-seeded flood fill for clean outer parchment removal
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
                    if _is_bg_pixel(r, g, b, bg_rgb):
                        bg[idx] = 1
                        q.append((nx, ny))

    # 1b. Enclosed pure-backdrop pockets (e.g. inside crook hook or behind crossed blades)
    pocket_vis = bytearray(w * h)
    for y in range(h):
        for x in range(w):
            i0 = y * w + x
            if bg[i0] or pocket_vis[i0]:
                continue
            r0, g0, b0, _ = px[x, y]
            if not _is_pure_interior_bg(r0, g0, b0, bg_rgb):
                continue
            pocket_vis[i0] = 1
            pq: deque[int] = deque([i0])
            pocket_cells: list[int] = []
            while pq:
                pi = pq.popleft()
                pocket_cells.append(pi)
                px_c, py_c = pi % w, pi // w
                for nx, ny in ((px_c + 1, py_c), (px_c - 1, py_c), (px_c, py_c + 1), (px_c, py_c - 1)):
                    if 0 <= nx < w and 0 <= ny < h:
                        ni = ny * w + nx
                        if not bg[ni] and not pocket_vis[ni]:
                            rn, gn, bn, _ = px[nx, ny]
                            if _is_pure_interior_bg(rn, gn, bn, bg_rgb):
                                pocket_vis[ni] = 1
                                pq.append(ni)
            if len(pocket_cells) >= 35:
                for pi in pocket_cells:
                    bg[pi] = 1
                    px_c, py_c = pi % w, pi // w
                    for nx, ny in ((px_c + 1, py_c), (px_c - 1, py_c), (px_c, py_c + 1), (px_c, py_c - 1)):
                        if 0 <= nx < w and 0 <= ny < h:
                            ni = ny * w + nx
                            if not bg[ni]:
                                rn, gn, bn, _ = px[nx, ny]
                                if _is_bg_pixel(rn, gn, bn, bg_rgb):
                                    bg[ni] = 1

    # 2. Connected components -> keep largest main character silhouette (+ sizable adjacent parts > 1.5%)
    comp_id = [-1] * (w * h)
    comp_sizes: list[int] = []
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
            comp_sizes.append(cnt)
            cur_id += 1

    max_sz = max(comp_sizes) if comp_sizes else 0
    keep_comps = {i for i, sz in enumerate(comp_sizes) if sz >= max(120, int(max_sz * 0.02))}

    alpha_img = Image.new("L", (w, h), 0)
    apx = alpha_img.load()
    for y in range(h):
        off = y * w
        for x in range(w):
            if comp_id[off + x] in keep_comps:
                apx[x, y] = 255

    alpha_clean = alpha_img.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(0.85))
    ac_px = alpha_clean.load()

    body = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    bpx = body.load()
    glow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    gpx = glow.load()

    for y in range(h):
        for x in range(w):
            a = ac_px[x, y]
            if a < 14:
                continue
            r, g, b, _ = px[x, y]
            # Slight ink-edge darkening on semi-transparent fringe pixels so no cream halo shows on dark wood
            if a < 210:
                f = a / 255.0
                r = int(r * (0.45 + 0.55 * f))
                g = int(g * (0.45 + 0.55 * f))
                b = int(b * (0.45 + 0.55 * f))
            bpx[x, y] = (r, g, b, a)
            gp = _extract_glow_pixel(r, g, b, a, glow_mode)
            if gp is not None:
                gpx[x, y] = gp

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

    out_body = out_dir / f"{char_id}_body.png"
    out_glow = out_dir / f"{char_id}_glow.png"
    out_b.save(out_body)
    out_g.save(out_glow)
    print(f"OK {char_id}: {out_body.name} & {out_glow.name} ({glow_mode})")


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--input", type=Path)
    ap.add_argument("--out-dir", type=Path, default=ROOT / "assets" / "characters" / "25d")
    ap.add_argument("--id", type=str)
    ap.add_argument("--glow-mode", type=str, default="gold")
    ap.add_argument("--batch", type=Path, help="JSON list of {input, id, glow_mode}")
    args = ap.parse_args()

    if args.batch:
        entries = json.loads(args.batch.read_text(encoding="utf-8"))
        for ent in entries:
            process_character(Path(ent["input"]), args.out_dir, ent["id"], ent.get("glow_mode", "gold"))
    elif args.input and args.id:
        process_character(args.input, args.out_dir, args.id, args.glow_mode)
    else:
        ap.error("Provide --batch or (--input and --id)")


if __name__ == "__main__":
    main()
