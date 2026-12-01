#!/usr/bin/env python3
"""Generate Clean Multi-Part True-3D Sculpted Hero GLBs + Hand-Inked Woodcut Textures
for LIALO v0.198 Flagship Power Cards (#1-5):
  - power_vampire_chalice.glb + power_gothic_bat.glb  (SPEC_VAMPIRE)
  - power_storm_spear.glb                             (SPEC_STORM)
  - power_ash_phoenix.glb                             (SPEC_PHOENIX)
  - power_mirror_gate.glb + power_mirror_shard.glb    (SPEC_MIRROR)
  - power_alchemist_crucible.glb                      (SPEC_ALCHEMIST)

STRICT LAW v0.198: ZERO baked static smoke, lightning, feathers, flames, or drips on any model!
All geometry passes validate_mesh_winding_and_uvs() and uses Tankard-norm crease-safe normals.
"""

from __future__ import annotations

import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

from generate_tankard_relic import MeshData, _add_paper_grain, _clamp01, export_glb
from generate_all_handdrawn_relics import (
    _norm3,
    _rot_mat,
    _xform_n,
    _xform_pt,
    add_ellipsoid,
    add_fluid_disc,
    add_lathe,
    add_rounded_box,
    add_swept_3d,
    add_torus,
    finalize_mesh,
)

ROOT = TOOLS_DIR.parent
HERO_MODEL_DIR = ROOT / "assets" / "models" / "power_heroes"
HERO_TEX_DIR = ROOT / "assets" / "textures" / "power_heroes"
RNG = np.random.default_rng(9198)


# ==============================================================================
# 1. CLEAN HAND-INKED WOODCUT TEXTURES (ZERO BAKED STATIC VFX!)
# ==============================================================================

