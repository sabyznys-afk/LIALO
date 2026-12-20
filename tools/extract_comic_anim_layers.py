import json
import os
import numpy as np
from PIL import Image, ImageFilter

REPO = r"D:\downpour-godot"
COMIC_DIR = os.path.join(REPO, "assets", "story", "comics", "COMIC_GLOBAL_OPENING")
OUT_ANIM_DIR = os.path.join(COMIC_DIR, "anim_layers")
os.makedirs(OUT_ANIM_DIR, exist_ok=True)

# Cleanly curated bounding boxes around the 3 clearest isolated woodcut comets
# in the dark starry sky of p6_composite.png (1600x900).
# Each box is strictly inside the dark sky (never clipping Earth's continent limb).
# Coordinates are (x0, y0, x1, y1, vx_norm, vy_norm, period_sec, label)
COMET_SPECS = [
    # Upper-center-right bright diamond-head comet streaking down-left
    (790, 0, 950, 150, -0.075, 0.082, 5.4, "comet_0"),
    # Prominent far-right diamond-head comet streaking down-left across the orbital circles
    (1240, 125, 1445, 325, -0.095, 0.086, 6.2, "comet_1"),
    # Lower-right fast comet streak heading down-left
    (1365, 540, 1540, 625, -0.088, 0.042, 5.8, "comet_2"),
]


def _largest_components_mask(binary: np.ndarray, min_area: int = 35, top_k: int = 4) -> np.ndarray:
    """Keep only elongated/substantial connected components (comet head + tail), dropping tiny dot stars."""
    h, w = binary.shape
    visited = np.zeros((h, w), dtype=bool)
    comps = []
    for y in range(h):
        for x in range(w):
            if binary[y, x] and not visited[y, x]:
                stack = [(y, x)]
                visited[y, x] = True
                pts = []
                while stack:
                    cy, cx = stack.pop()
                    pts.append((cy, cx))
                    for dy in (-1, 0, 1):
                        ny = cy + dy
                        if ny < 0 or ny >= h:
                            continue
                        for dx in (-1, 0, 1):
                            nx = cx + dx
                            if nx < 0 or nx >= w:
                                continue
                            if binary[ny, nx] and not visited[ny, nx]:
                                visited[ny, nx] = True
                                stack.append((ny, nx))
                if len(pts) >= min_area:
                    comps.append(pts)
    comps.sort(key=len, reverse=True)
    out = np.zeros((h, w), dtype=bool)
    for pts in comps[:top_k]:
        ys, xs = zip(*pts)
        out[np.array(ys), np.array(xs)] = True
    return out


def inpaint_dark_sky(arr: np.ndarray, mask: np.ndarray, rng: np.random.Generator) -> np.ndarray:
    """Replace masked comet pixels with matching local dark cross-hatched sky samples."""
    h, w, _ = arr.shape
    out = arr.copy()
    ys, xs = np.where(mask)
    if len(ys) == 0:
        return out
    # Collect background sky pixels from a surrounding ring (unmasked and dark, lum < 95)
    pad = 22
    y0 = max(0, int(ys.min()) - pad)
    y1 = min(h, int(ys.max()) + pad)
    x0 = max(0, int(xs.min()) - pad)
    x1 = min(w, int(xs.max()) + pad)
    roi = arr[y0:y1, x0:x1]
    roi_mask = mask[y0:y1, x0:x1]
    lum = 0.299 * roi[:, :, 0] + 0.587 * roi[:, :, 1] + 0.114 * roi[:, :, 2]
    # Keep authentic dark woodcut sky pixels (avoid stealing bright stars or Earth limb)
    cand_y, cand_x = np.where((~roi_mask) & (lum < 82))
    if len(cand_y) < 50:
        cand_y, cand_x = np.where((~roi_mask) & (lum < 120))
    cand_colors = roi[cand_y, cand_x]
    # Sample nearest ring pixels with subtle jitter so stipple grain matches surrounding sky
    picks = rng.integers(0, len(cand_colors), size=len(ys))
    # Blend slightly with a blurred dark baseline for seamless edges
    base_rgb = np.median(cand_colors, axis=0)
    sampled = cand_colors[picks].astype(np.float32) * 0.72 + base_rgb.astype(np.float32) * 0.28
    out[ys, xs] = np.clip(sampled, 0, 255).astype(np.uint8)
    # Soft feather 1-2px ring around mask to remove hard edge transition
    mask_img = Image.fromarray((mask.astype(np.uint8) * 255), mode="L")
    dil = np.array(mask_img.filter(ImageFilter.MaxFilter(5))) > 127
    ring = dil & (~mask)
    ry, rx = np.where(ring)
    for y, x in zip(ry, rx):
        patch = out[max(0, y - 1):min(h, y + 2), max(0, x - 1):min(w, x + 2)].astype(np.float32)
        out[y, x] = np.clip(patch.mean(axis=(0, 1)) * 0.4 + out[y, x].astype(np.float32) * 0.6, 0, 255).astype(np.uint8)
    return out


