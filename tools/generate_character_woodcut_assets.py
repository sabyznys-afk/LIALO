#!/usr/bin/env python3
"""Generate 6 seamless 1024x1024 hand-inked woodcut & gouache character textures
and 11 sculpted 3D variant accessory GLBs for Wave E3 (Magister Theodoric + all 15 opponents).

Textures -> assets/textures/characters_3d/
Variant GLBs -> assets/models/opponents/variants/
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

from generate_tankard_relic import MeshData, _add_paper_grain, export_glb
from generate_all_handdrawn_relics import (
    _norm3,
    _rot_mat,
    _xform_n,
    _xform_pt,
    add_ellipsoid,
    add_lathe,
    add_rounded_box,
    add_swept_3d,
    add_torus,
    finalize_mesh,
)

ROOT = TOOLS_DIR.parent
TEX_DIR = ROOT / "assets" / "textures" / "characters_3d"
VAR_DIR = ROOT / "assets" / "models" / "opponents" / "variants"
RNG = np.random.default_rng(4203)


# ==============================================================================
# 1. SIX SEAMLESS 1024x1024 HAND-INKED WOODCUT & GOUACHE CHARACTER TEXTURES
# ==============================================================================

def _periodic_wash(W: int, H: int, base_rgb: tuple[float, float, float], amp: float = 10.0) -> np.ndarray:
    """Tileable seamless warm painterly wash base without hard UV seams."""
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    u = (x / W) * math.tau
    v = (y / H) * math.tau
    wash = (
        np.sin(u * 3.0 + np.cos(v * 2.0) * 0.9) * 0.45
        + np.cos(v * 5.0 - np.sin(u * 4.0) * 0.7) * 0.35
        + np.sin((u + v) * 7.0) * 0.20
    ) * amp
    arr = np.zeros((H, W, 3), dtype=np.float32)
    arr[:, :] = np.array(base_rgb, dtype=np.float32)
    arr[..., 0] += wash * 1.05
    arr[..., 1] += wash * 0.96
    arr[..., 2] += wash * 0.84
    return arr


def _draw_seamless_strokes(draw: ImageDraw.ImageDraw, W: int, H: int, step: int, angle_dx: int, color: tuple[int, int, int], width: int = 1, jitter: float = 2.6, amp_freq: float = 0.025) -> None:
    """Draw wavy hand-inked woodcut burin strokes wrapped seamlessly across borders."""
    for start in range(-W, W * 2, step):
        pts = []
        for py in range(0, H + 16, 16):
            frac = py / float(H)
            wob = math.sin(frac * math.tau * 3.0 + start * amp_freq) * jitter
            px = start + angle_dx * frac + wob
            pts.append((px, py))
        draw.line(pts, fill=color, width=width)


def gen_skin_gouache_ink(path: Path) -> None:
    """Neutral warm parchment-gouache skin texture with fine pen-nib stipple & subtle cross-contour."""
    W, H = 1024, 1024
    arr = _periodic_wash(W, H, (236.0, 224.0, 206.0), amp=8.0)
    # Subtle anatomical brushstroke grain
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    u = (x / W) * math.tau
    v = (y / H) * math.tau
    brush = np.sin(u * 14.0 + np.sin(v * 6.0) * 1.4) * np.cos(v * 11.0) * 5.5
    arr += brush[..., None]
    img = Image.fromarray(_add_paper_grain(arr, 0.026), mode="RGB")
    draw = ImageDraw.Draw(img)

    sepia_faint = (182, 160, 134)
    sepia_mid = (146, 122, 98)
    _draw_seamless_strokes(draw, W, H, step=28, angle_dx=180, color=sepia_faint, width=1, jitter=2.2)
    # Pen-nib anatomical stipple clusters
    for _ in range(2800):
        px = int(RNG.integers(0, W))
        py = int(RNG.integers(0, H))
        r = 1 if RNG.random() < 0.8 else 2
        draw.ellipse([px - r, py - r, px + r, py + r], fill=sepia_mid)
    img.save(path, "PNG")


def gen_cloth_woodcut_ink(path: Path) -> None:
    """Hand-woven historical linen/wool cloth with crisp woodcut engraving weave & crosshatch."""
    W, H = 1024, 1024
    arr = _periodic_wash(W, H, (226.0, 214.0, 194.0), amp=12.0)
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    u = (x / W) * math.tau
    v = (y / H) * math.tau
    weave = (np.sin(u * 64.0) * 0.5 + np.cos(v * 58.0) * 0.5) * 9.0
    arr += weave[..., None]
    img = Image.fromarray(_add_paper_grain(arr, 0.032), mode="RGB")
    draw = ImageDraw.Draw(img)

    ink_warm = (92, 74, 56)
    ink_dark = (52, 40, 30)
    _draw_seamless_strokes(draw, W, H, step=18, angle_dx=0, color=ink_warm, width=1, jitter=1.8)
    _draw_seamless_strokes(draw, W, H, step=26, angle_dx=256, color=ink_dark, width=1, jitter=2.8)
    for hy in range(0, H, 20):
        pts = [(px, hy + int(math.sin((px / float(W)) * math.tau * 2.0 + hy * 0.05) * 2.2)) for px in range(0, W + 16, 16)]
        draw.line(pts, fill=ink_warm, width=1)
    img.save(path, "PNG")


def gen_steel_woodcut_ink(path: Path) -> None:
    """Hand-forged steel with directional chisel hatching and inked hammered grain."""
    W, H = 1024, 1024
    arr = _periodic_wash(W, H, (214.0, 218.0, 224.0), amp=14.0)
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    u = (x / W) * math.tau
    v = (y / H) * math.tau
    hammer = np.sin(u * 12.0 + np.cos(v * 9.0)) * np.cos(v * 11.0) * 14.0
    arr += hammer[..., None]
    img = Image.fromarray(_add_paper_grain(arr, 0.028), mode="RGB")
    draw = ImageDraw.Draw(img)

    ink = (42, 44, 48)
    hi = (246, 246, 248)
    _draw_seamless_strokes(draw, W, H, step=16, angle_dx=512, color=ink, width=2, jitter=1.6)
    _draw_seamless_strokes(draw, W, H, step=28, angle_dx=-256, color=ink, width=1, jitter=1.8)
    for _ in range(90):
        cx = int(RNG.integers(0, W))
        cy = int(RNG.integers(0, H))
        rx = int(RNG.integers(6, 16))
        draw.arc([cx - rx, cy - rx, cx + rx, cy + rx], start=20, end=155, fill=hi, width=2)
    img.save(path, "PNG")


def gen_gold_woodcut_ink(path: Path) -> None:
    """Beaten antique gold leaf & engraved brass filigree hatching."""
    W, H = 1024, 1024
    arr = _periodic_wash(W, H, (242.0, 214.0, 152.0), amp=13.0)
    img = Image.fromarray(_add_paper_grain(arr, 0.025), mode="RGB")
    draw = ImageDraw.Draw(img)

    ink = (88, 56, 20)
    hi = (255, 244, 198)
    _draw_seamless_strokes(draw, W, H, step=20, angle_dx=256, color=ink, width=1, jitter=2.2)
    _draw_seamless_strokes(draw, W, H, step=32, angle_dx=-256, color=ink, width=1, jitter=2.0)
    # Engraved scroll medallions
    for gy in range(64, H, 128):
        for gx in range(64, W, 128):
            draw.ellipse([gx - 22, gy - 22, gx + 22, gy + 22], outline=ink, width=2)
            draw.ellipse([gx - 15, gy - 15, gx + 15, gy + 15], outline=hi, width=1)
    img.save(path, "PNG")


def gen_cloak_soot_ink(path: Path) -> None:
    """High-contrast soot-ink wool shroud texture with dramatic parchment dry-brush highlights."""
    W, H = 1024, 1024
    arr = _periodic_wash(W, H, (176.0, 174.0, 172.0), amp=16.0)
    img = Image.fromarray(_add_paper_grain(arr, 0.036), mode="RGB")
    draw = ImageDraw.Draw(img)

    deep_ink = (26, 24, 24)
    mid_ink = (64, 60, 58)
    dry_brush = (232, 224, 210)
    _draw_seamless_strokes(draw, W, H, step=14, angle_dx=128, color=deep_ink, width=2, jitter=2.4)
    _draw_seamless_strokes(draw, W, H, step=22, angle_dx=-192, color=mid_ink, width=1, jitter=3.0)
    _draw_seamless_strokes(draw, W, H, step=46, angle_dx=64, color=dry_brush, width=2, jitter=3.2)
    img.save(path, "PNG")


def gen_bone_woodcut_ink(path: Path) -> None:
    """Aged parchment ivory bone with etched fissure strokes & anatomical stipple."""
    W, H = 1024, 1024
    arr = _periodic_wash(W, H, (238.0, 232.0, 214.0), amp=10.0)
    img = Image.fromarray(_add_paper_grain(arr, 0.028), mode="RGB")
    draw = ImageDraw.Draw(img)

    ink = (72, 62, 50)
    soft = (144, 128, 108)
    _draw_seamless_strokes(draw, W, H, step=22, angle_dx=220, color=soft, width=1, jitter=2.5)
    for _ in range(2200):
        px = int(RNG.integers(0, W))
        py = int(RNG.integers(0, H))
        draw.point((px, py), fill=ink)
    for _ in range(18):
        cx = int(RNG.integers(0, W))
        cy = int(RNG.integers(0, H))
        pts = [(cx, cy)]
        for k in range(5):
            cx += int(RNG.integers(-18, 19))
            cy += int(RNG.integers(8, 22))
            pts.append((cx, cy))
        draw.line(pts, fill=ink, width=1)
    img.save(path, "PNG")


# ==============================================================================
# 2. SCULPTED 3D VARIANT ACCESSORY BUILDERS (11 GLBs)
# ==============================================================================

def _add_blade_strip(
    md: MeshData,
    spine_pts: list[tuple[float, float, float]],
    half_widths: list[float],
    half_thicks: list[float],
    right_vec: tuple[float, float, float] = (1.0, 0.0, 0.0),
) -> None:
    """Build a crisp double-edged / diamond-section tapered blade along 3D spine points."""
    rings: list[list[int]] = []
    n = len(spine_pts)
    rx, ry, rz = _norm3(right_vec)
    for i, p in enumerate(spine_pts):
        if i == 0:
            tan = (spine_pts[1][0] - p[0], spine_pts[1][1] - p[1], spine_pts[1][2] - p[2])
        elif i == n - 1:
            tan = (p[0] - spine_pts[i - 1][0], p[1] - spine_pts[i - 1][1], p[2] - spine_pts[i - 1][2])
        else:
            tan = (spine_pts[i + 1][0] - spine_pts[i - 1][0], spine_pts[i + 1][1] - spine_pts[i - 1][1], spine_pts[i + 1][2] - spine_pts[i - 1][2])
        t = _norm3(tan)
        # Forward vector orthogonal to tangent and right
        fx, fy, fz = _norm3((
            t[1] * rz - t[2] * ry,
            t[2] * rx - t[0] * rz,
            t[0] * ry - t[1] * rx,
        ))
        w = max(0.0005, half_widths[i])
        th = max(0.0004, half_thicks[i])
        v_coord = i / max(1, n - 1)
        ao = 0.65 + 0.30 * math.sin(v_coord * math.pi)
        # 4 diamond perimeter points + repeat first for clean UV wrap
        offsets = [
            ((rx * w, ry * w, rz * w), _norm3((rx, ry, rz)), 0.0),
            ((fx * th, fy * th, fz * th), _norm3((fx, fy, fz)), 0.25),
            ((-rx * w, -ry * w, -rz * w), _norm3((-rx, -ry, -rz)), 0.5),
            ((-fx * th, -fy * th, -fz * th), _norm3((-fx, -fy, -fz)), 0.75),
            ((rx * w, ry * w, rz * w), _norm3((rx, ry, rz)), 1.0),
        ]
        ring = []
        for off, nrm, u_c in offsets:
            ring.append(md.add_vertex((p[0] + off[0], p[1] + off[1], p[2] + off[2]), nrm, (u_c, v_coord), ao))
        rings.append(ring)
    for i in range(n - 1):
        for j in range(4):
            md.add_quad(rings[i][j], rings[i][j + 1], rings[i + 1][j + 1], rings[i + 1][j], flip=False)
    # Caps
    c0 = md.add_vertex(spine_pts[0], (0.0, -1.0, 0.0), (0.5, 0.0), 0.55)
    c1 = md.add_vertex(spine_pts[-1], (0.0, 1.0, 0.0), (0.5, 1.0), 0.95)
    for j in range(4):
        md.add_tri(c0, rings[0][j], rings[0][j + 1], flip=False)
        md.add_tri(c1, rings[-1][j], rings[-1][j + 1], flip=True)


def _add_plume_feather(
    md: MeshData,
    base: tuple[float, float, float],
    length: float,
    width: float,
    arch: float,
    yaw_deg: float = 0.0,
    tilt_deg: float = 0.0,
    segs: int = 14,
) -> None:
    """Sculpted curved organic ostrich/goose plume vane with thickness and centerline rib."""
    rmat = _rot_mat(tilt_deg, yaw_deg, 0.0)
    rows: list[list[int]] = []
    # Cross section: 6 verts top+bottom around vane width for full closed solid mesh
    for i in range(segs + 1):
        u = i / float(segs)
        y = u * length
        z = -math.pow(u, 1.65) * arch
        w_here = width * math.sin(math.pow(u, 0.65) * math.pi) * (1.0 - 0.12 * u) + 0.0012
        th = 0.0022 * (1.0 - 0.65 * u)
        profile_x = [
            (-w_here, 0.0, -1.0, 0.1),
            (-w_here * 0.45, th, -0.2, 0.9),
            (0.0, th * 1.45, 0.0, 1.0),
            (w_here * 0.45, th, 0.2, 0.9),
            (w_here, 0.0, 1.0, 0.1),
            (0.0, -th * 0.9, 0.0, -1.0),
            (-w_here, 0.0, -1.0, 0.1),
        ]
        row = []
        for idx_p, (lx, lz_off, nx_l, nz_l) in enumerate(profile_x):
            pt = _xform_pt((lx, y, z + lz_off), base, rmat)
            nm = _xform_n((nx_l, 0.15, nz_l), rmat)
            row.append(md.add_vertex(pt, nm, (idx_p / 6.0, u), 0.72 + 0.26 * math.sin(u * math.pi)))
        rows.append(row)
    for i in range(segs):
        for j in range(6):
            md.add_quad(rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], rows[i + 1][j], flip=False)
    c0 = md.add_vertex(_xform_pt((0.0, 0.0, 0.0), base, rmat), _xform_n((0.0, -1.0, 0.0), rmat), (0.5, 0.0), 0.65)
    c1 = md.add_vertex(_xform_pt((0.0, length, -arch), base, rmat), _xform_n((0.0, 1.0, 0.0), rmat), (0.5, 1.0), 0.92)
    for j in range(6):
        md.add_tri(c0, rows[0][j], rows[0][j + 1], flip=False)
        md.add_tri(c1, rows[-1][j], rows[-1][j + 1], flip=True)


def build_var_theodoric_quill() -> list[MeshData]:
    """Ornate goose-feather calligraphy quill with brass ferrule & steel ink nib."""
    shaft = MeshData("QuillShaft_Bone")
    pts = [
        (0.0, 0.0, 0.0),
        (0.002, 0.045, 0.004),
        (0.005, 0.10, 0.006),
        (0.006, 0.165, -0.004),
        (0.004, 0.225, -0.022),
    ]
    rads = [0.0024, 0.0034, 0.0038, 0.0030, 0.0014]
    add_swept_3d(shaft, pts, rads, segs=10)

    ferrule = MeshData("QuillFerrule_Gold")
    add_lathe(ferrule, [(0.0026, -0.004, 0.6), (0.0042, 0.008, 0.9), (0.0045, 0.026, 0.92), (0.0036, 0.036, 0.72)], segs=16)

    nib = MeshData("QuillNib_Steel")
    _add_blade_strip(
        nib,
        [(0.0, -0.036, 0.0), (0.0, -0.018, 0.0), (0.0, -0.002, 0.0)],
        [0.0005, 0.0038, 0.0026],
        [0.0004, 0.0014, 0.0018],
    )

    vane = MeshData("QuillPlume_Cloth")
    _add_plume_feather(vane, (0.003, 0.055, 0.005), length=0.175, width=0.024, arch=0.028, tilt_deg=-5.0, segs=16)

    return [finalize_mesh(shaft), finalize_mesh(ferrule), finalize_mesh(nib), finalize_mesh(vane)]


def build_var_antika_khopesh_crest() -> list[MeshData]:
    """Tier 0 Antika (Khaemwaset): Curved Egyptian Khopesh blade trophy rising beside right shoulder + Scarab pectoral."""
    blade = MeshData("KhopeshBlade_Steel")
    spine = []
    hw = []
    ht = []
    for i in range(18):
        u = i / 17.0
        # Dramatic curved bronze-steel khopesh rising visibly above right shoulder
        x = 0.14 + u * 0.19 + math.sin(u * math.pi * 1.15) * 0.065
        y = 0.42 + u * 0.42
        z = -0.145 - u * 0.015
        spine.append((x, y, z))
        hw.append(0.019 + 0.015 * math.sin(u * math.pi) if u > 0.30 else 0.011)
        ht.append(0.005)
    _add_blade_strip(blade, spine, hw, ht, right_vec=(0.2, 0.0, 0.98))

    hilt = MeshData("KhopeshHilt_Gold")
    add_lathe(hilt, [(0.012, -0.04, 0.7), (0.015, 0.0, 0.9), (0.013, 0.10, 0.9), (0.020, 0.12, 0.95)], segs=14, offset=(0.11, 0.34, -0.145), rot_deg=(0.0, 0.0, -24.0))

    scarab = MeshData("ScarabAmulet_Gold")
    # Chest scarab pectoral proudly framed over collar
    add_ellipsoid(scarab, (0.0, 0.415, 0.182), (0.036, 0.046, 0.018), u_segs=18, v_segs=12)
    add_torus(scarab, (0.0, 0.415, 0.180), 0.042, 0.007, maj_segs=20, min_segs=8, rot_deg=(90.0, 0.0, 0.0))
    for sx in (-1.0, 1.0):
        add_rounded_box(scarab, (sx * 0.078, 0.422, 0.172), (0.042, 0.016, 0.008), bevel=0.003, rot_deg=(0.0, -sx * 20.0, sx * 12.0))

    return [finalize_mesh(blade), finalize_mesh(hilt), finalize_mesh(scarab)]


def build_var_antika_vizier_mitre() -> list[MeshData]:
    """Tier 1 Antika (Amenhotep): Fluted gilded Vizier tall crown crest atop forehead (y=0.16..0.44) + Uraeus."""
    crown = MeshData("VizierMitre_Cloth")
    prof = [
        (0.112, 0.158, 0.62),
        (0.108, 0.215, 0.80),
        (0.095, 0.288, 0.90),
        (0.078, 0.358, 0.95),
        (0.046, 0.405, 0.98),
        (0.001, 0.425, 1.0),
    ]
    add_lathe(crown, prof, segs=28, offset=(0.0, 0.0, -0.008), flute_amp=0.048, flute_freq=14)

    gold_trim = MeshData("VizierCrownBand_Gold")
    add_torus(gold_trim, (0.0, 0.164, -0.004), 0.116, 0.013, maj_segs=28, min_segs=10)
    add_torus(gold_trim, (0.0, 0.278, -0.008), 0.100, 0.010, maj_segs=24, min_segs=8)
    # Uraeus cobra + solar disc above forehead
    uraeus_pts = [(0.0, 0.162, 0.114), (0.0, 0.198, 0.138), (0.0, 0.232, 0.128), (0.0, 0.248, 0.146)]
    add_swept_3d(gold_trim, uraeus_pts, [0.008, 0.012, 0.015, 0.008], segs=10)
    add_ellipsoid(gold_trim, (0.0, 0.275, 0.114), (0.040, 0.040, 0.013), u_segs=20, v_segs=12)

    return [finalize_mesh(crown), finalize_mesh(gold_trim)]


def build_var_rim_gladiator_pauldron() -> list[MeshData]:
    """Tier 0 Rome (Crixus): High spiked arena bronze galerus shoulder armor framing left silhouette."""
    galerus = MeshData("ArenaGalerus_Steel")
    add_rounded_box(galerus, (-0.275, 0.495, 0.02), (0.088, 0.118, 0.095), bevel=0.020, subdiv=5, rot_deg=(6.0, 12.0, 22.0))
    add_rounded_box(galerus, (-0.310, 0.590, 0.01), (0.048, 0.098, 0.075), bevel=0.014, subdiv=4, rot_deg=(0.0, 8.0, 28.0))

    spikes = MeshData("ArenaSpikes_Gold")
    for k, sy in enumerate((0.46, 0.53, 0.60, 0.66)):
        ang = -15.0 + k * 14.0
        add_lathe(
            spikes,
            [(0.016, 0.0, 0.6), (0.009, 0.042, 0.85), (0.001, 0.088, 1.0)],
            segs=12,
            offset=(-0.318, sy, 0.02 + (k - 1.5) * 0.024),
            rot_deg=(0.0, 0.0, 56.0 + ang),
        )
    add_torus(spikes, (-0.272, 0.490, 0.02), 0.092, 0.012, maj_segs=20, min_segs=8, rot_deg=(12.0, 0.0, 72.0))

    return [finalize_mesh(galerus), finalize_mesh(spikes)]


def build_var_rim_senator_circlet() -> list[MeshData]:
    """Tier 1 Rome (Cassius): Gilded Senatorial brow circlet + laurel wreath aligned to forehead (y=0.165)."""
    circlet = MeshData("SenatorCirclet_Gold")
    add_torus(circlet, (0.0, 0.166, -0.002), 0.116, 0.010, maj_segs=32, min_segs=10, rot_deg=(-8.0, 0.0, 0.0))
    for sx in (-1.0, 1.0):
        for li in range(8):
            u = li / 7.0
            ang = u * 1.48 + 0.28
            lx = sx * math.sin(ang) * 0.120
            lz = math.cos(ang) * 0.118 - 0.004
            ly = 0.168 + u * 0.032
            add_ellipsoid(
                circlet,
                (lx, ly, lz),
                (0.012, 0.025, 0.006),
                u_segs=10,
                v_segs=8,
                rot_deg=(-12.0, sx * (-ang * 57.3), sx * 34.0),
            )
    gem = MeshData("SenatorGem_Gem")
    add_ellipsoid(gem, (0.0, 0.175, 0.118), (0.020, 0.024, 0.011), u_segs=14, v_segs=10)
    return [finalize_mesh(circlet), finalize_mesh(gem)]


def build_var_stredovek_merc_hood() -> list[MeshData]:
    """Tier 0 Stredovek (Bohus): Forged iron mercenary gorget collar + proud sweeping tavern plume."""
    gorget = MeshData("MercGorget_Steel")
    prof = [
        (0.188, 0.455, 0.55),
        (0.174, 0.495, 0.80),
        (0.142, 0.535, 0.92),
        (0.128, 0.568, 0.85),
    ]
    add_lathe(gorget, prof, segs=26, flute_amp=0.02, flute_freq=10)

    rivets = MeshData("MercBuckles_Gold")
    for k in range(10):
        ang = (k / 10.0) * math.tau
        add_ellipsoid(
            rivets,
            (math.cos(ang) * 0.180, 0.482, math.sin(ang) * 0.180),
            (0.010, 0.010, 0.010),
            u_segs=8,
            v_segs=6,
        )
    plume = MeshData("MercPlume_Cloth")
    _add_plume_feather(plume, (-0.172, 0.545, 0.055), length=0.26, width=0.036, arch=0.048, yaw_deg=18.0, tilt_deg=-26.0, segs=16)

    return [finalize_mesh(gorget), finalize_mesh(rivets), finalize_mesh(plume)]


def build_var_stredovek_hussite_wings() -> list[MeshData]:
    """Tier 1 Stredovek (Jindrich): High sweeping Bohemian winged helmet crests atop sallet (y=0.14..0.38)."""
    wings = MeshData("HussiteWingPlumes_Cloth")
    mounts = MeshData("HussiteWingMounts_Gold")
    for sx in (-1.0, 1.0):
        pts = [(sx * 0.118, 0.135, 0.01), (sx * 0.165, 0.215, -0.01), (sx * 0.205, 0.295, -0.04)]
        add_swept_3d(mounts, pts, [0.013, 0.015, 0.010], segs=10)
        for fi in range(5):
            u = fi / 4.0
            _add_plume_feather(
                wings,
                (sx * (0.128 + u * 0.036), 0.155 + u * 0.032, 0.012 - u * 0.018),
                length=0.25 - u * 0.025,
                width=0.030,
                arch=0.040,
                yaw_deg=sx * (22.0 - u * 8.0),
                tilt_deg=-16.0 - u * 9.0,
                segs=14,
            )
    add_torus(mounts, (0.0, 0.158, 0.005), 0.128, 0.011, maj_segs=28, min_segs=8, rot_deg=(-6.0, 0.0, 0.0))
    return [finalize_mesh(wings), finalize_mesh(mounts)]


def build_var_objavy_corsair_cutlass() -> list[MeshData]:
    """Tier 0 Objavy (Calico): Brass basket-hilt Corsair cutlass rising cleanly beside left shoulder."""
    blade = MeshData("CorsairBlade_Steel")
    spine = []
    hw = []
    ht = []
    for i in range(16):
        u = i / 15.0
        spine.append((-0.145 - u * 0.19, 0.42 + u * 0.42, -0.14 - math.sin(u * math.pi) * 0.02))
        hw.append(0.021 * (1.0 - 0.32 * u))
        ht.append(0.005)
    _add_blade_strip(blade, spine, hw, ht, right_vec=(0.15, 0.0, 0.98))

    guard = MeshData("CorsairBasket_Gold")
    add_torus(guard, (-0.145, 0.41, -0.135), 0.046, 0.009, maj_segs=20, min_segs=8, rot_deg=(35.0, 0.0, 25.0))
    add_lathe(guard, [(0.011, 0.0, 0.7), (0.015, 0.05, 0.9), (0.019, 0.10, 0.95)], segs=12, offset=(-0.13, 0.33, -0.13), rot_deg=(0.0, 0.0, 22.0))

    clasp = MeshData("CorsairSkullClasp_Bone")
    add_ellipsoid(clasp, (0.0, 0.41, 0.185), (0.030, 0.034, 0.022), u_segs=14, v_segs=10)
    return [finalize_mesh(blade), finalize_mesh(guard), finalize_mesh(clasp)]


def build_var_objavy_admiral_plume() -> list[MeshData]:
    """Tier 1 Objavy (Bartholomew): Sweeping double Admiral ostrich plumes rising from tricorn hat (y=0.22..0.48)."""
    plumes = MeshData("AdmiralPlumes_Cloth")
    for p_idx, (bx, yaw, tilt, ln) in enumerate([
        (-0.08, -28.0, -26.0, 0.27),
        (-0.02, -8.0, -32.0, 0.30),
        (0.05, 18.0, -24.0, 0.25),
    ]):
        _add_plume_feather(plumes, (bx, 0.235, -0.02 - p_idx * 0.01), length=ln, width=0.036, arch=0.056, yaw_deg=yaw, tilt_deg=tilt, segs=16)

    buckle = MeshData("AdmiralCockade_Gold")
    add_torus(buckle, (-0.065, 0.225, 0.115), 0.034, 0.010, maj_segs=20, min_segs=8, rot_deg=(82.0, -18.0, 0.0))
    gem = MeshData("AdmiralGem_Gem")
    add_ellipsoid(gem, (-0.065, 0.226, 0.123), (0.017, 0.021, 0.010), u_segs=14, v_segs=10, rot_deg=(0.0, -18.0, 0.0))
    return [finalize_mesh(plumes), finalize_mesh(buckle), finalize_mesh(gem)]


def build_var_prohibicia_enforcer_scarf() -> list[MeshData]:
    """Tier 0 Prohibicia (Nitti): Sculpted upturned noir trench lapels + heavy brass syndicate badge."""
    collar = MeshData("NoirUpturnedCollar_Cloth")
    prof = [
        (0.180, 0.465, 0.55),
        (0.164, 0.515, 0.80),
        (0.148, 0.575, 0.92),
        (0.140, 0.595, 0.88),
    ]
    add_lathe(collar, prof, segs=26, flute_amp=0.016, flute_freq=6)
    for sx in (-1.0, 1.0):
        add_rounded_box(collar, (sx * 0.105, 0.435, 0.175), (0.044, 0.095, 0.016), bevel=0.006, subdiv=4, rot_deg=(-12.0, sx * 18.0, -sx * 16.0))

    badge = MeshData("SyndicateBadge_Gold")
    add_ellipsoid(badge, (-0.115, 0.435, 0.195), (0.025, 0.029, 0.009), u_segs=16, v_segs=10, rot_deg=(-10.0, -18.0, 0.0))
    add_torus(badge, (-0.115, 0.435, 0.196), 0.027, 0.005, maj_segs=18, min_segs=8, rot_deg=(80.0, -18.0, 0.0))
    return [finalize_mesh(collar), finalize_mesh(badge)]


def build_var_prohibicia_fixer_glasses() -> list[MeshData]:
    """Tier 1 Prohibicia (Guzik): 1920s gold-rimmed pince-nez spectacles aligned to EyeL/EyeR (y=0.106, x=+-0.038, z=0.116)."""
    frame = MeshData("PinceNezFrame_Gold")
    for sx in (-1.0, 1.0):
        add_torus(frame, (sx * 0.038, 0.106, 0.116), 0.022, 0.0038, maj_segs=24, min_segs=8, rot_deg=(90.0, 0.0, 0.0))
        pts = [(sx * 0.060, 0.108, 0.112), (sx * 0.094, 0.108, 0.068), (sx * 0.100, 0.104, 0.015)]
        add_swept_3d(frame, pts, [0.0028, 0.0026, 0.0022], segs=8)
    add_swept_3d(frame, [(-0.016, 0.108, 0.118), (0.0, 0.116, 0.125), (0.016, 0.108, 0.118)], [0.0032, 0.0034, 0.0032], segs=8)
    chain = [
        (0.058, 0.104, 0.114),
        (0.074, 0.064, 0.118),
        (0.090, 0.018, 0.114),
        (0.098, -0.032, 0.104),
    ]
    add_swept_3d(frame, chain, [0.0022, 0.0020, 0.0020, 0.0018], segs=8)
    return [finalize_mesh(frame)]


def main() -> None:
    TEX_DIR.mkdir(parents=True, exist_ok=True)
    VAR_DIR.mkdir(parents=True, exist_ok=True)

    print("Generating 6 seamless 1024x1024 hand-inked woodcut & gouache character textures...")
    gen_skin_gouache_ink(TEX_DIR / "char_skin_gouache_ink.png")
    gen_cloth_woodcut_ink(TEX_DIR / "char_cloth_woodcut_ink.png")
    gen_steel_woodcut_ink(TEX_DIR / "char_steel_woodcut_ink.png")
    gen_gold_woodcut_ink(TEX_DIR / "char_gold_woodcut_ink.png")
    gen_cloak_soot_ink(TEX_DIR / "char_cloak_soot_ink.png")
    gen_bone_woodcut_ink(TEX_DIR / "char_bone_woodcut_ink.png")

    variants = [
        ("var_theodoric_quill.glb", build_var_theodoric_quill),
        ("var_antika_khopesh_crest.glb", build_var_antika_khopesh_crest),
        ("var_antika_vizier_mitre.glb", build_var_antika_vizier_mitre),
        ("var_rim_gladiator_pauldron.glb", build_var_rim_gladiator_pauldron),
        ("var_rim_senator_circlet.glb", build_var_rim_senator_circlet),
        ("var_stredovek_merc_hood.glb", build_var_stredovek_merc_hood),
        ("var_stredovek_hussite_wings.glb", build_var_stredovek_hussite_wings),
        ("var_objavy_corsair_cutlass.glb", build_var_objavy_corsair_cutlass),
        ("var_objavy_admiral_plume.glb", build_var_objavy_admiral_plume),
        ("var_prohibicia_enforcer_scarf.glb", build_var_prohibicia_enforcer_scarf),
        ("var_prohibicia_fixer_glasses.glb", build_var_prohibicia_fixer_glasses),
    ]
    print("Generating 11 sculpted 3D variant accessory GLBs...")
    for fname, fn in variants:
        meshes = fn()
        out_p = VAR_DIR / fname
        export_glb(meshes, out_p)
        print(f"  OK {fname} ({out_p.stat().st_size // 1024} KB)")

    print("[E3_CHARACTER_ASSETS_OK]")


if __name__ == "__main__":
    main()