def _gen_clean_metal_tex(path: Path, base_rgb: tuple[float, float, float], ink_rgb: tuple[int, int, int], groove_freq: int = 18) -> None:
    W, H = 1024, 1024
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    u, v = x / W, y / H
    hammer = (
        np.sin(u * 38.0 + np.cos(v * 29.0) * 1.4) * np.cos(v * 34.0) * 16.0
        + np.sin(u * 92.0 - v * 84.0) * 7.5
        + np.cos(u * 140.0 + v * 120.0) * 4.0
    )
    arr = np.zeros((H, W, 3), dtype=np.float32)
    arr[:, :] = np.array(base_rgb, dtype=np.float32)
    arr += hammer[..., None]
    img = Image.fromarray(_add_paper_grain(arr, 0.028), mode="RGB")
    draw = ImageDraw.Draw(img)
    hi_rgb = (
        min(255, int(base_rgb[0] * 1.24 + 28)),
        min(255, int(base_rgb[1] * 1.22 + 24)),
        min(255, int(base_rgb[2] * 1.18 + 20)),
    )
    for gi in range(0, H, max(24, H // groove_freq)):
        pts = [(px, gi + int(math.sin(px * 0.025 + gi) * 3.5)) for px in range(0, W + 16, 16)]
        draw.line(pts, fill=ink_rgb, width=2)
        hi_pts = [(px, gi + 2 + int(math.sin(px * 0.025 + gi) * 3.5)) for px in range(0, W + 16, 16)]
        draw.line(hi_pts, fill=hi_rgb, width=1)
    # Fine woodcut crosshatch + engraved baroque rivet rows
    for ri in range(16, W, 48):
        draw.line([(ri, 0), (ri, H)], fill=ink_rgb, width=1)
    for d in range(-H, W + H, 40):
        draw.line([(d, 0), (d + H // 2, H // 2)], fill=ink_rgb, width=1)
    for ry in range(32, H, 128):
        for rx in range(32, W, 128):
            draw.ellipse([rx - 5, ry - 5, rx + 5, ry + 5], outline=ink_rgb, fill=hi_rgb, width=2)
    img.save(path, "PNG")


def _gen_gothic_feather_tex(path: Path, base_rgb: tuple[float, float, float], tip_rgb: tuple[float, float, float]) -> None:
    """Crisp hand-drawn woodcut feather texture matching LIALO card art (central quill + ink barbs + warm flame gradient)."""
    W, H = 1024, 1024
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    u, v = x / W, y / H
    b = np.array(base_rgb, dtype=np.float32)
    tp = np.array(tip_rgb, dtype=np.float32)
    wave = np.sin(u * 26.0 + v * 14.0) * 10.0
    arr = b * (1.0 - v[..., None] * 0.82) + tp * (v[..., None] * 0.82) + wave[..., None]
    img = Image.fromarray(_add_paper_grain(arr, 0.024), mode="RGB")
    draw = ImageDraw.Draw(img)
    ink = (28, 14, 10)
    hi = (254, 224, 118)
    for sx in range(24, W, 48):
        draw.line([(sx, 0), (sx, H)], fill=ink, width=4)
        draw.line([(sx + 2, 0), (sx + 2, H)], fill=hi, width=1)
        for sy in range(8, H - 8, 12):
            draw.line([(sx, sy), (sx + 22, sy + 14)], fill=ink, width=2)
            draw.line([(sx, sy), (sx - 22, sy + 14)], fill=ink, width=2)
    img.save(path, "PNG")


def _gen_mirror_stone_tex(path: Path) -> None:
    """Ornate dark carved silver-pewter & baroque acanthus woodcut relief for the Antique Mirror."""
    W, H = 1024, 1024
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    u, v = x / W, y / H
    arr = np.zeros((H, W, 3), dtype=np.float32)
    arr[:, :] = np.array([124.0, 134.0, 154.0], dtype=np.float32)
    grain = (
        np.sin(u * 26.0 + np.cos(v * 18.0) * 1.8) * 16.0
        + np.cos(u * 68.0 - v * 52.0) * 9.0
    )
    arr += grain[..., None]
    img = Image.fromarray(_add_paper_grain(arr, 0.032), mode="RGB")
    draw = ImageDraw.Draw(img)
    ink = (20, 24, 34)
    silver_hi = (212, 224, 242)
    for y0 in range(0, H, 64):
        draw.line([(0, y0), (W, y0)], fill=ink, width=3)
        draw.line([(0, y0 + 3), (W, y0 + 3)], fill=silver_hi, width=1)
        for x0 in range(32, W, 64):
            draw.arc([x0 - 26, y0 + 6, x0 + 26, y0 + 58], 0, 270, fill=ink, width=2)
            draw.arc([x0 - 18, y0 + 14, x0 + 18, y0 + 50], 90, 340, fill=silver_hi, width=1)
    for x0 in range(0, W, 64):
        draw.line([(x0, 0), (x0, H)], fill=ink, width=2)
    img.save(path, "PNG")


def _gen_grimoire_parchment_tex(path: Path) -> None:
    """Aged illuminated necromantic vellum with hand-inked runes, arcane circles & blood rubrication."""
    W, H = 1024, 1024
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    u, v = x / W, y / H
    edge_dark = ((u - 0.5) ** 2 + (v - 0.5) ** 2) * 110.0
    arr = np.zeros((H, W, 3), dtype=np.float32)
    arr[:, :] = np.array([218.0, 202.0, 168.0], dtype=np.float32) - edge_dark[..., None]
    arr += (np.sin(u * 24.0 + v * 16.0) * 8.0)[..., None]
    img = Image.fromarray(_add_paper_grain(arr, 0.034), mode="RGB")
    draw = ImageDraw.Draw(img)
    ink = (36, 22, 24)
    crimson = (132, 24, 38)
    purple = (86, 32, 128)
    for col_x in (64, 540):
        draw.rectangle([col_x, 64, col_x + 420, H - 64], outline=ink, width=4)
        draw.rectangle([col_x + 10, 74, col_x + 410, H - 74], outline=crimson, width=2)
        draw.rectangle([col_x + 24, 96, col_x + 92, 164], fill=crimson, outline=ink, width=3)
        for ry in range(186, H - 100, 34):
            pts = []
            for px in range(col_x + 24, col_x + 392, 18):
                pts.append((px, ry + int(math.sin(px * 0.19 + ry) * 6.0)))
            draw.line(pts, fill=ink, width=3)
        cx, cy = col_x + 210, H // 2 + 120
        draw.ellipse([cx - 110, cy - 110, cx + 110, cy + 110], outline=purple, width=4)
        draw.ellipse([cx - 88, cy - 88, cx + 88, cy + 88], outline=ink, width=2)
        for si in range(6):
            a0 = si * (math.tau / 6.0)
            a1 = (si + 2) * (math.tau / 6.0)
            draw.line(
                [(cx + math.cos(a0) * 105, cy + math.sin(a0) * 105),
                 (cx + math.cos(a1) * 105, cy + math.sin(a1) * 105)],
                fill=crimson,
                width=2,
            )
    img.save(path, "PNG")


def _gen_jester_brocade_tex(path: Path) -> None:
    """Venetian crimson-plum-gold diamond harlequin brocade with bold woodcut ink seams."""
    W, H = 1024, 1024
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    u, v = x / W, y / H
    d1 = np.floor((u + v) * 8.0)
    d2 = np.floor((u - v + 4.0) * 8.0)
    chk = ((d1.astype(np.int32) + d2.astype(np.int32)) & 1)
    arr = np.zeros((H, W, 3), dtype=np.float32)
    c_plum = np.array([128.0, 26.0, 126.0], dtype=np.float32)
    c_crimson = np.array([196.0, 32.0, 74.0], dtype=np.float32)
    c_gold = np.array([224.0, 178.0, 64.0], dtype=np.float32)
    sub = ((d1.astype(np.int32)) % 3 == 0) & (chk == 1)
    arr[chk == 0] = c_plum
    arr[chk == 1] = c_crimson
    arr[sub] = c_gold
    arr += (np.sin(u * 48.0 + v * 36.0) * 10.0)[..., None]
    img = Image.fromarray(_add_paper_grain(arr, 0.028), mode="RGB")
    draw = ImageDraw.Draw(img)
    ink = (24, 10, 22)
    step = 128
    for o in range(-H, W + H, step):
        draw.line([(o, 0), (o + H, H)], fill=ink, width=4)
        draw.line([(o, H), (o + H, 0)], fill=ink, width=4)
    img.save(path, "PNG")


# ==============================================================================
# 1B. MICRO-DETAIL GEOMETRY PRIMITIVES (RIVETS, SCROLLS, GEMS, CHAINS, BEVEL MIRROR)
# ==============================================================================

def add_rivet_ring(
    md: MeshData,
    points: list[tuple[float, float, float]],
    radius: float = 0.008,
    scale_vec: tuple[float, float, float] | None = None,
) -> None:
    sc = scale_vec if scale_vec is not None else (radius, radius, radius)
    for pt in points:
        add_ellipsoid(md, pt, sc, 8, 6, ao_bot=0.55, ao_top=1.0)


def add_ornate_scroll(
    md: MeshData,
    pts: list[tuple[float, float, float]],
    radii: list[float],
    segs: int = 8,
    aspect_b: float = 1.0,
    tip_pearl: bool = True,
) -> None:
    add_swept_3d(md, pts, radii, segs=segs, aspect_b=aspect_b)
    if tip_pearl and pts:
        r_end = max(radii[-1] * 1.85, 0.006)
        add_ellipsoid(md, pts[-1], (r_end, r_end, r_end), 10, 8, ao_bot=0.65, ao_top=1.0)


def add_faceted_gem(
    md: MeshData,
    center: tuple[float, float, float],
    radius: float = 0.018,
    depth: float = 0.012,
    rot_deg: tuple[float, float, float] = (90.0, 0.0, 0.0),
    sides: int = 6,
) -> None:
    prof = [
        (0.0, -depth * 0.4, 0.55),
        (radius, 0.0, 0.85),
        (radius * 0.62, depth, 1.0),
        (0.0, depth * 1.02, 1.0),
    ]
    add_lathe(md, prof, segs=sides, offset=center, rot_deg=rot_deg, cap_bottom=True, cap_top=True)


def add_chain_link_path(
    md: MeshData,
    pts: list[tuple[float, float, float]],
    link_count: int = 12,
    link_r: float = 0.022,
    wire_r: float = 0.0055,
) -> None:
    if len(pts) < 2:
        return
    p_arr = [np.array(p, dtype=np.float64) for p in pts]
    cum = [0.0]
    for i in range(1, len(p_arr)):
        cum.append(cum[-1] + float(np.linalg.norm(p_arr[i] - p_arr[i - 1])))
    total_len = cum[-1] or 1.0
    for li in range(link_count):
        target = (li / max(1, link_count - 1)) * total_len
        seg_i = 0
        for j in range(len(cum) - 1):
            if cum[j] <= target <= cum[j + 1]:
                seg_i = j
                break
        span = max(1e-6, cum[seg_i + 1] - cum[seg_i])
        u = (target - cum[seg_i]) / span
        pos = p_arr[seg_i] * (1.0 - u) + p_arr[seg_i + 1] * u
        tang = p_arr[seg_i + 1] - p_arr[seg_i]
        tlen = float(np.linalg.norm(tang)) or 1.0
        tang /= tlen
        yaw = math.degrees(math.atan2(tang[0], tang[2]))
        pitch = -math.degrees(math.asin(max(-0.99, min(0.99, tang[1]))))
        roll = 90.0 if (li % 2 == 1) else 12.0
        add_torus(md, (float(pos[0]), float(pos[1]), float(pos[2])), link_r, wire_r, 16, 7, rot_deg=(pitch, yaw, roll))


def add_beveled_oval_disc(
    md: MeshData,
    center: tuple[float, float, float],
    rx: float,
    ry: float,
    thickness: float = 0.016,
    bevel_frac: float = 0.86,
    segs: int = 64,
) -> None:
    """Create a thick chamfered oval mirror plate with crisp planar UVs (0..1) on both faces."""
    cx, cy, cz = center
    hz_f = thickness * 0.5
    hz_b = -thickness * 0.5
    inner_r = bevel_frac

    for side_z, norm_z, flip in [(hz_f, 1.0, False), (hz_b, -1.0, True)]:
        c_idx = md.add_vertex((cx, cy, cz + side_z), (0.0, 0.0, norm_z), (0.5, 0.5), 1.0)
        inner_ring: list[int] = []
        outer_ring: list[int] = []
        for si in range(segs + 1):
            ang = (si / segs) * math.tau
            ca, sa = math.cos(ang), math.sin(ang)
            ix, iy = cx + ca * rx * inner_r, cy + sa * ry * inner_r
            ox, oy = cx + ca * rx, cy + sa * ry
            u_in, v_in = 0.5 + 0.44 * ca, 0.5 + 0.44 * sa
            u_out, v_out = 0.5 + 0.50 * ca, 0.5 + 0.50 * sa
            inner_ring.append(md.add_vertex((ix, iy, cz + side_z), (0.0, 0.0, norm_z), (u_in, v_in), 0.96))
            bn = _norm3((ca * 0.55, sa * 0.55, norm_z * 0.72))
            outer_ring.append(md.add_vertex((ox, oy, cz + side_z * 0.35), bn, (u_out, v_out), 0.82))
        for si in range(segs):
            if not flip:
                md.add_tri(c_idx, inner_ring[si], inner_ring[si + 1])
                md.add_quad(inner_ring[si], outer_ring[si], outer_ring[si + 1], inner_ring[si + 1], flip=False)
            else:
                md.add_tri(c_idx, inner_ring[si + 1], inner_ring[si])
                md.add_quad(inner_ring[si], outer_ring[si], outer_ring[si + 1], inner_ring[si + 1], flip=True)
    # Perimeter edge band connecting front & back bevel edges cleanly
    edge_f: list[int] = []
    edge_b: list[int] = []
    for si in range(segs + 1):
        ang = (si / segs) * math.tau
        ca, sa = math.cos(ang), math.sin(ang)
        ox, oy = cx + ca * rx, cy + sa * ry
        n_rad = _norm3((ca, sa, 0.0))
        u_c = si / segs
        edge_f.append(md.add_vertex((ox, oy, cz + hz_f * 0.35), n_rad, (u_c, 0.0), 0.72))
        edge_b.append(md.add_vertex((ox, oy, cz + hz_b * 0.35), n_rad, (u_c, 1.0), 0.72))
    for si in range(segs):
        md.add_quad(edge_f[si], edge_b[si], edge_b[si + 1], edge_f[si + 1], flip=False)


# ==============================================================================
# 2. SCULPTED TRUE-3D HERO POWER MODELS
# ==============================================================================

def add_ribbon_strip(
    md: MeshData,
    length: float,
    width_base: float,
    width_mid: float,
    segments: int = 16,
    offset: tuple[float, float, float] = (0.0, 0.0, 0.0),
    rot_deg: tuple[float, float, float] = (0.0, 0.0, 0.0),
) -> None:
    """Create subdivided curved strip with clean UV.y=0 at root to UV.y=1 at tip for wind_plume_3d.gdshader."""
    rmat = _rot_mat(*rot_deg) if rot_deg != (0.0, 0.0, 0.0) else None
    grid: list[list[int]] = []
    cols = 4
    for ri in range(segments + 1):
        vf = ri / segments
        y = -vf * length
        # Taper cleanly to sharp feather tip at vf -> 1.0
        w = (width_base * (1.0 - vf) + width_mid * math.sin(vf * math.pi)) * (1.0 - vf ** 2.2)
        curve_z = math.sin(vf * math.pi) * (width_mid * 0.25)
        row: list[int] = []
        for ci in range(cols + 1):
            uf = ci / cols
            lx = (uf - 0.5) * 2.0 * w
            lz = curve_z - abs(uf - 0.5) * 0.008
            pt = _xform_pt((lx, y, lz), offset, rmat)
            nm = _xform_n((0.0, 0.15, 1.0), rmat)
            row.append(md.add_vertex(pt, nm, (uf, vf), 0.75 + 0.25 * vf))
        grid.append(row)
    for ri in range(segments):
        for ci in range(cols):
            md.add_quad(grid[ri][ci], grid[ri][ci + 1], grid[ri + 1][ci + 1], grid[ri + 1][ci], flip=False)


def build_power_vampire_chalice() -> list[MeshData]:
    # ~0.58m tall sculptural Gothic Blood Chalice + Bat-Wing Handles + Trefoil Rim + Eclipse Halo + Fluid Surface
    chalice = MeshData("ChaliceBody")
    S = 5.6
    outer_p = [
        (0.034 * S, 0.000 * S, 0.34), (0.035 * S, 0.005 * S, 0.74), (0.024 * S, 0.011 * S, 0.66),
        (0.012 * S, 0.018 * S, 0.50), (0.0085 * S, 0.026 * S, 0.80),
        (0.0155 * S, 0.032 * S, 0.96), (0.0175 * S, 0.035 * S, 1.00), (0.0145 * S, 0.039 * S, 0.92),
        (0.0082 * S, 0.044 * S, 0.68), (0.0102 * S, 0.052 * S, 0.54),
        (0.0235 * S, 0.059 * S, 0.70), (0.0325 * S, 0.070 * S, 0.88), (0.0375 * S, 0.083 * S, 0.96),
        (0.0410 * S, 0.095 * S, 1.00), (0.0422 * S, 0.100 * S, 0.96),
    ]
    inner_p = [
        (0.0260 * S, 0.068 * S, 0.24), (0.0310 * S, 0.079 * S, 0.38),
        (0.0345 * S, 0.090 * S, 0.56), (0.0362 * S, 0.100 * S, 0.78),
    ]
    add_lathe(chalice, outer_p, segs=48, flute_amp=0.050, flute_freq=12, cap_bottom=True, cap_top=False, uv_v_scale=1.6, invert_normals=False)
    add_lathe(chalice, inner_p, segs=48, cap_bottom=True, cap_top=False, invert_normals=True)
    add_torus(chalice, (0.0, 0.100 * S, 0.0), 0.0392 * S, 0.0034 * S, 48, 12, ao_val=0.96)
    add_torus(chalice, (0.0, 0.056 * S, 0.0), 0.0185 * S, 0.0032 * S, 32, 10, ao_val=0.78)
    add_torus(chalice, (0.0, 0.0045 * S, 0.0), 0.0345 * S, 0.0026 * S, 40, 10, ao_val=0.82)
    # 6 sculpted gothic claw feet around base
    for ci in range(6):
        ca = ci * (math.tau / 6.0)
        add_swept_3d(
            chalice,
            [(math.cos(ca) * 0.031 * S, 0.008 * S, math.sin(ca) * 0.031 * S),
             (math.cos(ca) * 0.040 * S, 0.002 * S, math.sin(ca) * 0.040 * S)],
            [0.0042 * S, 0.0018 * S],
            segs=8,
        )

    filigree = MeshData("GildedFiligree")
    rubies = MeshData("RubyGems")
    for gi in range(6):
        ang = gi * (math.tau / 6.0) + 0.25
        gx, gz = math.cos(ang) * 0.0400 * S, math.sin(ang) * 0.0400 * S
        add_faceted_gem(rubies, (gx, 0.080 * S, gz), radius=0.0065 * S, depth=0.0052 * S, rot_deg=(90.0, -math.degrees(ang), 0.0), sides=6)
        add_torus(filigree, (gx * 0.96, 0.080 * S, gz * 0.96), 0.0076 * S, 0.0025 * S, 18, 8, rot_deg=(0.0, -math.degrees(ang), 90.0))
        rib_pts = [
            (math.cos(ang) * 0.011 * S, 0.046 * S, math.sin(ang) * 0.011 * S),
            (math.cos(ang) * 0.025 * S, 0.059 * S, math.sin(ang) * 0.025 * S),
            (math.cos(ang) * 0.039 * S, 0.073 * S, math.sin(ang) * 0.039 * S),
            (math.cos(ang) * 0.044 * S, 0.097 * S, math.sin(ang) * 0.044 * S),
        ]
        add_swept_3d(filigree, rib_pts, [0.0028 * S, 0.0032 * S, 0.0034 * S, 0.0022 * S], segs=8)
        # Gothic trefoil arch connecting adjacent ribs around the cup rim
        ang2 = ang + (math.tau / 12.0)
        arch_p = [
            (math.cos(ang) * 0.042 * S, 0.088 * S, math.sin(ang) * 0.042 * S),
            (math.cos(ang2) * 0.044 * S, 0.099 * S, math.sin(ang2) * 0.044 * S),
            (math.cos(ang + math.tau / 6.0) * 0.042 * S, 0.088 * S, math.sin(ang + math.tau / 6.0) * 0.042 * S),
        ]
        add_swept_3d(filigree, arch_p, [0.0020 * S, 0.0028 * S, 0.0020 * S], segs=6)
    # Sculpted Twin Bat-Wing / Gargoyle Side Handles
    for sgn in (-1.0, 1.0):
        add_ornate_scroll(
            filigree,
            [(sgn * 0.038 * S, 0.088 * S, 0.0), (sgn * 0.068 * S, 0.104 * S, 0.0),
             (sgn * 0.074 * S, 0.078 * S, 0.0), (sgn * 0.048 * S, 0.058 * S, 0.0),
             (sgn * 0.019 * S, 0.052 * S, 0.0)],
            [0.0028 * S, 0.0036 * S, 0.0032 * S, 0.0028 * S, 0.0024 * S],
            segs=8,
            tip_pearl=False,
        )
        add_swept_3d(filigree, [(sgn * 0.068 * S, 0.104 * S, 0.0), (sgn * 0.086 * S, 0.118 * S, 0.0)], [0.003 * S, 0.001 * S], segs=6)
    for si in range(16):
        sang = si * (math.tau / 16.0)
        add_ellipsoid(filigree, (math.cos(sang) * 0.042 * S, 0.099 * S, math.sin(sang) * 0.042 * S), (0.0032 * S, 0.0032 * S, 0.0032 * S), 10, 8)
    add_torus(filigree, (0.0, 0.035 * S, 0.0), 0.0185 * S, 0.0038 * S, 28, 8)
    add_torus(filigree, (0.0, 0.099 * S, 0.0), 0.0414 * S, 0.0026 * S, 40, 8)

    halo = MeshData("EclipseHaloRing")
    halo_r = 0.36
    add_torus(halo, (0.0, 0.0, 0.0), halo_r, 0.016, 48, 10, rot_deg=(90.0, 0.0, 0.0))
    add_torus(halo, (0.0, 0.0, 0.0), halo_r - 0.045, 0.009, 48, 8, rot_deg=(90.0, 0.0, 0.0))
    for si in range(16):
        ang = si * (math.tau / 16.0)
        ca, sa = math.cos(ang), math.sin(ang)
        r_tip = halo_r + (0.105 if si % 2 == 0 else 0.060)
        add_swept_3d(halo, [(ca * (halo_r - 0.05), sa * (halo_r - 0.05), 0.0), (ca * halo_r, sa * halo_r, 0.0), (ca * r_tip, sa * r_tip, 0.0)], [0.010, 0.014, 0.002], segs=8)

    liquid = MeshData("LiquidBloodSurface")
    add_fluid_disc(liquid, (0.0, 0.094 * S, 0.0), 0.0352 * S, r_rings=14, a_segs=44, ao_center=0.72, ao_rim=0.98)

    return [
        finalize_mesh(chalice),
        finalize_mesh(filigree),
        finalize_mesh(rubies),
        finalize_mesh(halo),
        finalize_mesh(liquid),
    ]


def build_power_gothic_bat() -> list[MeshData]:
    # True 3D articulated Gothic Bat with hinged BatWingL / BatWingR
    body = MeshData("BatBody")
    add_ellipsoid(body, (0.0, 0.0, 0.0), (0.026, 0.022, 0.052), 14, 10)
    add_ellipsoid(body, (0.0, 0.012, 0.048), (0.020, 0.020, 0.022), 12, 8)
    for side in (-1.0, 1.0):
        add_lathe(body, [(0.007, 0.0, 0.5), (0.001, 0.026, 1.0)], segs=8, offset=(side * 0.012, 0.026, 0.046), rot_deg=(-12.0, 0.0, -side * 16.0))

    wings = []
    for label, sgn in [("BatWingL", -1.0), ("BatWingR", 1.0)]:
        wm = MeshData(label)
        arm_pts = [(0.0, 0.008, 0.012), (sgn * 0.075, 0.022, 0.026), (sgn * 0.145, 0.010, 0.004)]
        add_swept_3d(wm, arm_pts, [0.006, 0.005, 0.003], segs=8)
        for fi, (tip_x, tip_z) in enumerate([(0.065, -0.055), (0.115, -0.048), (0.165, -0.024)]):
            f_pts = [(sgn * 0.075, 0.020, 0.022), (sgn * tip_x, 0.006, tip_z)]
            add_swept_3d(wm, f_pts, [0.0035, 0.0012], segs=6)
        add_rounded_box(wm, (sgn * 0.082, 0.006, -0.012), (0.078, 0.0022, 0.036), bevel=0.0012, subdiv=4, rot_deg=(0.0, sgn * 8.0, 0.0))
        wings.append(finalize_mesh(wm))
    return [finalize_mesh(body)] + wings


def build_power_storm_spear() -> list[MeshData]:
    # ~0.96m Pure Celestial Storm Halberd-Spear with Winged Lightning Crossguard, Fluted Grip & Spear Fuller
    shaft = MeshData("SpearShaft")
    add_lathe(shaft, [
        (0.004, -0.46, 0.65), (0.016, -0.42, 0.85), (0.017, -0.10, 0.90),
        (0.019, 0.12, 0.96), (0.023, 0.19, 1.00), (0.017, 0.21, 0.82),
    ], segs=24, flute_amp=0.04, flute_freq=10, cap_bottom=True, cap_top=True)

    guard = MeshData("RuneGuard")
    g_pts = [(-0.145, 0.245, 0.0), (-0.075, 0.205, 0.0), (0.0, 0.188, 0.0), (0.075, 0.205, 0.0), (0.145, 0.245, 0.0)]
    add_swept_3d(guard, g_pts, [0.004, 0.013, 0.022, 0.013, 0.004], segs=12, aspect_b=1.25)
    for sgn in (-1.0, 1.0):
        add_ornate_scroll(guard, [(sgn * 0.045, 0.195, 0.0), (sgn * 0.105, 0.155, 0.0), (sgn * 0.135, 0.185, 0.0)], [0.010, 0.008, 0.004], segs=8)
    add_torus(guard, (0.0, 0.190, 0.0), 0.028, 0.007, 28, 10)
    add_torus(guard, (0.0, 0.120, 0.0), 0.022, 0.005, 24, 8)
    add_torus(guard, (0.0, -0.18, 0.0), 0.020, 0.005, 24, 8)
    add_torus(guard, (0.0, -0.41, 0.0), 0.023, 0.006, 24, 8)
    add_faceted_gem(guard, (0.0, 0.195, 0.022), radius=0.015, depth=0.010, rot_deg=(90.0, 0.0, 0.0), sides=6)

    blade = MeshData("SpearBlade")
    def spear_head_mod(px: float, py: float, pz: float) -> tuple[float, float, float, float]:
        t = _clamp01((py - 0.19) / 0.36)
        width_env = math.sin(min(1.0, t * 1.15) * math.pi) * (1.28 - 0.85 * t) + (0.30 * (1.0 - t))
        edge = max(0.12, 1.0 - (abs(px) / 0.062) ** 1.15)
        ridge = 0.007 * math.exp(-(px / 0.010) ** 2) * (1.0 - t * 0.7)
        fuller = -0.003 * math.exp(-((abs(px) - 0.018) / 0.006) ** 2) * (1.0 - t)
        ao = 0.72 if (ridge > 0.002 or fuller < -0.001) else 0.96
        return (px * max(0.04, width_env), py, pz * edge + math.copysign(ridge + fuller, pz) * 0.55, ao)
    add_rounded_box(blade, (0.0, 0.37, 0.0), (0.060, 0.18, 0.013), bevel=0.0022, subdiv=12, sculpt_fn=spear_head_mod)

    plume = MeshData("WindPlumeTassel")
    add_ribbon_strip(plume, length=0.30, width_base=0.028, width_mid=0.048, segments=18, offset=(-0.028, 0.184, 0.014), rot_deg=(4.0, 8.0, -14.0))
    add_ribbon_strip(plume, length=0.27, width_base=0.024, width_mid=0.042, segments=16, offset=(0.028, 0.184, -0.012), rot_deg=(-4.0, -10.0, 14.0))

    return [finalize_mesh(shaft), finalize_mesh(guard), finalize_mesh(blade), finalize_mesh(plume)]


def build_power_ash_phoenix() -> list[MeshData]:
    # Sculpted 10x Detail 3D Ash Phoenix (~0.90m wingspan, layered coverts + chest armor + crest + talons)
    body = MeshData("Body")
    torso_pts = [(0.0, -0.12, -0.02), (0.0, -0.03, 0.006), (0.0, 0.05, 0.016), (0.0, 0.12, 0.005)]
    add_swept_3d(body, torso_pts, [0.026, 0.068, 0.076, 0.050], segs=22, aspect_b=0.86)
    # Layered overlapping chest shield plumes
    for ri in range(4):
        ry = -0.04 + ri * 0.034
        for ci in range(-2, 3):
            add_swept_3d(body, [(ci * 0.016, ry + 0.02, 0.066 - abs(ci) * 0.006), (ci * 0.020, ry - 0.032, 0.062 - abs(ci) * 0.008)], [0.016, 0.004], segs=6, aspect_b=0.22)
    neck_pts = [(0.0, 0.09, 0.004), (0.0, 0.165, 0.030), (0.0, 0.23, 0.050), (0.0, 0.275, 0.082)]
    add_swept_3d(body, neck_pts, [0.046, 0.036, 0.030, 0.026], segs=16)
    add_ellipsoid(body, (0.0, 0.280, 0.084), (0.026, 0.025, 0.035), 14, 10)
    add_swept_3d(body, [(0.0, 0.282, 0.104), (0.0, 0.272, 0.142), (0.0, 0.244, 0.156)], [0.015, 0.008, 0.002], segs=10)
    for ci in range(7):
        off_x = (ci - 3) * 0.010
        drop_y = abs(ci - 3) * 0.011
        crest_pts = [
            (off_x * 0.3, 0.296, 0.072),
            (off_x * 0.85, 0.360 - drop_y * 0.4, 0.028),
            (off_x * 1.5, 0.395 - drop_y, -0.036),
        ]
        add_swept_3d(body, crest_pts, [0.009, 0.013, 0.002], segs=8, aspect_b=0.20)
    # Sculpted eagle talons under breast
    for sgn in (-1.0, 1.0):
        for ti in (-1, 0, 1):
            add_swept_3d(
                body,
                [(sgn * 0.034, -0.08, 0.018), (sgn * 0.040 + ti * 0.012, -0.14, 0.042), (sgn * 0.044 + ti * 0.014, -0.175, 0.018)],
                [0.007, 0.005, 0.0015],
                segs=8,
            )

    parts: list[MeshData] = [finalize_mesh(body)]
    for sgn, pfx in [(-1.0, "WingL"), (1.0, "WingR")]:
        w_in = MeshData(f"{pfx}_In")
        add_swept_3d(w_in, [(0.0, 0.0, 0.0), (sgn * 0.13, 0.052, -0.015), (sgn * 0.24, 0.070, -0.034)], [0.026, 0.021, 0.015], segs=12)
        for fi in range(10):
            u = fi / 9.0
            rx = sgn * (0.030 + u * 0.205)
            ry = 0.016 + u * 0.042
            rz = -0.018 - u * 0.015
            plen = 0.175 + math.sin(u * math.pi) * 0.050
            f_pts = [(rx, ry, rz), (rx + sgn * 0.018, ry - plen * 0.52, rz - 0.016), (rx + sgn * 0.042, ry - plen, rz - 0.045)]
            add_swept_3d(w_in, f_pts, [0.022, 0.026, 0.003], segs=10, aspect_b=0.16)
            # Upper shorter covert feather overlapping base
            add_swept_3d(w_in, [(rx, ry + 0.010, rz + 0.014), (rx + sgn * 0.014, ry - plen * 0.44, rz - 0.002)], [0.016, 0.004], segs=6, aspect_b=0.18)
        parts.append(finalize_mesh(w_in))

        w_out = MeshData(f"{pfx}_Out")
        add_swept_3d(w_out, [(0.0, 0.0, 0.0), (sgn * 0.16, 0.044, -0.022), (sgn * 0.29, 0.078, -0.050)], [0.016, 0.012, 0.005], segs=10)
        for fi in range(10):
            u = fi / 9.0
            rx = sgn * (0.018 + u * 0.255)
            ry = 0.010 + u * 0.060
            rz = -0.012 - u * 0.032
            plen = 0.200 - u * 0.040
            arc_x = rx + sgn * (0.055 + u * 0.085)
            p_pts = [(rx, ry, rz), (rx + sgn * 0.028, ry - plen * 0.45, rz - 0.016), (arc_x, ry - plen, rz - 0.042)]
            add_swept_3d(w_out, p_pts, [0.018, 0.022, 0.0025], segs=10, aspect_b=0.15)
        parts.append(finalize_mesh(w_out))

    tail = MeshData("TailPlumes")
    for ti in range(-4, 5):
        spread = ti * 0.032
        len_t = 0.42 - abs(ti) * 0.028
        t_pts = [
            (ti * 0.009, -0.10, -0.018),
            (spread * 0.72, -0.23, -0.058),
            (spread * 1.48, -0.10 - len_t, -0.115 - abs(ti) * 0.010),
        ]
        add_swept_3d(tail, t_pts, [0.014, 0.024, 0.003], segs=12, aspect_b=0.19)
    parts.append(finalize_mesh(tail))
    return parts


def build_power_mirror_gate() -> list[MeshData]:
    # ~0.96m Heroic Antique Baroque Standing Oval Mirror (Tier-1 10x Rebuild!)
    # Node contract preserved: StoneArchFrame, GildedFiligree, MirrorGlassL, MirrorGlassR
    stone = MeshData("StoneArchFrame")
    gold = MeshData("GildedFiligree")
    glass_l = MeshData("MirrorGlassL")
    glass_r = MeshData("MirrorGlassR")

    cy = 0.50
    rx_frame, ry_frame = 0.275, 0.365

    # 1. Stepped Baroque Pedestal Base + 4 Sculpted Claw Feet + Side Console Brackets
    add_rounded_box(stone, (0.0, 0.024, 0.0), (0.31, 0.022, 0.115), bevel=0.009, subdiv=5)
    add_rounded_box(stone, (0.0, 0.060, 0.0), (0.24, 0.018, 0.088), bevel=0.008, subdiv=4)
    add_rounded_box(gold, (0.0, 0.044, 0.0), (0.26, 0.006, 0.098), bevel=0.003, subdiv=3)
    for sx in (-1.0, 1.0):
        for sz in (-1.0, 1.0):
            foot_pts = [
                (sx * 0.22, 0.045, sz * 0.075),
                (sx * 0.29, 0.028, sz * 0.105),
                (sx * 0.32, 0.006, sz * 0.120),
            ]
            add_swept_3d(stone, foot_pts, [0.024, 0.028, 0.018], segs=10)
            add_ellipsoid(gold, (sx * 0.32, 0.012, sz * 0.120), (0.020, 0.014, 0.020), 10, 8)
        # Gracefully curved S-scroll side stanchion arms cradling the mirror oval
        arm_pts = [
            (sx * 0.23, 0.075, 0.0),
            (sx * 0.32, 0.18, 0.0),
            (sx * 0.31, 0.34, 0.0),
            (sx * 0.28, 0.44, 0.0),
        ]
        add_swept_3d(stone, arm_pts, [0.028, 0.022, 0.018, 0.016], segs=10)
        add_ornate_scroll(
            gold,
            [(sx * 0.26, 0.12, 0.016), (sx * 0.35, 0.24, 0.020), (sx * 0.34, 0.36, 0.016), (sx * 0.29, 0.43, 0.012)],
            [0.010, 0.012, 0.009, 0.006],
            segs=8,
        )
        # Ornate antique candle sconce holders flanking the oval mirror
        add_ornate_scroll(
            gold,
            [(sx * 0.285, 0.42, 0.018), (sx * 0.36, 0.40, 0.045), (sx * 0.38, 0.45, 0.055)],
            [0.008, 0.007, 0.009],
            segs=8,
            tip_pearl=False,
        )
        add_lathe(gold, [(0.028, 0.45, 0.7), (0.034, 0.465, 0.96), (0.014, 0.470, 0.90)], segs=16, offset=(sx * 0.38, 0.0, 0.055), cap_bottom=True, cap_top=True)

    # 2. Solid Carved Mirror Backing Plate (ensures mirror NEVER reads like an open archway!)
    add_beveled_oval_disc(stone, (0.0, cy, -0.028), rx=rx_frame * 0.92, ry=ry_frame * 0.92, thickness=0.026, bevel_frac=0.90, segs=64)

    # 3. Deep 3-Tier Molded Baroque Oval Frame Rings (64-segment smooth curve!)
    n_loop = 64
    outer_ring_pts: list[tuple[float, float, float]] = []
    mid_ring_pts: list[tuple[float, float, float]] = []
    inner_bezel_pts: list[tuple[float, float, float]] = []
    stud_pts: list[tuple[float, float, float]] = []
    for i in range(n_loop + 1):
        ang = (i / n_loop) * math.tau
        ca, sa = math.cos(ang), math.sin(ang)
        # Scalloped baroque undulation along outer edge
        scallop = 1.0 + 0.028 * math.cos(ang * 12.0)
        outer_ring_pts.append((ca * rx_frame * 1.06 * scallop, cy + sa * ry_frame * 1.06 * scallop, -0.002))
        mid_ring_pts.append((ca * rx_frame * 0.94, cy + sa * ry_frame * 0.94, 0.016))
        inner_bezel_pts.append((ca * rx_frame * 0.84, cy + sa * ry_frame * 0.84, 0.020))
        if i < n_loop and i % 2 == 0:
            stud_pts.append((ca * rx_frame * 0.95, cy + sa * ry_frame * 0.95, 0.036))

    add_swept_3d(stone, outer_ring_pts, [0.034] * len(outer_ring_pts), segs=12, aspect_b=1.25)
    add_swept_3d(stone, mid_ring_pts, [0.026] * len(mid_ring_pts), segs=10, aspect_b=1.15)
    add_swept_3d(gold, inner_bezel_pts, [0.015] * len(inner_bezel_pts), segs=10, aspect_b=1.1)
    add_rivet_ring(gold, stud_pts, radius=0.013)

    # 4. Grand Crowned Baroque Top Crest Cartouche + Winged Scrolls + Fleur-de-Lis Apex
    add_faceted_gem(gold, (0.0, cy + ry_frame + 0.045, 0.024), radius=0.040, depth=0.020, rot_deg=(90.0, 0.0, 0.0), sides=8)
    add_torus(gold, (0.0, cy + ry_frame + 0.045, 0.020), 0.052, 0.011, 28, 8, rot_deg=(90.0, 0.0, 0.0))
    add_lathe(gold, [(0.016, cy + ry_frame + 0.085, 0.7), (0.024, cy + ry_frame + 0.125, 0.95), (0.003, cy + ry_frame + 0.175, 1.0)], segs=10, cap_bottom=True, cap_top=True)
    for sx in (-1.0, 1.0):
        add_ornate_scroll(
            gold,
            [(sx * 0.045, cy + ry_frame + 0.055, 0.020),
             (sx * 0.135, cy + ry_frame + 0.095, 0.018),
             (sx * 0.215, cy + ry_frame + 0.035, 0.016),
             (sx * 0.255, cy + ry_frame * 0.72, 0.020)],
            [0.016, 0.020, 0.015, 0.009],
            segs=8,
        )
        add_ornate_scroll(
            gold,
            [(sx * 0.035, cy - ry_frame - 0.015, 0.022),
             (sx * 0.125, cy - ry_frame + 0.015, 0.022),
             (sx * 0.185, cy - ry_frame * 0.72, 0.020)],
            [0.014, 0.016, 0.008],
            segs=8,
        )
    add_faceted_gem(gold, (0.0, cy - ry_frame - 0.012, 0.026), radius=0.026, depth=0.014, rot_deg=(90.0, 0.0, 0.0), sides=6)

    # 5. Gleaming Single Beveled Oval Antique Mirror Glass (clean planar UV 0..1!)
    add_beveled_oval_disc(glass_l, (0.0, cy, 0.008), rx=rx_frame * 0.81, ry=ry_frame * 0.81, thickness=0.014, bevel_frac=0.86, segs=64)

    # 6. MirrorGlassR: 10 Faceted Crystalline Mirror Shards orbiting the beveled mirror perimeter (no foggy center blob!)
    for si in range(10):
        ang = si * (math.tau / 10.0) + 0.18
        sx, sy = math.cos(ang) * rx_frame * 0.72, cy + math.sin(ang) * ry_frame * 0.72
        add_faceted_gem(glass_r, (sx, sy, 0.042), radius=0.030, depth=0.012, rot_deg=(78.0, -math.cos(ang) * 18.0, math.degrees(ang) - 90.0), sides=6)

    return [finalize_mesh(stone), finalize_mesh(gold), finalize_mesh(glass_l), finalize_mesh(glass_r)]


def build_power_mirror_shard() -> list[MeshData]:
    crystal = MeshData("MirrorCrystal")
    def shard_mod(px, py, pz):
        t = (py + 0.09) / 0.18
        w = max(0.08, 1.0 - abs(t - 0.35) * 1.4)
        return (px * w, py, pz * (0.4 + 0.6 * (1.0 - abs(px) / 0.045)), 0.85)
    add_rounded_box(crystal, (0.0, 0.0, 0.0), (0.042, 0.092, 0.010), bevel=0.003, subdiv=5, sculpt_fn=shard_mod)
    rim = MeshData("ShardGoldRim")
    add_rounded_box(rim, (-0.016, -0.055, 0.0), (0.016, 0.016, 0.012), bevel=0.0025, subdiv=3)
    return [finalize_mesh(crystal), finalize_mesh(rim)]


def build_power_alchemist_crucible() -> list[MeshData]:
    # ~0.72m Forged Brass & Bronze Alchemy Crucible + Lion-Claw Tripod + Coiled Condenser + Zodiac Astrolabe
    bowl = MeshData("CrucibleBowl")
    S = 5.4
    b_out = [
        (0.000, 0.018 * S, 0.45), (0.026 * S, 0.022 * S, 0.75), (0.040 * S, 0.036 * S, 0.90),
        (0.044 * S, 0.054 * S, 0.98), (0.037 * S, 0.068 * S, 0.96), (0.041 * S, 0.075 * S, 1.00),
    ]
    b_in = [
        (0.025 * S, 0.042 * S, 0.32), (0.032 * S, 0.056 * S, 0.48), (0.034 * S, 0.075 * S, 0.72),
    ]
    add_lathe(bowl, b_out, segs=44, flute_amp=0.03, flute_freq=14, cap_bottom=True, cap_top=False, invert_normals=False)
    add_lathe(bowl, b_in, segs=44, cap_bottom=True, cap_top=False, invert_normals=True)
    add_torus(bowl, (0.0, 0.075 * S, 0.0), 0.038 * S, 0.0034 * S, 40, 10)
    add_torus(bowl, (0.0, 0.054 * S, 0.0), 0.044 * S, 0.0028 * S, 40, 8)
    rivets = [(math.cos(i * math.tau / 14.0) * 0.0445 * S, 0.054 * S, math.sin(i * math.tau / 14.0) * 0.0445 * S) for i in range(14)]
    add_rivet_ring(bowl, rivets, radius=0.012)
    for fi in range(3):
        a = fi * (math.tau / 3.0)
        ca, sa = math.cos(a), math.sin(a)
        leg_pts = [(ca * 0.035 * S, 0.032 * S, sa * 0.035 * S), (ca * 0.052 * S, 0.014 * S, sa * 0.052 * S), (ca * 0.056 * S, 0.002 * S, sa * 0.056 * S)]
        add_swept_3d(bowl, leg_pts, [0.0065 * S, 0.0052 * S, 0.0058 * S], segs=10)
        add_ellipsoid(bowl, (ca * 0.058 * S, 0.004 * S, sa * 0.058 * S), (0.026, 0.016, 0.026), 10, 8)

    tubes = MeshData("CopperTubes")
    for sgn in (-1.0, 1.0):
        # Coiled alchemical copper condenser worm
        helix = []
        for hi in range(28):
            u = hi / 27.0
            ang = u * math.tau * 2.2
            cx = sgn * (0.042 * S + u * 0.008 * S) + math.cos(ang) * 0.018
            cy = 0.064 * S + u * 0.046 * S
            cz = math.sin(ang) * 0.018
            helix.append((cx, cy, cz))
        helix.append((sgn * 0.020 * S, 0.114 * S, 0.0))
        add_swept_3d(tubes, helix, [0.011] * len(helix), segs=8)
        # Brass stopcock valve dial
        add_torus(tubes, (sgn * 0.056 * S, 0.086 * S, 0.025), 0.020, 0.004, 16, 6, rot_deg=(0.0, sgn * 35.0, 0.0))

    ring_out = MeshData("AstrolabeOuter")
    add_torus(ring_out, (0.0, 0.0, 0.0), 0.35, 0.013, 48, 8)
    add_torus(ring_out, (0.0, 0.0, 0.0), 0.32, 0.006, 48, 6)
    for ti in range(16):
        a = ti * (math.tau / 16.0)
        add_rounded_box(ring_out, (math.cos(a) * 0.35, 0.0, math.sin(a) * 0.35), (0.012, 0.012, 0.012), bevel=0.003, subdiv=3, rot_deg=(0.0, -math.degrees(a), 0.0))

    ring_in = MeshData("AstrolabeInner")
    add_torus(ring_in, (0.0, 0.0, 0.0), 0.26, 0.010, 44, 8)
    for ti in range(8):
        a = ti * (math.tau / 8.0)
        add_swept_3d(ring_in, [(math.cos(a) * 0.20, 0.0, math.sin(a) * 0.20), (math.cos(a) * 0.26, 0.0, math.sin(a) * 0.26)], [0.006, 0.003], segs=6)

    glass = MeshData("GlassRetort")
    add_ellipsoid(glass, (0.0, 0.112 * S, 0.0), (0.028 * S, 0.024 * S, 0.028 * S), 24, 16)
    add_lathe(glass, [(0.010 * S, 0.094 * S, 0.8), (0.016 * S, 0.098 * S, 0.9), (0.010 * S, 0.104 * S, 0.9)], segs=20)
    add_swept_3d(glass, [(0.0, 0.132 * S, 0.0), (0.032, 0.148 * S, 0.0), (0.068, 0.128 * S, 0.0)], [0.018, 0.014, 0.008], segs=10)

    liquid = MeshData("ElixirLiquidSurface")
    add_fluid_disc(liquid, (0.0, 0.069 * S, 0.0), 0.0325 * S, r_rings=12, a_segs=40, ao_center=0.72, ao_rim=0.98)

    return [
        finalize_mesh(bowl),
        finalize_mesh(tubes),
        finalize_mesh(ring_out),
        finalize_mesh(ring_in),
        finalize_mesh(glass),
        finalize_mesh(liquid),
    ]


# ==============================================================================
# 3. POWER CARDS #6-15 SCULPTED TRUE-3D HERO MODELS + 3D PROJECTILES
# ==============================================================================

def build_power_liquid_drop() -> list[MeshData]:
    drop = MeshData("LiquidDrop")
    add_lathe(drop, [
        (0.003, -0.018, 0.72), (0.012, -0.012, 0.88), (0.013, -0.002, 0.96),
        (0.009, 0.010, 0.98), (0.0035, 0.022, 1.00),
    ], segs=16, cap_bottom=True, cap_top=True)
    return [finalize_mesh(drop)]


def build_power_midas_gauntlet() -> list[MeshData]:
    # Articulated 10x Detail Sovereign Knight Gauntlet + Royal Wrist Lames + Knuckle Spikes + Overflowing Gold
    cuff = MeshData("GauntletCuff")
    add_lathe(cuff, [
        (0.076, -0.15, 0.65), (0.064, -0.08, 0.80), (0.058, 0.00, 0.90),
        (0.070, 0.07, 0.96), (0.078, 0.10, 1.00),
    ], segs=28, flute_amp=0.055, flute_freq=12, cap_bottom=True, cap_top=True)
    for ly in (-0.11, -0.05, 0.01, 0.06, 0.095):
        rad = 0.074 - abs(ly) * 0.08
        add_torus(cuff, (0.0, ly, 0.0), rad, 0.006, 28, 8)
    add_torus(cuff, (0.0, -0.145, 0.0), 0.078, 0.010, 28, 8)
    add_rivet_ring(cuff, [(math.cos(i * math.tau / 12.0) * 0.078, 0.092, math.sin(i * math.tau / 12.0) * 0.078) for i in range(12)], radius=0.007)
    add_faceted_gem(cuff, (0.0, 0.02, 0.062), radius=0.020, depth=0.012, rot_deg=(90.0, 0.0, 0.0), sides=6)

    palm = MeshData("GauntletPalm")
    add_rounded_box(palm, (0.0, 0.16, 0.0), (0.078, 0.090, 0.034), bevel=0.012, subdiv=6)
    # Embossed dorsal plate + 4 pointed articulated knuckle guards
    add_rounded_box(palm, (0.0, 0.165, 0.022), (0.056, 0.062, 0.012), bevel=0.006, subdiv=4)
    for ki in range(4):
        kx = (ki - 1.5) * 0.036
        add_ellipsoid(palm, (kx, 0.240, 0.022), (0.016, 0.016, 0.018), 10, 8)
        add_lathe(palm, [(0.008, 0.0, 0.7), (0.002, 0.024, 1.0)], segs=6, offset=(kx, 0.242, 0.032), rot_deg=(55.0, 0.0, 0.0), cap_bottom=True, cap_top=True)

    parts = [finalize_mesh(cuff), finalize_mesh(palm)]
    finger_specs = [
        ("ThumbFinger", (-0.078, 0.145, 0.030), (-20.0, 28.0, 40.0), 0.102),
        ("IndexFinger", (-0.054, 0.244, 0.012), (24.0, 0.0, 8.0), 0.132),
        ("MiddleFinger", (-0.018, 0.248, 0.012), (26.0, 0.0, 2.0), 0.142),
        ("RingFinger", (0.018, 0.246, 0.012), (25.0, 0.0, -3.0), 0.132),
        ("PinkyFinger", (0.054, 0.238, 0.012), (22.0, 0.0, -9.0), 0.112),
    ]
    for fname, _fpos, _frot, flen in finger_specs:
        fm = MeshData(fname)
        # Pivot cleanly at (0,0,0) knuckle joint; GDScript places each finger at its anatomical knuckle on GauntletPalm!
        add_ellipsoid(fm, (0.0, 0.0, 0.0), (0.017, 0.016, 0.017), 10, 8)
        add_swept_3d(fm, [(0.0, 0.0, 0.0), (0.0, flen * 0.45, 0.024), (0.0, flen * 0.85, 0.068), (0.0, flen, 0.096)], [0.016, 0.015, 0.013, 0.009], segs=10, aspect_b=0.85)
        for jfrac, jz in [(0.30, 0.013), (0.58, 0.036), (0.82, 0.062)]:
            add_torus(fm, (0.0, flen * jfrac, jz), 0.016, 0.0036, 14, 6, rot_deg=(90.0, 0.0, 0.0))
        add_swept_3d(fm, [(0.0, flen * 0.96, 0.092), (0.0, flen * 1.16, 0.118)], [0.009, 0.0015], segs=8)
        parts.append(finalize_mesh(fm))

    gold_fluid = MeshData("MoltenGoldSurface")
    add_fluid_disc(gold_fluid, (0.0, -0.155, 0.0), 0.195, r_rings=12, a_segs=36, ao_center=0.76, ao_rim=0.98)
    parts.append(finalize_mesh(gold_fluid))
    return parts


def build_power_gold_florin() -> list[MeshData]:
    coin = MeshData("GoldFlorin")
    add_lathe(coin, [
        (0.056, -0.008, 0.85), (0.060, 0.0, 0.96), (0.056, 0.008, 0.85),
    ], segs=24, cap_bottom=True, cap_top=True)
    add_torus(coin, (0.0, 0.007, 0.0), 0.048, 0.004, 24, 6)
    add_torus(coin, (0.0, -0.007, 0.0), 0.048, 0.004, 24, 6)
    add_ellipsoid(coin, (0.0, 0.008, 0.0), (0.020, 0.003, 0.020), 10, 6)
    return [finalize_mesh(coin)]


def build_power_chronos_astrolabe() -> list[MeshData]:
    # Ornate Gothic Cathedral Clockwork Hourglass & Triple-Gear Zodiac Astrolabe (#7 SPEC_CHRONOS)
    frame = MeshData("ChronosFrame")
    add_torus(frame, (0.0, 0.0, 0.0), 0.39, 0.024, 52, 10, rot_deg=(90.0, 0.0, 0.0))
    add_torus(frame, (0.0, 0.0, 0.0), 0.34, 0.011, 48, 8, rot_deg=(90.0, 0.0, 0.0))
    # 12 zodiac Roman numeral dial bosses around outer ring + crowned top finial
    add_rivet_ring(frame, [(math.cos(i * math.tau / 12.0) * 0.39, math.sin(i * math.tau / 12.0) * 0.39, 0.022) for i in range(12)], radius=0.013)
    add_lathe(frame, [(0.024, 0.40, 0.7), (0.032, 0.45, 0.96), (0.004, 0.52, 1.0)], segs=10, cap_bottom=True, cap_top=True)
    for sgn in (-1.0, 1.0):
        add_rounded_box(frame, (0.0, sgn * 0.255, 0.0), (0.155, 0.020, 0.085), bevel=0.006, subdiv=5)
        add_torus(frame, (0.0, sgn * 0.238, 0.0), 0.115, 0.009, 28, 8)
    for ci in range(4):
        a = ci * (math.tau / 4.0) + math.pi * 0.25
        px, pz = math.cos(a) * 0.125, math.sin(a) * 0.055
        add_lathe(frame, [(0.013, -0.24, 0.7), (0.018, 0.0, 0.95), (0.013, 0.24, 0.7)], segs=12, flute_amp=0.14, flute_freq=6, offset=(px, 0.0, pz), cap_bottom=True, cap_top=True)
        add_ellipsoid(frame, (px, 0.28, pz), (0.016, 0.022, 0.016), 8, 6)

    parts = [finalize_mesh(frame)]
    for gi, (gr, gt, teeth, spokes) in enumerate([(0.31, 0.013, 18, 6), (0.245, 0.011, 14, 5), (0.175, 0.009, 10, 4)]):
        gm = MeshData(f"GearRing{gi + 1}")
        add_torus(gm, (0.0, 0.0, 0.0), gr, gt, 44, 8, rot_deg=(90.0, 0.0, 0.0))
        add_torus(gm, (0.0, 0.0, 0.0), gr * 0.42, gt * 0.7, 24, 6, rot_deg=(90.0, 0.0, 0.0))
        for si in range(spokes):
            sa = si * (math.tau / float(spokes))
            add_swept_3d(gm, [(math.cos(sa) * gr * 0.42, math.sin(sa) * gr * 0.42, 0.0), (math.cos(sa) * gr, math.sin(sa) * gr, 0.0)], [gt * 0.65, gt * 0.55], segs=6)
        for ti in range(teeth):
            ta = ti * (math.tau / float(teeth))
            add_rounded_box(gm, (math.cos(ta) * (gr + gt * 1.15), math.sin(ta) * (gr + gt * 1.15), 0.0), (0.012, 0.020, 0.012), bevel=0.0025, subdiv=3, rot_deg=(0.0, 0.0, math.degrees(ta)))
        parts.append(finalize_mesh(gm))

    glass = MeshData("HourglassGlass")
    add_lathe(glass, [
        (0.092, -0.225, 0.7), (0.100, -0.15, 0.88), (0.050, -0.06, 0.96),
        (0.016, 0.0, 1.0), (0.050, 0.06, 0.96), (0.100, 0.15, 0.88), (0.092, 0.225, 0.7),
    ], segs=32, flute_amp=0.035, flute_freq=12, cap_bottom=True, cap_top=True)
    parts.append(finalize_mesh(glass))

    hr_hand = MeshData("ClockHandHr")
    add_swept_3d(hr_hand, [(0.0, -0.02, 0.026), (0.0, 0.09, 0.026), (0.0, 0.165, 0.026)], [0.012, 0.010, 0.002], segs=6, aspect_b=0.4)
    add_torus(hr_hand, (0.0, 0.09, 0.026), 0.018, 0.004, 16, 6, rot_deg=(90.0, 0.0, 0.0))
    min_hand = MeshData("ClockHandMin")
    add_swept_3d(min_hand, [(0.0, -0.03, 0.034), (0.0, 0.14, 0.034), (0.0, 0.24, 0.034)], [0.010, 0.007, 0.002], segs=6, aspect_b=0.4)
    add_torus(min_hand, (0.0, 0.15, 0.034), 0.015, 0.0035, 16, 6, rot_deg=(90.0, 0.0, 0.0))
    parts.extend([finalize_mesh(hr_hand), finalize_mesh(min_hand)])
    return parts


def build_power_oracle_eye() -> list[MeshData]:
    # Sculpted 10x Celestial Armillary Sphere & All-Seeing Eye (#8 SPEC_ORACLE)
    sun = MeshData("SunburstRing")
    add_torus(sun, (0.0, 0.0, 0.0), 0.30, 0.018, 48, 10, rot_deg=(90.0, 0.0, 0.0))
    add_torus(sun, (0.0, 0.0, 0.0), 0.37, 0.011, 48, 8, rot_deg=(90.0, 0.0, 0.0))
    add_torus(sun, (0.0, 0.0, 0.0), 0.43, 0.008, 48, 8, rot_deg=(90.0, 0.0, 0.0))
    for ri in range(24):
        ang = ri * (math.tau / 24.0)
        ca, sa = math.cos(ang), math.sin(ang)
        r_out = 0.54 if ri % 2 == 0 else 0.44
        w_mid = 0.020 if ri % 2 == 0 else 0.012
        # Alternating wavy flame rays & straight astral spikes
        mid_ang = ang + (0.09 if ri % 2 == 0 else 0.0)
        r_mid = 0.39
        add_swept_3d(sun, [(ca * 0.29, sa * 0.29, 0.0), (math.cos(mid_ang) * r_mid, math.sin(mid_ang) * r_mid, 0.0), (ca * r_out, sa * r_out, 0.0)], [w_mid, w_mid * 0.85, 0.002], segs=6, aspect_b=0.42)
    for qi in range(4):
        ang = qi * (math.tau / 4.0) + math.pi * 0.25
        add_faceted_gem(sun, (math.cos(ang) * 0.37, math.sin(ang) * 0.37, 0.014), radius=0.022, depth=0.012, rot_deg=(90.0, 0.0, 0.0), sides=6)

    eyeball = MeshData("Eyeball")
    add_ellipsoid(eyeball, (0.0, 0.0, 0.0), (0.185, 0.185, 0.185), 26, 18)
    pupil = MeshData("CrystalPupil")
    add_ellipsoid(pupil, (0.0, 0.0, 0.165), (0.072, 0.095, 0.036), 18, 12)
    add_torus(pupil, (0.0, 0.0, 0.160), 0.094, 0.009, 28, 8, rot_deg=(90.0, 0.0, 0.0))
    add_torus(pupil, (0.0, 0.0, 0.154), 0.118, 0.006, 28, 6, rot_deg=(90.0, 0.0, 0.0))

    lid_top = MeshData("EyelidTop")
    add_swept_3d(lid_top, [(-0.21, 0.0, 0.04), (-0.12, 0.105, 0.15), (0.0, 0.142, 0.195), (0.12, 0.105, 0.15), (0.21, 0.0, 0.04)], [0.024, 0.030, 0.032, 0.030, 0.024], segs=14, aspect_b=0.58)
    for li in range(-3, 4):
        lx = li * 0.042
        add_swept_3d(lid_top, [(lx, 0.11 - abs(li) * 0.014, 0.17 - abs(li) * 0.02), (lx * 1.15, 0.165 - abs(li) * 0.016, 0.19 - abs(li) * 0.02)], [0.006, 0.0015], segs=6)
    lid_bot = MeshData("EyelidBot")
    add_swept_3d(lid_bot, [(-0.21, 0.0, 0.04), (-0.12, -0.105, 0.15), (0.0, -0.142, 0.195), (0.12, -0.105, 0.15), (0.21, 0.0, 0.04)], [0.024, 0.030, 0.032, 0.030, 0.024], segs=14, aspect_b=0.58)

    return [finalize_mesh(sun), finalize_mesh(eyeball), finalize_mesh(pupil), finalize_mesh(lid_top), finalize_mesh(lid_bot)]


def build_power_jester_mask() -> list[MeshData]:
    # Tier-1 10x Rebuild: Ornate Split Venetian Masquerade Jester Puppet + Gold Eye/Brow/Grin Filigree + Pleated Ruff + 5-Horn Cap + Marionette Bar
    # Node contract preserved: MaskFace, JesterCap, JesterBells
    mask = MeshData("MaskFace")
    add_ellipsoid(mask, (0.0, 0.015, 0.0), (0.165, 0.215, 0.098), 26, 18)
    # Sculpted porcelain nose & cheekbones + pleated Renaissance circular neck ruff collar
    add_swept_3d(mask, [(0.0, 0.055, 0.092), (0.0, 0.005, 0.152), (0.0, -0.028, 0.142)], [0.020, 0.018, 0.008], segs=10)
    ruff_pts = []
    for ri in range(37):
        ang = (ri / 36.0) * math.tau
        rad_r = 0.195 + 0.028 * math.cos(ang * 12.0)
        ry = -0.21 + 0.018 * math.sin(ang * 12.0)
        ruff_pts.append((math.cos(ang) * rad_r, ry, math.sin(ang) * 0.115))
    add_swept_3d(mask, ruff_pts, [0.026] * len(ruff_pts), segs=10, aspect_b=0.55)

    cap = MeshData("JesterCap")
    add_torus(cap, (0.0, 0.175, -0.005), 0.158, 0.022, 32, 8, rot_deg=(12.0, 0.0, 0.0))
    add_faceted_gem(cap, (0.0, 0.195, 0.135), radius=0.024, depth=0.012, rot_deg=(78.0, 0.0, 0.0), sides=6)
    horn_specs = [
        (0.0, 0.19, 0.0, 0.0, 0.36, -0.06, 0.02, 0.44, -0.10),
        (-0.08, 0.18, 0.0, -0.22, 0.34, -0.03, -0.32, 0.25, -0.06),
        (0.08, 0.18, 0.0, 0.22, 0.34, -0.03, 0.32, 0.25, -0.06),
        (-0.12, 0.15, -0.02, -0.26, 0.20, -0.04, -0.34, 0.06, -0.02),
        (0.12, 0.15, -0.02, 0.26, 0.20, -0.04, 0.34, 0.06, -0.02),
    ]
    horn_tips: list[tuple[float, float, float]] = []
    for x0, y0, z0, xm, ym, zm, xt, yt, zt in horn_specs:
        add_swept_3d(cap, [(x0, y0, z0), (xm, ym, zm), (xt, yt, zt)], [0.046, 0.032, 0.012], segs=12)
        add_torus(cap, (xm, ym, zm), 0.033, 0.005, 16, 6)
        horn_tips.append((xt, yt, zt))

    bells = MeshData("JesterBells")
    # Put gilded Venetian almond eye bezels, brow filigree, cheek scrolls & wicked grin trim in gold JesterBells for crisp ivory/gold contrast!
    for sgn, tilt_y in [(-1.0, -0.018), (1.0, 0.022)]:
        add_swept_3d(
            bells,
            [(sgn * 0.025, 0.070, 0.096), (sgn * 0.085, 0.088 + tilt_y, 0.086), (sgn * 0.138, 0.062 + tilt_y, 0.056)],
            [0.012, 0.015, 0.008],
            segs=8,
        )
        add_torus(bells, (sgn * 0.068, 0.038, 0.088), 0.033, 0.0075, 22, 7, rot_deg=(84.0, sgn * 18.0, -sgn * 10.0))
        add_ornate_scroll(
            bells,
            [(sgn * 0.055, -0.010, 0.092), (sgn * 0.105, -0.028, 0.080), (sgn * 0.125, -0.068, 0.060)],
            [0.009, 0.008, 0.004],
            segs=8,
        )
    add_swept_3d(bells, [(-0.128, -0.050, 0.072), (-0.062, -0.098, 0.102), (0.0, -0.114, 0.110), (0.062, -0.098, 0.102), (0.128, -0.050, 0.072)], [0.011, 0.017, 0.019, 0.017, 0.011], segs=10)
    for xt, yt, zt in horn_tips:
        bx, by, bz = xt, yt - 0.034, zt
        add_ellipsoid(bells, (bx, by, bz), (0.030, 0.034, 0.030), 14, 10)
        add_torus(bells, (bx, by, bz), 0.031, 0.005, 16, 6)
        add_torus(bells, (bx, yt - 0.006, bz), 0.012, 0.004, 12, 6, rot_deg=(0.0, 90.0, 0.0))
    add_rounded_box(bells, (0.0, 0.56, -0.03), (0.24, 0.014, 0.024), bevel=0.005, subdiv=4)
    add_rounded_box(bells, (0.0, 0.56, -0.03), (0.024, 0.014, 0.18), bevel=0.005, subdiv=4)
    add_torus(bells, (0.0, 0.59, -0.03), 0.020, 0.005, 16, 6)
    bar_anchors = [(0.0, 0.55, -0.14), (-0.21, 0.55, -0.03), (0.21, 0.55, -0.03), (-0.12, 0.55, 0.09), (0.12, 0.55, 0.09)]
    for b_anc, tip in zip(bar_anchors, horn_tips):
        add_swept_3d(bells, [b_anc, tip], [0.0035, 0.0028], segs=6)

    return [finalize_mesh(mask), finalize_mesh(cap), finalize_mesh(bells)]


def build_power_hex_grimoire() -> list[MeshData]:
    # Tier-1 10x Rebuild: Heavy Ironbound Cursed Necromantic Grimoire + Skull Relief + Fanned Pages + Padlocked Chains
    # Node contract preserved: BookSpine, BookPages, CoverLeft, CoverRight, IronChains
    S = 1.25  # Substantial ~0.62m monumental open cursed tome!
    spine = MeshData("BookSpine")
    add_swept_3d(
        spine,
        [(0.0, -0.25 * S, -0.024 * S), (0.0, 0.0, -0.032 * S), (0.0, 0.25 * S, -0.024 * S)],
        [0.042 * S, 0.048 * S, 0.042 * S],
        segs=16,
        aspect_b=0.72,
    )
    for bi in range(6):
        by = (-0.20 + bi * 0.08) * S
        add_torus(spine, (0.0, by, -0.028 * S), 0.048 * S, 0.007 * S, 20, 7, rot_deg=(0.0, 0.0, 0.0))

    pages = MeshData("BookPages")
    # Multi-layered stepped fanned parchment leaves L & R + 3 dramatic curling loose spell pages!
    for li in range(5):
        frac = li / 4.0
        w_half = (0.175 - frac * 0.016) * S
        h_half = (0.222 - frac * 0.008) * S
        z_off = (0.008 + frac * 0.009) * S
        add_rounded_box(pages, (-w_half * 0.52, 0.0, z_off), (w_half * 0.48, h_half, 0.005 * S), bevel=0.003, subdiv=5, rot_deg=(0.0, -10.0 - frac * 6.0, 0.0))
        add_rounded_box(pages, (w_half * 0.52, 0.0, z_off), (w_half * 0.48, h_half, 0.005 * S), bevel=0.003, subdiv=5, rot_deg=(0.0, 10.0 + frac * 6.0, 0.0))
    for cp_ang, cz in [(-0.35, 0.042 * S), (0.0, 0.056 * S), (0.35, 0.046 * S)]:
        c_pts = [
            (math.sin(cp_ang) * 0.04 * S, 0.02 * S, 0.022 * S),
            (math.sin(cp_ang) * 0.09 * S, 0.16 * S, cz + 0.028 * S),
            (math.sin(cp_ang) * 0.14 * S, 0.30 * S, cz + 0.010 * S),
        ]
        add_swept_3d(pages, c_pts, [0.040 * S, 0.046 * S, 0.036 * S], segs=8, aspect_b=0.06)

    cover_l = MeshData("CoverLeft")
    cover_r = MeshData("CoverRight")
    for cov, sgn in [(cover_l, -1.0), (cover_r, 1.0)]:
        cx = sgn * 0.125 * S
        add_rounded_box(cov, (cx, 0.0, -0.006 * S), (0.122 * S, 0.252 * S, 0.018 * S), bevel=0.007, subdiv=5)
        # Molded beveled border rails
        for ry in (-0.238 * S, 0.238 * S):
            add_rounded_box(cov, (cx, ry, 0.008 * S), (0.118 * S, 0.014 * S, 0.010 * S), bevel=0.003, subdiv=3)
        add_rounded_box(cov, (cx + sgn * 0.108 * S, 0.0, 0.008 * S), (0.014 * S, 0.242 * S, 0.010 * S), bevel=0.003, subdiv=3)
        # 4 Ornate Iron Corner Brackets with domed rivets + 2 spine hinge straps
        for cy_c in (-0.228 * S, 0.228 * S):
            for cx_c in (cx - 0.095 * S, cx + 0.095 * S):
                add_rounded_box(cov, (cx_c, cy_c, 0.014 * S), (0.026 * S, 0.026 * S, 0.008 * S), bevel=0.003, subdiv=3)
                add_ellipsoid(cov, (cx_c, cy_c, 0.024 * S), (0.008 * S, 0.008 * S, 0.007 * S), 8, 6)
        for hy in (-0.14 * S, 0.14 * S):
            add_rounded_box(cov, (cx - sgn * 0.075 * S, hy, 0.014 * S), (0.042 * S, 0.016 * S, 0.007 * S), bevel=0.002, subdiv=3)
        # Central Sculpted Cursed Skull / Horned Seal Relief Medallion on outside face (-Z facing + back & front!)
        for face_z, zdir in [(0.018 * S, 1.0), (-0.024 * S, -1.0)]:
            add_torus(cov, (cx, 0.0, face_z), 0.068 * S, 0.009 * S, 28, 8, rot_deg=(90.0, 0.0, 0.0))
            add_ellipsoid(cov, (cx, 0.012 * S, face_z + zdir * 0.010 * S), (0.038 * S, 0.042 * S, 0.026 * S), 14, 10)
            add_rounded_box(cov, (cx, -0.026 * S, face_z + zdir * 0.010 * S), (0.024 * S, 0.018 * S, 0.020 * S), bevel=0.004, subdiv=3)
            for ex in (-0.016 * S, 0.016 * S):
                add_ellipsoid(cov, (cx + ex, 0.012 * S, face_z + zdir * 0.032 * S), (0.010 * S, 0.011 * S, 0.007 * S), 8, 6)
            for si in range(8):
                sa = si * (math.tau / 8.0)
                add_swept_3d(cov, [(cx + math.cos(sa) * 0.064 * S, math.sin(sa) * 0.064 * S, face_z), (cx + math.cos(sa) * 0.098 * S, math.sin(sa) * 0.098 * S, face_z + zdir * 0.008 * S)], [0.008 * S, 0.0018 * S], segs=6)

    chains = MeshData("IronChains")
    # 2 Heavy diagonal interlocking iron chains hugging cover edges snugly + lower clasp padlock (leaves skull & pages clear!)
    add_chain_link_path(
        chains,
        [(-0.20 * S, -0.22 * S, -0.026 * S), (-0.11 * S, -0.13 * S, 0.030 * S), (0.11 * S, 0.13 * S, 0.030 * S), (0.20 * S, 0.22 * S, -0.026 * S)],
        link_count=16,
        link_r=0.017 * S,
        wire_r=0.0048 * S,
    )
    add_chain_link_path(
        chains,
        [(-0.20 * S, 0.22 * S, -0.026 * S), (-0.11 * S, 0.13 * S, 0.030 * S), (0.11 * S, -0.13 * S, 0.030 * S), (0.20 * S, -0.22 * S, -0.026 * S)],
        link_count=16,
        link_r=0.017 * S,
        wire_r=0.0048 * S,
    )
    # Ornate spiked iron padlock seated neatly at the lower fore-edge clasp!
    add_rounded_box(chains, (0.0, -0.20 * S, 0.044 * S), (0.032 * S, 0.036 * S, 0.016 * S), bevel=0.005, subdiv=4)
    add_torus(chains, (0.0, -0.16 * S, 0.044 * S), 0.020 * S, 0.0055 * S, 18, 6, rot_deg=(90.0, 0.0, 0.0))

    return [finalize_mesh(spine), finalize_mesh(pages), finalize_mesh(cover_l), finalize_mesh(cover_r), finalize_mesh(chains)]


def build_power_hex_thorn() -> list[MeshData]:
    thorn = MeshData("HexThorn")
    add_lathe(thorn, [
        (0.016, -0.14, 0.6), (0.022, -0.06, 0.85), (0.014, 0.04, 0.95), (0.003, 0.16, 1.0),
    ], segs=12, cap_bottom=True, cap_top=True)
    return [finalize_mesh(thorn)]


def build_power_rune_magnet() -> list[MeshData]:
    # Tier-1 10x Rebuild: Arcane Tesla Lodestone Accelerator (Faceted Yoke + Bolted Collars + Gimbaled Crystal Core + Helical Coils + Discharge Horns)
    # Node contract preserved: MagnetBody, CopperCoils, PoleNorth, PoleSouth
    body = MeshData("MagnetBody")
    u_pts = [
        (-0.20, -0.26, 0.0), (-0.20, 0.04, 0.0), (-0.15, 0.21, 0.0),
        (0.0, 0.28, 0.0), (0.15, 0.21, 0.0), (0.20, 0.04, 0.0), (0.20, -0.26, 0.0),
    ]
    add_swept_3d(body, u_pts, [0.052] * len(u_pts), segs=10, aspect_b=0.78)
    # 4 heavy bolted iron reinforcing bands with hex rivets + dorsal cooling fins along top arch
    for bx, by in [(-0.20, -0.14), (-0.18, 0.14), (0.0, 0.28), (0.18, 0.14), (0.20, -0.14)]:
        ang_z = 90.0 if (bx == 0.0) else (0.0 if by < 0.0 else (-38.0 if bx < 0.0 else 38.0))
        add_torus(body, (bx, by, 0.0), 0.058, 0.011, 20, 8, rot_deg=(0.0, 0.0, ang_z))
        add_rivet_ring(body, [(bx, by, 0.046), (bx, by, -0.046)], radius=0.008)
    for fi in range(7):
        ang = 0.4 + fi * (math.pi - 0.8) / 6.0
        fx, fy = math.cos(ang) * 0.24, 0.06 + math.sin(ang) * 0.25
        add_swept_3d(body, [(fx * 0.92, fy * 0.92, 0.0), (fx * 1.18, fy * 1.12, 0.0)], [0.016, 0.004], segs=6, aspect_b=0.4)
    # Central floating gimbaled Arcane Lodestone Core suspended inside the horseshoe throat!
    add_torus(body, (0.0, 0.04, 0.0), 0.115, 0.010, 32, 8, rot_deg=(90.0, 0.0, 0.0))
    add_torus(body, (0.0, 0.04, 0.0), 0.092, 0.008, 28, 8, rot_deg=(25.0, 45.0, 0.0))
    add_faceted_gem(body, (0.0, 0.04, 0.0), radius=0.054, depth=0.054, rot_deg=(0.0, 0.0, 0.0), sides=6)
    add_faceted_gem(body, (0.0, 0.04, 0.0), radius=0.054, depth=0.054, rot_deg=(180.0, 0.0, 0.0), sides=6)

    coils = MeshData("CopperCoils")
    for sgn in (-1.0, 1.0):
        # Continuous tight 14-turn helical copper Tesla winding around each arm
        helix = []
        for hi in range(96):
            u = hi / 95.0
            ang = u * math.tau * 10.0
            cx = sgn * 0.20 + math.cos(ang) * 0.058
            cy = -0.15 + u * 0.22
            cz = math.sin(ang) * 0.048
            helix.append((cx, cy, cz))
        add_swept_3d(coils, helix, [0.0085] * len(helix), segs=7)
        for cy_fl in (-0.155, 0.075):
            add_torus(coils, (sgn * 0.20, cy_fl, 0.0), 0.066, 0.012, 24, 8)
        # Sweeping inward Tesla spark-discharge horns aiming at the central crystal!
        add_ornate_scroll(
            coils,
            [(sgn * 0.16, -0.02, 0.0), (sgn * 0.11, 0.02, 0.0), (sgn * 0.085, 0.04, 0.0)],
            [0.010, 0.007, 0.003],
            segs=8,
        )

    pole_n = MeshData("PoleNorth")
    pole_s = MeshData("PoleSouth")
    for pm, sgn in [(pole_n, -1.0), (pole_s, 1.0)]:
        px = sgn * 0.20
        add_rounded_box(pm, (px, -0.27, 0.0), (0.058, 0.042, 0.046), bevel=0.008, subdiv=4)
        add_rounded_box(pm, (px, -0.32, 0.0), (0.048, 0.024, 0.038), bevel=0.006, subdiv=4)
        add_faceted_gem(pm, (px, -0.27, 0.046), radius=0.022, depth=0.012, rot_deg=(90.0, 0.0, 0.0), sides=6)
        for ci in range(4):
            ca = ci * (math.tau / 4.0) + math.pi * 0.25
            add_swept_3d(
                pm,
                [(px + math.cos(ca) * 0.042, -0.31, math.sin(ca) * 0.034),
                 (px + math.cos(ca) * 0.024, -0.39, math.sin(ca) * 0.020)],
                [0.010, 0.0025],
                segs=6,
            )

    return [finalize_mesh(body), finalize_mesh(coils), finalize_mesh(pole_n), finalize_mesh(pole_s)]


def _add_curved_pavise_slab(
    md: MeshData,
    center: tuple[float, float, float],
    half_w: float,
    half_h: float,
    thickness: float,
    bow_z: float,
    ry_deg: float,
    nx_segs: int = 16,
    ny_segs: int = 20,
) -> None:
    """Build a 100% watertight solid curved Gothic heater/pavise shield plate (0 pruned tris, 0 boundary edges!)."""
    rmat = _rot_mat(0.0, ry_deg, 0.0)
    hz = thickness * 0.5

    def _pt_at(ux: float, vy: float, side_z: float) -> tuple[float, float, float]:
        # Taper smoothly toward Gothic pointed tip (vy < 0) and chamfered top corners (vy > 0.72)
        taper = max(0.16, 1.0 - max(0.0, -vy) ** 1.35 * 0.62 - max(0.0, vy - 0.72) * 0.42)
        lx = ux * half_w * taper
        ly = vy * half_h
        keel = (1.0 - abs(ux)) * 0.012
        lz = (1.0 - ux * ux) * bow_z + keel + side_z
        return _xform_pt((lx, ly, lz), center, rmat)

    front_grid: list[list[int]] = []
    back_grid: list[list[int]] = []
    for iy in range(ny_segs + 1):
        vy = -1.0 + (iy / ny_segs) * 2.0
        f_row: list[int] = []
        b_row: list[int] = []
        for ix in range(nx_segs + 1):
            ux = -1.0 + (ix / nx_segs) * 2.0
            ao = 0.74 if (abs(ux) > 0.85 or abs(vy) > 0.88) else 0.96
            n_f = _xform_n((ux * 0.35, 0.0, 1.0), rmat)
            n_b = _xform_n((-ux * 0.35, 0.0, -1.0), rmat)
            f_row.append(md.add_vertex(_pt_at(ux, vy, hz), n_f, (ix / nx_segs, iy / ny_segs), ao))
            b_row.append(md.add_vertex(_pt_at(ux, vy, -hz), n_b, (ix / nx_segs, iy / ny_segs), ao * 0.85))
        front_grid.append(f_row)
        back_grid.append(b_row)

    for iy in range(ny_segs):
        for ix in range(nx_segs):
            md.add_quad(front_grid[iy][ix], front_grid[iy][ix + 1], front_grid[iy + 1][ix + 1], front_grid[iy + 1][ix], flip=False)
            md.add_quad(back_grid[iy][ix], back_grid[iy][ix + 1], back_grid[iy + 1][ix + 1], back_grid[iy + 1][ix], flip=True)

    # Watertight stitched perimeter thickness band
    for ix in range(nx_segs):
        md.add_quad(back_grid[0][ix], back_grid[0][ix + 1], front_grid[0][ix + 1], front_grid[0][ix], flip=False)
        md.add_quad(front_grid[ny_segs][ix], front_grid[ny_segs][ix + 1], back_grid[ny_segs][ix + 1], back_grid[ny_segs][ix], flip=False)
    for iy in range(ny_segs):
        md.add_quad(front_grid[iy][0], front_grid[iy + 1][0], back_grid[iy + 1][0], back_grid[iy][0], flip=False)
        md.add_quad(back_grid[iy][nx_segs], back_grid[iy + 1][nx_segs], front_grid[iy + 1][nx_segs], front_grid[iy][nx_segs], flip=False)


def build_power_iron_bastion() -> list[MeshData]:
    # Tier-1 10x Rebuild: Twin Watertight Curved Gothic Pavise Tower Shields + 40 Steel Rivets + Umbo Spikes + Fleur-de-Lis Crosses
    # Node contract preserved: ShieldLeft, ShieldRight, GildedCrosses
    sh_l = MeshData("ShieldLeft")
    sh_r = MeshData("ShieldRight")
    cross = MeshData("GildedCrosses")

    for sh, cx, ry in [(sh_l, -0.24, -18.0), (sh_r, 0.24, 18.0)]:
        _add_curved_pavise_slab(sh, (cx, 0.36, 0.0), half_w=0.185, half_h=0.335, thickness=0.032, bow_z=0.056, ry_deg=ry)
        rmat = _rot_mat(0.0, ry, 0.0)
        # Solid forged-iron rim & 20 domed perimeter rivets hugging the tapered shield curve!
        perim = [
            (-0.145, 0.65), (0.0, 0.69), (0.145, 0.65),
            (0.178, 0.44), (0.148, 0.22), (0.092, 0.07),
            (0.0, 0.03), (-0.092, 0.07), (-0.148, 0.22), (-0.178, 0.44), (-0.145, 0.65),
        ]
        perim_3d = [_xform_pt((lx, ly, 0.022 + (1.0 - (lx / 0.185) ** 2) * 0.056), (cx, 0.0, 0.0), rmat) for lx, ly in perim]
        add_swept_3d(sh, perim_3d, [0.015] * len(perim_3d), segs=8)
        for ri in range(20):
            ang = (ri / 20.0) * math.tau
            vy = math.sin(ang)
            taper = max(0.24, 1.0 - max(0.0, -vy) ** 1.35 * 0.62 - max(0.0, vy - 0.72) * 0.42)
            lx = math.cos(ang) * 0.155 * taper
            ly = 0.36 + vy * 0.305
            lz = 0.030 + (1.0 - (lx / 0.185) ** 2) * 0.056
            rp = _xform_pt((lx, ly, lz), (cx, 0.0, 0.0), rmat)
            add_ellipsoid(sh, rp, (0.010, 0.010, 0.009), 8, 6)
        # Heavy spiked central shield boss (umbo) + bottom anchoring ground pike stakes
        boss_p = _xform_pt((0.0, 0.39, 0.088), (cx, 0.0, 0.0), rmat)
        add_torus(sh, boss_p, 0.052, 0.010, 20, 8, rot_deg=(90.0, ry, 0.0))
        add_lathe(sh, [(0.044, 0.0, 0.7), (0.018, 0.045, 0.94), (0.003, 0.085, 1.0)], segs=12, offset=boss_p, rot_deg=(90.0, ry, 0.0), cap_bottom=True, cap_top=True)
        for st_x in (-0.055, 0.055):
            st_p0 = _xform_pt((st_x, 0.06, 0.015), (cx, 0.0, 0.0), rmat)
            st_p1 = _xform_pt((st_x, -0.05, 0.015), (cx, 0.0, 0.0), rmat)
            add_swept_3d(sh, [st_p0, st_p1], [0.012, 0.002], segs=6)

        # GildedCrosses: Beveled Gothic Fleur-de-Lis Cross + Umbo Rosette Halo
        v_top = _xform_pt((0.0, 0.62, 0.078), (cx, 0.0, 0.0), rmat)
        v_bot = _xform_pt((0.0, 0.11, 0.078), (cx, 0.0, 0.0), rmat)
        h_l = _xform_pt((-0.140, 0.44, 0.052), (cx, 0.0, 0.0), rmat)
        h_mid = _xform_pt((0.0, 0.44, 0.082), (cx, 0.0, 0.0), rmat)
        h_r = _xform_pt((0.140, 0.44, 0.052), (cx, 0.0, 0.0), rmat)
        add_swept_3d(cross, [v_bot, h_mid, v_top], [0.014, 0.022, 0.014], segs=8, aspect_b=0.45)
        add_swept_3d(cross, [h_l, h_mid, h_r], [0.013, 0.020, 0.013], segs=8, aspect_b=0.45)
        add_torus(cross, boss_p, 0.062, 0.008, 24, 8, rot_deg=(90.0, ry, 0.0))
        for fp in (v_top, v_bot, h_l, h_r):
            add_ellipsoid(cross, fp, (0.024, 0.024, 0.014), 10, 6)

    return [finalize_mesh(sh_l), finalize_mesh(sh_r), finalize_mesh(cross)]


def build_power_gambler_dice() -> list[MeshData]:
    parts = []
    for label, _x_off in [("DieA", -0.15), ("DieB", 0.15)]:
        die = MeshData(label)
        add_rounded_box(die, (0.0, 0.0, 0.0), (0.092, 0.092, 0.092), bevel=0.017, subdiv=7)
        pips = MeshData(f"{label}Pips")
        # Corner brass filigree frame inlays + gold pips across 4 visible faces!
        for px, pz in [(-0.044, -0.044), (-0.044, 0.0), (-0.044, 0.044), (0.044, -0.044), (0.044, 0.0), (0.044, 0.044)]:
            add_ellipsoid(pips, (px, 0.092, pz), (0.012, 0.004, 0.012), 10, 6)
        for px, py in [(-0.044, -0.044), (0.044, -0.044), (0.0, 0.0), (-0.044, 0.044), (0.044, 0.044)]:
            add_ellipsoid(pips, (px, py, 0.092), (0.012, 0.012, 0.004), 10, 6)
        for py, pz in [(-0.042, -0.042), (0.0, 0.0), (0.042, 0.042)]:
            add_ellipsoid(pips, (0.092, py, pz), (0.004, 0.012, 0.012), 10, 6)
        add_torus(pips, (0.0, 0.090, 0.0), 0.072, 0.0025, 24, 6)
        parts.extend([finalize_mesh(die), finalize_mesh(pips)])
    return parts


def build_power_gambler_wheel() -> list[MeshData]:
    # Ornate 16-Spoke Brass & Velvet Roulette Wheel of Fate + Jeweled Rim Studs + Finial Turret (#13 SPEC_GAMBLER)
    wheel = MeshData("FortuneWheel")
    add_torus(wheel, (0.0, 0.0, 0.0), 0.39, 0.026, 52, 10, rot_deg=(90.0, 0.0, 0.0))
    add_torus(wheel, (0.0, 0.0, 0.0), 0.32, 0.014, 48, 8, rot_deg=(90.0, 0.0, 0.0))
    add_torus(wheel, (0.0, 0.0, 0.0), 0.125, 0.018, 32, 8, rot_deg=(90.0, 0.0, 0.0))
    add_lathe(wheel, [(0.065, -0.02, 0.7), (0.048, 0.04, 0.94), (0.022, 0.11, 1.0), (0.004, 0.15, 1.0)], segs=20, rot_deg=(90.0, 0.0, 0.0), cap_bottom=True, cap_top=True)
    for si in range(16):
        a = si * (math.tau / 16.0)
        ca, sa = math.cos(a), math.sin(a)
        add_swept_3d(wheel, [(ca * 0.12, sa * 0.12, 0.0), (ca * 0.38, sa * 0.38, 0.0)], [0.011, 0.007], segs=6)
        add_ellipsoid(wheel, (ca * 0.39, sa * 0.39, 0.024), (0.012, 0.012, 0.010), 8, 6)
    pointer = MeshData("WheelPointer")
    add_swept_3d(pointer, [(0.0, 0.50, 0.026), (0.0, 0.42, 0.032), (0.0, 0.34, 0.026)], [0.026, 0.016, 0.003], segs=8, aspect_b=0.45)
    add_faceted_gem(pointer, (0.0, 0.46, 0.040), radius=0.022, depth=0.012, rot_deg=(90.0, 0.0, 0.0), sides=6)
    return [finalize_mesh(wheel), finalize_mesh(pointer)]


def build_power_frost_plague() -> list[MeshData]:
    # Stitched Leather & Iron-Riveted Venetian Plague Doctor Mask + Clockwork Goggles + Hitsugaya 12-Petal Ice Crown (#14 SPEC_PLAGUE)
    mask = MeshData("PlagueMask")
    add_ellipsoid(mask, (0.0, 0.045, -0.04), (0.155, 0.185, 0.140), 24, 16)
    beak_pts = [(0.0, 0.015, 0.06), (0.0, -0.02, 0.19), (0.0, -0.075, 0.32), (0.0, -0.155, 0.41)]
    add_swept_3d(mask, beak_pts, [0.072, 0.050, 0.028, 0.006], segs=18, aspect_b=0.86)
    # Stitched central beak ridge seam + 12 brass/iron leather rivets!
    add_swept_3d(mask, [(0.0, 0.065, 0.095), (0.0, 0.018, 0.215), (0.0, -0.055, 0.335), (0.0, -0.145, 0.412)], [0.008, 0.007, 0.005, 0.003], segs=6)
    for ri in range(8):
        u = ri / 7.0
        rz = 0.12 + u * 0.24
        ry = 0.02 - u * 0.11
        rx = (1.0 - u) * 0.022 + 0.006
        add_ellipsoid(mask, (-rx, ry, rz), (0.006, 0.006, 0.006), 6, 6)
        add_ellipsoid(mask, (rx, ry, rz), (0.006, 0.006, 0.006), 6, 6)
    # Hood collar flange
    add_torus(mask, (0.0, -0.10, -0.04), 0.155, 0.022, 24, 8)

    lenses = MeshData("CrystalLenses")
    for sgn in (-1.0, 1.0):
        add_faceted_gem(lenses, (sgn * 0.072, 0.092, 0.090), radius=0.042, depth=0.020, rot_deg=(88.0, -sgn * 18.0, 0.0), sides=8)
        add_torus(lenses, (sgn * 0.072, 0.092, 0.094), 0.046, 0.009, 24, 8, rot_deg=(90.0, -sgn * 18.0, 0.0))

    crown = MeshData("FrostCrown")
    # Hitsugaya Daiguren Hyorinmaru 12-petal jagged crystalline ice-flower crown halo!
    add_torus(crown, (0.0, 0.19, -0.02), 0.155, 0.014, 32, 8)
    for ci in range(12):
        ang = ci * (math.tau / 12.0)
        sx, sz = math.sin(ang) * 0.155, math.cos(ang) * 0.155 - 0.02
        h_tip = 0.38 if (ci % 2 == 0) else 0.30
        add_lathe(crown, [(0.022, 0.18, 0.7), (0.014, 0.26, 0.92), (0.002, h_tip, 1.0)], segs=6, offset=(sx, 0.0, sz), rot_deg=(math.cos(ang) * 16.0, 0.0, -math.sin(ang) * 16.0), cap_bottom=True, cap_top=True)

    return [finalize_mesh(mask), finalize_mesh(lenses), finalize_mesh(crown)]


def build_power_icicle_shard() -> list[MeshData]:
    ice = MeshData("IcicleShard")
    add_lathe(ice, [
        (0.024, -0.14, 0.6), (0.018, 0.0, 0.85), (0.003, 0.18, 1.0),
    ], segs=6, cap_bottom=True, cap_top=True)
    return [finalize_mesh(ice)]


def build_power_royal_crown() -> list[MeshData]:
    # Sculpted 10x Detail Bohemian Imperial Sovereign Crown (8 Fleur-de-Lis, Beaded Arches, Globus Cruciger, 16 Gems, Crossed Scepters)
    band = MeshData("CrownBand")
    add_lathe(band, [
        (0.165, 0.0, 0.7), (0.175, 0.06, 0.96), (0.188, 0.115, 1.0),
    ], segs=40, flute_amp=0.045, flute_freq=16, cap_bottom=True, cap_top=False)
    add_torus(band, (0.0, 0.012, 0.0), 0.170, 0.011, 40, 8)
    add_torus(band, (0.0, 0.112, 0.0), 0.188, 0.011, 40, 8)
    add_rivet_ring(band, [(math.cos(i * math.tau / 24.0) * 0.188, 0.112, math.sin(i * math.tau / 24.0) * 0.188) for i in range(24)], radius=0.0065)
    # 8 Ornate Fleur-de-Lis Battlement Spires around the crown rim
    for fi in range(8):
        fa = fi * (math.tau / 8.0)
        ca, sa = math.cos(fa), math.sin(fa)
        fx, fz = ca * 0.184, sa * 0.184
        add_lathe(band, [(0.018, 0.11, 0.7), (0.022, 0.145, 0.92), (0.004, 0.178, 1.0)], segs=8, offset=(fx, 0.0, fz), cap_bottom=True, cap_top=True)
    # 4 Pearl-beaded Imperial Arches + Globus Cruciger finial
    for ai in range(4):
        a = ai * (math.tau / 4.0)
        ca, sa = math.cos(a), math.sin(a)
        arch_pts = [(ca * 0.178, 0.112, sa * 0.178), (ca * 0.145, 0.215, sa * 0.145), (ca * 0.075, 0.258, sa * 0.075), (0.0, 0.268, 0.0)]
        add_swept_3d(band, arch_pts, [0.013, 0.011, 0.011, 0.013], segs=10)
        for bi in (0.35, 0.65):
            add_ellipsoid(band, (ca * 0.178 * (1.0 - bi), 0.12 + bi * 0.15, sa * 0.178 * (1.0 - bi)), (0.010, 0.010, 0.010), 8, 6)
    add_ellipsoid(band, (0.0, 0.292, 0.0), (0.028, 0.028, 0.028), 14, 10)
    add_torus(band, (0.0, 0.292, 0.0), 0.029, 0.004, 18, 6)
    add_rounded_box(band, (0.0, 0.342, 0.0), (0.009, 0.032, 0.009), bevel=0.0025, subdiv=3)
    add_rounded_box(band, (0.0, 0.348, 0.0), (0.026, 0.008, 0.009), bevel=0.0025, subdiv=3)

    velvet = MeshData("VelvetCap")
    add_ellipsoid(velvet, (0.0, 0.145, 0.0), (0.158, 0.095, 0.158), 28, 16)

    gems = MeshData("CrownGems")
    for gi in range(16):
        ga = gi * (math.tau / 16.0)
        add_faceted_gem(gems, (math.cos(ga) * 0.180, 0.062, math.sin(ga) * 0.180), radius=0.016, depth=0.010, rot_deg=(90.0, -math.degrees(ga), 0.0), sides=6)

    scepters = MeshData("Scepters")
    for sgn in (-1.0, 1.0):
        add_swept_3d(scepters, [(sgn * 0.24, -0.20, -0.055), (-sgn * 0.22, 0.30, -0.055)], [0.014, 0.016], segs=12)
        add_torus(scepters, (-sgn * 0.17, 0.24, -0.055), 0.024, 0.006, 16, 6, rot_deg=(0.0, 0.0, sgn * 45.0))
        add_ellipsoid(scepters, (-sgn * 0.22, 0.31, -0.055), (0.032, 0.032, 0.032), 14, 10)
        add_faceted_gem(scepters, (-sgn * 0.22, 0.345, -0.055), radius=0.018, depth=0.014, rot_deg=(0.0, 0.0, 0.0), sides=6)

    return [finalize_mesh(band), finalize_mesh(velvet), finalize_mesh(gems), finalize_mesh(scepters)]


def main() -> None:
    HERO_MODEL_DIR.mkdir(parents=True, exist_ok=True)
    HERO_TEX_DIR.mkdir(parents=True, exist_ok=True)

    print("1/2 Generating clean 10x woodcut textures for ALL 15 Power Card 3D heroes...")
    _gen_clean_metal_tex(HERO_TEX_DIR / "chalice_obsidian_ink.png", (152.0, 142.0, 146.0), (26, 16, 18), 20)
    _gen_clean_metal_tex(HERO_TEX_DIR / "gilded_brass_ink.png", (214.0, 164.0, 68.0), (42, 26, 12), 22)
    _gen_clean_metal_tex(HERO_TEX_DIR / "storm_steel_ink.png", (184.0, 202.0, 224.0), (28, 36, 52), 24)
    _gen_clean_metal_tex(HERO_TEX_DIR / "dark_ash_wood_ink.png", (92.0, 62.0, 42.0), (24, 16, 10), 28)
    _gen_clean_metal_tex(HERO_TEX_DIR / "copper_alembic_ink.png", (192.0, 108.0, 64.0), (46, 22, 14), 22)
    _gen_clean_metal_tex(HERO_TEX_DIR / "bone_ivory_ink.png", (232.0, 218.0, 188.0), (48, 36, 24), 16)
    _gen_clean_metal_tex(HERO_TEX_DIR / "royal_crimson_velvet_ink.png", (142.0, 24.0, 34.0), (32, 8, 12), 18)
    _gen_clean_metal_tex(HERO_TEX_DIR / "obsidian_iron_ink.png", (76.0, 74.0, 86.0), (14, 12, 18), 24)
    _gen_clean_metal_tex(HERO_TEX_DIR / "frost_ice_crystal_ink.png", (152.0, 224.0, 238.0), (24, 52, 68), 20)
    _gen_clean_metal_tex(HERO_TEX_DIR / "jester_silk_ink.png", (164.0, 56.0, 148.0), (34, 12, 34), 22)
    _gen_gothic_feather_tex(HERO_TEX_DIR / "phoenix_gold_feather_ink.png", (166.0, 64.0, 24.0), (238.0, 178.0, 56.0))
    _gen_mirror_stone_tex(HERO_TEX_DIR / "mirror_marble_ink.png")
    _gen_grimoire_parchment_tex(HERO_TEX_DIR / "grimoire_parchment_ink.png")
    _gen_jester_brocade_tex(HERO_TEX_DIR / "jester_brocade_ink.png")

    print("2/2 Sculpting & exporting clean True-3D hero GLBs (15/15 cards + 3D projectiles)...")
    builders = {
        "power_vampire_chalice": build_power_vampire_chalice,
        "power_gothic_bat": build_power_gothic_bat,
        "power_storm_spear": build_power_storm_spear,
        "power_ash_phoenix": build_power_ash_phoenix,
        "power_mirror_gate": build_power_mirror_gate,
        "power_mirror_shard": build_power_mirror_shard,
        "power_alchemist_crucible": build_power_alchemist_crucible,
        "power_liquid_drop": build_power_liquid_drop,
        "power_midas_gauntlet": build_power_midas_gauntlet,
        "power_gold_florin": build_power_gold_florin,
        "power_chronos_astrolabe": build_power_chronos_astrolabe,
        "power_oracle_eye": build_power_oracle_eye,
        "power_jester_mask": build_power_jester_mask,
        "power_hex_grimoire": build_power_hex_grimoire,
        "power_hex_thorn": build_power_hex_thorn,
        "power_rune_magnet": build_power_rune_magnet,
        "power_iron_bastion": build_power_iron_bastion,
        "power_gambler_dice": build_power_gambler_dice,
        "power_gambler_wheel": build_power_gambler_wheel,
        "power_frost_plague": build_power_frost_plague,
        "power_icicle_shard": build_power_icicle_shard,
        "power_royal_crown": build_power_royal_crown,
    }
    for name, fn in builders.items():
        meshes = fn()
        out_p = HERO_MODEL_DIR / f"{name}.glb"
        export_glb(meshes, out_p)
        tris = sum(len(m.indices) // 3 for m in meshes)
        print(f"  + {name}.glb: {len(meshes)} meshes, {tris} tris ({out_p.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