def extract_p6_comets() -> dict:
    src_path = os.path.join(COMIC_DIR, "p6_composite.png")
    im = Image.open(src_path).convert("RGB")
    arr = np.array(im)
    h, w, _ = arr.shape
    clean_arr = arr.copy()
    rng = np.random.default_rng(202603)
    meta = {"source": "p6_composite.png", "size": [w, h], "comets": []}

    for x0, y0, x1, y1, vx, vy, period, label in COMET_SPECS:
        crop = arr[y0:y1, x0:x1]
        ch, cw, _ = crop.shape
        lum = 0.299 * crop[:, :, 0] + 0.587 * crop[:, :, 1] + 0.114 * crop[:, :, 2]

        # Focus strictly on the central diagonal band where each comet lives
        # so distant corner stars aren't accidentally swept up.
        yy, xx = np.mgrid[0:ch, 0:cw]
        if label == "comet_0":
            # Prominent diamond head at bottom-left ~(34, 118), tail up-right ~(118, 12)
            p0 = np.array([122.0, 10.0])
            p1 = np.array([28.0, 122.0])
            max_dist = 20.0
            min_area = 28
            top_k = 6
        elif label == "comet_1":
            # Prominent diamond head at bottom-left ~(22, 178), tail up-right ~(182, 34)
            p0 = np.array([186.0, 30.0])
            p1 = np.array([18.0, 180.0])
            max_dist = 18.0
            min_area = 40
            top_k = 4
        else:
            # Lower-right streak heading down-left ~(16, 66), tail up-right ~(152, 12)
            p0 = np.array([154.0, 12.0])
            p1 = np.array([16.0, 66.0])
            max_dist = 14.0
            min_area = 32
            top_k = 4

        seg = p1 - p0
        seg_len2 = float(np.dot(seg, seg))
        t = ((xx - p0[0]) * seg[0] + (yy - p0[1]) * seg[1]) / max(1e-5, seg_len2)
        t_clamped = np.clip(t, 0.0, 1.0)
        proj_x = p0[0] + t_clamped * seg[0]
        proj_y = p0[1] + t_clamped * seg[1]
        dist = np.hypot(xx - proj_x, yy - proj_y)

        # Keep bright woodcut ink highlights along the comet corridor, then drop tiny dot stars
        corridor = dist <= max_dist
        raw_mask = corridor & (lum >= 112)
        # Bridge tiny 1-2px gaps in the tapered ink tail before component filtering
        bridged = np.array(Image.fromarray((raw_mask.astype(np.uint8) * 255), mode="L").filter(ImageFilter.MaxFilter(3))) > 127
        comp_mask = _largest_components_mask(bridged, min_area=min_area, top_k=top_k) & raw_mask
        # Also include tight 1px soft halo of the kept comet components (zero floating stars!)
        m_img = Image.fromarray((comp_mask.astype(np.uint8) * 255), mode="L")
        m_dil = m_img.filter(ImageFilter.MaxFilter(3))
        m_soft = m_dil.filter(ImageFilter.GaussianBlur(radius=0.7))
        alpha_f = np.array(m_soft, dtype=np.float32) / 255.0
        edge_fade = np.clip((max_dist - dist) / 5.0, 0.0, 1.0)
        alpha_f = np.clip(alpha_f * edge_fade * 1.2, 0.0, 1.0)

        # Remove comet from clean background plate using dilated mask of ONLY kept comet components
        full_mask = np.zeros((h, w), dtype=bool)
        rem_dil = np.array(m_img.filter(ImageFilter.MaxFilter(5))) > 100
        full_mask[y0:y1, x0:x1] = rem_dil & (dist <= max_dist + 2.0)
        clean_arr = inpaint_dark_sky(clean_arr, full_mask, rng)

        # Save RGBA comet sprite preserving authentic monochrome woodcut ink
        rgba = np.zeros((ch, cw, 4), dtype=np.uint8)
        rgba[:, :, :3] = crop
        rgba[:, :, 3] = np.clip(alpha_f * 255.0, 0, 255).astype(np.uint8)
        out_sprite = os.path.join(OUT_ANIM_DIR, f"p6_anim_{label}.png")
        Image.fromarray(rgba, mode="RGBA").save(out_sprite, "PNG")

        px_count = int((rgba[:, :, 3] > 24).sum())
        print(f"Extracted {label}: box=({x0},{y0},{x1},{y1}) visible_px={px_count} -> {out_sprite}")
        meta["comets"].append({
            "id": label,
            "file": f"res://assets/story/comics/COMIC_GLOBAL_OPENING/anim_layers/p6_anim_{label}.png",
            "x_norm": round(x0 / w, 5),
            "y_norm": round(y0 / h, 5),
            "w_norm": round(cw / w, 5),
            "h_norm": round(ch / h, 5),
            "vx_norm": vx,
            "vy_norm": vy,
            "period_sec": period,
            "visible_pixels": px_count,
        })

    clean_path = os.path.join(OUT_ANIM_DIR, "p6_clean_bg.png")
    Image.fromarray(clean_arr, mode="RGB").save(clean_path, "PNG")
    meta["clean_bg"] = "res://assets/story/comics/COMIC_GLOBAL_OPENING/anim_layers/p6_clean_bg.png"

    meta_path = os.path.join(OUT_ANIM_DIR, "p6_comets_meta.json")
    with open(meta_path, "w", encoding="utf-8") as f:
        json.dump(meta, f, indent=2)
    print(f"Saved clean background plate -> {clean_path}")
    print(f"Saved metadata -> {meta_path}")
    return meta


if __name__ == "__main__":
    extract_p6_comets()
